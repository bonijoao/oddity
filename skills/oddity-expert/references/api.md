# Functions, conditions and fixes

## Signatures

<!-- BEGIN KB-DERIVED: functions -->
```text
ecod(x, contamination = 0.1, ...)
ecod(formula, data, contamination = 0.1, ...)
copod(x, contamination = 0.1, ...)
copod(formula, data, contamination = 0.1, ...)
predict(object, new_data = NULL, type = c("score", "class"), reference = c("train", "train+new"), ...)
augment(x, new_data, ...)
tidy(x, ...)
print(x, ...)
step_oddity_score(recipe, ..., method = "ecod", role = "predictor", trained = FALSE, prefix = ".oddity", fit = NULL, skip = FALSE, id = recipes::rand_id("oddity_score"))
step_oddity_filter(recipe, ..., method = "ecod", contamination = NULL, threshold = NULL, trained = FALSE, fit = NULL, skip = TRUE, id = recipes::rand_id("oddity_filter"))
```
<!-- END KB-DERIVED: functions -->

<!-- BEGIN KB-DERIVED: detectors -->
Detectors accepted by `method`: `"ecod"`, `"copod"`.
<!-- END KB-DERIVED: detectors -->

- `trained`, `fit` and `id` of the steps are set by recipes. Leave them alone.
- A fit is a list. Useful elements: `fit$train_scores`, `fit$threshold`,
  `fit$contamination`, `fit$feature_names`, `fit$n_train`.
- New data are matched by column name; extra columns are ignored.

Install with `install.packages("oddity")`, or, if CRAN does not have it yet,
`remotes::install_github("bonijoao/oddity")`.

## Catching conditions

<!-- Source: R/oddity-package.R, section Conditions -->

Every error has class `oddity_error` and a specific class; warnings have
`oddity_warning` and a specific one. Branch on the class, not on the message.

```r
library(oddity)
safe_fit <- function(x) {
  tryCatch(
    ecod(x),
    oddity_error_missing_values = function(e) "impute first",
    oddity_error_non_numeric = function(e) "drop or encode the factors first"
  )
}
safe_fit(iris)
safe_fit(airquality)
stopifnot(
  safe_fit(iris) == "drop or encode the factors first",
  safe_fit(airquality) == "impute first"
)
```

Inside a recipe the error of the detector is the parent of the error of recipes,
so `inherits()` does not find it. Use `rlang::cnd_inherits()`:

```r
suppressPackageStartupMessages(library(recipes))
rec <- recipe(Temp ~ ., data = airquality) |>
  step_oddity_filter(all_numeric_predictors(), contamination = 0.05)
e <- tryCatch(prep(rec), error = identity)
stopifnot(
  !inherits(e, "oddity_error"),
  rlang::cnd_inherits(e, "oddity_error_missing_values")
)
```

## Usual errors

A factor, character or logical column. Select columns, or drop them in the formula
with `ecod(~ . - Species, data = iris)`:

```r
# error expected: oddity_error_non_numeric
ecod(iris)
```

Missing values. Impute, do not drop (step 3 of [workflow.md](workflow.md)):

```r
# error expected: oddity_error_missing_values
ecod(airquality)
```

A term that returns a matrix. Scaling has no effect on the scores, so write the
plain column; `log()`, `sqrt()` and `I()` are accepted:

```r
# error expected: oddity_error_bad_formula
ecod(~ scale(Sepal.Length) + Sepal.Width, data = iris)
```

```r
stopifnot(all.equal(predict(ecod(iris[1:4])), predict(ecod(scale(iris[1:4])))))
ecod(~ log(Sepal.Length) + I(Petal.Length / Petal.Width), data = iris)
```

An outcome on the left of the formula. The methods are unsupervised:

```r
# error expected: oddity_error_formula_response
ecod(Species ~ Sepal.Length, data = iris)
```

A filter without a cut-off, or with a tuning placeholder:

```r
# error expected: oddity_error_missing_threshold
recipe(mpg ~ ., data = mtcars) |> step_oddity_filter(all_numeric_predictors())
```

```r
# error expected: oddity_error_bad_type
recipe(mpg ~ ., data = mtcars) |>
  step_oddity_filter(all_numeric_predictors(), contamination = hardhat::tune())
```

## All condition classes

<!-- BEGIN KB-DERIVED: conditions -->
| Class | When |
|---|---|
| `oddity_error_bad_choice` | a string argument, such as `type`, `reference` or `method`, is not one of the valid choices. |
| `oddity_error_bad_formula` | the formula can't be evaluated in `data`, or has interactions, offsets or matrix-valued terms such as `scale(a)`. |
| `oddity_error_bad_generic` | internal error while registering methods for other packages. |
| `oddity_error_bad_input` | the data is not a numeric matrix, a data frame or (for fitting) a formula. |
| `oddity_error_bad_length` | a scalar argument has length other than 1. |
| `oddity_error_bad_method` | internal error, unknown detector. |
| `oddity_error_bad_type` | an argument has the wrong type. |
| `oddity_error_bad_value` | an empty string where a name is required, such as `prefix = ""`. |
| `oddity_error_dimension_mismatch` | `new_data` is an unnamed matrix with a different number of columns than the training data. |
| `oddity_error_duplicate_columns` | the data has repeated column names. |
| `oddity_error_exclusive_args` | `step_oddity_filter()` got both `contamination` and `threshold`. |
| `oddity_error_formula_response` | the formula has a left-hand side. |
| `oddity_error_infinite_values` | the data has `Inf` or `-Inf`. |
| `oddity_error_missing_columns` | `new_data` lacks columns used in the fit. |
| `oddity_error_missing_new_data` | `augment()` was called without `new_data`. |
| `oddity_error_missing_threshold` | `step_oddity_filter()` got neither `contamination` nor `threshold`. |
| `oddity_error_missing_values` | the data has `NA` or `NaN`. |
| `oddity_error_na_argument` | a scalar argument is `NA` or `NaN`. |
| `oddity_error_name_collision` | the data already has the column that `step_oddity_score()` would add. |
| `oddity_error_no_columns` | the data has no columns. |
| `oddity_error_non_numeric` | the data has non-numeric columns (factor, character, logical, date, ...). |
| `oddity_error_not_data_frame` | `data` of a formula fit is not a data frame. |
| `oddity_error_not_recipe` | `recipe` of a step is not a recipe. |
| `oddity_error_out_of_range` | a number is outside its allowed range (or not finite), such as `contamination = 0.7`. |
| `oddity_error_reserved_names` | `new_data` of `augment()` has columns named `.score` or `.outlier`. |
| `oddity_error_too_few_rows` | the training data has fewer than 2 rows. |
| `oddity_error_unused_arguments` | `...` is not empty, as with a misspelled argument name. |
| `oddity_warning_constant_column` | a training column is constant. |
<!-- END KB-DERIVED: conditions -->
