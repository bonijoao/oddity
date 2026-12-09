skip_if_not_installed("recipes")

filter_data <- function(n = 200) {
  set.seed(21)
  data.frame(
    a = rnorm(n),
    b = rexp(n),
    c = -rexp(n),
    f = factor(rep(c("u", "v"), length.out = n)),
    y = rnorm(n)
  )
}

filter_recipe <- function(df, ...) {
  recipes::recipe(y ~ a + b + c, data = df) |>
    step_oddity_filter(a, b, c, ...)
}

test_that("contamination removes about that share of the training rows", {
  df <- filter_data()
  rec <- recipes::prep(filter_recipe(df, contamination = 0.1))
  fit <- ecod(df[c("a", "b", "c")], contamination = 0.1)
  step <- rec$steps[[1]]
  # The threshold is the quantile of the bake() scores of the training rows,
  # which are lower than the PyOD training scores.
  expect_equal(step$threshold, oddity_threshold(predict(fit, df), 0.1))
  expect_lt(step$threshold, fit$threshold)
  expect_identical(step$scores, predict(fit, df))
  juiced <- recipes::bake(rec, new_data = NULL)
  removed <- 1 - nrow(juiced) / nrow(df)
  expect_lte(abs(removed - 0.1), 1 / nrow(df) + 1e-8)
  # The rows removed are those whose bake() score is above the threshold.
  keep <- predict(fit, df) <= step$threshold
  expect_equal(juiced$a, df$a[keep])
  expect_identical(recipes::juice(rec), juiced)
})

test_that("the filter removes no row of new data (skip = TRUE)", {
  df <- filter_data()
  rec <- recipes::prep(filter_recipe(df[1:150, ], contamination = 0.1))
  new <- df[151:200, ]
  new[1, c("a", "b", "c")] <- list(50, 50, -50)
  out <- recipes::bake(rec, new)
  expect_identical(nrow(out), nrow(new))
  expect_equal(out$a, new$a)
  # Not even the training data, when passed as new data.
  expect_identical(nrow(recipes::bake(rec, df[1:150, ])), 150L)
})

test_that("skip = FALSE also filters new data", {
  df <- filter_data()
  rec <- recipes::prep(filter_recipe(df[1:150, ], contamination = 0.1, skip = FALSE))
  fit <- ecod(df[1:150, c("a", "b", "c")], contamination = 0.1)
  new <- df[151:200, ]
  new[1, c("a", "b", "c")] <- list(50, 50, -50)
  out <- recipes::bake(rec, new)
  keep <- predict(fit, new) <= rec$steps[[1]]$threshold
  expect_false(keep[1])
  expect_equal(out$a, new$a[keep])
})

test_that("threshold removes exactly the rows above it", {
  df <- filter_data()
  fit <- ecod(df[c("a", "b", "c")])
  scores <- predict(fit, df)
  thr <- unname(stats::quantile(scores, 0.8))
  rec <- recipes::prep(filter_recipe(df, threshold = thr))
  expect_identical(rec$steps[[1]]$threshold, thr)
  juiced <- recipes::bake(rec, NULL)
  expect_equal(juiced$a, df$a[scores <= thr])
  expect_identical(nrow(juiced), sum(scores <= thr))
  # A score equal to the threshold is kept (strict rule, as predict()).
  thr2 <- sort(scores)[150]
  juiced2 <- recipes::bake(recipes::prep(filter_recipe(df, threshold = thr2)), NULL)
  expect_identical(nrow(juiced2), sum(scores <= thr2))
  expect_true(any(scores == thr2))
  # A huge threshold keeps everything.
  rec <- recipes::prep(filter_recipe(df, threshold = 1e6))
  expect_identical(nrow(recipes::bake(rec, NULL)), nrow(df))
})

