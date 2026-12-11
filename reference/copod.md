# COPOD outlier detection

Fits Copula-Based Outlier Detection (COPOD) to tabular data. COPOD has
no tuning parameters: it scores each row by how small its tail
probabilities are under the empirical copula of the columns.

## Usage

``` r
copod(x, ...)

# Default S3 method
copod(x, ...)

# S3 method for class 'data.frame'
copod(x, contamination = 0.1, ...)

# S3 method for class 'matrix'
copod(x, contamination = 0.1, ...)

# S3 method for class 'formula'
copod(formula, data, contamination = 0.1, ...)
```

## Arguments

- x:

  A numeric matrix, a data frame or a tibble. All columns must be
  numeric (double or integer), finite and without missing values.

- ...:

  Not used; must be empty.

- contamination:

  Expected proportion of outliers in the training data, a number in (0,
  0.5\]. It only sets the threshold, not the scores.

- formula:

  A formula without a response, such as `~ a + b`, `~ .` or
  `~ log(a) + b`, evaluated in `data`. Use `-` to drop variables, as in
  `~ . - id`. Each term becomes one column; interactions (`a:b`,
  `a * b`) and offsets are not supported.

- data:

  A data frame or tibble.

## Value

An object of class `c("oddity_copod", "oddity_fit")`: a list with
elements

- `method`: `"copod"`.

- `call`: the matched call.

- `feature_names`: the names of the columns used.

- `n_train`: the number of training rows.

- `terms`: the terms of the formula (`NULL` without a formula).

- `data_vars`: the variables of the formula taken from `data`, which new
  data must have (`NULL` without a formula).

- `state`: what the method keeps from the training data (the sorted
  columns, their skewness and the training matrix).

- `train_scores`: the outlier score of each training row.

- `contamination`: as supplied.

- `threshold`: the score above which a row is an outlier.

New rows are scored with
[predict()](https://bonijoao.github.io/oddity/reference/predict.oddity_fit.md).

## Details

For each column, COPOD estimates the left and right tail probabilities
of every value with the empirical cumulative distribution function
(ECDF): the proportion of training values at or below it, and at or
above it. Their negative logarithms are the left and right tail
measures, which, summed over the columns, are the negative log empirical
copula of the row in each direction. The sign of the column's skewness
picks the tail that is expected to hold outliers (left for negative
skewness, right for positive, both when it is zero). Each cell
contributes the larger of that skewness-guided tail measure and the
average of the left and right tail measures, and the outlier score of a
row is the sum over the columns (Li et al. 2020). Higher scores are more
outlying.

The threshold is the `1 - contamination` quantile of the training
scores; training rows with a score strictly above it are the expected
outliers. Scores, threshold and labels reproduce those of the Python
library 'PyOD'.

COPOD and
[`ecod()`](https://bonijoao.github.io/oddity/reference/ecod.md) share
all of this except the per-column combination: in 'PyOD' the two differ
only in that line, so they usually rank rows alike.

Constant columns raise a warning of class
`oddity_warning_constant_column` and contribute 0 to every training
score. In new data scored with the default `reference = "train"`, a
different value in such a column contributes `log(n + 1)`, the largest
possible amount (`n` is the number of training rows), since the value
was never seen in training; the training value contributes 0.

## References

Li, Z., Zhao, Y., Botta, N., Ionescu, C. and Hu, X. (2020). COPOD:
Copula-based outlier detection. In *2020 IEEE International Conference
on Data Mining (ICDM)*, 1118–1123.
[doi:10.1109/ICDM50108.2020.00135](https://doi.org/10.1109/ICDM50108.2020.00135)

## Examples

``` r
fit <- copod(iris[1:4])
head(fit$train_scores)
#> [1] 5.877123 4.867966 6.419606 5.113591 6.234805 6.210562
fit$threshold
#> [1] 6.927783
which(fit$train_scores > fit$threshold)
#>  [1]  14  15  16  17  23  33  34  36  38  42 110 118 119 123 132

# The same fit through a formula
fit <- copod(~ Sepal.Length + Sepal.Width + log(Petal.Length), iris,
             contamination = 0.05)
fit$feature_names
#> [1] "Sepal.Length"      "Sepal.Width"       "log(Petal.Length)"

# New rows
new <- data.frame(Sepal.Length = c(5.1, 12), Sepal.Width = c(3.5, 1),
                  Petal.Length = c(1.4, 9))
predict(fit, new, type = "class")
#> [1] inlier  outlier
#> Levels: outlier inlier
```
