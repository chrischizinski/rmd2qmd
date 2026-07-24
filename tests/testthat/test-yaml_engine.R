# Covers spec test areas: YAML, bibliography, CSL. Each test states WHY the
# conversion matters.

# --- parse_front_matter ------------------------------------------------------

test_that("front matter block is extracted and parsed with its line range", {
  lines <- c("---", "title: Test", "output: html_document", "---", "", "# Heading")
  res <- parse_front_matter(lines)
  expect_equal(res$front_matter$title, "Test")
  expect_equal(res$front_matter$output, "html_document")
  # The range must be exact so the writer can splice converted YAML back in
  # without disturbing the body.
  expect_equal(res$range, c(1L, 4L))
})

test_that("a document with no front matter yields an empty result", {
  res <- parse_front_matter(c("# Heading", "some text"))
  expect_length(res$front_matter, 0)
  expect_length(res$range, 0)
})

test_that("leading blank lines before the fence are tolerated", {
  res <- parse_front_matter(c("", "---", "title: X", "---"))
  expect_equal(res$front_matter$title, "X")
  expect_equal(res$range, c(2L, 4L))
})

test_that("an unterminated front matter block fails loudly", {
  expect_error(parse_front_matter(c("---", "title: x")))
})

test_that("a closing '...' fence is recognized", {
  res <- parse_front_matter(c("---", "title: X", "...", "body"))
  expect_equal(res$range, c(1L, 3L))
})

# --- convert_front_matter: output -> format ----------------------------------

test_that("a bare output format becomes a Quarto format string", {
  out <- convert_front_matter(list(output = "html_document"))
  expect_equal(out$front_matter$format, "html")
  # The R Markdown-only field must not linger, or Quarto would ignore it and
  # the reader would be confused about which one wins.
  expect_null(out$front_matter$output)
})

test_that("nested format options are renamed to Quarto's dashed names", {
  fm <- list(output = list(html_document = list(toc = TRUE, number_sections = TRUE)))
  out <- convert_front_matter(fm)
  expect_true(out$front_matter$format$html$toc)
  expect_true(out$front_matter$format$html$`number-sections`)
})

test_that("multiple output formats convert to multiple Quarto formats", {
  fm <- list(output = list(html_document = "default", pdf_document = list(toc = TRUE)))
  out <- convert_front_matter(fm)
  expect_named(out$front_matter$format, c("html", "pdf"))
  expect_equal(out$front_matter$format$html, "default")
  expect_true(out$front_matter$format$pdf$toc)
})

test_that("reference_docx maps to reference-doc so Word styling survives", {
  fm <- list(output = list(word_document = list(reference_docx = "tmpl.docx")))
  out <- convert_front_matter(fm)
  expect_equal(out$front_matter$format$docx$`reference-doc`, "tmpl.docx")
})

test_that("self_contained maps to embed-resources with the same polarity", {
  fm <- list(output = list(html_document = list(self_contained = FALSE)))
  out <- convert_front_matter(fm)
  expect_false(out$front_matter$format$html$`embed-resources`)
})

test_that("an unrecognized output format warns rather than guessing", {
  expect_warning(convert_front_matter(list(output = "tufte::tufte_html")))
})

test_that("an approximate format mapping warns but still converts", {
  out <- suppressWarnings(convert_front_matter(list(output = "ioslides_presentation")))
  expect_equal(out$front_matter$format, "revealjs")
  expect_warning(convert_front_matter(list(output = "ioslides_presentation")))
})

# --- convert_front_matter: preservation --------------------------------------

test_that("bibliography, csl, and other fields are preserved unchanged", {
  fm <- list(
    title = "Paper", author = "Me",
    bibliography = "refs.bib", csl = "apa.csl",
    output = "html_document"
  )
  out <- convert_front_matter(fm)
  expect_equal(out$front_matter$bibliography, "refs.bib")
  expect_equal(out$front_matter$csl, "apa.csl")
  expect_equal(out$front_matter$title, "Paper")
  expect_equal(out$front_matter$author, "Me")
})

# --- convert_front_matter: execute defaults ----------------------------------

test_that("global knitr defaults fold into execute:", {
  out <- convert_front_matter(
    list(output = "html_document"),
    execute_defaults = list(echo = FALSE, warning = FALSE)
  )
  expect_false(out$front_matter$execute$echo)
  expect_false(out$front_matter$execute$warning)
})

test_that("non-execute knitr defaults are not silently absorbed", {
  # fig.width is a figure default, not an execute option; folding it into
  # execute: would be wrong, so it must warn instead.
  expect_warning(
    convert_front_matter(
      list(output = "html_document"),
      execute_defaults = list(fig.width = 7)
    )
  )
})
