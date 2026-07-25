#' Parse YAML front matter from an R Markdown document
#'
#' Extracts the leading `---` fenced YAML block and parses it. The block must be
#' at the top of the document (only blank lines may precede it). A block that is
#' opened but never closed is treated as an error rather than parsed
#' optimistically.
#'
#' @param lines Character vector of the document's lines.
#' @return A list with `front_matter` (the parsed block as a list; empty when
#'   the document has no front matter) and `range` (the 1-based line numbers of
#'   the opening and closing fences, or `integer(0)` when absent).
#' @keywords internal
parse_front_matter <- function(lines) {
  open <- NA_integer_
  for (i in seq_along(lines)) {
    if (grepl("^\\s*$", lines[[i]])) {
      next
    }
    if (grepl("^---\\s*$", lines[[i]])) {
      open <- i
    }
    break
  }
  if (is.na(open)) {
    return(list(front_matter = list(), range = integer(0)))
  }

  close <- NA_integer_
  if (open < length(lines)) {
    for (j in (open + 1L):length(lines)) {
      if (grepl("^(---|\\.\\.\\.)\\s*$", lines[[j]])) {
        close <- j
        break
      }
    }
  }
  if (is.na(close)) {
    cli::cli_abort("Front matter opened with {.code ---} but no closing fence was found.")
  }

  body <- if (close > open + 1L) lines[(open + 1L):(close - 1L)] else character(0)
  parsed <- tryCatch(
    yaml::yaml.load(paste(body, collapse = "\n")),
    error = function(e) {
      cli::cli_abort("Failed to parse YAML front matter: {conditionMessage(e)}")
    }
  )
  if (is.null(parsed)) {
    parsed <- list()
  }
  list(front_matter = parsed, range = c(open, close))
}

#' Convert R Markdown front matter to Quarto front matter
#'
#' Maps the R Markdown `output:` field to Quarto `format:` (including nested
#' format options and `reference_docx` -> `reference-doc`), folds global knitr
#' chunk defaults into `execute:`, and preserves everything else -- including
#' `bibliography` and `csl` -- unchanged. Conversions that are approximate or
#' unrecognized emit warnings rather than silently changing meaning.
#'
#' @param front_matter Parsed R Markdown front matter (a list).
#' @param execute_defaults Optional named list of global knitr chunk defaults
#'   (e.g. from a `knitr::opts_chunk$set()` call the pipeline extracted from the
#'   setup chunk). Execute-level options are folded into `execute:`.
#' @return A list with `front_matter` (the converted list) and `warnings` (a
#'   character vector).
#' @keywords internal
convert_front_matter <- function(front_matter, execute_defaults = NULL) {
  if (is.null(front_matter)) {
    front_matter <- list()
  }
  out <- front_matter
  warnings <- character(0)

  if (!is.null(front_matter$output)) {
    conv <- convert_output(front_matter$output)
    out$output <- NULL
    out$format <- conv$format
    warnings <- c(warnings, conv$warnings)
  }

  if (!is.null(execute_defaults)) {
    exec <- list()
    leftover <- character(0)
    for (k in names(execute_defaults)) {
      if (k %in% .execute_opts) {
        exec[[k]] <- execute_defaults[[k]]
      } else {
        leftover <- c(leftover, k)
      }
    }
    if (length(exec)) {
      out$execute <- exec
    }
    if (length(leftover)) {
      warnings <- c(warnings, sprintf(
        "Global knitr option(s) not folded into execute: %s",
        paste(leftover, collapse = ", ")
      ))
    }
  }

  if (length(warnings)) {
    named <- warnings
    names(named) <- rep("i", length(named))
    cli::cli_warn(c("YAML front matter converted with warnings:", named))
  }
  list(front_matter = out, warnings = warnings)
}


#' Render Quarto front matter back to a fenced YAML block
#'
#' The counterpart to [parse_front_matter()]. Booleans are emitted as YAML
#' 1.2 `true`/`false`; `yaml::as.yaml()`'s default `yes`/`no` is YAML 1.1 and
#' Quarto's parser reads it back as the literal string "yes", silently
#' flipping e.g. `toc: yes` from a boolean to a string.
#'
#' @param front_matter A list, typically from [convert_front_matter()].
#' @return A character vector of lines (`---` fences included), or
#'   `character(0)` when `front_matter` is empty -- no block is emitted for a
#'   document that had none.
#' @keywords internal
render_front_matter <- function(front_matter) {
  if (length(front_matter) == 0) {
    return(character(0))
  }
  text <- yaml::as.yaml(front_matter, handlers = list(logical = .yaml_verbatim_logical))
  c("---", strsplit(text, "\n", fixed = TRUE)[[1]], "---")
}

