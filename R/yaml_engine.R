#' Parse YAML front matter from an R Markdown document
#'
#' Extracts the leading `---` fenced YAML block and parses it.
#'
#' @param lines Character vector of the document's lines.
#' @return A list with the parsed front matter and the line range it occupied.
#' @keywords internal
parse_front_matter <- function(lines) {
  cli::cli_abort("parse_front_matter() is not yet implemented.")
}

#' Convert R Markdown front matter to Quarto front matter
#'
#' Maps `output:` formats to Quarto `format:`, folds global knitr options into
#' `execute:`, and preserves `bibliography`, `csl`, and `reference_docx`.
#'
#' @param front_matter Parsed R Markdown front matter (a list).
#' @return A list of Quarto front matter, plus any conversion warnings.
#' @keywords internal
convert_front_matter <- function(front_matter) {
  cli::cli_abort("convert_front_matter() is not yet implemented.")
}
