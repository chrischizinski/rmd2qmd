#' Parse Markdown body into an abstract syntax tree
#'
#' Uses commonmark/xml2 so that prose, headings, lists, tables, citations, and
#' inline R are transformed structurally rather than by regex. The AST carries
#' `sourcepos` on every node and the original lines are stashed on the
#' returned object so [render_markdown()] can reproduce untouched content
#' verbatim.
#'
#' @param body Character vector of the document body (front matter removed).
#' @return An xml2 document representing the Markdown AST.
#' @keywords internal
parse_markdown <- function(body) {
  lines <- as.character(body)
  text <- paste(lines, collapse = "\n")
  doc <- xml2::read_xml(commonmark::markdown_xml(text, sourcepos = TRUE))
  attr(doc, "rmd2qmd_source") <- lines
  doc
}

#' Render a converted AST back to Quarto-flavored Markdown
#'
#' Reproduces the original document verbatim except where a conversion engine
#' has explicitly opted a node into replacement by setting its
#' `rmd2qmd-replace` attribute (e.g. via [mark_node_replacement()]) to the
#' literal text that should appear in that node's source span. Nodes without
#' that attribute -- which is everything by default -- are copied unchanged
#' from the original source, so headings, lists, tables, and inline R survive
#' untouched instead of being regenerated from the AST and risking formatting
#' drift.
#'
#' @param ast An xml2 Markdown AST produced by [parse_markdown()].
#' @return A character vector of Quarto Markdown lines.
#' @keywords internal
render_markdown <- function(ast) {
  lines <- attr(ast, "rmd2qmd_source")
  if (is.null(lines)) {
    cli::cli_abort("render_markdown() requires an AST produced by parse_markdown().")
  }

  ns <- xml2::xml_ns(ast)
  targets <- xml2::xml_find_all(
    ast,
    ".//d1:text[@rmd2qmd-replace] | .//d1:code_block[@rmd2qmd-replace]",
    ns
  )
  if (length(targets) == 0L) {
    return(lines)
  }

  line_starts <- c(1L, 1L + cumsum(nchar(lines) + 1L))
  source_text <- paste(lines, collapse = "\n")

  spans <- lapply(targets, function(node) {
    span <- sourcepos_span(xml2::xml_attr(node, "sourcepos"), line_starts)
    list(start = span$start, end = span$end, text = xml2::xml_attr(node, "rmd2qmd-replace"))
  })
  spans <- spans[order(vapply(spans, `[[`, integer(1), "start"))]

  out <- character(0)
  cursor <- 1L
  for (span in spans) {
    if (span$start > cursor) {
      out <- c(out, substr(source_text, cursor, span$start - 1L))
    }
    out <- c(out, span$text)
    cursor <- span$end + 1L
  }
  if (cursor <= nchar(source_text)) {
    out <- c(out, substr(source_text, cursor, nchar(source_text)))
  }
  strsplit(paste(out, collapse = ""), "\n", fixed = TRUE)[[1]]
}

#' Mark an AST node's source span for replacement on render
#'
#' Conversion engines (chunk, cross-reference) call this to opt a node into
#' having its source span rewritten by [render_markdown()], instead of
#' render_markdown needing to know about every engine's node types.
#'
#' @param node An xml2 node from a [parse_markdown()] AST (a `text` or
#'   `code_block` node).
#' @param text The literal replacement text for that node's source span.
#' @return Invisibly, `node`.
#' @keywords internal
mark_node_replacement <- function(node, text) {
  xml2::xml_set_attr(node, "rmd2qmd-replace", text)
  invisible(node)
}


# ---- internal helpers -------------------------------------------------------

# Convert a commonmark "L1:C1-L2:C2" sourcepos into absolute character offsets
# into the joined source text, using each line's starting offset.
sourcepos_span <- function(sourcepos, line_starts) {
  m <- stringr::str_match(sourcepos, "^(\\d+):(\\d+)-(\\d+):(\\d+)$")
  if (anyNA(m[1, ])) {
    cli::cli_abort("Malformed sourcepos attribute: {.val {sourcepos}}")
  }
  l1 <- as.integer(m[1, 2]); c1 <- as.integer(m[1, 3])
  l2 <- as.integer(m[1, 4]); c2 <- as.integer(m[1, 5])
  list(
    start = line_starts[l1] + c1 - 1L,
    end   = line_starts[l2] + c2 - 1L
  )
}
