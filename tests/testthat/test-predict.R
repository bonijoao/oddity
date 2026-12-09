ref <- readRDS(test_path("fixtures", "pyod-reference.rds"))

# Scores of the rows of `new` (aligned) with the (count + 1) / (n + 1) tails
# of the training data and the skewness `skew`.
plus_one_scores <- function(fit, new, skew) {
  u <- ecdf_tail_scores(new, fit$state$sorted, skew, plus_one = TRUE)
  rowSums(pmax(u$left, u$right, u$skew))
}

# PyOD ------------------------------------------------------------------------

test_that("reference = 'train+new' reproduces PyOD's decision_function", {
  fit <- ecod(ref$data$gauss)
  scores <- predict(fit, ref$data$new, reference = "train+new")
  expect_equal(scores, ref$ecod$gauss_new$decision_function, tolerance = 1e-10)
})

test_that("predict(fit) returns the training scores, whatever the reference", {
  fit <- ecod(ref$data$gauss)
  expect_identical(predict(fit), fit$train_scores)
  expect_identical(predict(fit, reference = "train+new"), fit$train_scores)
  expect_equal(predict(fit), ref$ecod$gauss$scores, tolerance = 1e-10)
})

test_that("predict(fit, training data) differs from predict(fit)", {
  fit <- ecod(ref$data$gauss)
  again <- predict(fit, ref$data$gauss)
  expect_length(again, fit$n_train)
  expect_false(isTRUE(all.equal(again, fit$train_scores)))
  # Each training row is counted once in the data and once as the new row.
  expect_equal(again, plus_one_scores(fit, ref$data$gauss, fit$state$skewness))
})

# reference = "train" ------------------------------------------------------------

test_that("reference = 'train' scores a row the same alone, in a batch or repeated", {
  fit <- ecod(ref$data$gauss)
  new <- ref$data$new
  batch <- predict(fit, new)
  alone <- vapply(
    seq_len(nrow(new)), function(i) predict(fit, new[i, , drop = FALSE]), numeric(1)
  )
  expect_identical(alone, batch)
  repeated <- predict(fit, new[c(3, 3, 3, 1, 3), ])
  expect_identical(repeated, batch[c(3, 3, 3, 1, 3)])
  expect_identical(predict(fit, new[30:1, ]), rev(batch))
})

test_that("reference = 'train' follows the (count + 1) / (n + 1) formula", {
  df <- input_df()
  fit <- ecod(df)
  new <- data.frame(a = c(2, 100, -100), b = c(11, 11, 11), c = c(0, 0, 0))
  X <- oddity_prepare_x(df)
  n <- nrow(X)
  skew <- oddity_skew(X)
  expected <- numeric(nrow(new))
  for (j in seq_len(ncol(X))) {
    ul <- -log((colSums(outer(X[, j], new[[j]], "<=")) + 1) / (n + 1))
    ur <- -log((colSums(outer(X[, j], new[[j]], ">=")) + 1) / (n + 1))
    us <- if (skew[[j]] < 0) ul else if (skew[[j]] > 0) ur else ul + ur
    expected <- expected + pmax(ul, ur, us)
  }
  expect_equal(predict(fit, new), expected)
})

test_that("values beyond the training range saturate and stay finite (Review Focus 1)", {
  fit <- ecod(ref$data$gauss)
  X <- ref$data$gauss
  mid <- apply(X, 2, stats::median)
  lo <- min(X[, "x1"])
  hi <- max(X[, "x1"])

  below <- matrix(mid, nrow = 4, ncol = 3, byrow = TRUE, dimnames = list(NULL, colnames(X)))
  below[, "x1"] <- c(lo - 1e-8, lo - 1, lo - 1e6, -.Machine$double.xmax)
  s_below <- predict(fit, below)
  expect_true(all(is.finite(s_below)))
  expect_identical(length(unique(s_below)), 1L)

  above <- below
  above[, "x1"] <- c(hi + 1e-8, hi + 1, hi + 1e6, .Machine$double.xmax)
  s_above <- predict(fit, above)
  expect_true(all(is.finite(s_above)))
  expect_identical(length(unique(s_above)), 1L)

  # Every column beyond its range: the largest possible score, still finite.
  far <- rbind(apply(X, 2, min) - 10, apply(X, 2, max) + 10)
  s_far <- predict(fit, far)
  expect_true(all(is.finite(s_far)))
  expect_gte(min(s_far), max(fit$train_scores))
  far2 <- rbind(apply(X, 2, min) - 1e6, apply(X, 2, max) + 1e6)
  expect_identical(predict(fit, far2), s_far)
})

