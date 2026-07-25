# Covers spec test areas: preserve headings/lists/tables/inline R. Each test
# states WHY the behavior matters.

test_that("untouched content round-trips byte-for-byte", {
  # If render_markdown regenerated Markdown from the AST instead of copying
  # source verbatim, formatting like emphasis markers or table alignment could
  # silently drift even though nothing was meant to change.
  lines <- c(
    "# Title", "",
    "Some *text* with `inline_r()` and a [link](http://x).", "",
    "- a", "- b", "",
    "| x | y |", "|---|---|", "| 1 | 2 |"
  )
  ast <- parse_markdown(lines)
  expect_equal(render_markdown(ast), lines)
})

test_that("a code_block node exposes the whole fence via sourcepos", {
  # The chunk engine needs the fence (backticks, header, body, closing
  # backticks) as one span so it can replace the entire chunk, not just the
  # code body.
  ast <- parse_markdown(c(
    "prose", "",
    "```{r p, echo=FALSE}", "plot(1)", "```", "",
    "more prose"
  ))
  ns <- xml2::xml_ns(ast)
  node <- xml2::xml_find_first(ast, "//d1:code_block", ns)
  expect_equal(xml2::xml_attr(node, "sourcepos"), "3:1-5:3")
})

test_that("marking a code_block for replacement swaps only that span", {
  ast <- parse_markdown(c(
    "prose before", "",
    "```{r p, echo=FALSE}", "plot(1)", "```", "",
    "prose after"
  ))
  ns <- xml2::xml_ns(ast)
  node <- xml2::xml_find_first(ast, "//d1:code_block", ns)
  mark_node_replacement(node, "```{r}\n#| echo: false\nplot(1)\n```")
  expect_equal(
    render_markdown(ast),
    c("prose before", "", "```{r}", "#| echo: false", "plot(1)", "```", "", "prose after")
  )
})

test_that("marking a text node for replacement leaves surrounding prose untouched", {
  # This is the mechanism the (future) cross-reference engine relies on: it
  # rewrites only the matched reference text, not the whole paragraph.
  ast <- parse_markdown(c("See Figure ref(fig:plot1) below for detail."))
  ns <- xml2::xml_ns(ast)
  node <- xml2::xml_find_first(ast, "//d1:text", ns)
  mark_node_replacement(node, "See Figure @fig-plot1 below for detail.")
  expect_equal(render_markdown(ast), "See Figure @fig-plot1 below for detail.")
})

test_that("render_markdown refuses an AST not produced by parse_markdown", {
  # Without the stashed source lines there is nothing to reproduce verbatim,
  # so this must fail loudly rather than guess at a rendering.
  bare_ast <- xml2::read_xml(commonmark::markdown_xml("hello"))
  expect_error(render_markdown(bare_ast))
})