test_that("method = 'copod' works", {
  df <- filter_data()
  rec <- recipes::prep(filter_recipe(df, method = "copod", contamination = 0.05))
  fit <- copod(df[c("a", "b", "c")], contamination = 0.05)
  expect_equal(rec$steps[[1]]$threshold, oddity_threshold(predict(fit, df), 0.05))
  keep <- predict(fit, df) <= rec$steps[[1]]$threshold
  expect_lte(abs(mean(!keep) - 0.05), 1 / nrow(df) + 1e-8)
  expect_equal(recipes::bake(rec, NULL)$a, df$a[keep])
})

test_that("tidyselect helpers and wrong selections", {
  df <- filter_data()
  rec <- recipes::recipe(y ~ ., data = df) |>
    step_oddity_filter(recipes::all_numeric_predictors(), contamination = 0.1) |>
    recipes::prep()
  expect_identical(rec$steps[[1]]$fit$feature_names, c("a", "b", "c"))
  rec <- recipes::recipe(y ~ ., data = df) |>
    step_oddity_filter(recipes::all_predictors(), contamination = 0.1)
  expect_error(recipes::prep(rec), class = "oddity_error_non_numeric")
  df$a[1] <- NA
  expect_error(
    recipes::prep(filter_recipe(df, contamination = 0.1)),
    class = "oddity_error_missing_values"
  )
})

test_that("constructor errors are classed", {
  rec <- recipes::recipe(y ~ ., data = filter_data())
  expect_error(step_oddity_filter(rec, a), class = "oddity_error_missing_threshold")
  expect_error(
    step_oddity_filter(rec, a, contamination = 0.1, threshold = 3),
    class = "oddity_error_exclusive_args"
  )
  expect_error(step_oddity_filter(rec, a, threshold = -1), class = "oddity_error_out_of_range")
  expect_error(step_oddity_filter(rec, a, threshold = 0), class = "oddity_error_out_of_range")
  expect_error(step_oddity_filter(rec, a, threshold = Inf), class = "oddity_error_out_of_range")
  expect_error(step_oddity_filter(rec, a, threshold = NA_real_), class = "oddity_error_na_argument")
  expect_error(step_oddity_filter(rec, a, threshold = "3"), class = "oddity_error_bad_type")
  expect_error(step_oddity_filter(rec, a, threshold = c(1, 2)), class = "oddity_error_bad_length")
  expect_error(step_oddity_filter(rec, a, contamination = 0.7), class = "oddity_error_out_of_range")
  expect_error(step_oddity_filter(rec, a, contamination = 0), class = "oddity_error_out_of_range")
  expect_error(step_oddity_filter(rec, a, contamination = "a"), class = "oddity_error_bad_type")
  expect_error(step_oddity_filter(rec, a, contamination = NA_real_), class = "oddity_error_na_argument")
  expect_error(
    step_oddity_filter(rec, a, contamination = 0.1, method = "hbos"),
    class = "oddity_error_bad_choice"
  )
  expect_error(
    step_oddity_filter(rec, a, contamination = 0.1, skip = NA),
    class = "oddity_error_na_argument"
  )
  expect_error(step_oddity_filter(mtcars, a, contamination = 0.1), class = "oddity_error_not_recipe")
  expect_no_error(step_oddity_filter(rec, a, contamination = 0.5))
  expect_no_error(step_oddity_filter(rec, a, threshold = 0.001))
})

test_that("Review Focus 5: bake of 1 row and of repeated rows keeps them all", {
  df <- filter_data()
  rec <- recipes::prep(filter_recipe(df[1:150, ], contamination = 0.2))
  fit <- ecod(df[1:150, c("a", "b", "c")], contamination = 0.2)
  scores <- predict(fit, df[151:200, ])
  out_row <- df[150 + which.max(scores), ]
  expect_gt(predict(fit, out_row), rec$steps[[1]]$threshold)
  expect_identical(nrow(recipes::bake(rec, out_row)), 1L)
  rep_rows <- out_row[c(1, 1, 1), ]
  expect_identical(nrow(recipes::bake(rec, rep_rows)), 3L)
  # With skip = FALSE, the row is judged by its predict() score alone.
  rec2 <- recipes::prep(filter_recipe(df[1:150, ], contamination = 0.2, skip = FALSE))
  expect_identical(nrow(recipes::bake(rec2, out_row)), 0L)
  expect_identical(nrow(recipes::bake(rec2, rep_rows)), 0L)
  in_row <- df[150 + which.min(scores), ]
  expect_identical(nrow(recipes::bake(rec2, in_row[c(1, 1), ])), 2L)
})

