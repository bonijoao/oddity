make_df <- function() {
  data.frame(
    a = c(1.2, 3.4, 2.2, 0.7, 9.9, 2.8, 3.1, 1.9),
    b = c(10L, 12L, 11L, 10L, 30L, 12L, 9L, 11L),
    c = c(0.5, -0.3, 0.1, 0.0, 2.2, -1.4, 0.8, 0.3)
  )
}

# oddity_threshold() -------------------------------------------------------

test_that("oddity_threshold() follows numpy's linear percentile", {
  scores <- c(0.3, 5, 1.7, 2.2, 9.1, 4.4, 0.8, 3.3, 7.6, 2.9)
  s <- sort(scores)
  # n = 10, contamination 0.1: v = 9 * 0.9 = 8.1, t < 0.5 branch
  q <- (100 * (1 - 0.1)) / 100
  v <- (10 - 1) * q
  lo <- floor(v)
  t <- v - lo
  expect_lt(t, 0.5)
  expected <- s[lo + 1] + (s[lo + 2] - s[lo + 1]) * t
  expect_equal(oddity_threshold(scores, 0.1), expected, tolerance = 1e-12)
  expect_equal(
    oddity_threshold(scores, 0.1),
    unname(stats::quantile(scores, 0.9, type = 7)),
    tolerance = 1e-12
  )
})

test_that("oddity_threshold() with n = 46 uses numpy's t >= 0.5 branch", {
  set.seed(46)
  scores <- stats::rexp(46) * 3
  s <- sort(scores)
  q <- (100 * (1 - 0.1)) / 100
  v <- (46 - 1) * q
  lo <- floor(v)
  t <- v - lo
  expect_gte(t, 0.5)
  a <- s[lo + 1]
  b <- s[lo + 2]
  expected <- b - (b - a) * (1 - t)
  expect_equal(oddity_threshold(scores, 0.1), expected, tolerance = 1e-12)
  expect_equal(
    oddity_threshold(scores, 0.1),
    unname(stats::quantile(scores, 0.9, type = 7)),
    tolerance = 1e-12
  )
})

test_that("oddity_threshold() handles the top order statistic", {
  expect_identical(oddity_threshold(c(1, 5), 0.5), 3)
  expect_identical(oddity_threshold(c(2, 2, 2), 0.3), 2)
})

# new_oddity_fit() and dispatchers ------------------------------------------

test_that("ecod() returns an oddity_fit with the documented fields", {
  df <- make_df()
  fit <- ecod(df, contamination = 0.2)
  expect_s3_class(fit, c("oddity_ecod", "oddity_fit"), exact = TRUE)
  expect_named(
    fit,
    c("method", "call", "feature_names", "n_train", "terms", "data_vars", "state",
      "train_scores", "contamination", "threshold")
  )
  expect_identical(fit$method, "ecod")
  expect_true(is.call(fit$call))
  expect_identical(fit$feature_names, c("a", "b", "c"))
  expect_identical(fit$n_train, 8L)
  expect_null(fit$terms)
  expect_null(fit$data_vars)
  expect_identical(fit$contamination, 0.2)
  expect_identical(fit$threshold, oddity_threshold(fit$train_scores, 0.2))
  expect_length(fit$train_scores, 8L)
  expect_null(names(fit$train_scores))

  expect_named(fit$state, c("sorted", "skewness", "X_train"))
  expect_identical(fit$state$sorted$a, sort(df$a))
  expect_identical(fit$state$sorted$b, sort(as.double(df$b)))
  expect_identical(fit$state$skewness, oddity_skew(oddity_prepare_x(df)))
  expect_identical(fit$state$X_train, oddity_prepare_x(df))
})

test_that("ecod() train scores follow the ECOD formula", {
  df <- make_df()
  X <- oddity_prepare_x(df)
  n <- nrow(X)
  skew <- oddity_skew(X)
  expected <- numeric(n)
  for (j in seq_len(ncol(X))) {
    ul <- -log(rank(X[, j], ties.method = "max") / n)
    ur <- -log(rank(-X[, j], ties.method = "max") / n)
    us <- if (skew[[j]] < 0) ul else if (skew[[j]] > 0) ur else ul + ur
    expected <- expected + pmax(ul, ur, us)
  }
  expect_equal(ecod(df)$train_scores, expected)
})

