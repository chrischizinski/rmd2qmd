#' Convert bookdown cross-references to Quarto cross-references
#'
#' Detects bookdown figure/table references (e.g. `\@ref(fig:label)`) and
#' equation labels, converting them to Quarto's `@fig-`, `@tbl-`, and `@eq-`
#' forms when an unambiguous mapping exists. Duplicate label definitions
#' (`(#fig:label)` appearing more than once) are ambiguous -- rewriting a
#' reference to one of them could point at the wrong target -- so they are
#' left unchanged and reported as a warning instead of guessed at.
#'
#' @param ast An xml2 Markdown AST.
#' @return A list with `ast` (the AST with cross-references converted) and
#'   `warnings` (a character vector, possibly empty).
#' @keywords internal
convert_cross_references <- function(ast) {
  ns <- xml2::xml_ns(ast)
  nodes <- xml2::xml_find_all(ast, ".//d1:text", ns)
  texts <- vapply(nodes, xml2::xml_text, character(1))

  ref_pattern <- "@ref\\((fig|tab|eq):[A-Za-z0-9_-]+\\)"
  label_pattern <- "\\(#(fig|tab|eq):([A-Za-z0-9_-]+)\\)"

  # Pass 1: tally label definitions across the whole document so a duplicate
  # discovered later doesn't leave an earlier ref to the same label converted.
  label_hits <- stringr::str_match_all(texts, label_pattern)
  all_labels <- unlist(lapply(label_hits, function(m) {
    if (nrow(m) == 0) character(0) else paste0(m[, 2], ":", m[, 3])
  }))
  label_counts <- table(all_labels)
  dup_labels <- names(label_counts)[label_counts > 1]

  # Pass 2: convert refs, skipping any whose target label is ambiguous.
  for (i in seq_along(nodes)) {
    text <- texts[[i]]
    if (!stringr::str_detect(text, ref_pattern)) next

    new_text <- stringr::str_replace_all(text, ref_pattern, function(m) {
      target <- stringr::str_match(m, "@ref\\((fig|tab|eq):([A-Za-z0-9_-]+)\\)")
      kind <- target[1, 2]
      label <- target[1, 3]
      if (paste0(kind, ":", label) %in% dup_labels) return(m)
      prefix <- switch(kind, fig = "@fig-", tab = "@tbl-", eq = "@eq-")
      paste0(prefix, label)
    })
    if (!identical(new_text, text)) mark_node_replacement(nodes[[i]], new_text)
  }

  warnings <- character(0)
  if (length(dup_labels)) {
    warnings <- sprintf(
      "Duplicate cross-reference label '%s'; references to it are ambiguous and left unconverted.",
      dup_labels
    )
    cli::cli_warn(c("Cross-reference conversion found duplicate labels:", warnings))
  }

  list(ast = ast, warnings = warnings)
}
