# Covers spec test areas: figure labels, table labels, bookdown references,
# duplicate labels. Each test states WHY; unskip as the xref engine lands.

test_that("bookdown fig ref converts so the link still resolves in Quarto", {
  skip("convert_cross_references() not yet implemented")
  ast <- parse_markdown("See Figure \\@ref(fig:plot1).")
  out <- convert_cross_references(ast)
  expect_match(render_markdown(out$ast), "@fig-plot1")
})

test_that("bookdown table ref converts to @tbl- form", {
  skip("convert_cross_references() not yet implemented")
  ast <- parse_markdown("See Table \\@ref(tab:results).")
  out <- convert_cross_references(ast)
  expect_match(render_markdown(out$ast), "@tbl-results")
})

test_that("duplicate labels warn so meaning is never silently changed", {
  skip("convert_cross_references() not yet implemented")
  ast <- parse_markdown("(#fig:x)(#fig:x)")
  expect_warning(convert_cross_references(ast))
})
