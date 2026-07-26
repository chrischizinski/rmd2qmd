#' Convert a single R Markdown file to Quarto
#'
#' Runs the conversion pipeline (front matter -> Markdown AST -> chunks ->
#' conversion -> write) on one `.Rmd` file, producing a `.qmd` file.
#'
#' Source `.Rmd` files are never modified. The output path defaults to the
#' input path with its extension changed to `.qmd`; existing output is not
#' clobbered unless `overwrite = TRUE`.
#'
#' @param path Path to the input `.Rmd` file.
#' @param output Path to write the `.qmd` file. `NULL` derives it from `path`.
#' @param overwrite Overwrite an existing output file? Default `FALSE`.
#' @param dry_run Report what would be written without writing? Default `FALSE`.
#' @param validate Run [validate_document()] on the result? Default `FALSE`.
#'
#' @return Invisibly, a conversion result object carrying the output path,
#'   applied rules, and warnings.
#' @export
convert_file <- function(path,
                         output = NULL,
                         overwrite = FALSE,
                         dry_run = FALSE,
                         validate = FALSE) {
  if (!fs::file_exists(path)) {
    cli::cli_abort("Input file does not exist: {.path {path}}")
  }
  if (is.null(output)) {
    output <- fs::path_ext_set(path, "qmd")
  }

  if (fs::file_exists(output) && !overwrite && !dry_run) {
    cli::cli_abort(c(
      "Output file already exists: {.path {output}}",
      i = "Pass {.code overwrite = TRUE} to replace it."
    ))
  }
  if (validate && dry_run) {
    cli::cli_abort("{.code validate = TRUE} requires {.code dry_run = FALSE}; nothing is written to validate.")
  }

  lines <- enc2utf8(readLines(path, warn = FALSE))

  fm <- parse_front_matter(lines)
  body_start <- if (length(fm$range)) fm$range[2] + 1L else 1L
  body_lines <- if (body_start <= length(lines)) lines[body_start:length(lines)] else character(0)

  fm_out <- convert_front_matter(fm$front_matter)

  ast <- parse_markdown(body_lines)
  convert_body_chunks(ast)
  xref_out <- convert_cross_references(ast)
  new_body <- render_markdown(ast)

  final_lines <- c(render_front_matter(fm_out$front_matter), new_body)

  result <- list(
    input = path,
    output = output,
    warnings = c(fm_out$warnings, xref_out$warnings),
    written = FALSE,
    lines = NULL,
    validation = NULL
  )
  class(result) <- "rmd2qmd_result"

  if (dry_run) {
    result$lines <- final_lines
  } else {
    fs::dir_create(fs::path_dir(output))
    writeLines(final_lines, output, useBytes = TRUE)
    result$written <- TRUE
    if (validate) {
      result$validation <- validate_document(output)
    }
  }

  invisible(result)
}

#' Convert a directory of R Markdown files to Quarto
#'
#' Discovers `.Rmd` files under `path` and converts each with [convert_file()].
#'
#' @param path Directory to convert.
#' @param recursive Descend into subdirectories? Default `TRUE`.
#' @param overwrite,dry_run,validate Passed through to [convert_file()].
#'
#' @return Invisibly, a list of per-file conversion results, named by input path.
#' @export
convert_directory <- function(path,
                              recursive = TRUE,
                              overwrite = FALSE,
                              dry_run = FALSE,
                              validate = FALSE) {
  if (!fs::dir_exists(path)) {
    cli::cli_abort("Input directory does not exist: {.path {path}}")
  }
  files <- fs::dir_ls(path, recurse = recursive, type = "file", regexp = "[.][Rr]md$")

  results <- lapply(files, function(f) {
    convert_file(f, overwrite = overwrite, dry_run = dry_run, validate = validate)
  })
  names(results) <- as.character(files)
  invisible(results)
}


# ---- internal helpers -------------------------------------------------------

# Replace every knitr chunk fence in `ast` (a parse_markdown() result) with
# its converted Quarto cell in place, via mark_node_replacement().
convert_body_chunks <- function(ast) {
  ns <- xml2::xml_ns(ast)
  nodes <- xml2::xml_find_all(ast, ".//d1:code_block[starts-with(@info, '{')]", ns)
  source_lines <- attr(ast, "rmd2qmd_source")
  for (node in nodes) {
    convert_chunk_node(node, source_lines)
  }
  invisible(ast)
}

# Convert one code_block node's fence (header, options, code, closing fence)
# and mark it for replacement. The code body and closing fence line are
# reused verbatim; only the header line is rebuilt, using the original
# fence's backtick/tilde run so the delimiter length still matches the
# (untouched) closing line.
convert_chunk_node <- function(node, source_lines) {
  sp <- stringr::str_match(xml2::xml_attr(node, "sourcepos"), "^(\\d+):\\d+-(\\d+):\\d+$")
  start_line <- as.integer(sp[1, 2])
  end_line <- as.integer(sp[1, 3])
  header_line <- source_lines[[start_line]]
  closing_line <- source_lines[[end_line]]

  fence <- stringr::str_match(header_line, "^\\s*(`{3,}|~{3,})")[1, 2]
  if (is.na(fence)) {
    cli::cli_abort("Could not determine fence delimiter for chunk header: {.val {header_line}}")
  }

  parsed <- parse_chunk_header(header_line)

  opt_lines <- character(0)
  if (!is.null(parsed$label)) {
    opt_lines <- c(opt_lines, paste0("#| label: ", parsed$label))
  }
  opt_lines <- c(opt_lines, convert_chunk_options(parsed$options))

  code_lines <- if (end_line > start_line + 1L) {
    source_lines[(start_line + 1L):(end_line - 1L)]
  } else {
    character(0)
  }

  new_text <- paste(
    c(paste0(fence, "{", parsed$engine, "}"), opt_lines, code_lines, closing_line),
    collapse = "\n"
  )
  mark_node_replacement(node, new_text)
}
