ref <- readRDS(test_path("fixtures", "pyod-reference.rds"))
datasets <- c("gauss", "skewed", "ties", "onecol")

test_that("ecod train scores match PyOD", {
  for (d in datasets) {
    fit <- ecod(ref$data[[d]])
    expect_equal(unname(fit$train_scores), ref$ecod[[d]]$scores, tolerance = 1e-10)
    expect_equal(fit$threshold, ref$ecod[[d]]$threshold, tolerance = 1e-10)
  }
})

test_that("ecod train labels match PyOD", {
  for (d in datasets) {
    fit <- ecod(ref$data[[d]])
    expect_identical(as.integer(fit$train_scores > fit$threshold), ref$ecod[[d]]$labels)
  }
})

test_that("ecod reference = 'train+new' matches PyOD's decision_function", {
  fit <- ecod(ref$data$gauss)
  scores <- oddity_score(fit, oddity_prepare_x(ref$data$new, train = FALSE), "train+new")
  expect_equal(unname(scores), ref$ecod$gauss_new$decision_function, tolerance = 1e-10)
})

test_that("a constant column warns and contributes 0, as in PyOD", {
  X <- ref$data$gauss
  with_constant <- cbind(X[, 1, drop = FALSE], k = 3, X[, -1])
  expect_warning(
    fit <- ecod(with_constant),
    class = "oddity_warning_constant_column"
  )
  expect_true(all(is.finite(fit$train_scores)))
  expect_equal(unname(fit$train_scores), ref$ecod$gauss$scores, tolerance = 1e-10)
  expect_equal(fit$threshold, ref$ecod$gauss$threshold, tolerance = 1e-10)
  expect_identical(unname(fit$state$skewness[["k"]]), 0)
})

test_that("only constant columns give all-zero scores and no outliers", {
  expect_warning(
    fit <- ecod(data.frame(a = rep(1, 5), b = rep(-2, 5))),
    class = "oddity_warning_constant_column"
  )
  expect_identical(unname(fit$train_scores), rep(0, 5))
  expect_identical(fit$threshold, 0)
  expect_false(any(fit$train_scores > fit$threshold))
})

test_that("a near-constant column gets skewness 0 silently", {
  X <- cbind(ref$data$onecol[1:3, , drop = FALSE], near = 1e10 + c(0, 0, 2^-19))
  expect_no_warning(fit <- ecod(X))
  expect_identical(unname(fit$state$skewness[["near"]]), 0)
  expect_true(all(is.finite(fit$train_scores)))
})

# COPOD -----------------------------------------------------------------------

test_that("copod train scores, threshold and labels match PyOD", {
  for (d in datasets) {
    fit <- copod(ref$data[[d]])
    expect_equal(unname(fit$train_scores), ref$copod[[d]]$scores, tolerance = 1e-10)
    expect_equal(fit$threshold, ref$copod[[d]]$threshold, tolerance = 1e-10)
    expect_identical(as.integer(fit$train_scores > fit$threshold), ref$copod[[d]]$labels)
  }
})

test_that("copod reference = 'train+new' matches PyOD's decision_function", {
  fit <- copod(ref$data$gauss)
  scores <- predict(fit, ref$data$new, reference = "train+new")
  expect_equal(scores, ref$copod$gauss_new$decision_function, tolerance = 1e-10)
})

test_that("a constant column warns and contributes 0 to copod, as in PyOD", {
  X <- ref$data$gauss
  with_constant <- cbind(X[, 1, drop = FALSE], k = 3, X[, -1])
  expect_warning(
    fit <- copod(with_constant),
    class = "oddity_warning_constant_column"
  )
  expect_equal(unname(fit$train_scores), ref$copod$gauss$scores, tolerance = 1e-10)
  expect_equal(fit$threshold, ref$copod$gauss$threshold, tolerance = 1e-10)
})
