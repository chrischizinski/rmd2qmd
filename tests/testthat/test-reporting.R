# Covers generate_report(): the reporting engine. Each test states WHY the
# behavior matters.

write_rmd <- function(lines) {
  path <- tempfile(fileext = ".Rmd")
  writeLines(lines, path)
  path
}

fake_result <- function(input = "a.Rmd", output = "a.qmd", warnings = character(0),
                         validation = NULL) {
  structure(
    list(input = input, output = output, warnings = warnings, written = TRUE,
         lines = NULL, validation = validation),
    class = "rmd2qmd_result"
  )
}

test_that("a single result reports its input/output pair", {
  path <- write_rmd(c("# Heading"))
  result <- convert_file(path, dry_run = TRUE)
  report <- generate_report(result)
  expect_match(report, "Files processed: 1", fixed = TRUE)
  expect_match(report, sprintf("%s -> %s", result$input, result$output), fixed = TRUE)
})

test_that("a list of results (as from convert_directory) reports every file", {
  dir <- tempfile()
  fs::dir_create(dir)
  writeLines(c("# One"), file.path(dir, "one.Rmd"))
  writeLines(c("# Two"), file.path(dir, "two.Rmd"))
  results <- convert_directory(dir, dry_run = TRUE)

  report <- generate_report(results)
  expect_match(report, "Files processed: 2", fixed = TRUE)
  expect_match(report, "one.qmd", fixed = TRUE)
  expect_match(report, "two.qmd", fixed = TRUE)
})

test_that("warnings surface in the report instead of only in console output", {
  # A silent warning defeats the whole point of Rule: never silently change
  # meaning -- the report is the record a user actually reads.
  r <- fake_result(warnings = "Unrecognized 'output' field; left unconverted.")
  report <- generate_report(r)
  expect_match(report, "Files with warnings: 1", fixed = TRUE)
  expect_match(report, "Unrecognized 'output' field", fixed = TRUE)
})

test_that("a file with no warnings is reported as clean", {
  r <- fake_result(warnings = character(0))
  report <- generate_report(r)
  expect_match(report, "Files with warnings: 0", fixed = TRUE)
  expect_match(report, "No warnings\\.")
})

test_that("validation failures are surfaced with their errors", {
  # A conversion that renders cleanly syntactically but errors at execution
  # must show up as a failure in the report, not a silent pass.
  r <- fake_result(validation = list(
    success = FALSE, warnings = character(0), errors = "Error: boom", elapsed = 0.5
  ))
  report <- generate_report(r)
  expect_match(report, "Files that failed validation: 1", fixed = TRUE)
  expect_match(report, "FAILED", fixed = TRUE)
  expect_match(report, "boom", fixed = TRUE)
})

test_that("a passing validation is reported without an errors section", {
  r <- fake_result(validation = list(
    success = TRUE, warnings = character(0), errors = character(0), elapsed = 1.2
  ))
  report <- generate_report(r)
  expect_match(report, "PASSED", fixed = TRUE)
  expect_false(grepl("Errors:", report, fixed = TRUE))
})

test_that("output = NULL returns the report without writing a file", {
  r <- fake_result()
  report <- generate_report(r, output = NULL)
  expect_true(is.character(report))
  expect_true(nzchar(report))
})

test_that("passing an output path writes the report to disk", {
  r <- fake_result()
  out <- tempfile(fileext = ".md")
  report <- generate_report(r, output = out)
  expect_true(fs::file_exists(out))
  expect_equal(paste(readLines(out), collapse = "\n"), report)
})

test_that("an empty list of results fails loudly instead of emitting an empty report", {
  expect_error(generate_report(list()))
})
