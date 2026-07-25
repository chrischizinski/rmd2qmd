# Covers convert_file(): the glue between the YAML, markdown, and chunk
# engines. Each test states WHY the behavior matters.

write_rmd <- function(lines) {
  path <- tempfile(fileext = ".Rmd")
  writeLines(lines, path)
  path
}

temp_qmd_path <- function() {
  tempfile(fileext = ".qmd")
}

test_that("a full document converts front matter, chunk, and prose together", {
  path <- write_rmd(c(
    "---",
    "title: Test",
    "output:",
    "  html_document:",
    "    toc: true",
    "---",
    "",
    "# Heading",
    "",
    "Some *text* here.",
    "",
    "```{r p, echo=FALSE, fig.cap=\"A\"}",
    "plot(1)",
    "```"
  ))
  result <- convert_file(path, dry_run = TRUE)

  # The .Rmd-only 'output' field must be gone and 'format' present, or Quarto
  # would silently ignore the whole format spec.
  expect_true(any(grepl("^format:", result$lines)))
  expect_false(any(grepl("^output:", result$lines)))
  # YAML 1.2 booleans, not R's yes/no -- Quarto's parser reads 'yes' as a
  # string, which would silently disable toc.
  expect_true(any(grepl("toc: true", result$lines)))
  # Prose is untouched verbatim.
  expect_true(any(grepl("^Some \\*text\\* here\\.$", result$lines)))
  # Chunk header rebuilt with label as a cell option, not in the header.
  expect_true(any(grepl("^```\\{r\\}$", result$lines)))
  expect_true(any(grepl("^#\\| label: p$", result$lines)))
  expect_true(any(grepl("^#\\| echo: false$", result$lines)))
  expect_true(any(grepl("^#\\| fig-cap: \"A\"$", result$lines)))
  # Code body preserved verbatim.
  expect_true(any(grepl("^plot\\(1\\)$", result$lines)))
})

test_that("a document with no front matter converts cleanly", {
  path <- write_rmd(c("# Heading", "", "prose"))
  result <- convert_file(path, dry_run = TRUE)
  expect_false(any(grepl("^---$", result$lines)))
  expect_equal(result$lines, c("# Heading", "", "prose"))
})

test_that("dry_run reports the conversion without writing a file", {
  path <- write_rmd(c("# Heading"))
  output <- temp_qmd_path()
  result <- convert_file(path, output = output, dry_run = TRUE)
  expect_false(result$written)
  expect_false(fs::file_exists(output))
  expect_true(length(result$lines) > 0)
})

test_that("an existing output file is never clobbered without overwrite = TRUE", {
  # Never silently destroying prior work is a core spec guarantee.
  path <- write_rmd(c("# Heading"))
  output <- temp_qmd_path()
  writeLines("existing content", output)
  expect_error(convert_file(path, output = output))
  expect_equal(readLines(output), "existing content")
})

test_that("overwrite = TRUE replaces existing output", {
  path <- write_rmd(c("# Heading"))
  output <- temp_qmd_path()
  writeLines("existing content", output)
  result <- convert_file(path, output = output, overwrite = TRUE)
  expect_true(result$written)
  expect_equal(readLines(output), "# Heading")
})

test_that("output defaults to the input path with a .qmd extension", {
  path <- write_rmd(c("# Heading"))
  result <- convert_file(path, dry_run = TRUE)
  expect_equal(fs::path_ext(result$output), "qmd")
  expect_equal(as.character(fs::path_ext_remove(result$output)), fs::path_ext_remove(path))
})

test_that("converting a nonexistent file fails loudly", {
  expect_error(convert_file("does/not/exist.Rmd"))
})

test_that("convert_directory converts every .Rmd file it finds", {
  dir <- tempfile()
  fs::dir_create(dir)
  writeLines(c("# One"), file.path(dir, "one.Rmd"))
  writeLines(c("# Two"), file.path(dir, "two.Rmd"))
  fs::dir_create(file.path(dir, "sub"))
  writeLines(c("# Three"), file.path(dir, "sub", "three.Rmd"))

  results <- convert_directory(dir, dry_run = TRUE)
  expect_length(results, 3)
  expect_true(all(vapply(results, function(r) !r$written, logical(1))))
})

test_that("convert_directory(recursive = FALSE) skips subdirectories", {
  dir <- tempfile()
  fs::dir_create(dir)
  writeLines(c("# One"), file.path(dir, "one.Rmd"))
  fs::dir_create(file.path(dir, "sub"))
  writeLines(c("# Two"), file.path(dir, "sub", "two.Rmd"))

  results <- convert_directory(dir, recursive = FALSE, dry_run = TRUE)
  expect_length(results, 1)
})
