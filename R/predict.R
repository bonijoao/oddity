# Prediction for every `oddity_fit`.
#
# Error classes (every error also inherits from `oddity_error`):
#   oddity_error_missing_columns     `new_data` lacks columns used in the fit
#   oddity_error_dimension_mismatch  unnamed matrix with the wrong number of
#                                    columns

#' Outlier scores and labels for new data
#'
#' Scores new rows with a fitted detector, or returns the training scores.
#'
#' @details
#' With `reference = "train"` (the default), each new row is compared with the
#' training data only: its tail probabilities in each column are
#' `(count + 1) / (n + 1)`, where `count` is the number of training values at
#' or beyond it and `n` the number of training rows, and the tail chosen for
#' each column follows the skewness of the training data. These are the tail
#' probabilities 'PyOD' would compute for the row scored on its own, except
#' that the skewness, and so the tail used, stays that of the training data
#' (adding a single extreme row can flip the sign of the skewness 'PyOD'
#' recomputes). The score is analogous to a conformal p-value. A row gets the same score alone, in a
#' batch or repeated, so the scores of different batches are comparable.
#'
#' Because the method is rank-based, scores saturate outside the training
#' range: every value below the training minimum of a column gets the same
#' tail probability, `1 / (n + 1)`, however far below it lies (and likewise
#' above the maximum). Scores therefore stay finite.
#'
#' `predict(fit)` returns the training scores, which match those of 'PyOD'.
#' `predict(fit, training_data)` gives different values: there, each training
#' row is counted twice, once in the training data and once as the new row.
#'
#' With `reference = "train+new"`, the empirical distributions and the
#' skewness are recomputed on the training rows plus all rows of `new_data`,
#' which reproduces the `decision_function()` of 'PyOD'. The score of a row then
#' depends on the other rows of the batch.
#'
#' Labels compare each score with `object$threshold`, the
#' `1 - contamination` quantile of the training scores: a row is an
#' `"outlier"` when its score is strictly greater than the threshold.
#'
#' Columns of `new_data` are matched to the training columns as follows. For
#' a fit made with a formula, the columns are rebuilt from the formula terms,
#' so `new_data` needs the variables they use. Otherwise, columns are selected
#' by name, in any order, and extra columns are ignored; an unnamed matrix is
#' used by position and must have as many columns as the training data.
#'
#' @param object A fitted detector, such as the output of [ecod()] or
#'   [copod()].
#' @param new_data A numeric matrix, data frame or tibble with the columns
#'   used in the fit, or `NULL` for the training scores.
#' @param type `"score"` for outlier scores or `"class"` for labels.
#' @param reference `"train"` to score each row against the training data
#'   only, or `"train+new"` to score against the training data plus all rows
#'   of `new_data`, as 'PyOD' does. Ignored when `new_data` is `NULL`.
#' @param ... Not used; must be empty.
#'
#' @return With `type = "score"`, a numeric vector with one score per row;
#'   higher scores are more outlying. With `type = "class"`, a factor with
#'   levels `c("outlier", "inlier")`. `"outlier"` is the first level because
#'   it is the event of interest and 'yardstick' treats the first level as the
#'   event by default, so metrics such as `yardstick::sens_vec()` work without
#'   extra arguments.
#'
#' @examples
#' fit <- ecod(iris[1:4], contamination = 0.05)
#'
#' # Training scores and labels
#' head(predict(fit))
#' table(predict(fit, type = "class"))
#'
#' # New rows: columns are matched by name
#' new <- data.frame(Petal.Width = c(0.2, 4), Petal.Length = c(1.4, 9),
#'                   Sepal.Width = c(3.5, 1), Sepal.Length = c(5.1, 12))
#' predict(fit, new)
#' predict(fit, new, type = "class")
#'
#' # Scores as 'PyOD' decision_function() computes them
#' predict(fit, new, reference = "train+new")
#' @importFrom stats predict
#' @export
predict.oddity_fit <- function(object, new_data = NULL,
                               type = c("score", "class"),
                               reference = c("train", "train+new"), ...) {
  check_dots_empty(..., call = rlang::current_env())
  type <- check_choice_arg(type, c("score", "class"), "type")
  reference <- check_choice_arg(reference, c("train", "train+new"), "reference")

  if (is.null(new_data)) {
    scores <- object$train_scores
  } else {
    X <- oddity_align_new(object, new_data, call = rlang::current_env())
    scores <- unname(oddity_score(object, X, reference))
  }

  if (type == "class") {
    return(score_class(scores, object$threshold))
  }
  scores
}

