# 'recipes' step that removes outlying rows.
#
# Error classes (every error also inherits from `oddity_error`):
#   oddity_error_missing_threshold  neither `contamination` nor `threshold`
#   oddity_error_exclusive_args     both `contamination` and `threshold`
# (plus those of `step_oddity_score()` and of the argument checks)

#' Outlier filter step
#'
#' `step_oddity_filter()` creates a *specification* of a recipe step that fits
#' an outlier detector to the selected columns of the training data and
#' removes the rows whose outlier score is above a threshold.
#'
#' @details
#' Give exactly one of `contamination` and `threshold`:
#'
#' * `contamination = 0.05` sets the threshold at [recipes::prep()] to the
#'   `1 - contamination` quantile of the scores of the training rows as
#'   `bake()` computes them, so about that share of the training rows is
#'   removed.
#' * `threshold = <score>` fixes the threshold, on that same scale.
#'
#' At [recipes::bake()], each row is scored with
#' `predict(fit, new_data, reference = "train")` (see [predict.oddity_fit()])
#' and removed when its score is strictly greater than the threshold, the
#' rule of `predict(type = "class")`. Since each row is compared with the
#' training data only, whether a row is removed doesn't depend on the other
#' rows of the batch.
#'
#' By default `skip = TRUE`: rows are removed only from the training data,
#' when the recipe is prepared (as returned by `bake(new_data = NULL)` or
#' [recipes::juice()]), and never from new data, so that predictions are made
#' for every row. Set `skip = FALSE` to filter new data as well.
#'
#' The scores of the training rows are those of
#' `predict(fit, training_data, reference = "train")`: each training row is
#' counted once in the training data and once as the row being scored, so its
#' tail probabilities are `(count + 1) / (n + 1)`, as for new rows. They are
#' therefore a little lower than the training scores of the fit
#' (`predict(fit)`, those of 'PyOD'), and the step's threshold is not
#' `fit$threshold`. Taking the threshold on the scale of the scores it is
#' compared with makes `contamination` the share of training rows removed (up
#' to ties and rounding to whole rows), whatever the numbers of rows and
#' columns, and gives new rows the same cut-off. The quantiles reported by
#' `tidy()` are on this scale too, to help choose a `threshold`.
#'
#' An empty selection makes the step a no-op: `bake()` returns the data
#' unchanged and `tidy()` gives zero rows.
#'
#' Case weights are not used.
#'
#' # Tidying
#'
#' When you [`tidy()`][recipes::tidy.recipe] this step, a tibble is returned
#' with columns `terms` (the selected columns, or the selectors before
#' `prep()`), `method`, `threshold`, `q50`, `q90`, `q95`, `q99` (the 50%,
#' 90%, 95% and 99% quantiles, type 7, of the scores of the training rows as
#' `bake()` computes them, to help choose a `threshold`) and `id`. Before `prep()`, `threshold` and the
#' quantiles are `NA`.
#'
#' @inheritParams step_oddity_score
#' @param contamination Expected proportion of outliers in the training data,
#'   a number in (0, 0.5]; sets the threshold from the training scores.
#' @param threshold Score above which a row is removed, a positive number.
#' @param skip A logical: whether the step is skipped when the recipe is baked
#'   with new data. By default `TRUE`, so only training rows are removed. See
#'   [recipes::bake()].
#'
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations.
#'
#' @seealso [step_oddity_score()] to add the score as a column.
#'
#' @examplesIf rlang::is_installed("recipes")
#' library(recipes)
#'
#' rec <- recipe(mpg ~ ., data = mtcars) |>
#'   step_oddity_filter(all_numeric_predictors(), contamination = 0.1)
#' rec
#'
#' prepped <- prep(rec)
#' tidy(prepped, number = 1)
#'
#' # Training rows without the outliers
#' nrow(bake(prepped, new_data = NULL))
#'
#' # New data keeps every row (skip = TRUE)
#' nrow(bake(prepped, mtcars))
#'
#' # A fixed threshold instead
#' recipe(mpg ~ ., data = mtcars) |>
#'   step_oddity_filter(disp, hp, wt, threshold = 5) |>
#'   prep() |>
#'   bake(new_data = NULL) |>
#'   nrow()
#' @export
step_oddity_filter <- function(recipe, ..., method = "ecod",
                               contamination = NULL, threshold = NULL,
                               trained = FALSE, fit = NULL, skip = TRUE,
                               id = recipes::rand_id("oddity_filter")) {
  rlang::check_installed("recipes", "to use `step_oddity_filter()`.")
  call <- rlang::current_env()
  check_recipe(recipe, call)
  check_choice(method, oddity_methods, "method", call = call)
  check_cutoff_args(contamination, threshold, call)
  check_flag(skip, "skip", call = call)
  recipes::add_step(
    recipe,
    step_oddity_filter_new(
      terms = rlang::enquos(...),
      method = method,
      contamination = contamination,
      threshold = threshold,
      trained = trained,
      fit = fit,
      skip = skip,
      id = id
    )
  )
}

