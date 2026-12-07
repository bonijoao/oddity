test_that("oddity_prepare_x() turns a numeric matrix into a double matrix", {
  m <- matrix(c(1, 2, 3, 4, 5, 7), ncol = 2, dimnames = list(NULL, c("a", "b")))
  out <- oddity_prepare_x(m)
  expect_true(is.matrix(out))
  expect_identical(typeof(out), "double")
  expect_identical(colnames(out), c("a", "b"))
  expect_identical(unname(out), unname(m))
})

test_that("oddity_prepare_x() accepts integer matrices and columns", {
  m <- matrix(1:6, ncol = 2)
  out <- oddity_prepare_x(m)
  expect_identical(typeof(out), "double")
  expect_identical(unname(out), matrix(as.double(1:6), ncol = 2))

  df <- data.frame(a = 1:4, b = c(0.5, 1.5, 2, 9))
  out <- oddity_prepare_x(df)
  expect_identical(typeof(out), "double")
  expect_identical(out[, "a"], as.double(1:4))
  expect_identical(out[, "b"], df$b)
})

test_that("oddity_prepare_x() generates V1..Vp names when missing", {
  out <- oddity_prepare_x(matrix(c(1, 2, 3, 4, 5, 7), ncol = 2))
  expect_identical(colnames(out), c("V1", "V2"))

  m <- matrix(c(1, 2, 3, 4, 5, 7), ncol = 2, dimnames = list(NULL, c("a", "")))
  expect_identical(colnames(oddity_prepare_x(m)), c("a", "V2"))
})

test_that("oddity_prepare_x() drops row names", {
  df <- data.frame(a = c(1, 2, 3), row.names = c("r1", "r2", "r3"))
  expect_null(rownames(oddity_prepare_x(df)))
})

test_that("oddity_prepare_x() accepts tibbles, one column and two rows", {
  tbl <- structure(
    data.frame(a = c(1, 2, 3), b = c(3L, 1L, 2L)),
    class = c("tbl_df", "tbl", "data.frame")
  )
  out <- oddity_prepare_x(tbl)
  expect_identical(colnames(out), c("a", "b"))
  expect_identical(dim(oddity_prepare_x(data.frame(a = c(1, 2, 3)))), c(3L, 1L))
  expect_identical(dim(oddity_prepare_x(matrix(c(1, 2), ncol = 1))), c(2L, 1L))
})

test_that("oddity_prepare_x() refuses non-numeric columns", {
  expect_error(
    oddity_prepare_x(data.frame(a = 1:3, f = factor(c("u", "v", "u")))),
    class = "oddity_error_non_numeric"
  )
  expect_error(
    oddity_prepare_x(data.frame(a = 1:3, s = c("u", "v", "u"))),
    class = "oddity_error_non_numeric"
  )
  expect_error(
    oddity_prepare_x(data.frame(a = 1:3, l = c(TRUE, FALSE, TRUE))),
    class = "oddity_error_non_numeric"
  )
  expect_error(
    oddity_prepare_x(matrix(c(TRUE, FALSE, TRUE, TRUE), ncol = 2)),
    class = "oddity_error_non_numeric"
  )
  expect_error(
    oddity_prepare_x(matrix(c("1", "2", "3", "4"), ncol = 2)),
    class = "oddity_error_non_numeric"
  )
  df <- data.frame(a = 1:3)
  df$d <- as.Date("2026-01-01") + 0:2
  expect_error(oddity_prepare_x(df), class = "oddity_error_non_numeric")
  df <- data.frame(a = 1:3)
  df$l <- list(1, 2, 3)
  expect_error(oddity_prepare_x(df), class = "oddity_error_non_numeric")
})

test_that("non-numeric errors name the columns and suggest step_dummy()", {
  err <- expect_error(
    oddity_prepare_x(data.frame(a = 1:3, f = factor(1:3), s = c("u", "v", "w"))),
    class = "oddity_error"
  )
  msg <- conditionMessage(err)
  expect_match(msg, "`f`", fixed = TRUE)
  expect_match(msg, "`s`", fixed = TRUE)
  expect_no_match(msg, "`a`", fixed = TRUE)
  expect_match(msg, "step_dummy", fixed = TRUE)
})

test_that("oddity_prepare_x() refuses missing values", {
  expect_error(
    oddity_prepare_x(data.frame(a = c(1, NA, 3), b = c(1, 2, 3))),
    class = "oddity_error_missing_values"
  )
  expect_error(
    oddity_prepare_x(data.frame(a = c(1, NaN, 3), b = c(1, 2, 3))),
    class = "oddity_error_missing_values"
  )
  expect_error(
    oddity_prepare_x(matrix(c(1, 2, NA_integer_, 4L), ncol = 2)),
    class = "oddity_error_missing_values"
  )
})

test_that("missing-value errors name the columns and count the rows", {
  df <- data.frame(a = c(1, NA, 3, NA), b = c(NaN, 2, 3, 4), c = c(1, 2, 3, 4))
  err <- expect_error(oddity_prepare_x(df), class = "oddity_error_missing_values")
  msg <- conditionMessage(err)
  expect_match(msg, "`a`", fixed = TRUE)
  expect_match(msg, "`b`", fixed = TRUE)
  expect_no_match(msg, "`c`", fixed = TRUE)
  expect_match(msg, "3 rows", fixed = TRUE)
})

test_that("oddity_prepare_x() refuses infinite values", {
  expect_error(
    oddity_prepare_x(data.frame(a = c(1, Inf, 3))),
    class = "oddity_error_infinite_values"
  )
  err <- expect_error(
    oddity_prepare_x(matrix(c(1, 2, 3, -Inf), ncol = 2, dimnames = list(NULL, c("a", "b")))),
    class = "oddity_error_infinite_values"
  )
  expect_match(conditionMessage(err), "`b`", fixed = TRUE)
})

