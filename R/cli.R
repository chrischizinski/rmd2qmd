#' Run the rmd2qmd command-line interface
#'
#' Parses command-line arguments and dispatches to [convert_file()] or
#' [convert_directory()]. Intended to be called from the executable script at
#' `inst/exec/rmd2qmd`.
#'
#' Supported flags: `--recursive --validate --report --overwrite --dry-run
#' --verbose --diff`.
#'
#' @param args Character vector of arguments (defaults to `commandArgs()`).
#' @return Invisibly, the exit status (0 on success).
#' @export
run_cli <- function(args = commandArgs(trailingOnly = TRUE)) {
  cli::cli_abort("run_cli() is not yet implemented.")
}
