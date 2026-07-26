#' Generate a Markdown conversion report
#'
#' Summarizes a conversion run: files converted, warnings raised by the
#' conversion engines, and validation results, so a user can see at a glance
#' what needs a manual look instead of hunting through console output.
#'
#' @param results A conversion result from [convert_file()], or a list of
#'   results such as the one returned by [convert_directory()].
#' @param output Path to write the report. `NULL` returns the report as a string
#'   without writing a file.
#' @return Invisibly, the report as a single string (one `\n`-joined Markdown
#'   document).
#' @export
generate_report <- function(results, output = NULL) {
  if (inherits(results, "rmd2qmd_result")) {
    results <- list(results)
  }
  if (!is.list(results) || length(results) == 0L) {
    cli::cli_abort("`results` must be a conversion result or a non-empty list of results.")
  }
  is_result <- vapply(results, inherits, logical(1), what = "rmd2qmd_result")
  if (!all(is_result)) {
    cli::cli_abort("`results` must contain only objects returned by convert_file().")
  }

  n_total <- length(results)
  n_warned <- sum(vapply(results, function(r) length(r$warnings) > 0L, logical(1)))
  n_failed_validation <- sum(vapply(results, function(r) {
    !is.null(r$validation) && !isTRUE(r$validation$success)
  }, logical(1)))

  lines <- c(
    "# rmd2qmd Conversion Report",
    "",
    sprintf("- Files processed: %d", n_total),
    sprintf("- Files with warnings: %d", n_warned),
    sprintf("- Files that failed validation: %d", n_failed_validation)
  )

  for (r in results) {
    lines <- c(lines, "", sprintf("## %s -> %s", r$input, r$output), "")

    if (length(r$warnings)) {
      lines <- c(lines, "**Warnings:**", "", paste0("- ", r$warnings), "")
    } else {
      lines <- c(lines, "No warnings.", "")
    }

    if (!is.null(r$validation)) {
      v <- r$validation
      status <- if (isTRUE(v$success)) "PASSED" else "FAILED"
      lines <- c(lines, sprintf("**Validation:** %s (%.2fs)", status, v$elapsed))
      if (length(v$errors)) {
        lines <- c(lines, "", "Errors:", "", paste0("- ", v$errors))
      }
      if (length(v$warnings)) {
        lines <- c(lines, "", "Render warnings:", "", paste0("- ", v$warnings))
      }
    }
  }

  if (!is.null(output)) {
    fs::dir_create(fs::path_dir(output))
    writeLines(lines, output, useBytes = TRUE)
  }

  invisible(paste(lines, collapse = "\n"))
}
