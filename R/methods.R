# Tidy methods for every `oddity_fit`: augment(), tidy() and print().
#
# Error classes (every error also inherits from `oddity_error`):
#   oddity_error_missing_new_data  `augment()` called without `new_data`
#   oddity_error_reserved_names    `new_data` has `.score` or `.outlier`

#' Augment data with outlier scores and labels
#'
#' Scores the rows of `new_data` with a fitted detector and returns them,
#' with all their columns, next to the score and the label.
#'
#' Scores use `reference = "train"` (see [predict.oddity_fit()]): each row is
#' compared with the training data only. To augment the training data itself
#' pass it as `new_data`; note that these scores differ from `predict(x)`,
#' since each training row is then also counted as a new row.
#'
#' @param x A fitted detector, such as the output of [ecod()] or [copod()].
#' @param new_data A numeric matrix, data frame or tibble with the columns
#'   used in the fit. Required. Extra columns are kept in the output.
#' @param ... Not used; must be empty.
#'
#' @return A tibble with the rows and columns of `new_data`, in their
#'   original order, plus `.score` (outlier score; higher is more outlying)
#'   and `.outlier`, a factor with levels `c("outlier", "inlier")`.
#'
#' @examples
#' fit <- ecod(iris[1:4], contamination = 0.05)
#' augment(fit, iris)
#' @importFrom generics augment
#' @export
augment.oddity_fit <- function(x, new_data, ...) {
  check_dots_empty(..., call = rlang::current_env())
  if (missing(new_data)) {
    oddity_abort(
      "`new_data` is required.",
      "missing_new_data",
      x = "It was not supplied.",
      i = "Pass the data to score, such as the training data: `augment(fit, train_df)`.",
      call = rlang::current_env()
    )
  }
  nms <- if (is.data.frame(new_data)) names(new_data) else colnames(new_data)
  reserved <- intersect(c(".score", ".outlier"), nms)
  if (length(reserved) > 0L) {
    oddity_abort(
      "`new_data` must not have columns named `.score` or `.outlier`.",
      "reserved_names",
      x = sprintf(
        "Reserved %s: %s.",
        plural(length(reserved), "name", "names"), format_names(reserved)
      ),
      i = "These names are reserved for the output of `augment()`; rename the columns.",
      call = rlang::current_env()
    )
  }
  score <- predict(x, new_data, type = "score", reference = "train")
  class <- score_class(score, x$threshold)
  out <- if (is.data.frame(new_data)) {
    tibble::as_tibble(new_data)
  } else {
    df <- as.data.frame(new_data)
    tibble::as_tibble(df)
  }
  out$.score <- score
  out$.outlier <- class
  out
}

#' Summarise the columns of a fitted detector
#'
#' Reports, for each training column, its skewness and the tail of the
#' empirical distribution that the detector uses for it in the skewness-
#' corrected score.
#'
#' @param x A fitted detector, such as the output of [ecod()] or [copod()].
#' @param ... Not used; must be empty.
#'
#' @return A tibble with one row per training column and columns `variable`
#'   (column name), `skewness` (biased sample skewness of the training column;
#'   0 for a constant column) and `tail`: `"left"` for negative skewness,
#'   `"right"` for positive and `"both"` for zero.
#'
#' @examples
#' tidy(ecod(iris[1:4]))
#' @importFrom generics tidy
#' @export
tidy.oddity_ecod <- function(x, ...) {
  check_dots_empty(..., call = rlang::current_env())
  tidy_ecdf_fit(x)
}

#' @rdname tidy.oddity_ecod
#' @export
tidy.oddity_copod <- function(x, ...) {
  check_dots_empty(..., call = rlang::current_env())
  tidy_ecdf_fit(x)
}

# Shared by the ECDF-based detectors.
tidy_ecdf_fit <- function(fit) {
  skew <- unname(fit$state$skewness)
  tibble::tibble(
    variable = as.character(fit$feature_names),
    skewness = as.numeric(skew),
    tail = oddity_tail(skew)
  )
}

#' Print a fitted detector
#'
#' @param x A fitted detector, such as the output of [ecod()] or [copod()].
#' @param ... Not used.
#' @return `x`, invisibly.
#'
#' @examples
#' ecod(iris[1:4])
#' @export
print.oddity_fit <- function(x, ...) {
  n_out <- sum(score_class(x$train_scores, x$threshold) == "outlier")
  cat("<oddity_fit: ", toupper(x$method), ">\n", sep = "")
  cat("n: ", x$n_train, ", p: ", length(x$feature_names), "\n", sep = "")
  cat("contamination: ", format(x$contamination), "\n", sep = "")
  cat("threshold: ", format(signif(x$threshold, 4)), "\n", sep = "")
  cat("training outliers: ", n_out, "\n", sep = "")
  invisible(x)
}

#' @importFrom generics augment
#' @export
generics::augment

#' @importFrom generics tidy
#' @export
generics::tidy
