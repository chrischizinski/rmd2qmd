# Covers spec test areas: YAML, bibliography, CSL.
# Each test states WHY the conversion matters; unskip as convert_front_matter()
# is implemented.

test_that("output: format maps to Quarto format: so rendering behavior is kept", {
  skip("convert_front_matter() not yet implemented")
  fm <- list(output = list(html_document = list(toc = TRUE)))
  out <- convert_front_matter(fm)
  expect_true(!is.null(out$front_matter$format$html))
})

test_that("bibliography and csl are preserved so citations still resolve", {
  skip("convert_front_matter() not yet implemented")
  fm <- list(bibliography = "refs.bib", csl = "apa.csl")
  out <- convert_front_matter(fm)
  expect_equal(out$front_matter$bibliography, "refs.bib")
  expect_equal(out$front_matter$csl, "apa.csl")
})

test_that("global knitr opts_chunk defaults fold into execute:", {
  skip("convert_front_matter() not yet implemented")
  fm <- list(knitr = list(opts_chunk = list(echo = FALSE)))
  out <- convert_front_matter(fm)
  expect_false(out$front_matter$execute$echo)
})
