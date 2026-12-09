# Outlier score step

`step_oddity_score()` creates a *specification* of a recipe step that
fits an outlier detector to the selected columns and adds their outlier
score as a new column.

## Usage

``` r
step_oddity_score(
  recipe,
  ...,
  method = "ecod",
  role = "predictor",
  trained = FALSE,
  prefix = ".oddity",
  fit = NULL,
  skip = FALSE,
  id = recipes::rand_id("oddity_score")
)
```

## Arguments

- recipe:

  A recipe object; the step is added to its sequence of operations.

- ...:

  One or more selector functions to choose the columns the detector
  uses, such as
  [`recipes::all_numeric_predictors()`](https://recipes.tidymodels.org/reference/has_role.html).
  See
  [`recipes::selections()`](https://recipes.tidymodels.org/reference/selections.html).

- method:

  The detector: `"ecod"` or `"copod"`.

- role:

  Role of the new score column. By default `"predictor"`, so a model can
  use it.

- trained:

  A logical: whether the step has been trained by
  [`prep()`](https://recipes.tidymodels.org/reference/prep.html). Not
  meant to be set by the user.

- prefix:

  Start of the name of the new column, followed by `_` and `method`.

- fit:

  The fitted detector, an `oddity_fit`; `NULL` until
  [`prep()`](https://recipes.tidymodels.org/reference/prep.html). Not
  meant to be set by the user.

- skip:

  A logical: whether the step is skipped when the recipe is baked with
  new data. See
  [`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html).

- id:

  A character string that is unique to this step.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations.

## Details

At
[`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html),
the detector chosen by `method`
([`ecod()`](https://bonijoao.github.io/oddity/reference/ecod.md) or
[`copod()`](https://bonijoao.github.io/oddity/reference/copod.md)) is
fitted to the selected columns of the training data. They must be
numeric (double or integer), finite and without missing values;
otherwise [`prep()`](https://recipes.tidymodels.org/reference/prep.html)
fails with the same classed errors as the detector, such as
`oddity_error_non_numeric` for a factor column.

At
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html),
the score of each row is computed with
`predict(fit, new_data, reference = "train")` (see
[`predict.oddity_fit()`](https://bonijoao.github.io/oddity/reference/predict.oddity_fit.md)):
each row is compared with the training data only, so a row gets the same
score alone, in a batch or repeated. The selected columns are kept and
the score is added in a column named `paste0(prefix, "_", method)`, such
as `.oddity_ecod`. If the data already has a column with that name,
[`prep()`](https://recipes.tidymodels.org/reference/prep.html) or
[`bake()`](https://recipes.tidymodels.org/reference/bake.html) fails
with `oddity_error_name_collision`; use another `prefix`.

The training data is scored in the same way. Thus the scores that
`bake(new_data = NULL)` (or
[`bake()`](https://recipes.tidymodels.org/reference/bake.html) of the
training data) gives the training rows are not the training scores of
the fit (those of 'PyOD', `predict(fit)`): each training row is counted
twice, once in the training data and once as the row being scored, which
makes its tail probabilities `(count + 1) / (n + 1)` instead of
`count / n`. This keeps the training rows and new rows on the same
scale.

An empty selection makes the step a no-op:
[`bake()`](https://recipes.tidymodels.org/reference/bake.html) returns
the data unchanged and
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) gives zero
rows.

Case weights are not used.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms` (the selected
columns, or the selectors before
[`prep()`](https://recipes.tidymodels.org/reference/prep.html)),
`method` and `id`.

## See also

[`step_oddity_filter()`](https://bonijoao.github.io/oddity/reference/step_oddity_filter.md)
to remove outlying training rows.

## Examples

``` r
library(recipes)

train <- mtcars[1:24, ]
test <- mtcars[25:32, ]

rec <- recipe(mpg ~ ., data = train) |>
  step_oddity_score(all_numeric_predictors())
rec
#> 
#> ── Recipe ──────────────────────────────────────────────────────────────────────
#> 
#> ── Inputs 
#> Number of variables by role
#> outcome:    1
#> predictor: 10
#> 
#> ── Operations 
#> • Outlier scores (ECOD) for: all_numeric_predictors()

prepped <- prep(rec)
prepped
#> 
#> ── Recipe ──────────────────────────────────────────────────────────────────────
#> 
#> ── Inputs 
#> Number of variables by role
#> outcome:    1
#> predictor: 10
#> 
#> ── Training information 
#> Training data contained 24 data points and no incomplete rows.
#> 
#> ── Operations 
#> • Outlier scores (ECOD) for: cyl, disp, hp, drat, wt, qsec, ... | Trained
bake(prepped, test)[c("mpg", ".oddity_ecod")]
#> # A tibble: 8 × 2
#>     mpg .oddity_ecod
#>   <dbl>        <dbl>
#> 1  19.2         9.41
#> 2  27.3        13.7 
#> 3  26          16.4 
#> 4  30.4        15.3 
#> 5  15.8        17.7 
#> 6  19.7        15.5 
#> 7  15          18.2 
#> 8  21.4        11.4 

tidy(prepped, number = 1)
#> # A tibble: 10 × 3
#>    terms method id                
#>    <chr> <chr>  <chr>             
#>  1 cyl   ecod   oddity_score_ieexo
#>  2 disp  ecod   oddity_score_ieexo
#>  3 hp    ecod   oddity_score_ieexo
#>  4 drat  ecod   oddity_score_ieexo
#>  5 wt    ecod   oddity_score_ieexo
#>  6 qsec  ecod   oddity_score_ieexo
#>  7 vs    ecod   oddity_score_ieexo
#>  8 am    ecod   oddity_score_ieexo
#>  9 gear  ecod   oddity_score_ieexo
#> 10 carb  ecod   oddity_score_ieexo

# COPOD on two columns
recipe(mpg ~ ., data = train) |>
  step_oddity_score(disp, hp, method = "copod") |>
  prep() |>
  bake(test) |>
  subset(select = c(mpg, .oddity_copod))
#> # A tibble: 8 × 2
#>     mpg .oddity_copod
#>   <dbl>         <dbl>
#> 1  19.2          2.75
#> 2  27.3          1.85
#> 3  26            1.72
#> 4  30.4          1.64
#> 5  15.8          4.65
#> 6  19.7          1.69
#> 7  15            4.24
#> 8  21.4          1.53
```