test_that("new_oddity_fit() builds the object", {
  fit <- new_oddity_fit(
    "ecod", state = list(), train_scores = c(1, 2, 3, 10),
    contamination = 0.25, feature_names = "a", call = quote(f())
  )
  expect_s3_class(fit, c("oddity_ecod", "oddity_fit"), exact = TRUE)
  expect_identical(fit$n_train, 4L)
  expect_identical(fit$threshold, oddity_threshold(c(1, 2, 3, 10), 0.25))
  expect_identical(fit$call, quote(f()))
})

test_that("oddity_fit_state() refuses unknown methods", {
  expect_error(oddity_fit_state("nope", matrix(1:4, 2)), class = "oddity_error_bad_method")
})

test_that("oddity_score() refuses unknown references", {
  fit <- ecod(make_df())
  X <- oddity_prepare_x(make_df())
  expect_error(oddity_score(fit, X, "nope"), class = "oddity_error_bad_choice")
})

# reference modes -------------------------------------------------------------

test_that("oddity_score() reference = 'train' uses (count + 1) / (n + 1)", {
  df <- make_df()
  fit <- ecod(df)
  new <- oddity_prepare_x(
    data.frame(a = c(2, 100, -100), b = c(11, 11, 11), c = c(0, 0, 0)),
    train = FALSE
  )
  X <- oddity_prepare_x(df)
  n <- nrow(X)
  skew <- oddity_skew(X)
  expected <- numeric(nrow(new))
  for (j in seq_len(ncol(X))) {
    ul <- -log((colSums(outer(X[, j], new[, j], "<=")) + 1) / (n + 1))
    ur <- -log((colSums(outer(X[, j], new[, j], ">=")) + 1) / (n + 1))
    us <- if (skew[[j]] < 0) ul else if (skew[[j]] > 0) ur else ul + ur
    expected <- expected + pmax(ul, ur, us)
  }
  scores <- oddity_score(fit, new, "train")
  expect_equal(scores, expected)
  expect_true(all(is.finite(scores)))
})

test_that("oddity_score() reference = 'train+new' recomputes on the union", {
  df <- make_df()
  fit <- ecod(df)
  new <- oddity_prepare_x(data.frame(a = c(2, 100), b = c(11, 11), c = c(0, 0)), train = FALSE)
  all <- rbind(oddity_prepare_x(df), new)
  expected <- ecod(all)$train_scores[9:10]
  expect_equal(oddity_score(fit, new, "train+new"), expected)
})

# input types -----------------------------------------------------------------

test_that("matrix, data frame, tibble and formula give the same scores", {
  df <- make_df()
  tbl <- structure(df, class = c("tbl_df", "tbl", "data.frame"))
  expected <- ecod(df)$train_scores
  expect_identical(ecod(as.matrix(df))$train_scores, expected)
  expect_identical(ecod(tbl)$train_scores, expected)
  expect_identical(ecod(~ a + b + c, df)$train_scores, expected)
  expect_identical(ecod(~ ., df)$train_scores, expected)
  expect_identical(ecod(~ ., tbl)$train_scores, expected)

  df$extra <- c(5, 1, 2, 3, 4, 6, 8, 7)
  expect_identical(ecod(~ a + b + c, df)$train_scores, expected)
  expect_identical(ecod(~ a + b, df)$train_scores, ecod(df[c("a", "b")])$train_scores)
})

test_that("ecod.formula() stores the terms and the feature names", {
  df <- make_df()
  fit <- ecod(~ a + b, df)
  expect_s3_class(fit$terms, "terms")
  expect_identical(fit$feature_names, c("a", "b"))
  expect_identical(ecod(~ ., df)$feature_names, c("a", "b", "c"))
  expect_identical(fit$data_vars, c("a", "b"))
  expect_identical(ecod(~ ., df)$data_vars, c("a", "b", "c"))
  expect_identical(ecod(~ . - a + log(b), df)$data_vars, c("b", "c"))
  k <- 2
  expect_identical(ecod(~ a + I(b - k), df)$data_vars, c("a", "b"))
})

test_that("ecod.formula() accepts transformations", {
  df <- make_df()
  fit <- ecod(~ log(a) + b, df)
  expect_identical(fit$feature_names, c("log(a)", "b"))
  ref <- ecod(data.frame(la = log(df$a), b = df$b))
  expect_identical(fit$train_scores, ref$train_scores)
})