step_oddity_filter_new <- function(terms, method, contamination, threshold,
                                   trained, fit, skip, id, scores = NULL) {
  recipes::step(
    subclass = "oddity_filter",
    terms = terms,
    method = method,
    contamination = contamination,
    threshold = threshold,
    role = NA_character_,
    trained = trained,
    fit = fit,
    scores = scores,
    skip = skip,
    id = id
  )
}

# Exactly one of `contamination` and `threshold`, each valid.
check_cutoff_args <- function(contamination, threshold, call) {
  if (is.null(contamination) && is.null(threshold)) {
    oddity_abort(
      "`step_oddity_filter()` needs `contamination` or `threshold`.",
      "missing_threshold",
      x = "Neither was supplied.",
      i = "Give the expected share of outliers, such as `contamination = 0.05`.",
      i = "Or give the score above which rows are removed: `threshold = <score>`.",
      call = call
    )
  }
  if (!is.null(contamination) && !is.null(threshold)) {
    oddity_abort(
      "`contamination` and `threshold` can't both be supplied.",
      "exclusive_args",
      x = sprintf(
        "You supplied `contamination = %s` and `threshold = %s`.",
        describe_input(contamination), describe_input(threshold)
      ),
      i = "`contamination` sets the threshold from the training scores; `threshold` fixes it. Use one.",
      call = call
    )
  }
  if (!is.null(contamination)) {
    check_proportion(contamination, "contamination", call = call)
  } else {
    check_positive(threshold, "threshold", call = call)
  }
  invisible()
}

# Registered in .onLoad() for recipes::prep().
prep.step_oddity_filter <- function(x, training, info = NULL, ...) {
  # Errors name no call: recipes reports them as caused in this step.
  fit <- step_fit(x, training, info, contamination = x$contamination)
  if (is.null(fit)) {
    # Empty selection: nothing to fit, bake() keeps every row.
    return(step_oddity_filter_new(
      terms = x$terms, method = x$method, contamination = x$contamination,
      threshold = x$threshold, trained = TRUE, fit = NULL, skip = x$skip,
      id = x$id
    ))
  }
  # Scores of the training rows as bake() computes them (reference "train",
  # so with the +1 correction): the threshold and the quantiles of tidy()
  # are on the scale of the scores the filter compares with them.
  scores <- predict(fit, training, reference = "train")
  threshold <- if (!is.null(x$contamination)) {
    oddity_threshold(scores, x$contamination)
  } else {
    x$threshold
  }
  step_oddity_filter_new(
    terms = x$terms,
    method = x$method,
    contamination = x$contamination,
    threshold = threshold,
    trained = TRUE,
    fit = fit,
    scores = scores,
    skip = x$skip,
    id = x$id
  )
}

# Registered in .onLoad() for recipes::bake().
bake.step_oddity_filter <- function(object, new_data, ...) {
  if (is.null(object$fit)) {
    return(new_data)
  }
  scores <- predict(object$fit, new_data, reference = "train")
  keep <- score_class(scores, object$threshold) == "inlier"
  new_data[keep, , drop = FALSE]
}

#' @export
#' @noRd
print.step_oddity_filter <- function(x, width = max(20, options()$width - 30),
                                     ...) {
  cutoff <- if (!is.null(x$contamination)) {
    sprintf("contamination = %s", format(x$contamination))
  } else {
    sprintf("threshold = %s", format(x$threshold))
  }
  title <- sprintf("Outlier filter (%s, %s) for ", toupper(x$method), cutoff)
  recipes::print_step(x$fit$feature_names, x$terms, x$trained, title, width)
  invisible(x)
}

#' @export
#' @noRd
tidy.step_oddity_filter <- function(x, ...) {
  out <- step_tidy_base(x)
  n <- nrow(out)
  if (isTRUE(x$trained) && !is.null(x$fit)) {
    threshold <- x$threshold
    q <- stats::quantile(
      x$scores, c(0.5, 0.9, 0.95, 0.99), type = 7, names = FALSE
    )
  } else {
    threshold <- NA_real_
    q <- rep(NA_real_, 4L)
  }
  tibble::tibble(
    terms = out$terms,
    method = out$method,
    threshold = rep(threshold, n),
    q50 = rep(q[[1L]], n),
    q90 = rep(q[[2L]], n),
    q95 = rep(q[[3L]], n),
    q99 = rep(q[[4L]], n),
    id = out$id
  )
}

#' @export
#' @noRd
required_pkgs.step_oddity_filter <- function(x, ...) {
  "oddity"
}
