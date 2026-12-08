# Internal argument-checking helpers.
#
# Error classes (every error also inherits from `oddity_error`):
#   oddity_error_bad_type        wrong type (including NULL)
#   oddity_error_bad_length      not a single value
#   oddity_error_missing_value   NA or NaN where a value is required
#   oddity_error_out_of_range    number outside the allowed range (or not finite)
#   oddity_error_bad_choice      string not among the valid choices
#   oddity_error_not_data_frame  input is not a data frame
#   oddity_error_bad_value       empty string where a name is required
#
# Warning classes (every warning also inherits from `oddity_warning`) are
# created by the callers through `oddity_warn()`.

#' Abort with an oddity-classed error
#'
#' @param message Header message.
#' @param reason Snake-case reason, used in the class `oddity_error_<reason>`.
#' @param ... Additional bullets (named `i`, `x`, ...) passed to
#'   [rlang::abort()].
#' @param call Call shown in the error.
#' @noRd
oddity_abort <- function(message, reason, ..., call = rlang::caller_env()) {
  rlang::abort(
    c(message, ...),
    class = c(paste0("oddity_error_", reason), "oddity_error"),
    call = call
  )
}

#' Warn with an oddity-classed warning
#' @inheritParams oddity_abort
#' @noRd
oddity_warn <- function(message, reason, ..., call = rlang::caller_env()) {
  rlang::warn(
    c(message, ...),
    class = c(paste0("oddity_warning_", reason), "oddity_warning"),
    call = call
  )
}

# Short description of what came in, for "You supplied ..." bullets.
describe_input <- function(x) {
  if (is.null(x)) {
    return("NULL")
  }
  if (is.atomic(x) && length(x) == 1L && !is.object(x)) {
    return(format(x))
  }
  cls <- class(x)[[1L]]
  if (is.atomic(x) || is.list(x)) {
    sprintf("a <%s> of length %d", cls, length(x))
  } else {
    sprintf("a <%s>", cls)
  }
}

supplied <- function(x) paste0("You supplied ", describe_input(x), ".")

#' Check a single number
#'
#' @param x Value to check.
#' @param arg Argument name, for messages.
#' @param min,max Bounds.
#' @param include_min,include_max Whether the bounds are allowed values.
#' @param call Call shown in the error.
#' @return `x`, invisibly.
#' @noRd
check_number <- function(x, arg, min = -Inf, max = Inf,
                         include_min = TRUE, include_max = TRUE,
                         call = rlang::caller_env()) {
  lo <- if (include_min) "[" else "("
  hi <- if (include_max && is.finite(max)) "]" else ")"
  bounded <- is.finite(min) || is.finite(max)
  expected <- if (bounded) {
    sprintf("a single number in %s%s, %s%s", lo, format(min), format(max), hi)
  } else {
    "a single finite number"
  }
  header <- sprintf("`%s` must be %s.", arg, expected)

  if (!is.numeric(x) || is.object(x)) {
    oddity_abort(header, "bad_type", x = supplied(x), call = call)
  }
  if (length(x) != 1L) {
    oddity_abort(header, "bad_length", x = supplied(x), call = call)
  }
  if (is.na(x)) {
    oddity_abort(header, "missing_value", x = supplied(x), call = call)
  }
  below <- if (include_min) x < min else x <= min
  above <- if (include_max) x > max else x >= max
  if (!is.finite(x) || below || above) {
    oddity_abort(header, "out_of_range", x = supplied(x), call = call)
  }
  invisible(x)
}

#' Check a proportion in (0, max]
#' @inheritParams check_number
#' @noRd
check_proportion <- function(x, arg, max = 0.5, call = rlang::caller_env()) {
  check_number(x, arg, min = 0, max = max, include_min = FALSE, call = call)
}

#' Check a finite number greater than zero
#' @inheritParams check_number
#' @noRd
check_positive <- function(x, arg, call = rlang::caller_env()) {
  check_number(x, arg, min = 0, include_min = FALSE, call = call)
}

#' Check a single string among valid choices
#' @param choices Character vector of valid values.
#' @inheritParams check_number
#' @noRd
check_choice <- function(x, choices, arg, call = rlang::caller_env()) {
  quoted <- paste0('"', choices, '"', collapse = ", ")
  header <- sprintf("`%s` must be one of %s.", arg, quoted)

  if (!is.character(x)) {
    oddity_abort(header, "bad_type", x = supplied(x), call = call)
  }
  if (length(x) != 1L) {
    oddity_abort(header, "bad_length", x = supplied(x), call = call)
  }
  if (is.na(x)) {
    oddity_abort(header, "missing_value", x = supplied(x), call = call)
  }
  if (x %in% choices) {
    return(invisible(x))
  }
  dist <- drop(utils::adist(x, choices))
  best <- which.min(dist)
  hint <- if (dist[[best]] <= 2) {
    c(i = sprintf('Did you mean "%s"?', choices[[best]]))
  }
  oddity_abort(
    header, "bad_choice",
    x = sprintf('You supplied "%s".', x), hint,
    call = call
  )
}

#' Check that the input is a data frame
#' @inheritParams check_number
#' @noRd
check_data_frame <- function(x, arg, call = rlang::caller_env()) {
  if (!is.data.frame(x)) {
    oddity_abort(
      sprintf("`%s` must be a data frame or tibble.", arg),
      "not_data_frame",
      x = supplied(x),
      call = call
    )
  }
  invisible(x)
}

#' Check a single non-empty string
#' @inheritParams check_number
#' @noRd
check_string <- function(x, arg, call = rlang::caller_env()) {
  header <- sprintf("`%s` must be a single non-empty string.", arg)
  if (!is.character(x)) {
    oddity_abort(header, "bad_type", x = supplied(x), call = call)
  }
  if (length(x) != 1L) {
    oddity_abort(header, "bad_length", x = supplied(x), call = call)
  }
  if (is.na(x)) {
    oddity_abort(header, "missing_value", x = supplied(x), call = call)
  }
  if (!nzchar(x)) {
    oddity_abort(header, "bad_value", x = 'You supplied "".', call = call)
  }
  invisible(x)
}

#' Check a single `TRUE` or `FALSE`
#' @inheritParams check_number
#' @noRd
check_flag <- function(x, arg, call = rlang::caller_env()) {
  header <- sprintf("`%s` must be `TRUE` or `FALSE`.", arg)
  if (!is.logical(x)) {
    oddity_abort(header, "bad_type", x = supplied(x), call = call)
  }
  if (length(x) != 1L) {
    oddity_abort(header, "bad_length", x = supplied(x), call = call)
  }
  if (is.na(x)) {
    oddity_abort(header, "missing_value", x = supplied(x), call = call)
  }
  invisible(x)
}
