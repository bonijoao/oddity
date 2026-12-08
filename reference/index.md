# Package index

## Package

The oddity package.

- [`oddity`](https://bonijoao.github.io/oddity/reference/oddity-package.md)
  [`oddity-package`](https://bonijoao.github.io/oddity/reference/oddity-package.md)
  : oddity: Parameter-Free Outlier Detection with Empirical
  Distributions

## Detectors

Fit an outlier detector.

- [`ecod()`](https://bonijoao.github.io/oddity/reference/ecod.md) : ECOD
  outlier detection
- [`copod()`](https://bonijoao.github.io/oddity/reference/copod.md) :
  COPOD outlier detection

## Prediction

Score new data and label outliers.

- [`predict(`*`<oddity_fit>`*`)`](https://bonijoao.github.io/oddity/reference/predict.oddity_fit.md)
  : Outlier scores and labels for new data

## Tidy methods

Augment data with scores, summarise a fit and print it.

- [`augment(`*`<oddity_fit>`*`)`](https://bonijoao.github.io/oddity/reference/augment.oddity_fit.md)
  : Augment data with outlier scores and labels
- [`tidy(`*`<oddity_ecod>`*`)`](https://bonijoao.github.io/oddity/reference/tidy.oddity_ecod.md)
  [`tidy(`*`<oddity_copod>`*`)`](https://bonijoao.github.io/oddity/reference/tidy.oddity_ecod.md)
  : Summarise the columns of a fitted detector
- [`print(`*`<oddity_fit>`*`)`](https://bonijoao.github.io/oddity/reference/print.oddity_fit.md)
  : Print a fitted detector
- [`reexports`](https://bonijoao.github.io/oddity/reference/reexports.md)
  [`augment`](https://bonijoao.github.io/oddity/reference/reexports.md)
  [`tidy`](https://bonijoao.github.io/oddity/reference/reexports.md) :
  Objects exported from other packages

## recipes steps

Score or filter outliers inside a ‘recipes’ preprocessing pipeline.

- [`step_oddity_score()`](https://bonijoao.github.io/oddity/reference/step_oddity_score.md)
  : Outlier score step
- [`step_oddity_filter()`](https://bonijoao.github.io/oddity/reference/step_oddity_filter.md)
  : Outlier filter step
