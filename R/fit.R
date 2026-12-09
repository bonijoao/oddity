# The `oddity_fit` object and the machinery shared by every detector.
#
# Error classes (every error also inherits from `oddity_error`):
#   oddity_error_bad_method        internal: unknown detector
#   oddity_error_formula_response  formula with a left-hand side
#   oddity_error_bad_formula       formula that can't be evaluated in `data`,
#                                  or with interactions, offsets or
#                                  matrix-valued terms
#   oddity_error_unused_arguments  non-empty `...`

#' Build an `oddity_fit` object
#'
#' @param method Detector name, such as `"ecod"`.
#' @param state Method-specific state, from `oddity_fit_state()`.
#' @param train_scores Outlier scores of the training rows.
#' @param contamination Expected proportion of outliers.
#' @param feature_names Column names of the training matrix.
#' @param terms Terms of the formula, or `NULL`.
#' @param data_vars Variables of the formula that are columns of the training
#'   data, or `NULL` without a formula.
#' @param call Call that created the fit.
#' @return A list of class `c("oddity_<method>", "oddity_fit")`.
#' @noRd
new_oddity_fit <- function(method, state, train_scores, contamination,
                           feature_names, terms = NULL, data_vars = NULL,
                           call) {
  structure(
    list(
      method = method,
      call = call,
      feature_names = feature_names,
      n_train = length(train_scores),
      terms = terms,
      data_vars = data_vars,
      state = state,
      train_scores = train_scores,
      contamination = contamination,
      threshold = oddity_threshold(train_scores, contamination)
    ),
    class = fit_class(method)
  )
}

fit_class <- function(method) c(paste0("oddity_", method), "oddity_fit")

#' Score threshold for a contamination level
#'
#' The `1 - contamination` quantile of the training scores, computed with the
#' arithmetic of numpy's default (`"linear"`) percentile, as 'PyOD' does. It is
#' Hyndman and Fan's type 7 quantile; the two branches of the interpolation
#' make it agree with numpy to the last bit.
#'
#' @param scores Training scores.
#' @param contamination Proportion in (0, 0.5].
#' @return A single number.
#' @noRd
oddity_threshold <- function(scores, contamination) {
  s <- sort(scores)
  n <- length(s)
  q <- (100 * (1 - contamination)) / 100
  v <- (n - 1) * q
  lo <- floor(v)
  t <- v - lo
  a <- s[[lo + 1]]
  b <- s[[min(lo + 2, n)]]
  diff <- b - a
  if (t >= 0.5) b - diff * (1 - t) else a + diff * t
}

#' Method-specific state and scores
#'
#' `oddity_fit_state()` computes what a detector keeps from the training
#' matrix. `oddity_score()` scores the rows of `X` (columns already aligned
#' with the training data) under a `reference`:
#'
#' * `"train"`: against the training data only (new rows don't influence each
#'   other);
#' * `"train+new"`: against the training data plus all rows of `X`, as
#'   'PyOD' does;
#' * `"fit"` (internal): the training scores themselves.
#'
#' @param method Detector name.
#' @param X Double matrix, from `oddity_prepare_x()`.
#' @param fit An `oddity_fit` object.
#' @param reference One of `"train"`, `"train+new"` or `"fit"`.
#' @return `oddity_fit_state()`: a list. `oddity_score()`: a numeric vector
#'   with one score per row of `X`.
#' @noRd
oddity_fit_state <- function(method, X) {
  switch(method,
    ecod = ,
    copod = ecdf_state(X),
    oddity_abort(
      sprintf("Unknown detector \"%s\".", method), "bad_method",
      i = "This is an internal error in oddity."
    )
  )
}

#' @rdname oddity_fit_state
#' @noRd
oddity_score <- function(fit, X, reference) {
  UseMethod("oddity_score")
}

