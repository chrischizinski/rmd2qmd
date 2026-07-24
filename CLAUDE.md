# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project status

This repository is **pre-implementation**. As of this writing it contains only
`rmd2qmd_product_specification.txt` — no R source, no `DESCRIPTION`, no tests, no
git history. The spec is the source of truth for what to build; treat everything
below as the *intended* design, and update this file as real code lands.

## What rmd2qmd is

An R package + CLI that converts legacy R Markdown (`.Rmd`) documents to Quarto
(`.qmd`), preserving rendering behavior, executable code, and structure. The
differentiator over search-and-replace tools: it parses document structure
(YAML front matter, Markdown AST, knitr chunks) and emits clean, idiomatic
Quarto.

Non-negotiable principles from the spec, in priority order:

1. Preserve behavior before appearance.
2. Prefer structured parsing over regex.
3. Never silently change meaning — warn whenever a conversion is uncertain.
4. Never overwrite source `.Rmd` documents (opt-in `--overwrite` only).
5. Keep generated Quarto human-readable.

## Architecture

The conversion is a pipeline; each stage has a single responsibility and hands
off to the next:

```
.Rmd → Front Matter Parser → Markdown Parser (AST) → Chunk Parser
     → Conversion Engine → Validation Engine → Writer (.qmd) → Report
```

Engines (keep these as separate, independently testable modules):

- **YAML engine** (`yaml` pkg): parse front matter; map R Markdown `output:`
  formats to Quarto `format:`; convert global knitr options to `execute:`;
  preserve `bibliography`, `csl`, `reference_docx`.
- **Markdown engine** (`commonmark` + `xml2`): parse prose to an AST and
  preserve headings, lists, tables, citations, inline R. Parse the AST — do not
  transform Markdown with regex.
- **Chunk engine**: parse chunk headers, convert knitr chunk options to Quarto
  `#|` cell options, preserve code verbatim, rename fig/table labels when
  needed. Options in scope: `echo warning message eval include cache fig.cap
  fig.width fig.height fig.align dpi dev results collapse error out.width
  out.height`.
- **Cross-reference engine**: detect bookdown figure/table refs and equation
  labels; convert when a clean Quarto equivalent exists, otherwise emit a
  warning rather than guess.
- **Validation engine** (`processx` + `quarto`): shell out to `quarto render`,
  capture success/warnings/errors/elapsed time.
- **Reporting engine** (`cli`): emit a Markdown report of files converted, rules
  applied, warnings, unsupported features, and validation results.

**Extensibility is a design goal.** New converters should be addable as modular
conversion rules without editing the core engine. When adding conversion logic,
add a rule; do not special-case inside the pipeline stages.

## Public API (planned)

`convert_file()` · `convert_directory()` · `validate_document()` ·
`generate_report()`

## CLI (planned)

```
rmd2qmd chapter1.Rmd
rmd2qmd book/
rmd2qmd . --recursive
```

Flags: `--validate --report --overwrite --dry-run --verbose --diff`

## Tech stack

R. Libraries: `yaml`, `commonmark`, `xml2`, `stringr`, `fs`, `cli`, `testthat`,
`processx`, `quarto`. License: MIT.

## Commands

No build tooling exists yet. Once this is a standard R package, the usual
workflow applies (run from the repo root):

```r
# Load current source into the session
devtools::load_all()

# Run the full test suite
devtools::test()

# Run a single test file
testthat::test_file("tests/testthat/test-chunk.R")

# Docs from roxygen comments
devtools::document()

# Full package check (what CI runs)
devtools::check()          # or: R CMD check
```

Spec target: >90% test coverage. Required test areas — YAML, chunk parsing,
chunk-option conversion, figure labels, table labels, bibliography, CSL, inline
R, child documents, HTML widgets, duplicate labels, custom engines, bookdown
references. Per Rule 9, tests should encode *why* a conversion matters (e.g. a
converted doc still renders and preserves the label), not just that a string
changed.

## When implementing

- Milestones are staged: v0.1 = single-file (YAML + chunk + basic validation);
  v0.5 = recursive dirs, reporting, cross-refs, tests; v1.0 = stable API, CLI,
  GitHub Actions, docs, CRAN-ready.
- Out of scope for v1: arbitrary Markdown dialects, every custom knitr
  extension, full bookdown migration, editing user content.
