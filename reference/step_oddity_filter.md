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
  to the `1 - contamination` quantile of the training scores of the fit,
  as [`ecod()`](https://bonijoao.github.io/oddity/reference/ecod.md) and
  [`copod()`](https://bonijoao.github.io/oddity/reference/copod.md) do
  (the training scores of 'PyOD').

- `threshold = <score>` fixes the threshold, on the scale of the scores
  of `predict(fit, new_data)`.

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

With `contamination`, the share of training rows removed is usually
smaller than `contamination`, and can be much smaller with few rows. The
threshold comes from the training scores of the fit, where the tail
probabilities of a training row are `count / n`; the rows themselves are
scored as by
[`bake()`](https://recipes.tidymodels.org/reference/bake.html), where
they are `(count + 1) / (n + 1)`, so each row looks slightly less
extreme than in the fit. The gap shrinks as the number of rows grows and
widens with the number of columns, since every column adds its share. In
simulations with standard normal columns, ECOD with
`contamination = 0.1` removed on average 9.8% of 1000 rows with one
column (9.0% with 10 columns), 9.0% of 200 rows with one column (7.4%
with 3 columns, 6.7% with 10) and only 2.6% of 50 rows with 10 columns.
Use `threshold` to set the cut-off on the
[`bake()`](https://recipes.tidymodels.org/reference/bake.html) scale
directly, choosing it, for example, from the quantiles reported by
[`tidy()`](https://generics.r-lib.org/reference/tidy.html).

Case weights are not used.

## Tidying

When you
[`tidy()`](https://recipes.tidymodels.org/reference/tidy.recipe.html)
this step, a tibble is returned with columns `terms` (the selected
columns, or the selectors before
[`prep()`](https://recipes.tidymodels.org/reference/prep.html)),
`method`, `threshold`, `q50`, `q90`, `q95`, `q99` (the 50%, 90%, 95% and
99% quantiles of the training scores of the fit, type 7, to help choose
a `threshold`) and `id`. Before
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
#>  1 cyl   ecod        15.7  11.7  15.7  17.0  17.4 oddity_filter_SwlKL
#>  2 disp  ecod        15.7  11.7  15.7  17.0  17.4 oddity_filter_SwlKL
#>  3 hp    ecod        15.7  11.7  15.7  17.0  17.4 oddity_filter_SwlKL
#>  4 drat  ecod        15.7  11.7  15.7  17.0  17.4 oddity_filter_SwlKL
#>  5 wt    ecod        15.7  11.7  15.7  17.0  17.4 oddity_filter_SwlKL
#>  6 qsec  ecod        15.7  11.7  15.7  17.0  17.4 oddity_filter_SwlKL
#>  7 vs    ecod        15.7  11.7  15.7  17.0  17.4 oddity_filter_SwlKL
#>  8 am    ecod        15.7  11.7  15.7  17.0  17.4 oddity_filter_SwlKL
#>  9 gear  ecod        15.7  11.7  15.7  17.0  17.4 oddity_filter_SwlKL
#> 10 carb  ecod        15.7  11.7  15.7  17.0  17.4 oddity_filter_SwlKL

# Training rows without the outliers
nrow(bake(prepped, new_data = NULL))
#> [1] 32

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