#' Fit a detector to a matrix or data frame
#'
#' Common path of every detector: validate, prepare the matrix, compute the
#' method state, score the training rows and build the fit.
#'
#' @param method Detector name.
#' @param x Matrix or data frame of predictors.
#' @param contamination Expected proportion of outliers.
#' @param terms Terms of the formula, or `NULL`.
#' @param data_vars Formula variables taken from the data, or `NULL`.
#' @param arg Name of the argument holding `x`, for messages.
#' @param label Description of `x` for messages, passed to
#'   `oddity_prepare_x()`, or `NULL`.
#' @param call Call stored in the fit.
#' @param error_call Call shown in errors.
#' @return An `oddity_fit`.
#' @noRd
oddity_fit_detector <- function(method, x, contamination, terms = NULL,
                                data_vars = NULL, arg = "x", label = NULL,
                                call, error_call) {
  check_proportion(contamination, "contamination", call = error_call)
  X <- oddity_prepare_x(x, arg = arg, label = label, call = error_call)
  state <- oddity_fit_state(method, X)
  proto <- structure(list(method = method, state = state), class = fit_class(method))
  train_scores <- oddity_score(proto, X, "fit")
  new_oddity_fit(
    method, state, train_scores, contamination,
    feature_names = colnames(X), terms = terms, data_vars = data_vars,
    call = call
  )
}

#' Shared bodies of the detector methods
#'
#' Every detector generic (`ecod()`, `copod()`, ...) has the same methods and
#' arguments; its methods are one-line calls to these functions, which check
#' the dots, build the stored call and report errors from the method's frame
#' (shown with the generic's name).
#'
#' @param method Detector name.
#' @param x Matrix or data frame, or any other object for
#'   `oddity_detector_default()`.
#' @param formula,data Formula without a response and data frame.
#' @param contamination Expected proportion of outliers.
#' @param ... Dots of the method; must be empty.
#' @param call Matched call of the method, from `match.call()`.
#' @param error_call Frame of the method, shown in errors.
#' @return An `oddity_fit` (`oddity_detector_default()` always errors).
#' @noRd
oddity_detector_xy <- function(method, x, contamination, ..., call,
                               error_call = rlang::caller_env()) {
  check_dots_empty(..., call = error_call)
  oddity_fit_detector(
    method, x, contamination,
    call = fit_call(method, call), error_call = error_call
  )
}

#' @rdname oddity_detector_xy
#' @noRd
oddity_detector_formula <- function(method, formula, data, contamination, ...,
                                    call, error_call = rlang::caller_env()) {
  check_dots_empty(..., call = error_call)
  if (missing(data)) {
    data <- NULL
  }
  mf <- oddity_model_frame(formula, data, call = error_call)
  oddity_fit_detector(
    method, mf$x, contamination,
    terms = mf$terms, data_vars = mf$data_vars, arg = "data",
    call = fit_call(method, call), error_call = error_call
  )
}

#' @rdname oddity_detector_xy
#' @noRd
oddity_detector_default <- function(x, error_call = rlang::caller_env()) {
  oddity_abort(
    "`x` must be a numeric matrix, a data frame, or a formula.",
    "bad_input",
    x = supplied(x),
    i = "Supply a numeric matrix, a data frame, a tibble, or a formula with `data`.",
    call = error_call
  )
}

#' Model frame of a one-sided formula
#'
#' @param formula A formula without a response.
#' @param data A data frame.
#' @param call Call shown in errors.
#' @return A list with `x`, a data frame with one column per term of the
#'   formula (variables removed with `-` are not included), and `terms`, the
#'   terms of the model frame. Passing those `terms` back as `formula` selects
#'   the same columns from new data; and `data_vars`, the variables of the
#'   kept terms that are columns of `data` (the others, such as constants of
#'   the formula environment, are not). Missing values are kept, so that
#'   `oddity_prepare_x()` reports them.
#' @noRd
oddity_model_frame <- function(formula, data, call) {
  check_data_frame(data, "data", call = call)
  tt <- stats::terms(formula, data = data)
  if (attr(tt, "response") != 0L) {
    oddity_abort(
      "`formula` must not have a response (left-hand side).",
      "formula_response",
      x = sprintf("It has `%s` on the left of `~`.", deparse1(formula[[2L]])),
      i = "Outlier detection is unsupervised: use a formula such as `~ a + b` or `~ .`.",
      call = call
    )
  }
  labels <- attr(tt, "term.labels")
  interaction <- attr(tt, "order") > 1L
  if (any(interaction)) {
    oddity_abort(
      "`formula` must not contain interactions.",
      "bad_formula",
      x = sprintf(
        "Interaction %s: %s.",
        plural(sum(interaction), "term", "terms"), format_names(labels[interaction])
      ),
      i = "Use main effects only, such as `~ a + b`; compute products beforehand if needed.",
      call = call
    )
  }
  offset <- attr(tt, "offset")
  if (!is.null(offset)) {
    vars <- vapply(as.list(attr(tt, "variables"))[-1L], deparse1, character(1))
    oddity_abort(
      "`formula` must not contain offsets.",
      "bad_formula",
      x = sprintf("Offset: %s.", format_names(vars[offset])),
      call = call
    )
  }
  mf <- tryCatch(
    stats::model.frame(tt, data = data, na.action = stats::na.pass),
    error = function(e) {
      oddity_abort(
        "Can't evaluate `formula` in `data`.",
        "bad_formula",
        x = conditionMessage(e),
        call = call
      )
    }
  )
  terms <- attr(mf, "terms")
  # Select by position, not by label: term labels keep backticks around
  # non-syntactic names, model frame names don't. Rows of "factors" are the
  # variables, in the order of the model frame columns; each (first-order)
  # term uses exactly one of them.
  factors <- attr(tt, "factors")
  keep <- if (length(labels) == 0L) {
    integer()
  } else {
    apply(factors, 2L, function(term) which(term != 0L))
  }
  x <- mf[keep]
  attr(x, "terms") <- NULL
  matrix_term <- vapply(x, function(col) !is.null(dim(col)), logical(1))
  if (any(matrix_term)) {
    oddity_abort(
      "`formula` must not contain matrix-valued terms.",
      "bad_formula",
      x = sprintf(
        "Matrix-valued %s: %s.",
        plural(sum(matrix_term), "term", "terms"), format_names(labels[matrix_term])
      ),
      i = paste(
        "Matrix-valued terms such as `scale()` or `poly()` are not supported;",
        "transform the columns before fitting."
      ),
      call = call
    )
  }
  data_vars <- intersect(all.vars(reduced_terms(terms)), names(data))
  list(x = x, terms = terms, data_vars = data_vars)
}

