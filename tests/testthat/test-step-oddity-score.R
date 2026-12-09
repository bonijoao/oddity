skip_if_not_installed("recipes")

step_data <- function(n = 60) {
  set.seed(11)
  data.frame(
    a = rnorm(n),
    b = rexp(n),
    c = -rexp(n),
    i = sample(1:5, n, replace = TRUE),
    f = factor(rep(c("u", "v"), length.out = n)),
    y = rnorm(n)
  )
}

score_recipe <- function(df, ...) {
  recipes::recipe(y ~ a + b + c, data = df) |>
    step_oddity_score(a, b, c, ...)
}

test_that("prep + bake adds the scores of predict()", {
  df <- step_data()
  train <- df[1:40, ]
  new <- df[41:60, ]
  rec <- recipes::prep(score_recipe(train))
  out <- recipes::bake(rec, new)
  fit <- ecod(train[c("a", "b", "c")])
  expect_s3_class(out, "tbl_df")
  expect_true(".oddity_ecod" %in% names(out))
  expect_equal(out$.oddity_ecod, predict(fit, new))
  expect_identical(nrow(out), nrow(new))
  expect_equal(out$a, new$a)
})

test_that("bake(new_data = NULL) gives the bake() scores of the training rows", {
  df <- step_data()
  rec <- recipes::prep(score_recipe(df))
  fit <- ecod(df[c("a", "b", "c")])
  juiced <- recipes::bake(rec, new_data = NULL)
  expect_equal(juiced$.oddity_ecod, predict(fit, df))
  expect_equal(juiced$.oddity_ecod, recipes::bake(rec, df)$.oddity_ecod)
  # Not the PyOD training scores: each row is counted twice (documented).
  expect_false(isTRUE(all.equal(juiced$.oddity_ecod, predict(fit))))
  expect_identical(rec$steps[[1]]$fit$train_scores, predict(fit))
})

test_that("method = 'copod' works", {
  df <- step_data()
  rec <- recipes::prep(score_recipe(df[1:40, ], method = "copod"))
  out <- recipes::bake(rec, df[41:60, ])
  expect_false(".oddity_ecod" %in% names(out))
  expect_equal(out$.oddity_copod, predict(copod(df[1:40, c("a", "b", "c")]), df[41:60, ]))
})

test_that("prefix sets the column name", {
  df <- step_data()
  rec <- recipes::prep(score_recipe(df, prefix = "out"))
  expect_true("out_ecod" %in% names(recipes::bake(rec, NULL)))
})

test_that("the new column has the step role", {
  df <- step_data()
  rec <- recipes::prep(score_recipe(df))
  info <- summary(rec)
  expect_identical(info$role[info$variable == ".oddity_ecod"], "predictor")
  rec2 <- recipes::prep(score_recipe(df, role = "outlier_score"))
  info2 <- summary(rec2)
  expect_identical(info2$role[info2$variable == ".oddity_ecod"], "outlier_score")
})

test_that("tidyselect helpers select the columns", {
  df <- step_data()
  rec <- recipes::recipe(y ~ a + b + c + i, data = df) |>
    step_oddity_score(recipes::all_numeric_predictors()) |>
    recipes::prep()
  out <- recipes::bake(rec, df)
  fit <- ecod(df[c("a", "b", "c", "i")])
  expect_equal(out$.oddity_ecod, predict(fit, df))
  expect_identical(rec$steps[[1]]$fit$feature_names, c("a", "b", "c", "i"))
  # Integer columns are fine; the outcome is not selected.
  expect_false("y" %in% rec$steps[[1]]$fit$feature_names)
})

