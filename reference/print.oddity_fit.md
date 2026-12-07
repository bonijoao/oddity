# Print a fitted detector

Print a fitted detector

## Usage

``` r
# S3 method for class 'oddity_fit'
print(x, ...)
```

## Arguments

- x:

  A fitted detector, such as the output of
  [`ecod()`](https://bonijoao.github.io/oddity/reference/ecod.md) or
  [`copod()`](https://bonijoao.github.io/oddity/reference/copod.md).

- ...:

  Not used.

## Value

`x`, invisibly.

## Examples

``` r
ecod(iris[1:4])
#> <oddity_fit: ECOD>
#> n: 150, p: 4
#> contamination: 0.1
#> threshold: 8.721
#> training outliers: 15
```
