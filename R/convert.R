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
  cli::cli_abort("convert_file() is not yet implemented.")
}

#' Convert a directory of R Markdown files to Quarto
#'
#' Discovers `.Rmd` files under `path` and converts each with [convert_file()].
#'
#' @param path Directory to convert.
#' @param recursive Descend into subdirectories? Default `TRUE`.
#' @param overwrite,dry_run,validate Passed through to [convert_file()].
#'
#' @return Invisibly, a list of per-file conversion results.
#' @export
convert_directory <- function(path,
                              recursive = TRUE,
                              overwrite = FALSE,
                              dry_run = FALSE,
                              validate = FALSE) {
  cli::cli_abort("convert_directory() is not yet implemented.")
}
