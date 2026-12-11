# Input preparation shared by every detector.
#
# Error classes (every error also inherits from `oddity_error`):
#   oddity_error_bad_input        not a matrix or data frame
#   oddity_error_no_columns       zero columns
#   oddity_error_non_numeric      factor, character, logical, date, list ... columns
#   oddity_error_too_few_rows     fewer than two rows (training only)
#   oddity_error_missing_values   NA or NaN
#   oddity_error_infinite_values  Inf or -Inf
#   oddity_error_duplicate_columns  repeated column names (after filling
#                                   empty ones with V<position>)
#
# Warning classes (every warning also inherits from `oddity_warning`):
#   oddity_warning_constant_column  constant column in the training data

# Backtick-quoted, comma-separated names, truncated after `max` of them.
format_names <- function(x, max = 5L) {
  quoted <- paste0("`", x, "`")
  if (length(quoted) > max) {
    more <- length(quoted) - max
    quoted <- c(quoted[seq_len(max)], sprintf("and %d more", more))
  }
  paste(quoted, collapse = ", ")
}

plural <- function(n, one, many) if (n == 1L) one else many

#' Prepare the predictor matrix
#'
#' Validates a matrix or data frame of predictors and returns a double matrix
#' with column names.
#'
#' @param x A matrix or data frame.
#' @param arg Argument name, for messages.
#' @param label Description of the data used in the error headers instead of
#'   the argument name, such as "The columns selected in `step_oddity_score()`",
#'   or `NULL`. Warnings then name no argument either.
#' @param train Whether `x` is training data. Training data needs at least two
#'   rows, and its constant columns raise `oddity_warning_constant_column`.
#' @param call Call shown in the error.
#' @return A double matrix with column names (`V1`, `V2`, ... for unnamed
#'   columns) and no row names.
#' @noRd
oddity_prepare_x <- function(x, arg = "x", train = TRUE, label = NULL,
                             call = rlang::caller_env()) {
  subject <- if (is.null(label)) sprintf("`%s`", arg) else label
  if (is.data.frame(x)) {
    X <- prepare_data_frame(x, arg, call, label)
  } else if (is.matrix(x)) {
    X <- prepare_matrix(x, arg, call, label)
  } else {
    oddity_abort(
      sprintf("`%s` must be a numeric matrix or a data frame.", arg),
      "bad_input",
      x = supplied(x),
      i = "Supply a numeric matrix, a data frame, or a tibble.",
      call = call
    )
  }

  dup <- unique(colnames(X)[duplicated(colnames(X))])
  if (length(dup) > 0L) {
    oddity_abort(
      sprintf("%s must have unique column names.", subject),
      "duplicate_columns",
      x = sprintf(
        "Duplicated %s: %s.",
        plural(length(dup), "name", "names"), format_names(dup)
      ),
      i = "Unnamed columns are called `V1`, `V2`, ... after their position.",
      call = call
    )
  }

  n <- nrow(X)
  if (train && n < 2L) {
    oddity_abort(
      sprintf("%s must have at least 2 rows.", subject),
      "too_few_rows",
      x = sprintf("It has %d %s.", n, plural(n, "row", "rows")),
      call = call
    )
  }

  missing_cell <- is.na(X)
  if (any(missing_cell)) {
    cols <- colnames(X)[colSums(missing_cell) > 0L]
    rows <- sum(rowSums(missing_cell) > 0L)
    oddity_abort(
      sprintf("%s must not contain missing values (`NA` or `NaN`).", subject),
      "missing_values",
      x = sprintf(
        "%d %s missing values in %s %s.",
        rows, plural(rows, "row has", "rows have"),
        plural(length(cols), "column", "columns"), format_names(cols)
      ),
      i = paste(
        "Impute or remove them first, for example with",
        "`recipes::step_impute_median()` or `stats::na.omit()`."
      ),
      call = call
    )
  }

  infinite_cell <- is.infinite(X)
  if (any(infinite_cell)) {
    cols <- colnames(X)[colSums(infinite_cell) > 0L]
    oddity_abort(
      sprintf("%s must contain only finite values.", subject),
      "infinite_values",
      x = sprintf(
        "Infinite values in %s %s.",
        plural(length(cols), "column", "columns"), format_names(cols)
      ),
      call = call
    )
  }

  if (train) {
    warn_constant_columns(X, if (is.null(label)) arg, call)
  }
  X
}

prepare_data_frame <- function(x, arg, call, label = NULL) {
  check_has_columns(length(x), arg, call)
  numeric_col <- vapply(
    x, function(col) is.numeric(col) && is.null(dim(col)), logical(1)
  )
  if (!all(numeric_col)) {
    bad <- names(x)[!numeric_col]
    types <- vapply(x[!numeric_col], function(col) class(col)[[1L]], character(1))
    abort_non_numeric(
      arg,
      sprintf(
        "Non-numeric %s: %s.",
        plural(length(bad), "column", "columns"),
        paste0("`", bad, "` <", types, ">", collapse = ", ")
      ),
      call,
      label
    )
  }
  X <- matrix(
    as.double(unlist(x, use.names = FALSE)),
    nrow = nrow(x), ncol = length(x)
  )
  colnames(X) <- fill_names(names(x), ncol(X))
  X
}

prepare_matrix <- function(x, arg, call, label = NULL) {
  check_has_columns(ncol(x), arg, call)
  if (!is.numeric(x)) {
    abort_non_numeric(
      arg,
      sprintf("`%s` is a <%s> matrix.", arg, typeof(x)),
      call,
      label
    )
  }
  X <- matrix(as.double(x), nrow = nrow(x), ncol = ncol(x))
  colnames(X) <- fill_names(colnames(x), ncol(X))
  X
}

check_has_columns <- function(p, arg, call) {
  if (p == 0L) {
    oddity_abort(
      sprintf("`%s` must have at least one column.", arg),
      "no_columns",
      x = "It has 0 columns.",
      call = call
    )
  }
}

abort_non_numeric <- function(arg, problem, call, label = NULL) {
  header <- if (is.null(label)) {
    sprintf("`%s` must contain only numeric columns.", arg)
  } else {
    sprintf("%s must be numeric.", label)
  }
  oddity_abort(
    header,
    "non_numeric",
    x = problem,
    i = paste(
      "Convert categorical and logical columns to numbers first,",
      "for example with `recipes::step_dummy()`."
    ),
    call = call
  )
}

fill_names <- function(nms, p) {
  default <- paste0("V", seq_len(p))
  if (is.null(nms)) {
    return(default)
  }
  empty <- is.na(nms) | nms == ""
  nms[empty] <- default[empty]
  nms
}

# `arg` is `NULL` when the data is not an argument (the columns of a step).
warn_constant_columns <- function(X, arg, call) {
  constant <- vapply(
    seq_len(ncol(X)), function(j) {
      r <- range(X[, j])
      r[[1L]] == r[[2L]]
    },
    logical(1)
  )
  if (any(constant)) {
    cols <- colnames(X)[constant]
    oddity_warn(
      sprintf(
        "%s %s%s %s constant.",
        plural(length(cols), "Column", "Columns"), format_names(cols),
        if (is.null(arg)) "" else sprintf(" in `%s`", arg),
        plural(length(cols), "is", "are")
      ),
      "constant_column",
      i = sprintf(
        "%s 0 to every training score.",
        plural(length(cols), "It contributes", "They contribute")
      ),
      i = sprintf(
        "In new data, a different value in %s contributes log(n + 1) by default, where n is the number of training rows.",
        plural(length(cols), "this column", "these columns")
      ),
      call = call
    )
  }
}
