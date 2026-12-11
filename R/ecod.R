#' ECOD outlier detection
#'
#' Fits Empirical-Cumulative-distribution-based Outlier Detection (ECOD) to
#' tabular data. ECOD has no tuning parameters: it scores each row by how far
#' into the tails of the empirical distributions of the columns it falls.
#'
#' @details
#' For each column, ECOD estimates the left and right tail probabilities of
#' every value with the empirical cumulative distribution function (ECDF):
#' the proportion of training values at or below it, and at or above it. Their
#' negative logarithms measure how extreme the value is in each tail. The sign
#' of the column's skewness picks the tail that is expected to hold outliers
#' (left for negative skewness, right for positive, both when it is zero). Each
#' cell contributes the largest of the left, right and skewness-guided tail
#' measures, and the outlier score of a row is the sum over the columns
#' (Li et al. 2022). Higher scores are more outlying.
#'
#' The threshold is the `1 - contamination` quantile of the training scores;
#' training rows with a score strictly above it are the expected outliers.
#' Scores, threshold and labels reproduce those of the Python library 'PyOD'.
#'
#' ECOD and [copod()] share all of this except the per-column combination: in
#' 'PyOD' the two differ only in that line, so they usually rank rows alike.
#'
#' Constant columns raise a warning of class `oddity_warning_constant_column`
#' and contribute 0 to every training score. In new data scored with the default
#' `reference = "train"`, a different value in such a column contributes
#' `log(n + 1)`, the largest possible amount (`n` is the number of training
#' rows), since the value was never seen in training; the training value
#' contributes 0.
#'
#' @param x A numeric matrix, a data frame or a tibble. All columns must be
#'   numeric (double or integer), finite and without missing values.
#' @param formula A formula without a response, such as `~ a + b`, `~ .` or
#'   `~ log(a) + b`, evaluated in `data`. Use `-` to drop variables, as in
#'   `~ . - id`. Each term becomes one column; interactions (`a:b`, `a * b`)
#'   and offsets are not supported.
#' @param data A data frame or tibble.
#' @param contamination Expected proportion of outliers in the training data,
#'   a number in (0, 0.5]. It only sets the threshold, not the scores.
#' @param ... Not used; must be empty.
#'
#' @return An object of class `c("oddity_ecod", "oddity_fit")`: a list with
#'   elements
#'   * `method`: `"ecod"`.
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
#' @references
#' Li, Z., Zhao, Y., Hu, X., Botta, N., Ionescu, C. and Chen, G. H. (2022).
#' ECOD: Unsupervised outlier detection using empirical cumulative
#' distribution functions. *IEEE Transactions on Knowledge and Data
#' Engineering*. \doi{10.1109/TKDE.2022.3159580}
#'
#' @examples
#' fit <- ecod(iris[1:4])
#' head(fit$train_scores)
#' fit$threshold
#' which(fit$train_scores > fit$threshold)
#'
#' # The same fit through a formula
#' fit <- ecod(~ Sepal.Length + Sepal.Width + log(Petal.Length), iris,
#'             contamination = 0.05)
#' fit$feature_names
#' @export
ecod <- function(x, ...) {
  UseMethod("ecod")
}

#' @rdname ecod
#' @export
ecod.default <- function(x, ...) {
  oddity_detector_default(x)
}

#' @rdname ecod
#' @export
ecod.data.frame <- function(x, contamination = 0.1, ...) {
  oddity_detector_xy("ecod", x, contamination, ..., call = match.call())
}

#' @rdname ecod
#' @export
ecod.matrix <- function(x, contamination = 0.1, ...) {
  oddity_detector_xy("ecod", x, contamination, ..., call = match.call())
}

#' @rdname ecod
#' @export
ecod.formula <- function(formula, data, contamination = 0.1, ...) {
  oddity_detector_formula("ecod", formula, data, contamination, ..., call = match.call())
}

# Method of an internal generic: registered in NAMESPACE so dispatch works
# from any environment, but the generic itself is not exported.
#' @export
oddity_score.oddity_ecod <- function(fit, X, reference) {
  u <- ecdf_reference_tails(fit$state, X, reference)
  rowSums(pmax(u$left, u$right, u$skew))
}
