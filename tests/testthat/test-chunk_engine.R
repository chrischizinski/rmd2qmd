# Covers spec test areas: chunk parsing, chunk-option conversion, inline R,
# custom engines. Each test states WHY; unskip as the chunk engine lands.

test_that("chunk header parses engine, label, and options", {
  skip("parse_chunk_header() not yet implemented")
  h <- parse_chunk_header("```{r plot1, echo=FALSE, fig.cap=\"A\"}")
  expect_equal(h$engine, "r")
  expect_equal(h$label, "plot1")
  expect_false(h$options$echo)
})

test_that("knitr fig.cap converts to Quarto fig-cap so captions survive", {
  skip("convert_chunk_options() not yet implemented")
  opts <- convert_chunk_options(list(fig.cap = "A caption"))
  expect_true(any(grepl("^#\\| fig-cap:", opts)))
})

test_that("options with no Quarto equivalent warn rather than vanish", {
  skip("convert_chunk_options() not yet implemented")
  expect_warning(convert_chunk_options(list(unknown.opt = 1)))
})

test_that("non-r engine chunks are preserved so behavior is unchanged", {
  skip("parse_chunk_header() not yet implemented")
  h <- parse_chunk_header("```{python}")
  expect_equal(h$engine, "python")
})
