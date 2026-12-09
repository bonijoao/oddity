set.seed(42)
method_data <- function() {
  data.frame(a = rnorm(30), b = rexp(30), c = -rexp(30), z = rep(1:5 - 3, 6))
}
detectors <- list(ecod = ecod, copod = copod)

for (nm in names(detectors)) {
  fun <- detectors[[nm]]
  test_that(paste("augment preserves rows and columns:", nm), {
    df <- method_data()
    df$extra <- letters[1:30 %% 26 + 1]
    fit <- fun(df[c("c", "a", "b")], contamination = 0.1)
    out <- augment(fit, df)
    expect_s3_class(out, "tbl_df")
    expect_identical(names(out), c(names(df), ".score", ".outlier"))
    expect_equal(nrow(out), nrow(df))
    expect_identical(out$extra, df$extra)
    expect_equal(out$.score, predict(fit, df))
    expect_identical(out$.outlier, predict(fit, df, type = "class"))
    expect_s3_class(augment(fit, tibble::as_tibble(df)), "tbl_df")
    m <- augment(fit, as.matrix(df[c("a", "b", "c")]))
    expect_identical(names(m), c("a", "b", "c", ".score", ".outlier"))
    expect_s3_class(m, "tbl_df")
  })

  test_that(paste("augment wrong inputs:", nm), {
    df <- method_data()
    fit <- fun(df, contamination = 0.1)
    expect_error(augment(fit), class = "oddity_error_missing_new_data")
    expect_error(augment(fit, df["a"]), class = "oddity_error_missing_columns")
    expect_error(augment(fit, df, 1), class = "oddity_error_unused_arguments")
    expect_error(augment(fit, df, foo = 1), class = "oddity_error_unused_arguments")
    expect_error(augment(fit, "a"), class = "oddity_error_bad_input")
  })

  test_that(paste("tidy tails follow skewness:", nm), {
    df <- data.frame(
      sym = rep(-2:2, 6), r = exp(rnorm(30)), l = -exp(rnorm(30))
    )
    out <- tidy(fun(df))
    expect_s3_class(out, "tbl_df")
    expect_identical(names(out), c("variable", "skewness", "tail"))
    expect_identical(out$variable, names(df))
    expect_identical(out$tail, c("both", "right", "left"))
    expect_equal(out$skewness[1], 0)
    expect_true(out$skewness[2] > 0 && out$skewness[3] < 0)
    expect_equal(nrow(tidy(fun(method_data()))), 4L)
    expect_error(tidy(fun(df), 1), class = "oddity_error_unused_arguments")
  })

  test_that(paste("tidy gives 0 skewness for a constant column:", nm), {
    df <- data.frame(a = c(1, 2, 7, 3, 4), k = 1)
    suppressWarnings(fit <- fun(df))
    out <- tidy(fit)
    expect_equal(out$skewness[2], 0)
    expect_identical(out$tail[2], "both")
  })

  test_that(paste("print:", nm), {
    set.seed(1)
    fit <- fun(data.frame(a = rnorm(40), b = rexp(40)), contamination = 0.1)
    expect_snapshot(print(fit))
    expect_identical(withVisible(print(fit))$visible, FALSE)
  })
}

test_that("augment refuses reserved column names", {
  df <- method_data()
  fit <- ecod(df)
  for (nm in c(".score", ".outlier")) {
    bad <- df
    bad[[nm]] <- 1
    expect_error(augment(fit, bad), class = "oddity_error_reserved_names")
  }
  both <- cbind(df, .score = 1, .outlier = 2)
  expect_error(augment(fit, both), class = "oddity_error_reserved_names")
  expect_snapshot(augment(fit, both), error = TRUE)
})

test_that("augment .outlier equals predict class; ties are inliers", {
  df <- method_data()
  fit <- copod(df, contamination = 0.2)
  expect_identical(augment(fit, df)$.outlier, predict(fit, df, type = "class"))
  expect_identical(score_class(c(1, 2, 3), 2), factor(c("inlier", "inlier", "outlier"), levels = c("outlier", "inlier")))
  expect_identical(
    sum(score_class(fit$train_scores, fit$threshold) == "outlier"),
    sum(predict(fit, type = "class") == "outlier")
  )
})

test_that("augment refuses reserved column names of a matrix", {
  m <- as.matrix(method_data())
  fit <- ecod(m)
  expect_error(augment(fit, cbind(m, .score = 1)), class = "oddity_error_reserved_names")
  expect_error(augment(fit, cbind(m, .outlier = 1)), class = "oddity_error_reserved_names")
})