#' Terms of a formula without the removed variables
#'
#' Stored terms keep the variables removed with `-` (as `a` in `~ . - a`) in
#' their `"variables"` attribute, and `model.frame()` evaluates all of them.
#' This rebuilds the terms from the term labels only.
#'
#' @param terms A terms object.
#' @return A terms object with the same terms, in the same order, and the same
#'   environment.
#' @noRd
reduced_terms <- function(terms) {
  labels <- attr(terms, "term.labels")
  rhs <- if (length(labels) == 0L) "1" else paste(labels, collapse = " + ")
  stats::terms(stats::as.formula(str2lang(paste("~", rhs)), env = environment(terms)))
}

#' Refuse non-empty dots
#'
#' @param ... Dots of the caller.
#' @param call Call shown in the error.
#' @noRd
check_dots_empty <- function(..., call = rlang::caller_env()) {
  n <- ...length()
  if (n == 0L) {
    return(invisible())
  }
  nms <- names(rlang::enquos(...))
  named <- nms[nms != ""]
  unnamed <- n - length(named)
  problems <- c(
    if (length(named) > 0L) sprintf("Unknown: %s.", format_names(named)),
    if (unnamed > 0L) {
      sprintf("%d unexpected unnamed %s.", unnamed, plural(unnamed, "argument", "arguments"))
    }
  )
  names(problems) <- rep("x", length(problems))
  oddity_abort(
    "`...` must be empty.",
    "unused_arguments",
    problems,
    i = "Did you misspell an argument name?",
    call = call
  )
}

# Matched call of a detector method, shown with the generic's name.
fit_call <- function(method, call) {
  call[[1L]] <- as.name(method)
  call
}

# Detectors that can be chosen by name, as in the `method` argument of the
# 'recipes' steps.
oddity_methods <- c("ecod", "copod")

#' Fit a detector chosen by name
#'
#' Thin wrapper over the shared fitting path, for callers that hold the
#' detector name in a string (the 'recipes' steps).
#'
#' @param method One of `oddity_methods`.
#' @param X Matrix or data frame of predictors.
#' @param contamination Expected proportion of outliers, or `NULL` for the
#'   detectors' default (0.1), which is then left out of the stored call.
#' @param label Description of `X` for messages, or `NULL`.
#' @param error_call Call shown in errors.
#' @return An `oddity_fit`.
#' @noRd
oddity_fit_by_name <- function(method, X, contamination = NULL, label = NULL,
                               error_call = rlang::caller_env()) {
  # The stored call shows `contamination` only when the caller set it.
  call <- if (is.null(contamination)) {
    rlang::call2(method, quote(x))
  } else {
    rlang::call2(method, quote(x), contamination = contamination)
  }
  oddity_fit_detector(
    method, X, if (is.null(contamination)) 0.1 else contamination,
    label = label, call = call, error_call = error_call
  )
}
