# rmd2qmd <a href="https://chrischizinski.com/rmd2qmd/"><img src="man/figures/logo.png" align="right" height="139" alt="rmd2qmd hex logo" /></a>

<!-- badges: start -->
[![R-CMD-check](https://github.com/chrischizinski/rmd2qmd/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/chrischizinski/rmd2qmd/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/chrischizinski/rmd2qmd/actions/workflows/pkgdown.yaml/badge.svg)](https://github.com/chrischizinski/rmd2qmd/actions/workflows/pkgdown.yaml)
<!-- badges: end -->

rmd2qmd converts legacy R Markdown (`.Rmd`) documents to Quarto (`.qmd`),
preserving rendering behavior, executable code, and document structure. Unlike
a search-and-replace script, it parses document structure -- YAML front
matter, the Markdown AST, and knitr chunks -- and emits clean, idiomatic
Quarto instead of guessing with regex.

Core principles:

1. Preserve behavior before appearance.
2. Prefer structured parsing over regex.
3. Never silently change meaning -- warn whenever a conversion is uncertain.
4. Never overwrite source `.Rmd` documents (opt-in `overwrite = TRUE` only).
5. Keep generated Quarto human-readable.

## Installation

rmd2qmd is not yet on CRAN. Install the development version from GitHub:

``` r
# install.packages("pak")
pak::pak("chrischizinski/rmd2qmd")
```

## Usage

``` r
library(rmd2qmd)

# Convert a single file
convert_file("chapter1.Rmd")

# Convert a whole directory, recursively, and validate the result by
# rendering each output with Quarto
results <- convert_directory("book/", validate = TRUE)

# Summarize a conversion run as a Markdown report
generate_report(results, output = "conversion-report.md")
```

A command-line interface is planned (`rmd2qmd chapter1.Rmd`, `rmd2qmd book/
--recursive --validate --report`) but not yet implemented -- use the R API
above in the meantime.

## Documentation

See the [package website](https://chrischizinski.com/rmd2qmd/) for full
reference documentation.
