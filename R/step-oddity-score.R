# 'recipes' step that adds an outlier score column.
#
# Error classes (every error also inherits from `oddity_error`):
#   oddity_error_not_recipe      `recipe` is not a recipe
#   oddity_error_name_collision  the data already has the score column

#' Outlier score step
#'
#' `step_oddity_score()` creates a *specification* of a recipe step that fits
#' an outlier detector to the selected columns and adds their outlier score
#' as a new column.
#'
#' @details
#' At [recipes::prep()], the detector chosen by `method` ([ecod()] or
#' [copod()]) is fitted to the selected columns of the training data. They
#' must be numeric (double or integer), finite and without missing values;
#' otherwise `prep()` fails with the same classed errors as the detector, such
#' as `oddity_error_non_numeric` for a factor column.
#'
#' At [recipes::bake()], the score of each row is computed with
#' `predict(fit, new_data, reference = "train")` (see [predict.oddity_fit()]):
#' each row is compared with the training data only, so a row gets the same
#' score alone, in a batch or repeated. The selected columns are kept and the
#' score is added in a column named `paste0(prefix, "_", method)`, such as
#' `.oddity_ecod`. If the data already has a column with that name, `prep()`
#' or `bake()` fails with `oddity_error_name_collision`; use another `prefix`.
#'
#' The training data is scored in the same way. Thus the scores that
#' `bake(new_data = NULL)` (or `bake()` of the training data) gives the
#' training rows are not the training scores of the fit (those of 'PyOD',
#' `predict(fit)`): each training row is counted twice, once in the training
#' data and once as the row being scored, which makes its tail probabilities
#' `(count + 1) / (n + 1)` instead of `count / n`. This keeps the training
#' rows and new rows on the same scale.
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
#' `prep()`), `method` and `id`.
#'
#' @param recipe A recipe object; the step is added to its sequence of
#'   operations.
#' @param ... One or more selector functions to choose the columns the
#'   detector uses, such as `recipes::all_numeric_predictors()`. See
#'   [recipes::selections()].
#' @param method The detector: `"ecod"` or `"copod"`.
#' @param role Role of the new score column. By default `"predictor"`, so a
#'   model can use it.
#' @param trained A logical: whether the step has been trained by `prep()`.
#'   Not meant to be set by the user.
#' @param prefix Start of the name of the new column, followed by `_` and
#'   `method`.
#' @param fit The fitted detector, an `oddity_fit`; `NULL` until `prep()`.
#'   Not meant to be set by the user.
#' @param skip A logical: whether the step is skipped when the recipe is baked
#'   with new data. See [recipes::bake()].
#' @param id A character string that is unique to this step.
#'
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations.
#'
#' @seealso [step_oddity_filter()] to remove outlying training rows.
#'
#' @examplesIf rlang::is_installed("recipes")
#' library(recipes)
#'
#' train <- mtcars[1:24, ]
#' test <- mtcars[25:32, ]
#'
#' rec <- recipe(mpg ~ ., data = train) |>
#'   step_oddity_score(all_numeric_predictors())
#' rec
#'
#' prepped <- prep(rec)
#' prepped
#' bake(prepped, test)[c("mpg", ".oddity_ecod")]
#'
#' tidy(prepped, number = 1)
#'
#' # COPOD on two columns
#' recipe(mpg ~ ., data = train) |>
#'   step_oddity_score(disp, hp, method = "copod") |>
#'   prep() |>
#'   bake(test) |>
#'   subset(select = c(mpg, .oddity_copod))
#' @export
step_oddity_score <- function(recipe, ..., method = "ecod", role = "predictor",
                              trained = FALSE, prefix = ".oddity", fit = NULL,
                              skip = FALSE,
                              id = recipes::rand_id("oddity_score")) {
  rlang::check_installed("recipes", "to use `step_oddity_score()`.")
  call <- rlang::current_env()
  check_recipe(recipe, call)
  check_choice(method, oddity_methods, "method", call = call)
  check_string(role, "role", call = call)
  check_string(prefix, "prefix", call = call)
  check_flag(skip, "skip", call = call)
  recipes::add_step(
    recipe,
    step_oddity_score_new(
      terms = rlang::enquos(...),
      method = method,
      role = role,
      trained = trained,
      prefix = prefix,
      fit = fit,
      skip = skip,
      id = id
    )
  )
}

