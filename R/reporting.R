#' Generate a Markdown conversion report
#'
#' Summarizes a conversion run: files converted, rules applied, warnings,
#' unsupported features encountered, and validation results.
#'
#' @param results A conversion result, or list of results, from [convert_file()]
#'   / [convert_directory()].
#' @param output Path to write the report. `NULL` returns the report as a string.
#' @return Invisibly, the report as a character string.
#' @export
generate_report <- function(results, output = NULL) {
  cli::cli_abort("generate_report() is not yet implemented.")
}