test_that("a selected factor column is an oddity_error_non_numeric", {
  df <- step_data()
  rec <- recipes::recipe(y ~ a + f, data = df) |>
    step_oddity_score(recipes::all_predictors())
  cnd <- expect_error(recipes::prep(rec), class = "oddity_error_non_numeric")
  # The message names the step's selection, not an argument of the step.
  expect_match(
    conditionMessage(cnd),
    "The columns selected in `step_oddity_score()` must be numeric.",
    fixed = TRUE
  )
  expect_no_match(conditionMessage(cnd), "`x`", fixed = TRUE)
})

test_that("wrong training data is a classed error at prep", {
  df <- step_data()
  df$a[3] <- NA
  expect_error(recipes::prep(score_recipe(df)), class = "oddity_error_missing_values")
  df <- step_data()
  df$b[2] <- Inf
  expect_error(recipes::prep(score_recipe(df)), class = "oddity_error_infinite_values")
})

test_that("a constant column warns at prep", {
  df <- step_data()
  df$a <- 1
  expect_warning(recipes::prep(score_recipe(df)), class = "oddity_warning_constant_column")
  # The warning names no argument: the columns are the step's selection.
  expect_snapshot(invisible(recipes::prep(score_recipe(df))))
})

test_that("wrong new data is a classed error at bake", {
  df <- step_data()
  rec <- recipes::prep(score_recipe(df[1:40, ]))
  new <- df[41:60, ]
  new$b[1] <- NA
  expect_error(recipes::bake(rec, new), class = "oddity_error_missing_values")
  # recipes itself refuses new data without a predictor column ...
  expect_error(recipes::bake(rec, df[41:60, c("a", "c", "y")]), "missing")
  # ... but not a column whose role is not required at bake time, which then
  # reaches the step.
  rec <- recipes::recipe(y ~ a + b + c, data = df[1:40, ]) |>
    recipes::update_role(b, new_role = "aux") |>
    recipes::update_role_requirements("aux", bake = FALSE) |>
    step_oddity_score(a, b, c) |>
    recipes::prep()
  expect_error(
    recipes::bake(rec, df[41:60, c("a", "c", "y")]),
    class = "oddity_error_missing_columns"
  )
})

test_that("an existing column with the new name is an error", {
  df <- step_data()
  df$.oddity_ecod <- 1
  rec <- recipes::recipe(y ~ ., data = df) |>
    step_oddity_score(a, b)
  expect_error(recipes::prep(rec), class = "oddity_error_name_collision")

  # The name is free in the training data but taken in new data. bake() of
  # the recipe drops columns it does not know, so call the step directly.
  rec <- recipes::prep(score_recipe(step_data()))
  new <- tibble::as_tibble(step_data())
  new$.oddity_ecod <- 1
  expect_error(recipes::bake(rec$steps[[1]], new), class = "oddity_error_name_collision")
  expect_equal(recipes::bake(rec, new)$.oddity_ecod, recipes::bake(rec, new[1:5])$.oddity_ecod)

  # Another prefix avoids it
  rec <- recipes::recipe(y ~ ., data = df) |>
    step_oddity_score(a, b, prefix = "score")
  expect_no_error(recipes::prep(rec))
})

test_that("constructor validates its arguments", {
  rec <- recipes::recipe(y ~ ., data = step_data())
  expect_error(step_oddity_score(rec, a, method = "hbos"), class = "oddity_error_bad_choice")
  expect_error(step_oddity_score(rec, a, method = 1), class = "oddity_error_bad_type")
  expect_error(step_oddity_score(rec, a, method = c("ecod", "copod")), class = "oddity_error_bad_length")
  expect_error(step_oddity_score(rec, a, method = NA_character_), class = "oddity_error_na_argument")
  expect_error(step_oddity_score(rec, a, prefix = 1), class = "oddity_error_bad_type")
  expect_error(step_oddity_score(rec, a, prefix = c("a", "b")), class = "oddity_error_bad_length")
  expect_error(step_oddity_score(rec, a, prefix = NA_character_), class = "oddity_error_na_argument")
  expect_error(step_oddity_score(rec, a, prefix = ""), class = "oddity_error_bad_value")
  expect_error(step_oddity_score(rec, a, skip = NA), class = "oddity_error_na_argument")
  expect_error(step_oddity_score(rec, a, skip = "yes"), class = "oddity_error_bad_type")
  expect_error(step_oddity_score(rec, a, skip = c(TRUE, FALSE)), class = "oddity_error_bad_length")
  expect_error(step_oddity_score(iris, a), class = "oddity_error_not_recipe")
  expect_error(step_oddity_score(rec, a, role = 1), class = "oddity_error_bad_type")
})

