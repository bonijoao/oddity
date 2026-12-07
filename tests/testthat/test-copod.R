ref <- readRDS(test_path("fixtures", "pyod-reference.rds"))

# Expected COPOD scores of the rows of `new` against the reference `X`, with
# tails count / n (`plus_one = FALSE`) or (count + 1) / (n + 1).
copod_by_hand <- function(X, new, skew, plus_one = FALSE) {
  n <- nrow(X)
  k <- if (plus_one) 1 else 0
  expected <- numeric(nrow(new))
  for (j in seq_len(ncol(X))) {
    ul <- -log((colSums(outer(X[, j], new[, j], "<=")) + k) / (n + k))
    ur <- -log((colSums(outer(X[, j], new[, j], ">=")) + k) / (n + k))
    us <- if (skew[[j]] < 0) ul else if (skew[[j]] > 0) ur else ul + ur
    expected <- expected + pmax(us, (ul + ur) / 2)
  }
  expected
}

# The object ---------------------------------------------------------------------

test_that("copod() returns an oddity_fit with the documented fields", {
  df <- input_df()
  fit <- copod(df, contamination = 0.2)
  expect_s3_class(fit, c("oddity_copod", "oddity_fit"), exact = TRUE)
  expect_named(
    fit,
    c("method", "call", "feature_names", "n_train", "terms", "data_vars", "state",
      "train_scores", "contamination", "threshold")
  )
  expect_identical(fit$method, "copod")
  expect_identical(fit$call[[1]], as.name("copod"))
  expect_identical(fit$feature_names, c("a", "b", "c"))
  expect_identical(fit$n_train, 8L)
  expect_null(fit$terms)
  expect_null(fit$data_vars)
  expect_identical(fit$contamination, 0.2)
  expect_identical(fit$threshold, oddity_threshold(fit$train_scores, 0.2))
  expect_null(names(fit$train_scores))
  expect_named(fit$state, c("sorted", "skewness", "X_train"))
  expect_identical(fit$state, ecod(df)$state)
})

test_that("copod() stores the call and the formula terms", {
  df <- input_df()
  m <- as.matrix(df)
  expect_identical(copod(m, contamination = 0.2)$call[[1]], as.name("copod"))
  fit <- copod(~ a + log(b), df)
  expect_identical(fit$call[[1]], as.name("copod"))
  expect_s3_class(fit$terms, "terms")
  expect_identical(fit$feature_names, c("a", "log(b)"))
  expect_identical(fit$data_vars, c("a", "b"))
  expect_identical(
    fit$train_scores,
    copod(data.frame(a = df$a, lb = log(df$b)))$train_scores
  )
})

test_that("copod() train scores follow the COPOD formula", {
  for (X in list(oddity_prepare_x(input_df()), ref$data$skewed, ref$data$ties)) {
    expected <- copod_by_hand(X, X, oddity_skew(X))
    expect_equal(copod(X)$train_scores, expected, tolerance = 1e-12)
  }
})

test_that("copod() and ecod() differ only in the per-column combination", {
  X <- ref$data$gauss
  u <- ecdf_tail_scores(X, sort_columns(X), oddity_skew(X), plus_one = FALSE)
  expect_equal(copod(X)$train_scores, rowSums(pmax(u$skew, (u$left + u$right) / 2)))
  expect_equal(ecod(X)$train_scores, rowSums(pmax(u$left, u$right, u$skew)))
  expect_false(isTRUE(all.equal(copod(X)$train_scores, ecod(X)$train_scores)))
})

# Inputs -------------------------------------------------------------------------

test_that("copod() accepts the shared battery of valid inputs", {
  expect_oddity_valid_inputs(copod)
})

test_that("copod() refuses the shared battery of wrong inputs", {
  expect_oddity_input_errors(copod)
})

test_that("copod() errors are reported from copod()", {
  df <- input_df()
  expect_snapshot(copod(df, contamination = 0.6), error = TRUE)
  expect_snapshot(copod(list(a = 1:3)), error = TRUE)
  expect_snapshot(copod(a ~ b, df), error = TRUE)
  expect_snapshot(copod(~ a * b, df), error = TRUE)
  expect_snapshot(copod(df, contaminaton = 0.2), error = TRUE)
})

# predict() ----------------------------------------------------------------------

test_that("predict() scores new rows of a copod fit with both references", {
  X <- ref$data$gauss
  new <- ref$data$new
  fit <- copod(X)

  expect_identical(predict(fit), fit$train_scores)
  train <- predict(fit, new)
  expect_equal(train, copod_by_hand(X, new, fit$state$skewness, plus_one = TRUE))
  expect_identical(predict(fit, new[30:1, ]), rev(train))

  union <- predict(fit, new, reference = "train+new")
  all <- rbind(X, new)
  expect_equal(union, copod(all)$train_scores[nrow(X) + seq_len(nrow(new))])
  expect_equal(union, ref$copod$gauss_new$decision_function, tolerance = 1e-10)
})

test_that("predict(type = 'class') of a copod fit uses the threshold", {
  fit <- copod(ref$data$gauss)
  cls <- predict(fit, type = "class")
  expect_identical(levels(cls), c("outlier", "inlier"))
  expect_identical(as.integer(cls == "outlier"), ref$copod$gauss$labels)
  new <- ref$data$new
  for (r in c("train", "train+new")) {
    expect_identical(
      predict(fit, new, type = "class", reference = r) == "outlier",
      predict(fit, new, reference = r) > fit$threshold
    )
  }
})

test_that("copod scores saturate beyond the training range and stay finite", {
  X <- ref$data$gauss
  fit <- copod(X)
  far <- rbind(apply(X, 2, min) - 10, apply(X, 2, max) + 10)
  far2 <- rbind(apply(X, 2, min) - 1e6, apply(X, 2, max) + 1e6)
  s_far <- predict(fit, far)
  expect_true(all(is.finite(s_far)))
  expect_identical(predict(fit, far2), s_far)
  # Unlike ECOD, a far value in the tail opposite to the skewness only counts
  # half (the average of the two tails), so it need not beat every training
  # score; it still beats the typical one.
  expect_gt(min(s_far), stats::median(fit$train_scores))
  expect_true(all(is.finite(predict(fit, far2, reference = "train+new"))))
})

test_that("predict() of a copod formula fit rebuilds the columns", {
  df <- input_df()
  fit <- copod(~ . - a + log(b), df)
  new <- data.frame(c = c(0.1, 5), b = c(11, 40), extra = 1)
  direct <- copod(data.frame(b = df$b, c = df$c, lb = log(df$b)))
  expect_identical(
    predict(fit, new),
    predict(direct, data.frame(b = new$b, c = new$c, lb = log(new$b)))
  )
  expect_error(predict(fit, new["c"]), class = "oddity_error_missing_columns")
})
