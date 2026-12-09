# Input batteries shared by every detector. Each detector (ecod(), copod(),
# ...) has the same methods and arguments and the same input plumbing, so the
# same valid and wrong inputs apply to all of them.

input_df <- function() {
  data.frame(
    a = c(1.2, 3.4, 2.2, 0.7, 9.9, 2.8, 3.1, 1.9),
    b = c(10L, 12L, 11L, 10L, 30L, 12L, 9L, 11L),
    c = c(0.5, -0.3, 0.1, 0.0, 2.2, -1.4, 0.8, 0.3)
  )
}

# A classed oddity error that also has the parent class `oddity_error`.
expect_oddity_error <- function(object, class) {
  cnd <- expect_error(object, class = class)
  expect_s3_class(cnd, "oddity_error")
  invisible(cnd)
}

# Wrong inputs: each must be a classed oddity error, with the parent class.
expect_oddity_input_errors <- function(fun) {
  df <- input_df()

  # Column types
  expect_oddity_error(fun(cbind(df, f = factor(1:8))), class = "oddity_error_non_numeric")
  expect_oddity_error(fun(cbind(df, s = letters[1:8])), class = "oddity_error_non_numeric")
  expect_oddity_error(fun(cbind(df, l = rep(c(TRUE, FALSE), 4))), class = "oddity_error_non_numeric")

  # Missing and infinite values
  df_na <- df
  df_na$a[2] <- NA
  expect_oddity_error(fun(df_na), class = "oddity_error_missing_values")
  df_na$a[2] <- NaN
  expect_oddity_error(fun(df_na), class = "oddity_error_missing_values")
  expect_oddity_error(fun(as.matrix(df_na)), class = "oddity_error_missing_values")
  df_inf <- df
  df_inf$c[3] <- Inf
  expect_oddity_error(fun(df_inf), class = "oddity_error_infinite_values")
  expect_oddity_error(fun(as.matrix(df_inf)), class = "oddity_error_infinite_values")
  df_inf$c[3] <- -Inf
  expect_oddity_error(fun(df_inf), class = "oddity_error_infinite_values")

  # Dimensions
  expect_oddity_error(fun(df[1, ]), class = "oddity_error_too_few_rows")
  expect_oddity_error(fun(matrix(1:3, nrow = 1)), class = "oddity_error_too_few_rows")
  expect_oddity_error(fun(data.frame(row.names = 1:3)), class = "oddity_error_no_columns")
  expect_oddity_error(fun(matrix(numeric(), nrow = 3)), class = "oddity_error_no_columns")
  expect_oddity_error(fun(~ 1, df), class = "oddity_error_no_columns")
  dup <- data.frame(a = 1:4, a = c(2, 1, 4, 3), check.names = FALSE)
  expect_oddity_error(fun(dup), class = "oddity_error_duplicate_columns")

  # contamination
  expect_oddity_error(fun(df, contamination = 0), class = "oddity_error_out_of_range")
  expect_oddity_error(fun(df, contamination = 0.6), class = "oddity_error_out_of_range")
  expect_oddity_error(fun(df, contamination = -0.1), class = "oddity_error_out_of_range")
  expect_oddity_error(fun(df, contamination = "a"), class = "oddity_error_bad_type")
  expect_oddity_error(fun(df, contamination = c(0.1, 0.2)), class = "oddity_error_bad_length")
  expect_oddity_error(fun(df, contamination = NA), class = "oddity_error_bad_type")
  expect_oddity_error(fun(df, contamination = NA_real_), class = "oddity_error_na_argument")
  expect_oddity_error(fun(as.matrix(df), contamination = 0.6), class = "oddity_error_out_of_range")
  expect_oddity_error(fun(~ ., df, contamination = 0.6), class = "oddity_error_out_of_range")
  expect_no_error(fun(df, contamination = 0.5))

  # Inputs that are not tables
  expect_oddity_error(fun(list(a = 1:3, b = 4:6)), class = "oddity_error_bad_input")
  expect_oddity_error(fun(1:10), class = "oddity_error_bad_input")
  expect_oddity_error(fun("a"), class = "oddity_error_bad_input")
  expect_oddity_error(fun(NULL), class = "oddity_error_bad_input")

  # Formulas
  expect_oddity_error(fun(a ~ b + c, df), class = "oddity_error_formula_response")
  expect_oddity_error(fun(a ~ ., df), class = "oddity_error_formula_response")
  expect_oddity_error(fun(~ a + b), class = "oddity_error_not_data_frame")
  expect_oddity_error(fun(~ a + b, as.matrix(df)), class = "oddity_error_not_data_frame")
  expect_oddity_error(fun(~ a + zzz, df), class = "oddity_error_bad_formula")
  expect_oddity_error(fun(~ a * b, df), class = "oddity_error_bad_formula")
  expect_oddity_error(fun(~ a + a:b, df), class = "oddity_error_bad_formula")
  expect_oddity_error(fun(~ .^2, df), class = "oddity_error_bad_formula")
  expect_oddity_error(fun(~ a + offset(b), df), class = "oddity_error_bad_formula")
  expect_oddity_error(fun(~ scale(a), df), class = "oddity_error_bad_formula")
  expect_oddity_error(fun(~ poly(a, 2) + b, df), class = "oddity_error_bad_formula")
  expect_oddity_error(fun(~ a + f, cbind(df, f = factor(1:8))), class = "oddity_error_non_numeric")
  df_na <- df
  df_na$a[1] <- NA
  expect_oddity_error(fun(~ a + b, df_na), class = "oddity_error_missing_values")

  # Unused arguments
  expect_oddity_error(fun(df, contaminaton = 0.2), class = "oddity_error_unused_arguments")
  expect_oddity_error(fun(as.matrix(df), 0.2, 3), class = "oddity_error_unused_arguments")
  expect_oddity_error(fun(~ ., df, 0.2, 3), class = "oddity_error_unused_arguments")
  expect_oddity_error(fun(~ ., df, contamination = 0.1, 1), class = "oddity_error_unused_arguments")

}