step_oddity_score_new <- function(terms, method, role, trained, prefix, fit,
                                  skip, id) {
  recipes::step(
    subclass = "oddity_score",
    terms = terms,
    method = method,
    role = role,
    trained = trained,
    prefix = prefix,
    fit = fit,
    skip = skip,
    id = id
  )
}

# Registered in .onLoad() for recipes::prep().
prep.step_oddity_score <- function(x, training, info = NULL, ...) {
  # recipes reports errors of prep() and bake() as "Error in `step_...()`:
  # Caused by error: ...", so the inner errors name no call.
  check_new_name(score_column(x), training, "the training data", call = NULL)
  fit <- step_fit(x, training, info)
  step_oddity_score_new(
    terms = x$terms,
    method = x$method,
    role = x$role,
    trained = TRUE,
    prefix = x$prefix,
    fit = fit,
    skip = x$skip,
    id = x$id
  )
}

# Registered in .onLoad() for recipes::bake().
bake.step_oddity_score <- function(object, new_data, ...) {
  # An empty selection leaves the data unchanged, as in 'recipes'.
  if (is.null(object$fit)) {
    return(new_data)
  }
  name <- score_column(object)
  check_new_name(name, new_data, "`new_data`", call = NULL)
  new_data[[name]] <- predict(object$fit, new_data, reference = "train")
  new_data
}

#' @export
#' @noRd
print.step_oddity_score <- function(x, width = max(20, options()$width - 30),
                                    ...) {
  title <- sprintf("Outlier scores (%s) for ", toupper(x$method))
  recipes::print_step(x$fit$feature_names, x$terms, x$trained, title, width)
  invisible(x)
}

#' @export
#' @noRd
tidy.step_oddity_score <- function(x, ...) {
  step_tidy_base(x)
}

#' @importFrom generics required_pkgs
#' @export
#' @noRd
required_pkgs.step_oddity_score <- function(x, ...) {
  "oddity"
}

# Name of the score column of a score step.
score_column <- function(x) paste0(x$prefix, "_", x$method)

# Shared by the oddity steps ---------------------------------------------------

check_recipe <- function(x, call) {
  if (!inherits(x, "recipe")) {
    oddity_abort(
      "`recipe` must be a recipe.",
      "not_recipe",
      x = supplied(x),
      i = "Create one with `recipes::recipe()`.",
      call = call
    )
  }
  invisible(x)
}

# Refuse to overwrite an existing column.
check_new_name <- function(name, data, what, call) {
  if (!name %in% names(data)) {
    return(invisible())
  }
  oddity_abort(
    sprintf("The new column name `%s` is already used.", name),
    "name_collision",
    x = sprintf("%s already has a column `%s`.", upper_first(what), name),
    i = "Choose another `prefix`, or rename that column.",
    call = call
  )
}

upper_first <- function(x) paste0(toupper(substr(x, 1L, 1L)), substring(x, 2L))

# Fit the step's detector to the selected training columns; `NULL` for an
# empty selection, which makes the step a no-op. Errors name the step's
# selection, not an argument.
step_fit <- function(x, training, info, contamination = NULL, call = NULL) {
  cols <- recipes::recipes_eval_select(x$terms, training, info)
  if (length(cols) == 0L) {
    return(NULL)
  }
  oddity_fit_by_name(
    x$method, training[cols], contamination = contamination,
    label = sprintf("The columns selected in `%s()`", class(x)[[1L]]),
    error_call = call
  )
}

# `terms`, `method` and `id` columns of tidy().
step_tidy_base <- function(x) {
  terms <- if (isTRUE(x$trained)) {
    x$fit$feature_names
  } else {
    recipes::sel2char(x$terms)
  }
  n <- length(terms)
  tibble::tibble(
    terms = as.character(terms),
    method = rep(x$method, n),
    id = rep(x$id, n)
  )
}
