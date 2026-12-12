# Reading the results

<!-- Source: man/predict.oddity_fit.Rd, man/augment.oddity_fit.Rd, man/tidy.oddity_ecod.Rd, vignettes/oddity.Rmd -->

## What a score says

- Higher is more outlying. It is a sum of negative logs of tail
  probabilities, not a probability, and the columns are not independent, so do not turn it into a
  p-value.
- In an `ecod()` fit of `n` rows, a column adds at most `log(n)` to the score,
  reached by a smallest or largest value that is not tied. A total near `p * log(n)` means extreme
  everywhere; a total near `log(n)` can be one extreme column and
  ordinary values elsewhere.
- Scores grow with the number of columns and of rows. Compare them only within
  one fit.

```r
library(oddity)
set.seed(5)
near <- data.frame(v = c(rnorm(99), 5))
far <- near
far$v[100] <- 5000
stopifnot(
  identical(predict(ecod(near)), predict(ecod(far))),    # distance is invisible
  all.equal(predict(ecod(near))[100], log(100))
)
```

## Which columns made a row odd

```r
fit <- ecod(iris[1:4], contamination = 0.05)
by_column <- vapply(
  fit$feature_names, function(v) predict(ecod(iris[v])), numeric(nrow(iris))
)
stopifnot(all.equal(unname(rowSums(by_column)), predict(fit)))
worst <- which.max(predict(fit))
sort(by_column[worst, ], decreasing = TRUE)
iris[worst, ]
```

For new rows, use `predict(ecod(iris[v]), new_data)` in the same way. With
`copod()` fits, use `copod()` for the single columns.

Then say it in the units of the data, with the side: "petal width 2.5, the
largest of the 150 flowers". `tidy(fit)` gives `skewness` and `tail` per column.
For `ecod()` the tail changes nothing unless the skewness is exactly 0; do not
tell the user that ECOD looked at that side only.

## Training rows and new rows

| Rows | Call | Tail probability |
|---|---|---|
| Those of the fit | `predict(fit)` | `count / n`, equal to PyOD |
| Others | `predict(fit, new_data)` | `(count + 1) / (n + 1)`, batch-free |
| Others, as PyOD does | `predict(fit, new_data, reference = "train+new")` | refitted on training and new rows together |

Use the default for new data. With `"train+new"` the score of a row depends on
the rest of the batch, and one extreme row can flip the skewness of a column; use
it only to reproduce the `decision_function()` of PyOD.

Training rows passed as new data score lower, and since the threshold comes from
`predict(fit)`, fewer are labelled:

```r
set.seed(1)
small <- as.data.frame(matrix(rnorm(160), 20))
f <- ecod(small, contamination = 0.1)
as_training <- sum(predict(f, type = "class") == "outlier")
as_new <- sum(augment(f, small)$.outlier == "outlier")
c(as_training = as_training, as_new = as_new)
stopifnot(as_training == 2, as_new < as_training)
```

So to put labels next to training rows:

```r
labelled <- iris
labelled$score <- predict(fit)
labelled$label <- predict(fit, type = "class")
head(labelled[order(-labelled$score), ])
```

`augment(fit, new_data)` does this for other rows, in columns `.score` and
`.outlier`. New values beyond the training range all get the same, largest
contribution. If new rows are often beyond it, the data have shifted: refit.

A column that was constant in training adds 0 to the training scores. In new
data any other value adds `log(n + 1)`, the most a column can add:

```r
# warning expected: oddity_warning_constant_column
constant <- ecod(data.frame(a = c(1, 2, 3, 5, 9), k = 1))
stopifnot(all.equal(
  diff(predict(constant, data.frame(a = 3, k = c(1, 2)))), log(5 + 1)
))
```

That is useful for "this never varies" checks, but decides the label of the row
by itself.

## Evaluating against known labels

Labels are a factor with levels `c("outlier", "inlier")`. yardstick takes the
first level as the event, which is `"outlier"`, so leave `event_level` at its
default `"first"`. Give the truth the same levels in the same order.

```r
suppressPackageStartupMessages(library(yardstick))
set.seed(8)
known <- data.frame(
  a = c(rnorm(190), rnorm(10, 4)), b = c(rnorm(190), rnorm(10, -4))
)
truth <- factor(rep(c("inlier", "outlier"), c(190, 10)), levels = c("outlier", "inlier"))
f <- ecod(known, contamination = 0.05)
estimate <- predict(f, type = "class")
stopifnot(identical(levels(estimate), levels(truth)))
c(
  sensitivity = sens_vec(truth, estimate), precision = precision_vec(truth, estimate),
  pr_auc = pr_auc_vec(truth, predict(f)), roc_auc = roc_auc_vec(truth, predict(f))
)
stopifnot(roc_auc_vec(truth, predict(f)) > 0.9)
```

Use the scores (`pr_auc_vec()`, `roc_auc_vec()`) to judge the detector, and the
labels to judge the cut-off. Accuracy says nothing with 5% of outliers.
If `contamination` was set from the labels, say so.