test_that("tied new values get the training count of ties", {
  fit <- ecod(ref$data$ties)
  X <- ref$data$ties
  s <- predict(fit, X)
  expect_true(all(is.finite(s)))
  key <- paste(X[, 1], X[, 2])
  expect_gt(sum(duplicated(key)), 0L)
  for (k in unique(key[duplicated(key)])) {
    expect_identical(length(unique(s[key == k])), 1L)
  }
})

# One row (Review Focus 4) ------------------------------------------------------

test_that("a single new row works with both references", {
  fit <- ecod(ref$data$gauss)
  row <- ref$data$new[5, , drop = FALSE]
  for (r in c("train", "train+new")) {
    s <- predict(fit, row, reference = r)
    expect_length(s, 1L)
    expect_true(is.finite(s))
  }
})

test_that("one row with 'train+new' = 'train' tails with the recomputed skewness", {
  # With a batch of one row, the union has n + 1 values and the row is one of
  # them, so its PyOD tail count / (n + 1) is exactly (count_train + 1) / (n + 1):
  # the tails coincide with reference = "train". Only the skewness, recomputed
  # on the union, can differ.
  fit <- ecod(ref$data$gauss)
  X <- ref$data$gauss
  for (i in seq_len(nrow(ref$data$new))) {
    row <- ref$data$new[i, , drop = FALSE]
    skew_union <- oddity_skew(rbind(X, row))
    expect_equal(
      predict(fit, row, reference = "train+new"),
      plus_one_scores(fit, row, skew_union),
      tolerance = 1e-12
    )
    # When adding the row keeps the sign of every skewness, the tail picked
    # for each column is the same and the two references agree.
    if (identical(sign(skew_union), sign(fit$state$skewness))) {
      expect_equal(
        predict(fit, row, reference = "train+new"),
        predict(fit, row, reference = "train"),
        tolerance = 1e-12
      )
    }
  }
  # A central row cannot flip any skewness sign here: the agreement is tested.
  central <- matrix(apply(X, 2, stats::median), nrow = 1, dimnames = list(NULL, colnames(X)))
  expect_identical(sign(oddity_skew(rbind(X, central))), sign(fit$state$skewness))
  expect_equal(
    predict(fit, central, reference = "train+new"),
    predict(fit, central, reference = "train"),
    tolerance = 1e-12
  )
})

test_that("'train+new' depends on the batch", {
  fit <- ecod(ref$data$gauss)
  new <- ref$data$new
  batch <- predict(fit, new, reference = "train+new")
  first <- predict(fit, new[1:2, ], reference = "train+new")
  expect_false(isTRUE(all.equal(first, batch[1:2])))
})

# type = "class" ----------------------------------------------------------------

test_that("type = 'class' gives an outlier/inlier factor from the threshold", {
  fit <- ecod(ref$data$gauss)
  cls <- predict(fit, type = "class")
  expect_s3_class(cls, "factor")
  expect_identical(levels(cls), c("outlier", "inlier"))
  expect_length(cls, fit$n_train)
  expect_identical(as.integer(cls == "outlier"), ref$ecod$gauss$labels)
  expect_lte(abs(mean(cls == "outlier") - fit$contamination), 1 / fit$n_train)

  new <- ref$data$new
  scores <- predict(fit, new)
  cls_new <- predict(fit, new, type = "class")
  expect_identical(cls_new == "outlier", scores > fit$threshold)
  expect_identical(
    predict(fit, new, type = "class", reference = "train+new") == "outlier",
    predict(fit, new, reference = "train+new") > fit$threshold
  )
})

test_that("a score equal to the threshold is an inlier (strict >)", {
  fit <- ecod(data.frame(a = c(1, 5)), contamination = 0.5)
  expect_identical(fit$train_scores, rep(fit$threshold, 2))
  cls <- predict(fit, type = "class")
  expect_identical(as.character(cls), c("inlier", "inlier"))
})

test_that("contamination tracks the proportion of training outliers", {
  for (cont in c(0.05, 0.1, 0.25, 0.5)) {
    fit <- ecod(ref$data$skewed, contamination = cont)
    prop <- mean(predict(fit, type = "class") == "outlier")
    expect_lte(abs(prop - cont), 1 / fit$n_train)
  }
})

