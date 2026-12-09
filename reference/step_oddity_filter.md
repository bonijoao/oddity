# Outlier filter step

`step_oddity_filter()` creates a *specification* of a recipe step that
fits an outlier detector to the selected columns of the training data
and removes the rows whose outlier score is above a threshold.

## Usage

``` r
step_oddity_filter(
  recipe,
  ...,
  method = "ecod",
  contamination = NULL,
  threshold = NULL,
  trained = FALSE,
  fit = NULL,
  skip = TRUE,
  id = recipes::rand_id("oddity_filter")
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

- contamination:

  Expected proportion of outliers in the training data, a number in (0,
  0.5\]; sets the threshold from the training scores.

- threshold:

  Score above which a row is removed, a positive number.

- trained:

  A logical: whether the step has been trained by
  [`prep()`](https://recipes.tidymodels.org/reference/prep.html). Not
  meant to be set by the user.

- fit:

  The fitted detector, an `oddity_fit`; `NULL` until
  [`prep()`](https://recipes.tidymodels.org/reference/prep.html). Not
  meant to be set by the user.

- skip:

  A logical: whether the step is skipped when the recipe is baked with
  new data. By default `TRUE`, so only training rows are removed. See
  [`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html).

- id:

  A character string that is unique to this step.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations.

## Details

Give exactly one of `contamination` and `threshold`:

- `contamination = 0.05` sets the threshold at
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  to the `1 - contamination` quantile of the scores of the training rows
  as [`bake()`](https://recipes.tidymodels.org/reference/bake.html)
  computes them, so about that share of the training rows is removed.

- `threshold = <score>` fixes the threshold, on that same scale.

At
[`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html),
each row is scored with `predict(fit, new_data, reference = "train")`
(see
[`predict.oddity_fit()`](https://bonijoao.github.io/oddity/reference/predict.oddity_fit.md))
and removed when its score is strictly greater than the threshold, the
rule of `predict(type = "class")`. Since each row is compared with the
training data only, whether a row is removed doesn't depend on the other
rows of the batch.

By default `skip = TRUE`: rows are removed only from the training data,
when the recipe is prepared (as returned by `bake(new_data = NULL)` or
[`recipes::juice()`](https://recipes.tidymodels.org/reference/juice.html)),
and never from new data, so that predictions are made for every row. Set
`skip = FALSE` to filter new data as well.

The scores of the training rows are those of
`predict(fit, training_data, reference = "train")`: each training row is
counted once in the training data and once as the row being scored, so
its tail probabilities are `(count + 1) / (n + 1)`, as for new rows.
They are therefore a little lower than the training scores of the fit
(`predict(fit)`, those of 'PyOD'), and the step's threshold is not
`fit$threshold`. Taking the threshold on the scale of the scores it is
compared with makes `contamination` the share of training rows removed
(up to ties and rounding to whole rows), whatever the numbers of rows
and columns, and gives new rows the same cut-off. The quantiles reported
by [`tidy()`](https://generics.r-lib.org/reference/tidy.html) are on
this scale too, to help choose a `threshold`.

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
`method`, `threshold`, `q50`, `q90`, `q95`, `q99` (the 50%, 90%, 95% and
99% quantiles, type 7, of the scores of the training rows as
[`bake()`](https://recipes.tidymodels.org/reference/bake.html) computes
them, to help choose a `threshold`) and `id`. Before
[`prep()`](https://recipes.tidymodels.org/reference/prep.html),
`threshold` and the quantiles are `NA`.

## See also

[`step_oddity_score()`](https://bonijoao.github.io/oddity/reference/step_oddity_score.md)
to add the score as a column.

## Examples

``` r
library(recipes)
#> Loading required package: dplyr
#> 
#> Attaching package: ‘dplyr’
#> The following objects are masked from ‘package:stats’:
#> 
#>     filter, lag
#> The following objects are masked from ‘package:base’:
#> 
#>     intersect, setdiff, setequal, union
#> 
#> Attaching package: ‘recipes’
#> The following object is masked from ‘package:stats’:
#> 
#>     step

rec <- recipe(mpg ~ ., data = mtcars) |>
  step_oddity_filter(all_numeric_predictors(), contamination = 0.1)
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
#> • Outlier filter (ECOD, contamination = 0.1) for: all_numeric_predictors()

prepped <- prep(rec)
tidy(prepped, number = 1)
#> # A tibble: 10 × 8
#>    terms method threshold   q50   q90   q95   q99 id                 
#>    <chr> <chr>      <dbl> <dbl> <dbl> <dbl> <dbl> <chr>              
#>  1 cyl   ecod        14.0  10.8  14.0  15.0  15.3 oddity_filter_SwlKL
#>  2 disp  ecod        14.0  10.8  14.0  15.0  15.3 oddity_filter_SwlKL
#>  3 hp    ecod        14.0  10.8  14.0  15.0  15.3 oddity_filter_SwlKL
#>  4 drat  ecod        14.0  10.8  14.0  15.0  15.3 oddity_filter_SwlKL
#>  5 wt    ecod        14.0  10.8  14.0  15.0  15.3 oddity_filter_SwlKL
#>  6 qsec  ecod        14.0  10.8  14.0  15.0  15.3 oddity_filter_SwlKL
#>  7 vs    ecod        14.0  10.8  14.0  15.0  15.3 oddity_filter_SwlKL
#>  8 am    ecod        14.0  10.8  14.0  15.0  15.3 oddity_filter_SwlKL
#>  9 gear  ecod        14.0  10.8  14.0  15.0  15.3 oddity_filter_SwlKL
#> 10 carb  ecod        14.0  10.8  14.0  15.0  15.3 oddity_filter_SwlKL

# Training rows without the outliers
nrow(bake(prepped, new_data = NULL))
#> [1] 28

# New data keeps every row (skip = TRUE)
nrow(bake(prepped, mtcars))
#> [1] 32

# A fixed threshold instead
recipe(mpg ~ ., data = mtcars) |>
  step_oddity_filter(disp, hp, wt, threshold = 5) |>
  prep() |>
  bake(new_data = NULL) |>
  nrow()
#> [1] 24
```