test_that("Review Focus 5: bake of 1 row and of repeated rows equals predict()", {
  df <- step_data()
  train <- df[1:40, ]
  rec <- recipes::prep(score_recipe(train))
  fit <- ecod(train[c("a", "b", "c")])
  one <- df[45, ]
  expect_equal(recipes::bake(rec, one)$.oddity_ecod, predict(fit, one))
  rep_rows <- df[c(45, 45, 45, 50, 50), ]
  baked <- recipes::bake(rec, rep_rows)$.oddity_ecod
  expect_equal(baked, predict(fit, rep_rows))
  expect_equal(baked[1:3], rep(predict(fit, one), 3))
  # A training row alone gives the same score as in the batch of all rows.
  expect_equal(
    recipes::bake(rec, train[7, ])$.oddity_ecod,
    recipes::bake(rec, train)$.oddity_ecod[7]
  )
  expect_identical(nrow(recipes::bake(rec, df[0, ])), 0L)
})

test_that("tidy before and after prep", {
  df <- step_data()
  rec <- score_recipe(df, id = "sc")
  before <- recipes::tidy(rec, number = 1)
  expect_s3_class(before, "tbl_df")
  expect_identical(names(before), c("terms", "method", "id"))
  expect_identical(before$terms, c("a", "b", "c"))
  expect_identical(before$method, rep("ecod", 3))
  expect_identical(before$id, rep("sc", 3))
  after <- recipes::tidy(recipes::prep(rec), number = 1)
  expect_identical(names(after), c("terms", "method", "id"))
  expect_identical(after$terms, c("a", "b", "c"))
  rec2 <- recipes::recipe(y ~ ., data = df) |>
    step_oddity_score(recipes::all_double_predictors(), method = "copod")
  expect_identical(recipes::tidy(rec2, number = 1)$terms, "recipes::all_double_predictors()")
  expect_identical(recipes::tidy(recipes::prep(rec2), number = 1)$terms, c("a", "b", "c"))
  expect_identical(recipes::tidy(recipes::prep(rec2), number = 1)$method, rep("copod", 3))
})

test_that("print before and after prep", {
  df <- step_data()
  rec <- score_recipe(df)
  expect_snapshot(print(rec$steps[[1]]))
  expect_snapshot(print(recipes::prep(rec)$steps[[1]]))
  expect_snapshot(print(score_recipe(df, method = "copod")$steps[[1]]))
})

test_that("required_pkgs gives oddity", {
  rec <- score_recipe(step_data())
  expect_identical(recipes::required_pkgs(rec$steps[[1]]), "oddity")
  expect_true("oddity" %in% recipes::required_pkgs(rec))
})

test_that("the step works inside a workflow with a linear model", {
  skip_if_not_installed("workflows")
  skip_if_not_installed("parsnip")
  df <- step_data()
  rec <- score_recipe(df[1:40, ])
  wf <- workflows::workflow() |>
    workflows::add_recipe(rec) |>
    workflows::add_model(parsnip::linear_reg() |> parsnip::set_engine("lm"))
  fitted <- parsnip::fit(wf, data = df[1:40, ])
  lm_fit <- workflows::extract_fit_engine(fitted)
  expect_true(".oddity_ecod" %in% names(stats::coef(lm_fit)))
  pred <- predict(fitted, new_data = df[41:60, ])
  expect_s3_class(pred, "tbl_df")
  expect_identical(nrow(pred), 20L)
  expect_true(all(is.finite(pred$.pred)))
  one <- predict(fitted, new_data = df[41, ])
  expect_equal(one$.pred, pred$.pred[1])
})

