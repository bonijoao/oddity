# Getting started with oddity

## Outlier detection without tuning

**oddity** implements two unsupervised outlier detectors for tabular
data, ECOD (*Li et al., 2022*) and COPOD (*Li et al., 2020*), in plain
R. Neither has a tuning parameter: no number of neighbours, no
bandwidth, no number of trees. Both rest on one simple idea.

Take one variable at a time. Its empirical cumulative distribution
function (ECDF) says, for any value, what proportion of the training
values lies at or below it (the left tail probability) and at or above
it (the right tail probability). A value deep in a tail has a tiny tail
probability, and its negative logarithm is large. The skewness of the
variable says in which tail outliers are expected: the left one for
negative skewness, the right one for positive, and both when it is zero.
Each variable then contributes a measure of how extreme the value is,
and the outlier score of a row is the sum of these contributions over
the variables. Higher scores are more outlying.

ECOD and COPOD differ only in how the left, right and skewness-guided
tail measures of a variable are combined into its contribution, so they
usually rank rows alike. Their scores, thresholds and labels reproduce
those of the Python library PyOD.

## A first fit

We simulate 300 points in two dimensions: 285 from a standard normal
distribution and 15 planted outliers on a ring far from the centre.

``` r

library(oddity)

set.seed(2026)
n_in <- 285
n_out <- 15
angle <- runif(n_out, 0, 2 * pi)
radius <- runif(n_out, 3.5, 5)
sim <- data.frame(
  x1 = c(rnorm(n_in), radius * cos(angle)),
  x2 = c(rnorm(n_in), radius * sin(angle))
)
truth <- factor(rep(c("inlier", "outlier"), c(n_in, n_out)),
                levels = c("outlier", "inlier"))
```

