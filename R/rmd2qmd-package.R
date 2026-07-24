#' @keywords internal
"_PACKAGE"

## usethis namespace: start
#' @importFrom cli cli_abort cli_warn cli_inform
## usethis namespace: end
NULL

# Standard R chunk-option name -> Quarto cell-option name.
# Options mapping to `NULL` have no direct Quarto equivalent and are handled
# case-by-case by the chunk engine (or dropped with a warning).
.chunk_option_map <- list(
  echo       = "echo",
  warning    = "warning",
  message    = "message",
  eval       = "eval",
  include    = "include",
  cache      = "cache",
  error      = "error",
  collapse   = "collapse",
  results    = "results",
  fig.cap    = "fig-cap",
  fig.width  = "fig-width",
  fig.height = "fig-height",
  fig.align  = "fig-align",
  dpi        = "fig-dpi",
  dev        = "fig-format",
  out.width  = "out-width",
  out.height = "out-height"
)