test_that("tidy before and after prep", {
  df <- filter_data()
  rec <- filter_recipe(df, contamination = 0.1, id = "flt")
  before <- recipes::tidy(rec, number = 1)
  expect_s3_class(before, "tbl_df")
  expect_identical(
    names(before),
    c("terms", "method", "threshold", "q50", "q90", "q95", "q99", "id")
  )
  expect_identical(before$terms, c("a", "b", "c"))
  expect_true(all(is.na(before[c("threshold", "q50", "q90", "q95", "q99")])))
  expect_type(before$threshold, "double")
  expect_identical(before$id, rep("flt", 3))

  prepped <- recipes::prep(rec)
  after <- recipes::tidy(prepped, number = 1)
  fit <- ecod(df[c("a", "b", "c")], contamination = 0.1)
  q <- unname(stats::quantile(predict(fit, df), c(0.5, 0.9, 0.95, 0.99), type = 7))
  expect_identical(nrow(after), 3L)
  expect_equal(after$threshold, rep(oddity_threshold(predict(fit, df), 0.1), 3))
  expect_equal(after$q50, rep(q[1], 3))
  expect_equal(after$q90, rep(q[2], 3))
  expect_equal(after$q95, rep(q[3], 3))
  expect_equal(after$q99, rep(q[4], 3))
  expect_identical(after$method, rep("ecod", 3))

  by_thr <- recipes::prep(filter_recipe(df, threshold = 7))
  expect_equal(recipes::tidy(by_thr, number = 1)$threshold, rep(7, 3))
})

test_that("print before and after prep", {
  df <- filter_data()
  rec <- filter_recipe(df, contamination = 0.1)
  expect_snapshot(print(rec$steps[[1]]))
  expect_snapshot(print(recipes::prep(rec)$steps[[1]]))
  expect_snapshot(print(filter_recipe(df, method = "copod", threshold = 4)$steps[[1]]))
})

test_that("required_pkgs gives oddity", {
  rec <- filter_recipe(filter_data(), contamination = 0.1)
  expect_identical(recipes::required_pkgs(rec$steps[[1]]), "oddity")
})

test_that("score and filter steps combine", {
  df <- filter_data()
  rec <- recipes::recipe(y ~ a + b + c, data = df) |>
    step_oddity_filter(a, b, c, contamination = 0.1) |>
    step_oddity_score(a, b, c) |>
    recipes::prep()
  juiced <- recipes::bake(rec, NULL)
  expect_lt(nrow(juiced), nrow(df))
  expect_true(".oddity_ecod" %in% names(juiced))
  expect_identical(nrow(recipes::bake(rec, df[1:10, ])), 10L)
})

test_that("registering the filter methods twice does not error", {
  expect_no_error(oddity:::.onLoad(NULL, "oddity"))
  expect_no_error(oddity:::.onLoad(NULL, "oddity"))
  rec <- recipes::prep(filter_recipe(filter_data(), contamination = 0.1))
  expect_lt(nrow(recipes::bake(rec, NULL)), 200L)
})

# Snapshots are skipped on CRAN, which skips the rest of their test: keep
# them in tests of their own.
test_that("error messages", {
  rec <- recipes::recipe(y ~ ., data = filter_data())
  expect_snapshot(step_oddity_filter(rec, a), error = TRUE)
  expect_snapshot(step_oddity_filter(rec, a, contamination = 0.1, threshold = 3), error = TRUE)
  expect_snapshot(step_oddity_filter(rec, a, contamination = 0.7), error = TRUE)
  expect_snapshot(step_oddity_filter(rec, a, threshold = -1), error = TRUE)
  rec <- recipes::recipe(y ~ ., data = filter_data()) |>
    step_oddity_filter(recipes::all_predictors(), contamination = 0.1)
  expect_snapshot(recipes::prep(rec), error = TRUE)
})