test_that("registering the methods twice does not error", {
  expect_no_error(oddity:::.onLoad(NULL, "oddity"))
  expect_no_error(oddity:::.onLoad(NULL, "oddity"))
  df <- step_data()
  rec <- recipes::prep(score_recipe(df))
  expect_true(".oddity_ecod" %in% names(recipes::bake(rec, NULL)))
})

test_that("s3_register() validates its arguments and defers unloaded packages", {
  expect_error(s3_register("prep", "foo"), class = "oddity_error_bad_generic")
  expect_error(s3_register(1, "foo"), class = "oddity_error_bad_generic")
  expect_error(s3_register(sum, "foo"), class = "oddity_error_bad_generic")
  expect_error(s3_register("a::b::c", "foo"), class = "oddity_error_bad_generic")
  expect_error(s3_register("::prep", "foo"), class = "oddity_error_bad_generic")
  expect_error(s3_register("recipes::prep", 1), class = "oddity_error_bad_type")
  # A package that is not loaded: the registration waits for its onLoad hook.
  pkg <- "oddityNotAPackage"
  expect_no_error(s3_register(paste0(pkg, "::gen"), "cls", function(x, ...) NULL))
  hooks <- getHook(packageEvent(pkg, "onLoad"))
  expect_length(hooks, 1L)
  setHook(packageEvent(pkg, "onLoad"), NULL, "replace")
})

# Snapshots are skipped on CRAN, which skips the rest of their test: keep
# them in tests of their own.
test_that("error messages", {
  rec <- recipes::recipe(y ~ ., data = step_data())
  expect_snapshot(step_oddity_score(rec, a, method = "hbos"), error = TRUE)
  expect_snapshot(step_oddity_score(rec, a, method = "cood"), error = TRUE)
  expect_snapshot(step_oddity_score(rec, a, prefix = ""), error = TRUE)
  expect_snapshot(step_oddity_score(iris, a), error = TRUE)
  df <- step_data()
  df$.oddity_ecod <- 1
  rec <- recipes::recipe(y ~ ., data = df) |>
    step_oddity_score(a, b)
  expect_snapshot(recipes::prep(rec), error = TRUE)
  rec <- recipes::recipe(y ~ a + f, data = step_data()) |>
    step_oddity_score(recipes::all_predictors())
  expect_snapshot(recipes::prep(rec), error = TRUE)
})

test_that("print names the method and the columns", {
  rec <- score_recipe(step_data(), method = "copod")
  expect_message(print(rec$steps[[1]]), "Outlier scores (COPOD) for", fixed = TRUE)
  expect_message(print(recipes::prep(rec)$steps[[1]]), "Trained")
  expect_invisible(suppressMessages(print(rec$steps[[1]])))
})

test_that("an empty selection is a no-op", {
  df <- step_data()
  base <- recipes::prep(recipes::recipe(y ~ a + b, data = df))
  rec <- recipes::recipe(y ~ a + b, data = df) |>
    step_oddity_score(recipes::all_nominal_predictors())
  expect_no_error(prepped <- recipes::prep(rec))
  expect_null(prepped$steps[[1]]$fit)
  expect_identical(
    recipes::bake(prepped, new_data = NULL),
    recipes::bake(base, new_data = NULL)
  )
  expect_identical(recipes::bake(prepped, df[1:5, ]), recipes::bake(base, df[1:5, ]))
  tidied <- recipes::tidy(prepped, number = 1)
  expect_identical(nrow(tidied), 0L)
  expect_named(tidied, c("terms", "method", "id"))
  expect_message(print(prepped$steps[[1]]), "Outlier scores")
})
