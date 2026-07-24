#' Convert bookdown cross-references to Quarto cross-references
#'
#' Detects bookdown figure/table references (e.g. `\@ref(fig:label)`) and
#' equation labels, converting them to Quarto's `@fig-`, `@tbl-`, and `@eq-`
#' forms when an unambiguous mapping exists. Ambiguous cases emit a warning and
#' are left unchanged.
#'
#' @param ast An xml2 Markdown AST.
#' @return The AST with cross-references converted, plus conversion warnings.
#' @keywords internal
convert_cross_references <- function(ast) {
  cli::cli_abort("convert_cross_references() is not yet implemented.")
}
