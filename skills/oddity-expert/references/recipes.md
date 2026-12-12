# Inside recipes and tidymodels

<!-- Source: man/step_oddity_score.Rd, man/step_oddity_filter.Rd, vignettes/recipes.Rmd -->

| | `step_oddity_score()` | `step_oddity_filter()` |
|---|---|---|
| Does | adds a column, `.oddity_ecod` or `.oddity_copod` | removes rows |
| New data | adds the column too (`skip = FALSE`) | keeps every row (`skip = TRUE`) |
| Cut-off | none | `contamination` or `threshold`, one of them, required |
| Use when | being unusual may carry information | the training rows are contaminated and the model is sensitive to it |

Leave both values of `skip` as they are. A score step with `skip = TRUE` leaves
new data without a column the model needs. A filter with `skip = FALSE` drops
rows at prediction time, so some rows get no prediction. To deal with bad
rows in new data, flag them (see the end).

## Order

1. **Roles**: `update_role()` for identifiers, so that
   `all_numeric_predictors()` does not pick them.
2. **Impute** the columns the step uses. `NA` in them is an error.
3. **oddity step**, on named columns or `all_numeric_predictors()`. The outcome
   is not among them, and should not be: removing training rows because their
   outcome is extreme teaches the model that such cases do not exist.
4. **`step_dummy()`** after it, so that the dummies stay out of the selection.
   Put it before only if a rare level should count as odd.
5. **`step_normalize()`, `step_pca()`** after the filter, so the outliers do not
   affect means, variances and directions.

```r
suppressPackageStartupMessages({
  library(oddity)
  library(recipes)
  library(workflows)
  library(parsnip)
  library(yardstick)
})
set.seed(7)
n <- 500
homes <- data.frame(
  id = seq_len(n),
  area = rgamma(n, 9, scale = 12), rooms = 1 + rpois(n, 3),
  dist = rexp(n, 1 / 6), kind = factor(sample(c("flat", "house"), n, TRUE))
)
homes$price <- 60 + 2 * homes$area + 9 * homes$rooms - 4 * homes$dist +
  30 * (homes$kind == "house") + rnorm(n, sd = 14)
bad <- sample(n, 15)
homes$area[bad] <- homes$area[bad] * 10 + 300       # data entry errors
homes$rooms[bad] <- homes$rooms[bad] + 20
homes$dist[sample(n, 10)] <- NA
split <- rsample::initial_split(homes, prop = 0.75)
train <- rsample::training(split)
test <- rsample::testing(split)
```

## Choosing the cut-off on the training rows

Split first. Then look only at the training rows: which columns hold the
errors, and how many rows are involved. Score only those columns, since the
others add to the sum and push good rows above bad ones.

```r
rec_base <- recipe(price ~ ., data = train) |>
  update_role(id, new_role = "id") |>
  step_impute_median(all_numeric_predictors())
train_imputed <- bake(prep(rec_base), new_data = NULL)

look <- train_imputed[c("area", "rooms")]
tidy(copod(look))                                   # both have their long tail right
for (score in list(predict(ecod(look)), predict(copod(look)))) {
  rows <- head(order(score, decreasing = TRUE), 16)
  print(data.frame(score = round(score[rows], 1), look[rows, ])) # where do the errors stop?
}
top <- function(score) look$area[head(order(score, decreasing = TRUE), 10)]
stopifnot(all(top(predict(copod(look))) > 400))     # the 10 errors of the training rows
```

When the errors are all on the long side, as here, `method = "copod"` is the
better choice: ECOD also counts the smallest homes, and would remove them.

With a clear gap between the errors and the rest, take a `threshold` inside it,
read on the scale of the step: that of `predict(fit, train)`, whose quantiles
`tidy()` gives for the prepared step. `fit$threshold` is on another scale.
Without a gap, set `contamination` a little above the share of errors, and say
how many good rows go with them. The exact share is too tight: a fold or a
refit with more errors than the quota keeps some, and one is enough to bend a
slope.