test_that("ecod() accepts one column, two rows and tied values", {
  expect_length(ecod(data.frame(a = c(1, 5, 2)))$train_scores, 3L)
  fit <- ecod(matrix(c(1, 2, 3, 5), ncol = 2))
  expect_length(fit$train_scores, 2L)
  expect_true(all(is.finite(fit$train_scores)))
  tied <- ecod(data.frame(a = c(1, 1, 2, 2, 2, 9), b = c(3L, 3L, 3L, 4L, 1L, 3L)))
  expect_true(all(is.finite(tied$train_scores)))
  expect_identical(tied$train_scores[1], tied$train_scores[2])
})

test_that("ecod() stores the call", {
  m <- as.matrix(make_df())
  fit <- ecod(m, contamination = 0.2)
  expect_identical(fit$call[[1]], as.name("ecod"))
})

# wrong inputs ----------------------------------------------------------------

test_that("ecod() refuses non-numeric, missing and infinite inputs", {
  df <- make_df()
  expect_error(ecod(cbind(df, f = factor(1:8))), class = "oddity_error_non_numeric")
  expect_error(ecod(cbind(df, s = letters[1:8])), class = "oddity_error_non_numeric")
  expect_error(ecod(cbind(df, l = rep(c(TRUE, FALSE), 4))), class = "oddity_error_non_numeric")
  df_na <- df
  df_na$a[2] <- NA
  expect_error(ecod(df_na), class = "oddity_error_missing_values")
  df_na$a[2] <- NaN
  expect_error(ecod(df_na), class = "oddity_error_missing_values")
  df_inf <- df
  df_inf$c[3] <- Inf
  expect_error(ecod(df_inf), class = "oddity_error_infinite_values")
  expect_error(ecod(as.matrix(df_inf)), class = "oddity_error_infinite_values")
})

test_that("ecod() refuses one row and zero columns", {
  expect_error(ecod(make_df()[1, ]), class = "oddity_error_too_few_rows")
  expect_error(ecod(matrix(1:3, nrow = 1)), class = "oddity_error_too_few_rows")
  expect_error(ecod(data.frame(row.names = 1:3)), class = "oddity_error_no_columns")
})

test_that("ecod() refuses bad contamination", {
  df <- make_df()
  expect_error(ecod(df, contamination = 0), class = "oddity_error_out_of_range")
  expect_error(ecod(df, contamination = 0.6), class = "oddity_error_out_of_range")
  expect_error(ecod(df, contamination = "a"), class = "oddity_error_bad_type")
  expect_error(ecod(df, contamination = c(0.1, 0.2)), class = "oddity_error_bad_length")
  expect_error(ecod(df, contamination = NA), class = "oddity_error_bad_type")
  expect_error(ecod(df, contamination = NA_real_), class = "oddity_error_missing_value")
  expect_error(ecod(~ ., df, contamination = 0.6), class = "oddity_error_out_of_range")
  expect_no_error(ecod(df, contamination = 0.5))
})

test_that("ecod() refuses inputs that are not tables", {
  expect_error(ecod(list(a = 1:3, b = 4:6)), class = "oddity_error_bad_input")
  expect_error(ecod(1:10), class = "oddity_error_bad_input")
  expect_error(ecod("a"), class = "oddity_error_bad_input")
  expect_error(ecod(NULL), class = "oddity_error_bad_input")
})

test_that("ecod.formula() refuses a response and a bad data argument", {
  df <- make_df()
  expect_error(ecod(a ~ b + c, df), class = "oddity_error_formula_response")
  expect_error(ecod(a ~ ., df), class = "oddity_error_formula_response")
  expect_error(ecod(~ a + b), class = "oddity_error_not_data_frame")
  expect_error(ecod(~ a + b, as.matrix(df)), class = "oddity_error_not_data_frame")
  expect_error(ecod(~ a + zzz, df), class = "oddity_error_bad_formula")
  expect_error(ecod(~ a + f, cbind(df, f = factor(1:8))), class = "oddity_error_non_numeric")
  df$a[1] <- NA
  expect_error(ecod(~ a + b, df), class = "oddity_error_missing_values")
})

test_that("ecod() refuses unused arguments", {
  df <- make_df()
  expect_error(ecod(df, contaminaton = 0.2), class = "oddity_error_unused_arguments")
  expect_error(ecod(~ ., df, 0.2, 3), class = "oddity_error_unused_arguments")
})

