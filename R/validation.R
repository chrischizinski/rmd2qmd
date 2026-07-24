#' Validate a converted Quarto document by rendering it
#'
#' Shells out to `quarto render` via processx and captures whether the render
#' succeeded along with warnings, errors, and elapsed time.
#'
#' @param path Path to the `.qmd` file to render.
#' @param quiet Suppress Quarto's own output? Default `TRUE`.
#' @return A list with `success`, `warnings`, `errors`, and `elapsed`.
#' @export
validate_document <- function(path, quiet = TRUE) {
  cli::cli_abort("validate_document() is not yet implemented.")
}
