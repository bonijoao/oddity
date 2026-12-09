# Changelog

## oddity 0.0.0.9000

First version (development).

- [`ecod()`](https://bonijoao.github.io/oddity/reference/ecod.md) and
  [`copod()`](https://bonijoao.github.io/oddity/reference/copod.md) fit
  Empirical-Cumulative-distribution-based Outlier Detection (ECOD, Li et
  al. 2022) and Copula-Based Outlier Detection (COPOD, Li et al. 2020)
  to a numeric matrix, a data frame or a formula. Both are implemented
  in R, without Python; their training scores, thresholds and labels
  reproduce those of ‘PyOD’. `contamination` only sets the threshold.

- [`predict()`](https://rdrr.io/r/stats/predict.html) returns outlier
  scores (`type = "score"`) or labels (`type = "class"`, a factor with
  `"outlier"` as its first level, ready for ‘yardstick’). For new data,
  `reference = "train"` (the default) compares each row with the
  training data only, so a row gets the same score in any batch;
  `reference = "train+new"` reproduces the `decision_function()` of
  ‘PyOD’.

- [`augment()`](https://generics.r-lib.org/reference/augment.html) adds
  `.score` and `.outlier` columns to new data,
  [`tidy()`](https://generics.r-lib.org/reference/tidy.html) reports the
  skewness of each training column and the tail it uses, and
  [`print()`](https://rdrr.io/r/base/print.html) summarises a fit.

- [`step_oddity_score()`](https://bonijoao.github.io/oddity/reference/step_oddity_score.md)
  adds the outlier score as a new column of a ‘recipes’ pipeline, and
  [`step_oddity_filter()`](https://bonijoao.github.io/oddity/reference/step_oddity_filter.md)
  removes outlying rows from the training data, with a threshold set by
  `contamination` or given directly, and keeps every row of new data by
  default.

- Two vignettes:
  [`vignette("oddity")`](https://bonijoao.github.io/oddity/articles/oddity.md)
  (getting started) and
  [`vignette("recipes")`](https://bonijoao.github.io/oddity/articles/recipes.md)
  (outlier scores and filtering with ‘recipes’).
