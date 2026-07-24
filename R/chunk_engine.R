#' Parse a knitr chunk header
#'
#' Splits a header such as `` ```{r label, echo=FALSE, fig.cap="x"} `` into its
#' engine, label, and named options. Option values are parsed to R types where
#' they are literal constants (logicals, numbers, strings); genuine R
#' expressions (e.g. `fig.width = n`) are preserved verbatim as a `chunk_expr`
#' object rather than evaluated, so meaning is never silently changed.
#'
#' @param header A single chunk-header line.
#' @return A list with `engine` (string), `label` (string or `NULL`), and
#'   `options` (a named list of parsed values).
#' @keywords internal
parse_chunk_header <- function(header) {
  m <- stringr::str_match(header, "^\\s*(?:`{3,}|~{3,})\\{(.*)\\}\\s*$")
  inside <- m[, 2]
  if (is.na(inside)) {
    cli::cli_abort("Not a valid knitr chunk header: {.val {header}}")
  }
  inside <- trimws(inside)

  engine <- stringr::str_extract(inside, "^[[:alnum:]._]+")
  if (is.na(engine) || !nzchar(engine)) {
    cli::cli_abort("Could not determine chunk engine from header: {.val {header}}")
  }

  rest <- trimws(substring(inside, nchar(engine) + 1L))
  # A comma directly after the engine means there is no label, e.g. {r, echo=FALSE}.
  had_leading_comma <- startsWith(rest, ",")
  rest <- trimws(sub("^,", "", rest))

  items <- split_top_level(rest, ",")
  items <- items[nzchar(items)]

  label <- NULL
  options <- list()
  for (i in seq_along(items)) {
    item <- items[[i]]
    kv <- stringr::str_match(item, "^([[:alnum:]._]+)\\s*=\\s*(.*)$")
    if (is.na(kv[1])) {
      # An unnamed item is only meaningful as the label, and only when it is
      # the first item and was not preceded by a comma.
      if (i == 1L && !had_leading_comma && is.null(label)) {
        label <- unquote_label(item)
      } else {
        cli::cli_warn("Ignoring unexpected positional chunk argument: {.val {item}}")
      }
    } else {
      options[[kv[2]]] <- parse_option_value(kv[3])
    }
  }

  list(engine = engine, label = label, options = options)
}

#' Convert knitr chunk options to Quarto cell options
#'
#' Translates knitr option names/values to Quarto `#|` cell options using the
#' internal `.chunk_option_map`. Options without a Quarto equivalent warn
#' rather than being silently dropped, and are emitted best-effort under their
#' dot-to-dash name so rendering behavior is preserved.
#'
#' @param options Named list of knitr chunk options (as produced by
#'   [parse_chunk_header()]).
#' @return A character vector of `#| key: value` cell-option lines, in input
#'   order.
#' @keywords internal
convert_chunk_options <- function(options) {
  if (length(options) == 0) {
    return(character(0))
  }
  nms <- names(options)
  if (is.null(nms) || any(!nzchar(nms))) {
    cli::cli_abort("All chunk options must be named.")
  }

  lines <- character(0)
  for (nm in nms) {
    quarto_name <- .chunk_option_map[[nm]]
    if (is.null(quarto_name)) {
      quarto_name <- gsub(".", "-", nm, fixed = TRUE)
      cli::cli_warn(c(
        "Unsupported knitr chunk option {.field {nm}}.",
        i = "Emitted as {.field {quarto_name}}; verify it behaves as intended in Quarto."
      ))
    }
    lines <- c(lines, paste0("#| ", quarto_name, ": ", render_option_value(options[[nm]])))
  }
  lines
}


# ---- internal helpers -------------------------------------------------------

# Split `x` on top-level occurrences of `sep`, ignoring separators inside
# single/double quotes or inside (), [], {}. Honors backslash-escaped quotes.
# Returns a trimmed character vector (empty vector for an empty string).
split_top_level <- function(x, sep = ",") {
  if (!nzchar(x)) {
    return(character(0))
  }
  chars <- strsplit(x, "", fixed = TRUE)[[1]]
  out <- character(0)
  buf <- character(0)
  depth <- 0L
  in_s <- FALSE
  in_d <- FALSE
  escaped <- FALSE
  for (ch in chars) {
    if (escaped) {
      buf <- c(buf, ch)
      escaped <- FALSE
    } else if (ch == "\\" && (in_s || in_d)) {
      buf <- c(buf, ch)
      escaped <- TRUE
    } else if (in_s) {
      buf <- c(buf, ch)
      if (ch == "'") in_s <- FALSE
    } else if (in_d) {
      buf <- c(buf, ch)
      if (ch == '"') in_d <- FALSE
    } else if (ch == "'") {
      in_s <- TRUE
      buf <- c(buf, ch)
    } else if (ch == '"') {
      in_d <- TRUE
      buf <- c(buf, ch)
    } else if (ch %in% c("(", "[", "{")) {
      depth <- depth + 1L
      buf <- c(buf, ch)
    } else if (ch %in% c(")", "]", "}")) {
      depth <- max(0L, depth - 1L)
      buf <- c(buf, ch)
    } else if (ch == sep && depth == 0L) {
      out <- c(out, paste(buf, collapse = ""))
      buf <- character(0)
    } else {
      buf <- c(buf, ch)
    }
  }
  out <- c(out, paste(buf, collapse = ""))
  trimws(out)
}

# Parse a single option value string into an R value. Literal constants become
# their R type; T/F become logicals; everything else (names, calls) is kept
# verbatim as a `chunk_expr` so the expression text survives conversion.
parse_option_value <- function(x) {
  x <- trimws(x)
  expr <- tryCatch(str2lang(x), error = function(e) NULL)
  if (is.null(expr)) {
    return(structure(x, class = "chunk_expr"))
  }
  if (is.logical(expr) || is.numeric(expr) || is.complex(expr) || is.character(expr)) {
    return(expr)
  }
  if (is.name(expr)) {
    nm <- as.character(expr)
    if (nm %in% c("T", "TRUE")) return(TRUE)
    if (nm %in% c("F", "FALSE")) return(FALSE)
    return(structure(x, class = "chunk_expr"))
  }
  structure(x, class = "chunk_expr")
}

# Strip a single layer of surrounding matched quotes from a label.
unquote_label <- function(x) {
  x <- trimws(x)
  if (grepl('^".*"$', x) || grepl("^'.*'$", x)) {
    x <- substr(x, 2L, nchar(x) - 1L)
  }
  x
}

# Render a parsed option value as YAML scalar text for a `#|` line.
render_option_value <- function(v) {
  if (inherits(v, "chunk_expr")) {
    return(paste0("!expr ", unclass(v)))
  }
  if (is.logical(v)) {
    return(if (isTRUE(v)) "true" else "false")
  }
  if (is.numeric(v)) {
    return(format(v, trim = TRUE))
  }
  if (is.character(v)) {
    return(encodeString(v, quote = '"'))
  }
  as.character(v)
}