[`ecod()`](https://bonijoao.github.io/oddity/reference/ecod.md) takes a
numeric matrix, a data frame or a formula. We expect about 5% of
outliers, so we say so with `contamination`.

``` r

fit <- ecod(~ x1 + x2, data = sim, contamination = 0.05)
fit
#> <oddity_fit: ECOD>
#> n: 300, p: 2
#> contamination: 0.05
#> threshold: 6.32
#> training outliers: 15
```

[`predict()`](https://rdrr.io/r/stats/predict.html) without new data
returns the score of every training row, and with `type = "class"` its
label.

``` r

label <- predict(fit, type = "class")
cols <- ifelse(label == "outlier", "firebrick", "grey60")
plot(sim$x1, sim$x2, pch = 19, col = cols, asp = 1,
     xlab = "x1", ylab = "x2", main = "ECOD labels")
points(sim$x1[truth == "outlier"], sim$x2[truth == "outlier"], cex = 1.8)
legend("topleft", c("labelled outlier", "labelled inlier", "planted outlier"),
       pch = c(19, 19, 1), col = c("firebrick", "grey60", "black"),
       pt.cex = c(1, 1, 1.8), bty = "n")
```

![Scatter plot of the simulated data. Points labelled as outliers are
drawn in red, inliers in grey, and the planted outliers are
circled.](oddity_files/figure-html/plot-data-1.png)

Most planted outliers are caught. ECOD looks at each variable on its own
and adds up the contributions, so a point that is fairly extreme in both
variables can outscore one that is far out in a single variable: the
planted outliers that are missed are extreme mainly in one variable, and
a few inliers out in a diagonal direction are flagged instead.

## Scores, threshold and `contamination`

The score does not depend on `contamination`. That argument only sets
the threshold: the `1 - contamination` quantile of the training scores.
A row is labelled `"outlier"` when its score is strictly above it, so
about a `contamination` share of the training rows ends up as outliers.

``` r

hist(predict(fit), breaks = 40, col = "grey80", border = "white",
     xlab = "ECOD score", main = "Training scores")
abline(v = fit$threshold, lty = 2, col = "firebrick", lwd = 2)
```

![Histogram of the training scores, with a dashed vertical line at the
threshold; a small group of scores lies to its
right.](oddity_files/figure-html/scores-1.png)

``` r

table(predict(fit, type = "class"))
#> 
#> outlier  inlier 
#>      15     285
```

Choosing `contamination` is choosing how many rows you want to look at,
not fitting a model: changing it moves the dashed line and leaves the
scores alone.

``` r

fit_10 <- ecod(~ x1 + x2, data = sim, contamination = 0.1)
fit_10$threshold
#> [1] 5.244551
identical(predict(fit_10), predict(fit))
#> [1] TRUE
table(predict(fit_10, type = "class"))
#> 
#> outlier  inlier 
#>      30     270
```

It must lie in (0, 0.5\]. Use your best guess of the outlier rate, or
the number of cases you can afford to inspect. When no labels are needed
at all, rank the rows by score and work down the list.

## Which tail each variable uses

[`tidy()`](https://generics.r-lib.org/reference/tidy.html) lists the
skewness of each training variable and the tail that the detector uses
for it.

``` r

tidy(fit)
#> # A tibble: 2 × 3
#>   variable skewness tail 
#>   <chr>       <dbl> <chr>
#> 1 x1       -0.114   left 
#> 2 x2       -0.00914 left
```

Both variables are nearly symmetric here, so their skewness is small and
its sign, and with it the tail, owes much to chance. The tail matters
differently for the two detectors. In ECOD, a variable contributes the
largest of its left, right and skewness-guided tail measures, so a value
far out in either tail is caught. In COPOD, it contributes the larger of
the skewness-guided measure and the average of the left and right
measures, so a value far out in the tail opposite to the skewness counts
only about half as much.

COPOD is used in the same way:

``` r

fit_copod <- copod(~ x1 + x2, data = sim, contamination = 0.05)
fit_copod
#> <oddity_fit: COPOD>
#> n: 300, p: 2
#> contamination: 0.05
#> threshold: 4.747
#> training outliers: 15
cor(predict(fit), predict(fit_copod), method = "spearman")
#> [1] 0.8349229
```

## Scoring new data

[`predict()`](https://rdrr.io/r/stats/predict.html) scores new rows. By
default (`reference = "train"`) each new row is compared with the
training data only. Its tail probability in a variable is
`(count + 1) / (n + 1)`, where `count` is the number of training values
at or beyond it and `n` the number of training rows: the `+ 1` counts
the row itself, as if it had arrived alone. Unlike PyOD scoring that
single row, the skewness, and so the tail used for each variable, stays
that of the training data: one extreme new row cannot flip it. A row
therefore gets the same score whether it is scored alone, in a batch or
repeated, so the scores of different batches are comparable. This is
what a preprocessing step needs, and the recipes steps of the package
use it.

``` r

new <- data.frame(x1 = c(0, 3, 6, 60), x2 = 0)
predict(fit, new)
#> [1] 1.541811 5.440411 6.539023 6.539023
predict(fit, new[4:1, ])
#> [1] 6.539023 6.539023 5.440411 1.541811
```

The last two rows get the same score. The method is rank-based, so any
value beyond the training range of a variable gets the smallest possible
tail probability, `1 / (n + 1)`, however far out it lies: scores stop
growing outside the training range, and stay finite.

With `reference = "train+new"`, the ECDFs and the skewness are
recomputed on the training rows plus all new rows, which is what PyOD’s
`decision_function()` does. The score of a row then depends on the other
rows in the batch.

``` r

predict(fit, new, reference = "train+new")
#> [1] 1.539003 4.926778 5.843068 6.536216
```

One consequence of the default is worth seeing. `predict(fit)` returns
the training scores, which are the ones that match PyOD. Passing the
training data as new data gives slightly different values, because each
training row is then counted twice: once in the training data and once
as the new row.

``` r

head(predict(fit))
#> [1] 3.073093 2.235134 2.374081 3.186893 2.889372 2.476938
head(predict(fit, sim))
#> [1] 3.043210 2.221230 2.357498 3.160993 2.867857 2.460322
```

[`augment()`](https://generics.r-lib.org/reference/augment.html) returns
new data with the score (`.score`) and the label (`.outlier`) of every
row, scored with `reference = "train"`, like `predict(fit, sim)` above:

``` r

augment(fit, new)
#> # A tibble: 4 × 4
#>      x1    x2 .score .outlier
#>   <dbl> <dbl>  <dbl> <fct>   
#> 1     0     0   1.54 inlier  
#> 2     3     0   5.44 inlier  
#> 3     6     0   6.54 outlier 
#> 4    60     0   6.54 outlier
```

## Evaluation with yardstick

When the true labels are known, as in a simulation, the labels can be
checked with [yardstick](https://yardstick.tidymodels.org/). The labels
are a factor with levels `c("outlier", "inlier")`. `"outlier"` comes
first, and yardstick treats the first level as the event by default, so
its metrics need no extra arguments.

``` r

estimate <- predict(fit, type = "class")
levels(estimate)
#> [1] "outlier" "inlier"

yardstick::sens_vec(truth, estimate)
#> [1] 0.7333333
yardstick::precision_vec(truth, estimate)
#> [1] 0.7333333
yardstick::conf_mat(data.frame(truth, estimate), truth, estimate)
#>           Truth
#> Prediction outlier inlier
#>    outlier      11      4
#>    inlier        4    281
```

## Common errors

Every column must be numeric. Factors and character columns have to be
turned into numbers first:

``` r

with_group <- sim
with_group$group <- rep(c("a", "b", "c"), length.out = nrow(sim))
ecod(with_group)
#> Error in `ecod()`:
#> ! `x` must contain only numeric columns.
#> ✖ Non-numeric column: `group` <character>.
#> ℹ Convert categorical and logical columns to numbers first, for example with `recipes::step_dummy()`.
```

Missing values are not allowed either; impute or remove them before
fitting:

``` r

with_na <- sim
with_na$x1[c(3, 7)] <- NA
ecod(with_na)
#> Error in `ecod()`:
#> ! `x` must not contain missing values (`NA` or `NaN`).
#> ✖ 2 rows have missing values in column `x1`.
#> ℹ Impute or remove them first, for example with `recipes::step_impute_median()` or `stats::na.omit()`.
```

## Next steps

To score or filter outliers inside a preprocessing pipeline, see
[`vignette("recipes", package = "oddity")`](https://bonijoao.github.io/oddity/articles/recipes.md).

## References

Li, Z., Zhao, Y., Botta, N., Ionescu, C. and Hu, X. (2020). COPOD:
Copula-based outlier detection. In *2020 IEEE International Conference
on Data Mining (ICDM)*, 1118–1123.
<https://doi.org/10.1109/ICDM50108.2020.00135>

Li, Z., Zhao, Y., Hu, X., Botta, N., Ionescu, C. and Chen, G. H. (2022).
ECOD: Unsupervised outlier detection using empirical cumulative
distribution functions. *IEEE Transactions on Knowledge and Data
Engineering*. <https://doi.org/10.1109/TKDE.2022.3159580>
