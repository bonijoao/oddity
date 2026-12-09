# oddity 0.0.0.9000

First version (development).

* `ecod()` and `copod()` fit Empirical-Cumulative-distribution-based Outlier
  Detection (ECOD, Li et al. 2022) and Copula-Based Outlier Detection
  (COPOD, Li et al. 2020) to a numeric matrix, a data frame or a formula.
  Both are implemented in R, without Python; their training scores,
  thresholds and labels reproduce those of 'PyOD'. `contamination` only sets
  the threshold.

* `predict()` returns outlier scores (`type = "score"`) or labels
  (`type = "class"`, a factor with `"outlier"` as its first level, ready for
  'yardstick'). For new data, `reference = "train"` (the default) compares
  each row with the training data only, so a row gets the same score in any
  batch; `reference = "train+new"` reproduces the
  `decision_function()` of 'PyOD'.

* `augment()` adds `.score` and `.outlier` columns to new data, `tidy()`
  reports the skewness of each training column and the tail it uses, and
  `print()` summarises a fit.

* `step_oddity_score()` adds the outlier score as a new column of a
  'recipes' pipeline, and `step_oddity_filter()` removes outlying rows from
  the training data, with a threshold set by `contamination` or given
  directly, and keeps every row of new data by default.

* Two vignettes: `vignette("oddity")` (getting started) and
  `vignette("recipes")` (outlier scores and filtering with 'recipes').
