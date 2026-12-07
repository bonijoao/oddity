# Augment data with outlier scores and labels

Scores the rows of `new_data` with a fitted detector and returns them,
with all their columns, next to the score and the label.

## Usage

``` r
# S3 method for class 'oddity_fit'
augment(x, new_data, ...)
```

## Arguments

- x:

  A fitted detector, such as the output of
  [`ecod()`](https://bonijoao.github.io/oddity/reference/ecod.md) or
  [`copod()`](https://bonijoao.github.io/oddity/reference/copod.md).

- new_data:

  A numeric matrix, data frame or tibble with the columns used in the
  fit. Required. Extra columns are kept in the output.

- ...:

  Not used; must be empty.

## Value

A tibble with the rows and columns of `new_data`, in their original
order, plus `.score` (outlier score; higher is more outlying) and
`.outlier`, a factor with levels `c("outlier", "inlier")`.

## Details

Scores use `reference = "train"` (see
[`predict.oddity_fit()`](https://bonijoao.github.io/oddity/reference/predict.oddity_fit.md)):
each row is compared with the training data only. To augment the
training data itself pass it as `new_data`; note that these scores
differ from `predict(x)`, since each training row is then also counted
as a new row.

## Examples

``` r
fit <- ecod(iris[1:4], contamination = 0.05)
augment(fit, iris)
#> # A tibble: 150 × 7
#>    Sepal.Length Sepal.Width Petal.Length Petal.Width Species .score .outlier
#>           <dbl>       <dbl>        <dbl>       <dbl> <fct>    <dbl> <fct>   
#>  1          5.1         3.5          1.4         0.2 setosa    6.30 inlier  
#>  2          4.9         3            1.4         0.2 setosa    5.73 inlier  
#>  3          4.7         3.2          1.3         0.2 setosa    7.50 inlier  
#>  4          4.6         3.1          1.5         0.2 setosa    6.35 inlier  
#>  5          5           3.6          1.4         0.2 setosa    6.80 inlier  
#>  6          5.4         3.9          1.7         0.4 setosa    6.37 inlier  
#>  7          4.6         3.4          1.4         0.3 setosa    7.17 inlier  
#>  8          5           3.4          1.5         0.2 setosa    5.74 inlier  
#>  9          4.4         2.9          1.4         0.2 setosa    7.63 inlier  
#> 10          4.9         3.1          1.5         0.1 setosa    7.28 inlier  
#> # ℹ 140 more rows
```
