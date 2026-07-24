# Covers spec test areas: chunk parsing, chunk-option conversion, inline R,
# custom engines. Each test states WHY the behavior matters.

# --- parse_chunk_header ------------------------------------------------------

test_that("chunk header parses engine, label, and typed options", {
  h <- parse_chunk_header("```{r plot1, echo=FALSE, fig.cap=\"A\"}")
  expect_equal(h$engine, "r")
  expect_equal(h$label, "plot1")
  # echo must be the logical FALSE, not the string "FALSE", or the converted
  # option would render as a quoted string and change eval behavior.
  expect_false(h$options$echo)
  expect_equal(h$options$fig.cap, "A")
})

test_that("non-r engine chunks keep their engine so behavior is unchanged", {
  expect_equal(parse_chunk_header("```{python}")$engine, "python")
  expect_null(parse_chunk_header("```{python}")$label)
})

test_that("a comma right after the engine means there is no label", {
  h <- parse_chunk_header("```{r, echo=FALSE}")
  expect_null(h$label)
  expect_false(h$options$echo)
})

test_that("commas inside an option value do not split the option", {
  # If we split naively on commas, fig.cap would be truncated and the caption
  # lost -- the whole reason to parse structurally rather than by regex.
  h <- parse_chunk_header("```{r p, fig.cap=paste(\"a\", \"b\")}")
  expect_equal(h$label, "p")
  expect_true(inherits(h$options$fig.cap, "chunk_expr"))
  expect_equal(unclass(h$options$fig.cap), "paste(\"a\", \"b\")")
})

test_that("expression-valued options are preserved, not evaluated", {
  # fig.width = n refers to a variable resolved at knit time; evaluating it
  # here would either error or bake in a wrong constant.
  h <- parse_chunk_header("```{r, fig.width=n}")
  expect_true(inherits(h$options$fig.width, "chunk_expr"))
})

test_that("a bare header with no options parses cleanly", {
  h <- parse_chunk_header("```{r}")
  expect_equal(h$engine, "r")
  expect_null(h$label)
  expect_length(h$options, 0)
})

test_that("a malformed header fails loudly rather than guessing", {
  expect_error(parse_chunk_header("not a chunk header"))
})

# --- convert_chunk_options ---------------------------------------------------

test_that("knitr fig.cap converts to Quarto fig-cap so captions survive", {
  opts <- convert_chunk_options(list(fig.cap = "A caption"))
  expect_equal(opts, "#| fig-cap: \"A caption\"")
})

test_that("logical options render as YAML true/false, not R TRUE/FALSE", {
  opts <- convert_chunk_options(list(echo = FALSE, eval = TRUE))
  expect_equal(opts, c("#| echo: false", "#| eval: true"))
})

test_that("dotted option names map to Quarto's dashed names", {
  opts <- convert_chunk_options(list(out.width = "50%", fig.align = "center"))
  expect_equal(opts, c("#| out-width: \"50%\"", "#| fig-align: \"center\""))
})

test_that("expression values are emitted with the !expr tag", {
  opts <- convert_chunk_options(list(fig.width = structure("n", class = "chunk_expr")))
  expect_equal(opts, "#| fig-width: !expr n")
})

test_that("options with no Quarto equivalent warn rather than vanish", {
  expect_warning(convert_chunk_options(list(unknown.opt = 1)))
})

test_that("an unsupported option is still emitted so behavior is preserved", {
  opts <- suppressWarnings(convert_chunk_options(list(unknown.opt = 1)))
  expect_equal(opts, "#| unknown-opt: 1")
})

test_that("empty options produce no lines", {
  expect_length(convert_chunk_options(list()), 0)
})

# --- round trip --------------------------------------------------------------

test_that("parse then convert yields idiomatic Quarto cell options", {
  h <- parse_chunk_header("```{r plot1, echo=FALSE, fig.cap=\"My plot\", fig.width=7}")
  expect_equal(
    convert_chunk_options(h$options),
    c("#| echo: false", "#| fig-cap: \"My plot\"", "#| fig-width: 7")
  )
})
