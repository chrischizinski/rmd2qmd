#' Parse a knitr chunk header
#'
#' Splits a header such as `` ```{r label, echo=FALSE, fig.cap="x"} `` into its
#' engine, label, and named options.
#'
#' @param header A single chunk-header line.
#' @return A list with `engine`, `label`, and `options` (a named list).
#' @keywords internal
parse_chunk_header <- function(header) {
  cli::cli_abort("parse_chunk_header() is not yet implemented.")
}

#' Convert knitr chunk options to Quarto cell options
#'
#' Translates knitr option names/values to Quarto `#|` cell options using the
#' internal `.chunk_option_map`. Options without a Quarto equivalent warn
#' rather than being silently dropped.
#'
#' @param options Named list of knitr chunk options.
#' @return A character vector of `#| key: value` cell-option lines.
#' @keywords internal
convert_chunk_options <- function(options) {
  cli::cli_abort("convert_chunk_options() is not yet implemented.")
}
