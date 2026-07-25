#' Validate a converted Quarto document by rendering it
#'
#' Shells out to `quarto render` via processx and captures whether the render
#' succeeded along with warnings, errors, and elapsed time. Requires the
#' Quarto CLI (and the `quarto` R package, used only to locate the CLI
#' binary) to be installed.
#'
#' @param path Path to the `.qmd` file to render.
#' @param quiet Suppress Quarto's own output? Default `TRUE`.
#' @return A list with `success` (logical), `warnings` (character vector),
#'   `errors` (character vector), and `elapsed` (seconds, numeric).
#' @export
validate_document <- function(path, quiet = TRUE) {
  if (!fs::file_exists(path)) {
    cli::cli_abort("File does not exist: {.path {path}}")
  }
  if (!requireNamespace("quarto", quietly = TRUE)) {
    cli::cli_abort(c(
      "The {.pkg quarto} package is required to validate documents.",
      i = "Install it with {.code install.packages(\"quarto\")}."
    ))
  }
  if (!isTRUE(quarto::quarto_available())) {
    cli::cli_abort(c(
      "The Quarto CLI was not found.",
      i = "Install it from {.url https://quarto.org} and ensure it is on PATH."
    ))
  }

  abs_path <- fs::path_abs(path)
  dir <- fs::path_dir(abs_path)
  file <- fs::path_file(abs_path)

  start_time <- Sys.time()
  result <- processx::run(
    quarto::quarto_path(),
    c("render", file),
    wd = as.character(dir),
    env = c("current", NO_COLOR = "1"),
    error_on_status = FALSE,
    echo = !quiet
  )
  elapsed <- as.numeric(difftime(Sys.time(), start_time, units = "secs"))

  success <- !is.na(result$status) && result$status == 0L
  parsed <- parse_quarto_log(paste0(result$stdout, result$stderr), success)

  list(success = success, warnings = parsed$warnings, errors = parsed$errors, elapsed = elapsed)
}


# ---- internal helpers -------------------------------------------------------

# Classify a captured `quarto render` transcript into warnings/errors.
# Quarto's own logger prefixes lines with a level (WARN:/ERROR:/CRITICAL:);
# R condition errors from code execution are unprefixed, so on failure with
# no ERROR:/CRITICAL: line we fall back to the raw "Error: ... Execution
# halted" block, and failing that, the whole transcript -- a failed render
# must never surface as an empty errors vector.
parse_quarto_log <- function(output, success) {
  lines <- strsplit(output, "\n", fixed = TRUE)[[1]]

  warnings <- grep("^WARN(ING)?:", lines, value = TRUE)
  errors <- grep("^(ERROR|CRITICAL):", lines, value = TRUE)

  if (!success && length(errors) == 0L) {
    start <- which(grepl("^Error", lines))[1]
    if (!is.na(start)) {
      end_candidates <- which(grepl("^Execution halted$", lines))
      end <- end_candidates[end_candidates >= start][1]
      if (is.na(end)) end <- length(lines)
      errors <- paste(lines[start:end], collapse = "\n")
    } else if (nzchar(trimws(output))) {
      errors <- trimws(output)
    }
  }

  list(warnings = warnings, errors = errors)
}