# Label of each score: "outlier" when strictly above the threshold. The one
# rule behind predict(type = "class"), augment() and print().
score_class <- function(scores, threshold) {
  factor(
    ifelse(scores > threshold, "outlier", "inlier"),
    levels = c("outlier", "inlier")
  )
}

# Choice argument with the vector of choices as default, as in `match.arg()`,
# but exact and with oddity errors.
check_choice_arg <- function(x, choices, arg, call = rlang::caller_env()) {
  if (identical(x, choices)) {
    return(choices[[1L]])
  }
  check_choice(x, choices, arg, call = call)
  x
}

#' Align new data with the training columns
#'
#' @param fit An `oddity_fit`.
#' @param new_data Matrix or data frame.
#' @param call Call shown in errors.
#' @return A double matrix with the training columns, in the training order,
#'   validated as by `oddity_prepare_x(train = FALSE)`.
#' @noRd
oddity_align_new <- function(fit, new_data, call = rlang::caller_env()) {
  arg <- "new_data"
  unnamed_matrix <- is.matrix(new_data) && is.null(colnames(new_data))
  if (is.matrix(new_data) && !is.null(fit$terms)) {
    new_data <- as.data.frame(new_data)
  }
  if (!is.matrix(new_data) && !is.data.frame(new_data)) {
    oddity_abort(
      "`new_data` must be a numeric matrix or a data frame.",
      "bad_input",
      x = supplied(new_data),
      i = "Supply a numeric matrix, a data frame, or a tibble.",
      call = call
    )
  }

  if (!is.null(fit$terms)) {
    return(align_terms(fit, new_data, unnamed_matrix, call))
  }

  p <- length(fit$feature_names)
  nms <- if (is.data.frame(new_data)) names(new_data) else colnames(new_data)
  if (is.null(nms)) {
    if (ncol(new_data) != p) {
      oddity_abort(
        sprintf(
          "`new_data` must have %d %s, as the training data.",
          p, plural(p, "column", "columns")
        ),
        "dimension_mismatch",
        x = sprintf(
          "It has %d %s and no column names.",
          ncol(new_data), plural(ncol(new_data), "column", "columns")
        ),
        i = sprintf(
          "Name the columns to select them by name: the fit uses %s.",
          format_names(fit$feature_names)
        ),
        call = call
      )
    }
    X <- oddity_prepare_x(new_data, arg = arg, train = FALSE, call = call)
    colnames(X) <- fit$feature_names
    return(X)
  }

  nms <- fill_names(nms, length(nms))
  abort_missing_columns(setdiff(fit$feature_names, nms), call)
  dup <- intersect(fit$feature_names, nms[duplicated(nms)])
  if (length(dup) > 0L) {
    oddity_abort(
      "`new_data` must have unique column names.",
      "duplicate_columns",
      x = sprintf(
        "Duplicated %s: %s.",
        plural(length(dup), "name", "names"), format_names(dup)
      ),
      call = call
    )
  }
  idx <- match(fit$feature_names, nms)
  selected <- if (is.data.frame(new_data)) {
    new_data[idx]
  } else {
    new_data[, idx, drop = FALSE]
  }
  X <- oddity_prepare_x(selected, arg = arg, train = FALSE, call = call)
  colnames(X) <- fit$feature_names
  X
}

# Rebuild the columns of a formula fit from its terms.
align_terms <- function(fit, new_data, unnamed_matrix, call) {
  # Every variable that came from the training data must come from
  # `new_data`, never from the formula environment or the search path (a
  # global `c` or base `pi` would otherwise be used silently). Only the other
  # variables, such as a constant `k` in `~ a + I(b - k)`, are looked up in
  # the formula environment, by `model.frame()`.
  hint <- if (unnamed_matrix) {
    c(i = "Formula fits match columns by name; name the matrix columns.")
  }
  abort_missing_columns(setdiff(fit$data_vars, names(new_data)), call, hint)
  # Keep only those columns, so that a column of `new_data` can't shadow a
  # constant of the formula environment. Removed variables (as `a` in
  # `~ . - a`) are not needed either: use the reduced terms.
  mf <- oddity_model_frame(
    reduced_terms(fit$terms), new_data[fit$data_vars], call = call
  )
  X <- oddity_prepare_x(mf$x, arg = "new_data", train = FALSE, call = call)
  colnames(X) <- fit$feature_names
  X
}

abort_missing_columns <- function(missing, call, hint = NULL) {
  if (length(missing) == 0L) {
    return(invisible())
  }
  oddity_abort(
    "`new_data` must have the columns used in the fit.",
    "missing_columns",
    x = sprintf(
      "Missing %s: %s.",
      plural(length(missing), "column", "columns"), format_names(missing)
    ),
    i = "Columns are matched by name; their order doesn't matter.",
    hint,
    call = call
  )
}