```r
rec_filter <- rec_base |>
  step_oddity_filter(area, rooms, method = "copod", contamination = 0.04) |>
  step_dummy(all_nominal_predictors()) |>
  step_normalize(all_numeric_predictors())
prepped <- prep(rec_filter)
tidy(prepped, number = 2)[c("terms", "threshold", "q95", "q99")]

kept <- bake(prepped, new_data = NULL)
c(before = nrow(train), after = nrow(kept))
removed <- setdiff(train$id, kept$id)
train[train$id %in% removed, ]                      # show the user these rows
stopifnot(nrow(bake(prepped, new_data = test)) == nrow(test))
```

Judge the cut-off by the rows it removes, **not by a resampled error**. The
held-out folds contain the errors too, and the better the model, the worse it
predicts them, so the error can prefer the filter that does least. Here it picks
1%, which leaves most of the errors in the training data:

```r
workflow_for <- function(share) {
  rec <- rec_base |>
    step_oddity_filter(area, rooms, method = "copod", contamination = share) |>
    step_dummy(all_nominal_predictors())
  workflow(rec, linear_reg())
}
folds <- rsample::vfold_cv(train, v = 5)
mae_by_share <- vapply(c(0.01, 0.04), function(share) {
  res <- tune::fit_resamples(workflow_for(share), folds, metrics = metric_set(mae))
  tune::collect_metrics(res)$mean
}, numeric(1))
mae_by_share
stopifnot(which.min(mae_by_share) == 1)             # misleading
```

(`contamination = tune()` is refused; a loop like this one is the way to compare
values when the held-out rows are known to be clean.)

## Leakage

- Inside a workflow the detector, its threshold and the imputation are learned
  from the rows being fitted, again in every fold. Nothing more is needed.
- Filtering, or scoring, the whole table before `initial_split()` leaks.
- Never remove rows from the test set to improve a metric.

## Evaluation

Compare with the same model without the filter, on the same test rows. Give all
test rows first. If they contain the same kind of errors, also give the
metrics for the rows that a detector **fitted on the training rows** does
not label, for both models: a hand-made rule chosen after seeing the test
errors is not a fair split.

```r
fit_filter <- fit(workflow_for(0.04), data = train)
fit_plain <- fit(
  workflow(step_dummy(rec_base, all_nominal_predictors()), linear_reg()),
  data = train
)

# The label of the test rows, from the training rows
detector <- copod(look, contamination = 0.04)
test_imputed <- bake(prep(rec_base), new_data = test)
flagged <- predict(detector, test_imputed, type = "class") == "outlier"

evaluate <- function(model, rows) {
  p <- predict(model, new_data = test)$.pred
  c(n = sum(rows), rmse = rmse_vec(test$price[rows], p[rows]),
    mae = mae_vec(test$price[rows], p[rows]))
}
everything <- rep(TRUE, nrow(test))
results <- rbind(
  plain_all = evaluate(fit_plain, everything),
  filter_all = evaluate(fit_filter, everything),
  plain_unflagged = evaluate(fit_plain, !flagged),
  filter_unflagged = evaluate(fit_filter, !flagged)
)
results
stopifnot(results["filter_unflagged", "mae"] < results["plain_unflagged", "mae"])
```

The filtered model can be **worse on all test rows**: it learned the true slope
and applies it to an area ten times too large. That is a finding to report, not
to hide. The model then needs a guard for new data.

## Bad rows in new data

Keep the prediction of every row and flag the doubtful ones:

```r
predictions <- data.frame(
  id = test$id,
  price = predict(fit_filter, new_data = test)$.pred,
  doubtful = flagged
)
stopifnot(nrow(predictions) == nrow(test))
predictions[predictions$doubtful, ]
```

## The score as a predictor

```r
rec_score <- rec_base |>
  step_oddity_score(area, rooms, dist) |>
  step_dummy(all_nominal_predictors())
baked <- bake(prep(rec_score), new_data = test)
stopifnot(".oddity_ecod" %in% names(baked), !anyNA(baked$.oddity_ecod))
```

Every row, training or new, is scored against the training rows with
`reference = "train"`, so the score of a row does not depend on its batch. It is
one more column: whether it helps is for the resampling to say. A linear model
gets little from it when the outliers also distort the slopes.
