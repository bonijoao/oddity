# Summarise the columns of a fitted detector

Reports, for each training column, its skewness and the tail of the
empirical distribution that the detector uses for it in the skewness-
corrected score.

## Usage

``` r
# S3 method for class 'oddity_ecod'
tidy(x, ...)

# S3 method for class 'oddity_copod'
tidy(x, ...)
```

## Arguments

- x:

  A fitted detector, such as the output of
  [`ecod()`](https://bonijoao.github.io/oddity/reference/ecod.md) or
  [`copod()`](https://bonijoao.github.io/oddity/reference/copod.md).

- ...:

  Not used; must be empty.

## Value

A tibble with one row per training column and columns `variable` (column
name), `skewness` (biased sample skewness of the training column; 0 for
a constant column) and `tail`: `"left"` for negative skewness, `"right"`
for positive and `"both"` for zero.

## Examples

``` r
tidy(ecod(iris[1:4]))
#> # A tibble: 4 × 3
#>   variable     skewness tail 
#>   <chr>           <dbl> <chr>
#> 1 Sepal.Length    0.312 right
#> 2 Sepal.Width     0.316 right
#> 3 Petal.Length   -0.272 left 
#> 4 Petal.Width    -0.102 left 
```
