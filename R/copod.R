#' COPOD outlier detection
#'
#' Fits Copula-Based Outlier Detection (COPOD) to tabular data. COPOD has no
#' tuning parameters: it scores each row by how small its tail probabilities
#' are under the empirical copula of the columns.
#'
#' @details
#' For each column, COPOD estimates the left and right tail probabilities of
#' every value with the empirical cumulative distribution function (ECDF):
#' the proportion of training values at or below it, and at or above it.
#' Their negative logarithms are the left and right tail measures, which,
#' summed over the columns, are the negative log empirical copula of the row
#' in each direction. The sign of the column's skewness picks the tail that
#' is expected to hold outliers (left for negative skewness, right for
#' positive, both when it is zero). Each cell contributes the larger of that
#' skewness-guided tail measure and the average of the left and right tail
#' measures, and the outlier score of a row is the sum over the columns
#' (Li et al. 2020). Higher scores are more outlying.
#'
#' The threshold is the `1 - contamination` quantile of the training scores;
#' training rows with a score strictly above it are the expected outliers.
#' Scores, threshold and labels reproduce those of the Python library 'PyOD'.
#'
#' COPOD and [ecod()] share all of this except the per-column combination: in
#' 'PyOD' the two differ only in that line, so they usually rank rows alike.
#'
#' Constant columns raise a warning of class `oddity_warning_constant_column`
#' and contribute 0 to every training score. In new data scored with the default
#' `reference = "train"`, a different value in such a column contributes
#' `log(n + 1)`, the largest possible amount (`n` is the number of training
#' rows), since the value was never seen in training; the training value
#' contributes 0.
#'
#' @inheritParams ecod
#'
#' @return An object of class `c("oddity_copod", "oddity_fit")`: a list with
#'   elements
#'   * `method`: `"copod"`.
#'   * `call`: the matched call.
#'   * `feature_names`: the names of the columns used.
#'   * `n_train`: the number of training rows.
#'   * `terms`: the terms of the formula (`NULL` without a formula).
#'   * `data_vars`: the variables of the formula taken from `data`, which
#'     new data must have (`NULL` without a formula).
#'   * `state`: what the method keeps from the training data (the sorted
#'     columns, their skewness and the training matrix).
#'   * `train_scores`: the outlier score of each training row.
#'   * `contamination`: as supplied.
#'   * `threshold`: the score above which a row is an outlier.
#'
#'   New rows are scored with [predict()][predict.oddity_fit].
#'
#' @references
#' Li, Z., Zhao, Y., Botta, N., Ionescu, C. and Hu, X. (2020). COPOD:
#' Copula-based outlier detection. In *2020 IEEE International Conference on
#' Data Mining (ICDM)*, 1118--1123. \doi{10.1109/ICDM50108.2020.00135}
#'
#' @examples
#' fit <- copod(iris[1:4])
#' head(fit$train_scores)
#' fit$threshold
#' which(fit$train_scores > fit$threshold)
#'
#' # The same fit through a formula
#' fit <- copod(~ Sepal.Length + Sepal.Width + log(Petal.Length), iris,
#'              contamination = 0.05)
#' fit$feature_names
#'
#' # New rows
#' new <- data.frame(Sepal.Length = c(5.1, 12), Sepal.Width = c(3.5, 1),
#'                   Petal.Length = c(1.4, 9))
#' predict(fit, new, type = "class")
#' @export
copod <- function(x, ...) {
  UseMethod("copod")
}

#' @rdname copod
#' @export
copod.default <- function(x, ...) {
  oddity_detector_default(x)
}

#' @rdname copod
#' @export
copod.data.frame <- function(x, contamination = 0.1, ...) {
  oddity_detector_xy("copod", x, contamination, ..., call = match.call())
}

#' @rdname copod
#' @export
copod.matrix <- function(x, contamination = 0.1, ...) {
  oddity_detector_xy("copod", x, contamination, ..., call = match.call())
}

#' @rdname copod
#' @export
copod.formula <- function(formula, data, contamination = 0.1, ...) {
  oddity_detector_formula("copod", formula, data, contamination, ..., call = match.call())
}

# Method of an internal generic, registered as for ECOD.
#' @export
oddity_score.oddity_copod <- function(fit, X, reference) {
  u <- ecdf_reference_tails(fit$state, X, reference)
  rowSums(pmax(u$skew, (u$left + u$right) / 2))
}