test_that("print shows how the threshold is set", {
  df <- filter_data()
  rec <- filter_recipe(df, method = "copod", threshold = 4)
  expect_message(print(rec$steps[[1]]), "Outlier filter (COPOD, threshold = 4) for", fixed = TRUE)
  rec <- filter_recipe(df, contamination = 0.05)
  expect_message(print(recipes::prep(rec)$steps[[1]]), "ECOD, contamination = 0.05")
  expect_invisible(suppressMessages(print(rec$steps[[1]])))
})

test_that("contamination holds with few rows and many columns", {
  for (method in c("ecod", "copod")) {
    for (seed in 1:5) {
      set.seed(seed)
      X <- as.data.frame(matrix(rnorm(500), ncol = 10))
      rec <- recipes::recipe(~ ., data = X) |>
        step_oddity_filter(recipes::all_predictors(), method = method, contamination = 0.1) |>
        recipes::prep()
      removed <- 1 - nrow(recipes::bake(rec, NULL)) / 50
      expect_lte(abs(removed - 0.1), 1 / 50 + 1e-8)
    }
  }
})

test_that("a threshold chosen from tidy() quantiles removes the expected share", {
  df <- filter_data()
  q90 <- recipes::tidy(recipes::prep(filter_recipe(df, contamination = 0.1)), number = 1)$q90[1]
  rec <- recipes::prep(filter_recipe(df, threshold = q90))
  removed <- 1 - nrow(recipes::bake(rec, NULL)) / nrow(df)
  expect_lte(abs(removed - 0.1), 1 / nrow(df) + 1e-8)
})

test_that("the stored fit call shows only the contamination that was set", {
  df <- filter_data()
  by_cont <- recipes::prep(filter_recipe(df, contamination = 0.05))$steps[[1]]$fit
  expect_identical(by_cont$call, quote(ecod(x, contamination = 0.05)))
  by_thr <- recipes::prep(filter_recipe(df, threshold = 5))$steps[[1]]$fit
  expect_identical(by_thr$call, quote(ecod(x)))
})

test_that("an empty selection is a no-op", {
  df <- filter_data()
  base <- recipes::prep(recipes::recipe(y ~ a + b, data = df))
  recs <- list(
    recipes::recipe(y ~ a + b, data = df) |>
      step_oddity_filter(recipes::all_nominal_predictors(), contamination = 0.1, skip = FALSE),
    recipes::recipe(y ~ a + b, data = df) |>
      step_oddity_filter(recipes::all_nominal_predictors(), threshold = 3, skip = FALSE)
  )
  for (rec in recs) {
    expect_no_error(prepped <- recipes::prep(rec))
    expect_null(prepped$steps[[1]]$fit)
    expect_identical(
      recipes::bake(prepped, new_data = NULL),
      recipes::bake(base, new_data = NULL)
    )
    expect_identical(recipes::bake(prepped, df), recipes::bake(base, df))
    tidied <- recipes::tidy(prepped, number = 1)
    expect_identical(nrow(tidied), 0L)
    expect_named(
      tidied,
      c("terms", "method", "threshold", "q50", "q90", "q95", "q99", "id")
    )
    expect_type(tidied$threshold, "double")
    expect_message(print(prepped$steps[[1]]), "Outlier filter")
  }
})

test_that("non-numeric selected columns are named as the step's selection", {
  rec <- recipes::recipe(y ~ ., data = filter_data()) |>
    step_oddity_filter(recipes::all_predictors(), contamination = 0.1)
  cnd <- expect_error(recipes::prep(rec), class = "oddity_error_non_numeric")
  expect_match(
    conditionMessage(cnd),
    "The columns selected in `step_oddity_filter()` must be numeric.",
    fixed = TRUE
  )
})
