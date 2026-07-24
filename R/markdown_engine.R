#' Parse Markdown body into an abstract syntax tree
#'
#' Uses commonmark/xml2 so that prose, headings, lists, tables, citations, and
#' inline R are transformed structurally rather than by regex.
#'
#' @param body Character vector of the document body (front matter removed).
#' @return An xml2 document representing the Markdown AST.
#' @keywords internal
parse_markdown <- function(body) {
  cli::cli_abort("parse_markdown() is not yet implemented.")
}

#' Render a converted AST back to Quarto-flavored Markdown
#'
#' @param ast An xml2 Markdown AST.
#' @return A character vector of Quarto Markdown lines.
#' @keywords internal
render_markdown <- function(ast) {
  cli::cli_abort("render_markdown() is not yet implemented.")
}