# Valid inputs: equivalent forms give identical scores; edge cases work.
expect_oddity_valid_inputs <- function(fun) {
  df <- input_df()
  tbl <- structure(df, class = c("tbl_df", "tbl", "data.frame"))
  expected <- fun(df)$train_scores
  expect_length(expected, 8L)
  expect_true(all(is.finite(expected)))

  # Matrix, data frame, tibble and formula
  expect_identical(fun(as.matrix(df))$train_scores, expected)
  expect_identical(fun(tbl)$train_scores, expected)
  expect_identical(fun(~ a + b + c, df)$train_scores, expected)
  expect_identical(fun(~ ., df)$train_scores, expected)
  expect_identical(fun(~ ., tbl)$train_scores, expected)
  df_extra <- df
  df_extra$extra <- c(5, 1, 2, 3, 4, 6, 8, 7)
  expect_identical(fun(~ a + b + c, df_extra)$train_scores, expected)

  # Integer and double columns
  m_int <- as.matrix(df["b"])
  expect_identical(fun(m_int)$train_scores, fun(df["b"] * 1.0)$train_scores)

  # Removing variables with `-`
  fit <- fun(~ . - a, df)
  expect_identical(fit$feature_names, c("b", "c"))
  expect_identical(fit$train_scores, fun(df[c("b", "c")])$train_scores)
  expect_identical(fun(~ a + b + c - b, df)$feature_names, c("a", "c"))

  # One column, two rows, tied values
  expect_length(fun(data.frame(a = c(1, 5, 2)))$train_scores, 3L)
  two <- fun(matrix(c(1, 2, 3, 5), ncol = 2))
  expect_length(two$train_scores, 2L)
  expect_true(all(is.finite(two$train_scores)))
  tied <- fun(data.frame(a = c(1, 1, 2, 2, 2, 9), b = c(3L, 3L, 3L, 4L, 1L, 3L)))
  expect_true(all(is.finite(tied$train_scores)))
  expect_identical(tied$train_scores[1], tied$train_scores[2])

  # A constant column warns, contributes 0 and keeps the scores finite
  expect_warning(
    with_k <- fun(cbind(df, k = 1)),
    class = "oddity_warning_constant_column"
  )
  expect_true(all(is.finite(with_k$train_scores)))
  expect_equal(with_k$train_scores, expected)
}