.yaml_verbatim_logical <- function(x) {
  structure(ifelse(x, "true", "false"), class = "verbatim")
}


# ---- internal helpers -------------------------------------------------------

# R Markdown output format -> Quarto format name.
.rmd_format_map <- list(
  html_document              = "html",
  pdf_document               = "pdf",
  word_document              = "docx",
  github_document            = "gfm",
  md_document                = "markdown",
  beamer_presentation        = "beamer",
  powerpoint_presentation    = "pptx",
  ioslides_presentation      = "revealjs",
  slidy_presentation         = "revealjs",
  "bookdown::html_document2" = "html",
  "bookdown::pdf_document2"  = "pdf",
  "bookdown::word_document2" = "docx",
  "bookdown::gitbook"        = "html",
  "flexdashboard::flex_dashboard" = "dashboard"
)

# Format names whose mapping is only approximate; convert but warn.
.rmd_format_approx <- c(
  "ioslides_presentation", "slidy_presentation",
  "flexdashboard::flex_dashboard",
  "bookdown::html_document2", "bookdown::pdf_document2",
  "bookdown::word_document2", "bookdown::gitbook"
)

# R Markdown format-option name -> Quarto name (values pass through unchanged).
.rmd_format_option_map <- list(
  toc_depth        = "toc-depth",
  number_sections  = "number-sections",
  fig_width        = "fig-width",
  fig_height       = "fig-height",
  keep_md          = "keep-md",
  keep_tex         = "keep-tex",
  self_contained   = "embed-resources",
  code_folding     = "code-fold",
  df_print         = "df-print",
  highlight        = "highlight-style",
  reference_docx   = "reference-doc",
  latex_engine     = "pdf-engine",
  citation_package = "cite-method"
)

# Options whose name and meaning are identical in Quarto: pass through, no warn.
.format_option_safe <- c("toc", "theme", "css")

# opts_chunk defaults that belong under Quarto `execute:`.
.execute_opts <- c("echo", "eval", "warning", "message", "error", "include", "cache")

# Normalize and convert an R Markdown `output:` field to a Quarto `format:`.
convert_output <- function(output) {
  warnings <- character(0)

  specs <- list()
  if (is.character(output)) {
    for (nm in output) specs[[nm]] <- list()
  } else if (is.list(output)) {
    for (nm in names(output)) {
      o <- output[[nm]]
      if (is.null(o) || (is.character(o) && length(o) == 1L && o == "default")) {
        o <- list()
      }
      specs[[nm]] <- o
    }
  } else {
    return(list(
      format = output,
      warnings = "Unrecognized 'output' field; left unconverted."
    ))
  }

  out_format <- list()
  for (rmd_name in names(specs)) {
    q <- .rmd_format_map[[rmd_name]]
    if (is.null(q)) {
      warnings <- c(warnings, sprintf(
        "Unrecognized output format '%s'; left as-is; verify Quarto support.", rmd_name
      ))
      q <- rmd_name
    } else if (rmd_name %in% .rmd_format_approx) {
      warnings <- c(warnings, sprintf(
        "Output format '%s' mapped to '%s' approximately; review the result.", rmd_name, q
      ))
    }
    conv <- convert_format_options(specs[[rmd_name]])
    warnings <- c(warnings, conv$warnings)
    out_format[[q]] <- if (length(conv$options)) conv$options else "default"
  }

  # A single option-less format is written as `format: html`, not a mapping.
  if (length(out_format) == 1L && identical(out_format[[1]], "default")) {
    return(list(format = names(out_format), warnings = warnings))
  }
  list(format = out_format, warnings = warnings)
}

# Convert one format's option list, renaming known options and warning on the rest.
convert_format_options <- function(opts) {
  warnings <- character(0)
  if (!is.list(opts) || length(opts) == 0) {
    return(list(options = list(), warnings = warnings))
  }
  out <- list()
  for (k in names(opts)) {
    mapped <- .rmd_format_option_map[[k]]
    if (!is.null(mapped)) {
      out[[mapped]] <- opts[[k]]
    } else if (k %in% .format_option_safe) {
      out[[k]] <- opts[[k]]
    } else {
      out[[k]] <- opts[[k]]
      warnings <- c(warnings, sprintf(
        "Format option '%s' passed through unchanged; verify its Quarto equivalent.", k
      ))
    }
  }
  list(options = out, warnings = warnings)
}