test_that("oddity_prepare_x() refuses fewer than two rows", {
  expect_error(oddity_prepare_x(data.frame(a = 1)), class = "oddity_error_too_few_rows")
  expect_error(
    oddity_prepare_x(matrix(numeric(), ncol = 2)),
    class = "oddity_error_too_few_rows"
  )
})

test_that("oddity_prepare_x(train = FALSE) accepts a single row", {
  out <- oddity_prepare_x(data.frame(a = 1, b = 2), train = FALSE)
  expect_identical(dim(out), c(1L, 2L))
})

test_that("oddity_prepare_x() refuses inputs without columns", {
  expect_error(
    oddity_prepare_x(data.frame(row.names = 1:3)),
    class = "oddity_error_no_columns"
  )
  expect_error(
    oddity_prepare_x(matrix(numeric(), nrow = 3, ncol = 0)),
    class = "oddity_error_no_columns"
  )
})

test_that("oddity_prepare_x() refuses inputs that are not tables", {
  expect_error(oddity_prepare_x(list(a = 1:3)), class = "oddity_error_bad_input")
  expect_error(oddity_prepare_x(1:3), class = "oddity_error_bad_input")
  expect_error(oddity_prepare_x(NULL), class = "oddity_error_bad_input")
})

test_that("constant columns raise a classed warning naming them", {
  df <- data.frame(a = c(1, 2, 3), k = c(5, 5, 5), z = c(0L, 0L, 0L))
  w <- expect_warning(
    out <- oddity_prepare_x(df),
    class = "oddity_warning_constant_column"
  )
  expect_s3_class(w, "oddity_warning")
  expect_match(conditionMessage(w), "`k`", fixed = TRUE)
  expect_match(conditionMessage(w), "`z`", fixed = TRUE)
  expect_no_match(conditionMessage(w), "`a`", fixed = TRUE)
  expect_identical(dim(out), c(3L, 3L))
})

test_that("near-constant columns do not warn", {
  x <- 1e10 + c(0, 0, 2^-19)
  expect_no_warning(oddity_prepare_x(data.frame(a = c(1, 2, 3), x = x)))
})

test_that("constant columns do not warn outside training", {
  expect_no_warning(oddity_prepare_x(data.frame(a = c(1, 1)), train = FALSE))
})

test_that("input error messages are informative", {
  expect_snapshot(
    oddity_prepare_x(data.frame(a = 1:3, f = factor(1:3), s = c("u", "v", "w"))),
    error = TRUE
  )
  expect_snapshot(
    oddity_prepare_x(data.frame(a = c(1, NA, 3, NA), b = c(NaN, 2, 3, 4))),
    error = TRUE
  )
  expect_snapshot(oddity_prepare_x(data.frame(a = c(1, Inf, 3))), error = TRUE)
  expect_snapshot(oddity_prepare_x(data.frame(a = 1)), error = TRUE)
  expect_snapshot(oddity_prepare_x(data.frame(row.names = 1:3)), error = TRUE)
  expect_snapshot(oddity_prepare_x(list(a = 1:3)), error = TRUE)
  expect_snapshot(invisible(oddity_prepare_x(data.frame(a = 1:3, k = c(2, 2, 2)))))
})

test_that("long column lists are truncated in messages", {
  df <- as.data.frame(matrix(NA_real_, nrow = 3, ncol = 7))
  err <- expect_error(oddity_prepare_x(df), class = "oddity_error_missing_values")
  expect_match(conditionMessage(err), "`V5`, and 2 more", fixed = TRUE)
  expect_no_match(conditionMessage(err), "`V6`", fixed = TRUE)
})

test_that("oddity_prepare_x() refuses duplicated column names", {
  m <- cbind(a = c(1, 2, 3), a = c(4, 5, 7))
  err <- expect_error(oddity_prepare_x(m), class = "oddity_error_duplicate_columns")
  expect_s3_class(err, "oddity_error")
  df <- data.frame(a = 1:3, b = 4:6, a = 7:9, check.names = FALSE)
  expect_error(oddity_prepare_x(df), class = "oddity_error_duplicate_columns")
  expect_error(
    oddity_prepare_x(cbind(data.frame(a = 1:3), data.frame(a = 4:6))),
    class = "oddity_error_duplicate_columns"
  )
})

test_that("filled names never create duplicates silently", {
  m <- matrix(c(1, 2, 3, 4, 5, 7), ncol = 2, dimnames = list(NULL, c("V2", "")))
  err <- expect_error(oddity_prepare_x(m), class = "oddity_error_duplicate_columns")
  expect_match(conditionMessage(err), "`V2`", fixed = TRUE)
  m <- matrix(c(1, 2, 3, 4, 5, 7), ncol = 2, dimnames = list(NULL, c(NA, "V1")))
  expect_error(oddity_prepare_x(m), class = "oddity_error_duplicate_columns")
  expect_error(
    oddity_prepare_x(matrix(1:6, ncol = 3, dimnames = list(NULL, c("", "V3", "")))),
    class = "oddity_error_duplicate_columns"
  )
  out <- oddity_prepare_x(matrix(1:6, ncol = 3, dimnames = list(NULL, c("", "V2", ""))))
  expect_identical(colnames(out), c("V1", "V2", "V3"))
  expect_false(anyDuplicated(colnames(out)) > 0L)
})

test_that("duplicate-name errors are informative", {
  expect_snapshot(
    oddity_prepare_x(data.frame(a = 1:3, b = 4:6, a = 7:9, b = 1:3, check.names = FALSE)),
    error = TRUE
  )
})
