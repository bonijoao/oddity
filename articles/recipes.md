# Outlier scores and filtering with recipes

**oddity** provides two [recipes](https://recipes.tidymodels.org/)
steps:

- [`step_oddity_score()`](https://bonijoao.github.io/oddity/reference/step_oddity_score.md)
  adds the outlier score of each row as a new column, which a model can
  use as a predictor;
- [`step_oddity_filter()`](https://bonijoao.github.io/oddity/reference/step_oddity_filter.md)
  removes the outlying rows of the training data.

Both fit ECOD (the default) or COPOD to the selected columns when the
recipe is prepared, and score rows against that fit when it is baked.
This vignette assumes you know the basics of the package, covered in
[`vignette("oddity")`](https://bonijoao.github.io/oddity/articles/oddity.md),
and of recipes.

The code needs the recipes package and, for the workflow examples,
workflows and parsnip. If they are not installed, the code below is
shown but not run.

## Data

We simulate a regression problem: three predictors and an outcome that
depends linearly on them. Six of the 300 training rows have values far
from the bulk in all three predictors, and an outcome that does not
follow the linear relation.

``` r

library(oddity)
library(recipes)

set.seed(1)
make_data <- function(n) {
  x1 <- rnorm(n)
  x2 <- rnorm(n)
  x3 <- runif(n)
  data.frame(x1, x2, x3, y = 1 + 2 * x1 - x2 + x3 + rnorm(n, sd = 0.5))
}
train <- make_data(300)
odd <- 295:300
train$x1[odd] <- rnorm(6, mean = 4, sd = 0.5)
train$x2[odd] <- rnorm(6, mean = -4, sd = 0.5)
train$x3[odd] <- runif(6, 1.2, 1.5)
train$y[odd] <- rnorm(6, mean = -10)
test <- make_data(50)
```

## An outlier score as a feature

[`step_oddity_score()`](https://bonijoao.github.io/oddity/reference/step_oddity_score.md)
takes the columns to score with the usual recipes selectors. Here the
detector sees the three predictors, and the new column gets the role
`"predictor"`.

``` r

rec_score <- recipe(y ~ ., data = train) |>
  step_oddity_score(all_numeric_predictors())
rec_score
#> 
#> ── Recipe ──────────────────────────────────────────────────────────────────────
#> 
#> ── Inputs
#> Number of variables by role
#> outcome:   1
#> predictor: 3
#> 
#> ── Operations
#> • Outlier scores (ECOD) for: all_numeric_predictors()
```

After [`prep()`](https://recipes.tidymodels.org/reference/prep.html),
[`bake()`](https://recipes.tidymodels.org/reference/bake.html) returns
the data plus the score, in a column named after the method,
`.oddity_ecod`. Higher scores are more outlying.

``` r

prepped_score <- prep(rec_score)
baked <- bake(prepped_score, new_data = NULL)
head(baked)
#> # A tibble: 6 × 5
#>       x1     x2    x3       y .oddity_ecod
#>    <dbl>  <dbl> <dbl>   <dbl>        <dbl>
#> 1 -0.626  0.894 0.367 -1.51           4.05
#> 2  0.184 -1.05  0.741  2.73           3.89
#> 3 -0.836  1.97  0.934 -2.33           7.83
#> 4  1.60  -0.384 0.673  5.58           4.59
#> 5  0.330  1.65  0.701  0.0608         5.08
#> 6 -0.820  1.51  0.848 -2.32           6.12
```

The planted rows have the highest scores of the training data:

``` r

top <- head(order(baked$.oddity_ecod, decreasing = TRUE), length(odd))
top
#> [1] 299 296 295 298 300 297
setequal(top, odd)
#> [1] TRUE
```

Inside a workflow, the step is prepared on the training data when the
workflow is fitted, and applied to new data when it predicts. The score
then enters the linear model like any other predictor.

``` r

library(workflows)
library(parsnip)

wf_score <- workflow(rec_score, linear_reg())
fit_score <- fit(wf_score, data = train)
coef(extract_fit_engine(fit_score))
#>  (Intercept)           x1           x2           x3 .oddity_ecod 
#>    5.8292453    0.9820337   -0.2126452   -1.4190687   -0.8084677
predict(fit_score, new_data = head(test))
#> # A tibble: 6 × 1
#>    .pred
#>    <dbl>
#> 1  1.49 
#> 2  0.398
#> 3  2.63 
#> 4  0.392
#> 5 -1.48 
#> 6 -1.01
```

Whether the score helps a model depends on the problem. Here it does not
rescue the linear model: one linear term in the score cannot absorb the
planted rows, and the coefficients of `x1`, `x2` and `x3` stay far from
those of the simulation, `2`, `-1` and `1`. Removing the planted rows
from the training data, as in the next section, works better for this
model.

## Removing outlying training rows

[`step_oddity_filter()`](https://bonijoao.github.io/oddity/reference/step_oddity_filter.md)
fits the detector to the selected columns and removes the rows whose
score is above a threshold. With `contamination`, the threshold is the
`1 - contamination` quantile of the scores of the training rows, so
about that share of the training rows is removed.

``` r

rec_filter <- recipe(y ~ ., data = train) |>
  step_oddity_filter(all_numeric_predictors(), contamination = 0.05)
prepped_filter <- prep(rec_filter)
prepped_filter
#> 
#> ── Recipe ──────────────────────────────────────────────────────────────────────
#> 
#> ── Inputs
#> Number of variables by role
#> outcome:   1
#> predictor: 3
#> 
#> ── Training information
#> Training data contained 300 data points and no incomplete rows.
#> 
#> ── Operations
#> • Outlier filter (ECOD, contamination = 0.05) for: x1, x2, x3 | Trained
```

The training data as returned by `bake(new_data = NULL)`, or
[`juice()`](https://recipes.tidymodels.org/reference/juice.html), has
lost the outlying rows:

``` r

filtered <- bake(prepped_filter, new_data = NULL)
nrow(train)
#> [1] 300
nrow(filtered)
#> [1] 285
1 - nrow(filtered) / nrow(train)
#> [1] 0.05
```

Which rows were removed? The values of `x1` are all distinct, so they
identify the rows. All the planted ones are among the removed rows:

``` r

removed <- which(!train$x1 %in% filtered$x1)
removed
#>  [1]  24  61 185 195 206 226 231 232 257 295 296 297 298 299 300
all(odd %in% removed)
#> [1] TRUE
```

The step has `skip = TRUE` by default, so it is skipped when new data is
baked: every row of new data is kept, and a model gets a prediction for
each one.

``` r

nrow(test)
#> [1] 50
nrow(bake(prepped_filter, new_data = test))
#> [1] 50
```

The same holds inside a workflow. The model is fitted to the filtered
training rows, and [`predict()`](https://rdrr.io/r/stats/predict.html)
returns one prediction per row of new data.

``` r

fit_filter <- fit(workflow(rec_filter, linear_reg()), data = train)
coef(extract_fit_engine(fit_filter))
#> (Intercept)          x1          x2          x3 
#>   0.9557671   2.0037988  -0.9660327   1.0631596
nrow(predict(fit_filter, new_data = test))
#> [1] 50
```

The coefficients are now close to those of the simulation, `1`, `2`,
`-1` and `1`. Set `skip = FALSE` only if new data should be filtered
too, for instance to screen incoming data rather than to make
predictions.

## Choosing a threshold

`contamination` is the simplest way to set the cut-off, but you may
prefer a fixed score.
[`tidy()`](https://generics.r-lib.org/reference/tidy.html) of the
prepared step reports the threshold it uses and the 50%, 90%, 95% and
99% quantiles (`q50` to `q99`) of the training scores, on the scale the
step compares with the threshold.

``` r

filter_info <- tidy(prepped_filter, number = 1)
filter_info
#> # A tibble: 3 × 8
#>   terms method threshold   q50   q90   q95   q99 id                 
#>   <chr> <chr>      <dbl> <dbl> <dbl> <dbl> <dbl> <chr>              
#> 1 x1    ecod        7.85  4.60  6.99  7.85  13.1 oddity_filter_2ixPg
#> 2 x2    ecod        7.85  4.60  6.99  7.85  13.1 oddity_filter_2ixPg
#> 3 x3    ecod        7.85  4.60  6.99  7.85  13.1 oddity_filter_2ixPg
```

There is one row per selected column, all with the same values. The
`q95` column matches the threshold of `contamination = 0.05`. To remove
only the most extreme rows, pass a higher quantile, such as `q99`, as
`threshold`:

``` r

cutoff <- filter_info$q99[1]
rec_strict <- recipe(y ~ ., data = train) |>
  step_oddity_filter(all_numeric_predictors(), threshold = cutoff)
nrow(bake(prep(rec_strict), new_data = NULL))
#> [1] 297
```

This removes about 1% of the training rows, the most extreme ones. A
fixed threshold is a number on the score scale of this detector and
these columns. Scores grow with the number of columns, since each column
adds its contribution, so read the quantiles again when the selected
columns change.

## Why baked scores are comparable across batches

When the steps bake data, each row is scored with
`predict(fit, new_data, reference = "train")`: it is compared with the
training data only. Its tail probability in a column is
`(count + 1) / (n + 1)`, where `count` is the number of training values
at or beyond it and `n` the number of training rows, as if the row had
arrived alone; unlike PyOD scoring that single row, the skewness, and so
the tail used for each column, stays that of the training data. A row
therefore gets the same score in any batch.

``` r

all_rows <- bake(prepped_score, new_data = test)$.oddity_ecod
three_rows <- bake(prepped_score, new_data = test[1:3, ])$.oddity_ecod
all.equal(all_rows[1:3], three_rows)
#> [1] TRUE
```

This makes the score a deterministic function of the row, which is what
a preprocessing step needs: the feature a model sees for a row does not
depend on what else is in the batch, and the filter removes a row or
keeps it whatever its neighbours. With `reference = "train+new"`, as in
PyOD’s `decision_function()`, the scores of a batch would depend on all
of its rows.

The training rows are scored in the same way, so their baked scores are
a little lower than the training scores of the fitted detector,
`predict(fit)`, which match PyOD: in the recipe, each training row is
counted once in the training data and once as the row being scored.
Training rows and new rows are then on the same scale. This is why the
threshold of
[`step_oddity_filter()`](https://bonijoao.github.io/oddity/reference/step_oddity_filter.md)
is computed from these baked scores and is not `fit$threshold`.

``` r

fit <- ecod(train[c("x1", "x2", "x3")])
head(predict(fit))
#> [1] 4.080599 3.919725 8.014736 4.638367 5.154711 6.197860
head(baked$.oddity_ecod)
#> [1] 4.050366 3.890221 7.832549 4.585620 5.076660 6.123724
```

## References

Li, Z., Zhao, Y., Botta, N., Ionescu, C. and Hu, X. (2020). COPOD:
Copula-based outlier detection. In *2020 IEEE International Conference
on Data Mining (ICDM)*, 1118–1123.
<https://doi.org/10.1109/ICDM50108.2020.00135>

Li, Z., Zhao, Y., Hu, X., Botta, N., Ionescu, C. and Chen, G. H. (2022).
ECOD: Unsupervised outlier detection using empirical cumulative
distribution functions. *IEEE Transactions on Knowledge and Data
Engineering*. <https://doi.org/10.1109/TKDE.2022.3159580>