test_that("yardstick treats 'outlier' as the event", {
  skip_if_not_installed("yardstick")
  fit <- ecod(ref$data$gauss)
  X <- ref$data$gauss
  far <- rbind(apply(X, 2, min) - 10, apply(X, 2, max) + 10)
  pred <- predict(fit, far, type = "class")
  truth <- factor(c("outlier", "outlier"), levels = c("outlier", "inlier"))
  expect_identical(as.character(pred), c("outlier", "outlier"))
  expect_identical(yardstick::sens_vec(truth, pred), 1)

  truth <- factor(c("outlier", "inlier"), levels = c("outlier", "inlier"))
  expect_identical(yardstick::sens_vec(truth, pred), 1)
  expect_identical(yardstick::spec_vec(truth, pred), 0)
})

# Column alignment (Review Focus 3) --------------------------------------------

test_that("reordered and extra columns give the same scores", {
  fit <- ecod(ref$data$gauss)
  new <- ref$data$new
  expected <- predict(fit, new)
  df <- as.data.frame(new)
  expect_identical(predict(fit, df), expected)
  expect_identical(predict(fit, df[c("x3", "x1", "x2")]), expected)
  expect_identical(predict(fit, new[, c(2, 3, 1)]), expected)
  extra <- cbind(id = letters[1:30], df[3:1], z = 1, stringsAsFactors = FALSE)
  expect_identical(predict(fit, extra), expected)
  expect_identical(predict(fit, cbind(w = 0, new)), expected)
  expect_identical(
    predict(fit, df[c("x3", "x1", "x2")], reference = "train+new"),
    predict(fit, new, reference = "train+new")
  )
  tbl <- structure(df[3:1], class = c("tbl_df", "tbl", "data.frame"))
  expect_identical(predict(fit, tbl), expected)
})

test_that("an unnamed matrix with the right number of columns is used by position", {
  fit <- ecod(ref$data$gauss)
  new <- ref$data$new
  expect_identical(predict(fit, unname(new)), predict(fit, new))
  fit_unnamed <- ecod(unname(ref$data$gauss))
  expect_identical(predict(fit_unnamed, unname(new)), predict(fit, new))
})

test_that("integer and one-column data work", {
  df <- input_df()
  fit <- ecod(df)
  new <- data.frame(c = c(0, 1), b = c(11L, 40L), a = c(2L, 3L))
  expect_equal(predict(fit, new), predict(fit, data.frame(a = c(2, 3), b = c(11, 40), c = c(0, 1))))

  fit1 <- ecod(ref$data$onecol)
  s <- predict(fit1, data.frame(x1 = c(-100, 5, 100)))
  expect_length(s, 3L)
  expect_true(all(is.finite(s)))
  expect_identical(predict(fit1, c(-100, 5, 100) |> matrix(ncol = 1)), s)
})

test_that("missing columns are a classed error naming them", {
  fit <- ecod(ref$data$gauss)
  df <- as.data.frame(ref$data$new)
  expect_error(predict(fit, df["x1"]), class = "oddity_error_missing_columns")
  expect_error(predict(fit, ref$data$new[, -2]), class = "oddity_error_missing_columns")
  expect_error(
    predict(fit, data.frame(x1 = 1, x2 = 2, y = 3)),
    class = "oddity_error_missing_columns"
  )
  expect_snapshot(predict(fit, df["x2"]), error = TRUE)
})

test_that("an unnamed matrix with the wrong number of columns is a classed error", {
  fit <- ecod(ref$data$gauss)
  expect_error(
    predict(fit, unname(ref$data$new[, 1:2])),
    class = "oddity_error_dimension_mismatch"
  )
  expect_error(
    predict(fit, cbind(unname(ref$data$new), 0)),
    class = "oddity_error_dimension_mismatch"
  )
  expect_snapshot(predict(fit, unname(ref$data$new[, 1:2])), error = TRUE)
})

test_that("duplicated selected columns are refused", {
  fit <- ecod(input_df())
  new <- data.frame(a = 1, b = 2, c = 3, a = 4, check.names = FALSE)
  expect_error(predict(fit, new), class = "oddity_error_duplicate_columns")
})

# Formula fits --------------------------------------------------------------------