test_that("ecod() error messages are informative", {
  df <- make_df()
  expect_snapshot(ecod(cbind(df, f = factor(1:8), s = letters[1:8])), error = TRUE)
  df_na <- df
  df_na$a[c(2, 4)] <- NA
  df_na$c[4] <- NaN
  expect_snapshot(ecod(df_na), error = TRUE)
  expect_snapshot(ecod(df, contamination = 0.6), error = TRUE)
  expect_snapshot(ecod(list(a = 1:3)), error = TRUE)
  expect_snapshot(ecod(a ~ b, df), error = TRUE)
  expect_snapshot(ecod(~ a + zzz, df), error = TRUE)
  expect_snapshot(ecod(df, contaminaton = 0.2), error = TRUE)
  expect_snapshot(invisible(ecod(cbind(df, k = 1))))
})

# formula terms -----------------------------------------------------------------

test_that("ecod.formula() drops variables removed with `-`", {
  df <- make_df()
  fit <- ecod(~ . - a, df)
  expect_identical(fit$feature_names, c("b", "c"))
  expect_identical(fit$train_scores, ecod(df[c("b", "c")])$train_scores)
  expect_identical(ecod(~ a + b + c - b, df)$feature_names, c("a", "c"))
})

test_that("ecod.formula() refuses interactions and offsets", {
  df <- make_df()
  expect_error(ecod(~ a * b, df), class = "oddity_error_bad_formula")
  expect_error(ecod(~ a + a:b, df), class = "oddity_error_bad_formula")
  expect_error(ecod(~ .^2, df), class = "oddity_error_bad_formula")
  expect_error(ecod(~ a + offset(b), df), class = "oddity_error_bad_formula")
  expect_error(ecod(~ ., df, contamination = 0.1, 1), class = "oddity_error_unused_arguments")
})

test_that("ecod.formula() refuses duplicated feature names", {
  df <- data.frame(a = 1:4, a = c(2, 1, 4, 3), check.names = FALSE)
  expect_error(ecod(df), class = "oddity_error_duplicate_columns")
})

test_that("the stored terms select the same columns from new data", {
  df <- make_df()
  fit <- ecod(~ . - a + log(b), df)
  expect_identical(fit$feature_names, c("b", "c", "log(b)"))
  new <- data.frame(c = c(1, 2), b = c(5, 6), a = c(0, 0), extra = c(9, 9))
  mf <- oddity_model_frame(fit$terms, new, call = NULL)
  expect_identical(names(mf$x), fit$feature_names)
  expect_identical(mf$x$`log(b)`, log(new$b))
})

test_that("formula term errors are informative", {
  df <- make_df()
  expect_snapshot(ecod(~ a * b, df), error = TRUE)
  expect_snapshot(ecod(~ a + offset(b), df), error = TRUE)
})

test_that("ecod.formula() handles non-syntactic column names", {
  df <- make_df()
  d2 <- data.frame(`my var` = df$a, b = df$b, check.names = FALSE)
  expected <- ecod(d2)$train_scores

  fit <- ecod(~ ., d2)
  expect_identical(fit$feature_names, c("my var", "b"))
  expect_identical(fit$train_scores, expected)

  fit <- ecod(~ `my var` + b, d2)
  expect_identical(fit$feature_names, c("my var", "b"))
  expect_identical(fit$train_scores, expected)

  fit <- ecod(~ log(`my var`) + b, d2)
  expect_identical(fit$feature_names, c("log(`my var`)", "b"))
  expect_identical(
    fit$train_scores,
    ecod(data.frame(l = log(d2$`my var`), b = d2$b))$train_scores
  )

  fit <- ecod(~ . - b, d2)
  expect_identical(fit$feature_names, "my var")
})

test_that("stored terms with non-syntactic names select the same columns", {
  df <- make_df()
  d2 <- data.frame(`my var` = df$a, b = df$b, c = df$c, check.names = FALSE)
  fit <- ecod(~ . - c + log(`my var`), d2)
  expect_identical(fit$feature_names, c("my var", "b", "log(`my var`)"))
  new <- data.frame(extra = 1:2, b = c(5, 6), c = 0, `my var` = c(2, 3), check.names = FALSE)
  mf <- oddity_model_frame(fit$terms, new, call = NULL)
  expect_identical(names(mf$x), fit$feature_names)
  expect_identical(mf$x[["my var"]], new$`my var`)
  expect_identical(mf$x[["log(`my var`)"]], log(new$`my var`))
})

test_that("a formula without terms has no columns", {
  expect_error(ecod(~ 1, make_df()), class = "oddity_error_no_columns")
})
