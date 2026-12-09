# Outlier scores and labels for new data

Scores new rows with a fitted detector, or returns the training scores.

## Usage

``` r
# S3 method for class 'oddity_fit'
predict(
  object,
  new_data = NULL,
  type = c("score", "class"),
  reference = c("train", "train+new"),
  ...
)
```

## Arguments

- object:

  A fitted detector, such as the output of
  [`ecod()`](https://bonijoao.github.io/oddity/reference/ecod.md) or
  [`copod()`](https://bonijoao.github.io/oddity/reference/copod.md).

- new_data:

  A numeric matrix, data frame or tibble with the columns used in the
  fit, or `NULL` for the training scores.

- type:

  `"score"` for outlier scores or `"class"` for labels.

- reference:

  `"train"` to score each row against the training data only, or
  `"train+new"` to score against the training data plus all rows of
  `new_data`, as 'PyOD' does. Ignored when `new_data` is `NULL`.

- ...:

  Not used; must be empty.

## Value

With `type = "score"`, a numeric vector with one score per row; higher
scores are more outlying. With `type = "class"`, a factor with levels
`c("outlier", "inlier")`. `"outlier"` is the first level because it is
the event of interest and 'yardstick' treats the first level as the
event by default, so metrics such as
[`yardstick::sens_vec()`](https://yardstick.tidymodels.org/reference/sens.html)
work without extra arguments.

## Details

With `reference = "train"` (the default), each new row is compared with
the training data only: its tail probabilities in each column are
`(count + 1) / (n + 1)`, where `count` is the number of training values
at or beyond it and `n` the number of training rows, and the tail chosen
for each column follows the skewness of the training data. These are the
tail probabilities 'PyOD' would compute for the row scored on its own,
except that the skewness, and so the tail used, stays that of the
training data (adding a single extreme row can flip the sign of the
skewness 'PyOD' recomputes). The score is analogous to a conformal
p-value. A row gets the same score alone, in a batch or repeated, so the
scores of different batches are comparable.

Because the method is rank-based, scores saturate outside the training
range: every value below the training minimum of a column gets the same
tail probability, `1 / (n + 1)`, however far below it lies (and likewise
above the maximum). Scores therefore stay finite.

`predict(fit)` returns the training scores, which match those of 'PyOD'.
`predict(fit, training_data)` gives different values: there, each
training row is counted twice, once in the training data and once as the
new row.

With `reference = "train+new"`, the empirical distributions and the
skewness are recomputed on the training rows plus all rows of
`new_data`, which reproduces the `decision_function()` of 'PyOD'. The
score of a row then depends on the other rows of the batch.

Labels compare each score with `object$threshold`, the
`1 - contamination` quantile of the training scores: a row is an
`"outlier"` when its score is strictly greater than the threshold.

Columns of `new_data` are matched to the training columns as follows.
For a fit made with a formula, the columns are rebuilt from the formula
terms, so `new_data` needs the variables they use. Otherwise, columns
are selected by name, in any order, and extra columns are ignored; an
unnamed matrix is used by position and must have as many columns as the
training data.

## Examples

``` r
fit <- ecod(iris[1:4], contamination = 0.05)

# Training scores and labels
head(predict(fit))
#> [1] 6.405679 5.828244 7.695038 6.503346 6.927952 6.557136
table(predict(fit, type = "class"))
#> 
#> outlier  inlier 
#>       8     142 

# New rows: columns are matched by name
new <- data.frame(Petal.Width = c(0.2, 4), Petal.Length = c(1.4, 9),
                  Sepal.Width = c(3.5, 1), Sepal.Length = c(5.1, 12))
predict(fit, new)
#> [1]  6.299129 20.069119
predict(fit, new, type = "class")
#> [1] inlier  outlier
#> Levels: outlier inlier

# Scores as 'PyOD' decision_function() computes them
predict(fit, new, reference = "train+new")
#> [1]  6.325532 20.095522
```