test_that("formula fits rebuild the columns from the terms", {
  df <- input_df()
  fit <- ecod(~ . - a + log(b), df)
  new <- data.frame(extra = c(9, 9), c = c(1, 2), a = c(0, 0), b = c(5, 60))
  direct <- ecod(data.frame(b = df$b, c = df$c, lb = log(df$b)))
  expect_identical(
    predict(fit, new),
    predict(direct, unname(cbind(new$b, new$c, log(new$b))))
  )
  expect_identical(predict(fit, new[c("b", "c")]), predict(fit, new))
  expect_identical(predict(fit, as.matrix(new)), predict(fit, new))
  expect_identical(predict(fit, df), predict(direct, unname(cbind(df$b, df$c, log(df$b)))))
})

test_that("formula fits handle non-syntactic names", {
  df <- input_df()
  d2 <- data.frame(`my var` = df$a, b = df$b, check.names = FALSE)
  fit <- ecod(~ log(`my var`) + b, d2)
  new <- data.frame(b = c(11, 50), `my var` = c(2, 20), check.names = FALSE)
  direct <- ecod(data.frame(l = log(d2$`my var`), b = d2$b))
  expect_identical(predict(fit, new), predict(direct, data.frame(l = log(new$`my var`), b = new$b)))
})

test_that("formula fits can use objects from the formula environment", {
  df <- input_df()
  k <- 10
  fit <- ecod(~ a + I(b - k), df)
  new <- data.frame(a = 2, b = 11)
  direct <- ecod(data.frame(a = df$a, bk = df$b - 10))
  expect_identical(predict(fit, new), predict(direct, data.frame(a = 2, bk = 1)))
})

test_that("a column of new_data does not shadow a formula constant", {
  df <- input_df()
  k <- 10
  fit <- ecod(~ a + I(b - k), df)
  expect_identical(
    predict(fit, data.frame(a = 2, b = 11, k = 1000)),
    predict(fit, data.frame(a = 2, b = 11))
  )
})

test_that("formula variables from the data never come from elsewhere", {
  # (a) a global vector named like a missing column, with the right length
  df <- input_df()
  fit <- ecod(~ ., df)
  withr_c <- function() {
    assign("c", rnorm(8) * 100, envir = globalenv())
    on.exit(rm("c", envir = globalenv()))
    predict(fit, df[c("a", "b")])
  }
  expect_error(withr_c(), class = "oddity_error_missing_columns")
  # ... also when it is in the formula environment itself
  c <- rnorm(8) * 100
  fit_local <- ecod(~ ., df)
  expect_error(predict(fit_local, df[c("a", "b")]), class = "oddity_error_missing_columns")
  rm(c)

  # (b) one row, with a column named like a base object
  d_pi <- data.frame(a = df$a, pi = df$c)
  fit_pi <- ecod(~ ., d_pi)
  expect_identical(fit_pi$data_vars, c("a", "pi"))
  expect_error(predict(fit_pi, data.frame(a = 1)), class = "oddity_error_missing_columns")
  fit_pi2 <- ecod(~ a + pi, d_pi)
  expect_error(predict(fit_pi2, data.frame(a = 1)), class = "oddity_error_missing_columns")
  expect_length(predict(fit_pi2, data.frame(pi = 0, a = 1)), 1L)
})

test_that("a formula fit given an unnamed matrix asks for column names", {
  df <- input_df()
  fit <- ecod(~ a + b, df)
  m <- unname(as.matrix(df[c("a", "b")]))
  expect_error(predict(fit, m), class = "oddity_error_missing_columns")
  expect_snapshot(predict(fit, m), error = TRUE)
  colnames(m) <- c("a", "b")
  expect_identical(predict(fit, m), predict(fit, df))
})

test_that("formula fits report missing variables", {
  df <- input_df()
  fit <- ecod(~ a + log(b), df)
  expect_error(predict(fit, data.frame(a = 1)), class = "oddity_error_missing_columns")
  fit_c <- ecod(~ a + c, df)
  expect_error(predict(fit_c, data.frame(a = 1)), class = "oddity_error_missing_columns")
  expect_snapshot(predict(fit, data.frame(a = 1, z = 2)), error = TRUE)
})

test_that("formula fits validate the rebuilt columns", {
  df <- input_df()
  fit <- ecod(~ a + log(b), df)
  expect_error(
    predict(fit, data.frame(a = 1, b = NA_real_)),
    class = "oddity_error_missing_values"
  )
  expect_error(predict(fit, data.frame(a = 1, b = 0)), class = "oddity_error_infinite_values")
  expect_error(
    predict(fit, data.frame(a = 1, b = factor("x"))),
    class = "oddity_error_bad_formula"
  )
  expect_error(predict(fit, list(a = 1, b = 2)), class = "oddity_error_bad_input")
})

# Errors -----------------------------------------------------------------------------

