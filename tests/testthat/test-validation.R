# Covers spec test area: validation. Each test states WHY the behavior
# matters. Requires the Quarto CLI; skipped in environments without it so the
# rest of the suite still runs.

quarto_cli_available <- function() {
  requireNamespace("quarto", quietly = TRUE) && isTRUE(quarto::quarto_available())
}

write_qmd <- function(lines) {
  path <- tempfile(fileext = ".qmd")
  writeLines(lines, path)
  path
}

test_that("a document that renders cleanly reports success with no errors", {
  skip_if_not(quarto_cli_available(), "Quarto CLI not available")
  path <- write_qmd(c(
    "---", "title: Good", "format: html", "---", "",
    "# Hello", "", "some text"
  ))
  result <- validate_document(path)
  expect_true(result$success)
  expect_length(result$errors, 0)
  expect_true(is.numeric(result$elapsed))
})

test_that("a chunk that errors at execution is reported as a validation failure", {
  # This is the whole point of validation: a conversion that produces
  # syntactically valid Quarto but breaks at render time must be caught, not
  # reported as a silent success.
  skip_if_not(quarto_cli_available(), "Quarto CLI not available")
  path <- write_qmd(c(
    "---", "title: Bad", "format: html", "---", "",
    "```{r}", "#| echo: false", "stop(\"boom\")", "```"
  ))
  result <- validate_document(path)
  expect_false(result$success)
  expect_true(length(result$errors) > 0)
  expect_true(any(grepl("boom", result$errors)))
})

test_that("validating a nonexistent file fails loudly instead of shelling out", {
  expect_error(validate_document("does/not/exist.qmd"))
})