test_that("type and reference are validated", {
  fit <- ecod(input_df())
  expect_error(predict(fit, type = "prob"), class = "oddity_error_bad_choice")
  expect_error(predict(fit, type = "raw"), class = "oddity_error_bad_choice")
  expect_error(predict(fit, type = NA_character_), class = "oddity_error_na_argument")
  expect_error(predict(fit, type = 1), class = "oddity_error_bad_type")
  expect_error(predict(fit, type = c("class", "score")), class = "oddity_error_bad_length")
  expect_error(predict(fit, reference = "pyod"), class = "oddity_error_bad_choice")
  expect_error(predict(fit, reference = "fit"), class = "oddity_error_bad_choice")
  expect_error(predict(fit, input_df(), reference = "fit"), class = "oddity_error_bad_choice")
  expect_error(predict(fit, reference = NULL), class = "oddity_error_bad_type")
  expect_snapshot(predict(fit, type = "prob"), error = TRUE)
  expect_snapshot(predict(fit, reference = "pyod"), error = TRUE)
})

test_that("bad new_data is a classed error", {
  fit <- ecod(input_df())
  df <- input_df()
  df_na <- df
  df_na$b[2] <- NA
  expect_error(predict(fit, df_na), class = "oddity_error_missing_values")
  df_nan <- df
  df_nan$a[1] <- NaN
  expect_error(predict(fit, df_nan), class = "oddity_error_missing_values")
  df_inf <- df
  df_inf$c[3] <- -Inf
  expect_error(predict(fit, df_inf), class = "oddity_error_infinite_values")
  df_f <- df
  df_f$a <- factor(df$a)
  expect_error(predict(fit, df_f), class = "oddity_error_non_numeric")
  expect_error(predict(fit, as.matrix(df) > 1), class = "oddity_error_non_numeric")
  expect_error(predict(fit, 1:3), class = "oddity_error_bad_input")
  expect_error(predict(fit, "a"), class = "oddity_error_bad_input")
  expect_error(predict(fit, list(a = 1, b = 2, c = 3)), class = "oddity_error_bad_input")
  expect_snapshot(predict(fit, df_na), error = TRUE)
  expect_snapshot(predict(fit, df_f), error = TRUE)
})

test_that("unknown arguments are refused", {
  fit <- ecod(input_df())
  expect_error(predict(fit, newdata = input_df()), class = "oddity_error_unused_arguments")
  expect_error(predict(fit, input_df(), "score", "train", 1), class = "oddity_error_unused_arguments")
})

test_that("predict() returns plain vectors", {
  fit <- ecod(input_df())
  new <- input_df()
  rownames(new) <- letters[1:8]
  s <- predict(fit, new)
  expect_type(s, "double")
  expect_null(names(s))
  expect_length(predict(fit, new[0, ]), 0L)
  expect_length(predict(fit, new[0, ], type = "class"), 0L)
})

test_that("reference = 'train' keeps the training tail when PyOD's skewness flips", {
  # A left-skewed column; a new row far to the right turns the skewness of
  # the union positive. The tail probabilities agree (1 / (n + 1) on the
  # right), but "train" keeps the left tail of the training data while
  # "train+new" (PyOD) uses the right one.
  X <- cbind(a = c(-20, -9, -6, -4, -3, -2, -1.5, -1, -0.5, 0,
                   0.2, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 1, 1.1))
  n <- nrow(X)
  row <- cbind(a = 50)
  fit <- copod(X)
  expect_lt(fit$state$skewness[["a"]], 0)
  expect_gt(oddity_skew(rbind(X, row))[["a"]], 0)
  expect_identical(tidy(fit)$tail, "left")
  expect_equal(predict(fit, row), log(n + 1) / 2)
  expect_equal(predict(fit, row, reference = "train+new"), log(n + 1))
})

test_that("a new value in a constant training column contributes log(n + 1)", {
  df <- input_df()
  n <- nrow(df)
  row <- df[c(2, 5), ]
  for (fun in list(ecod, copod)) {
    fit <- suppressWarnings(fun(cbind(df, k = 1)))
    same <- predict(fit, cbind(row, k = 1))
    # The value seen in training contributes 0 ...
    expect_equal(same, predict(fun(df), row))
    # ... and any other value the largest possible amount, from both tails.
    expect_equal(predict(fit, cbind(row, k = 2)), same + log(n + 1))
    expect_equal(predict(fit, cbind(row, k = -3)), same + log(n + 1))
  }
})
