test_that("oddity_abort() builds classed errors", {
  err <- expect_error(oddity_abort("boom", "some_reason"),
                      class = "oddity_error_some_reason")
  expect_s3_class(err, "oddity_error")
  expect_match(conditionMessage(err), "boom")
  expect_error(oddity_abort("boom", "other"), class = "oddity_error")
})

test_that("oddity_abort() forwards bullets", {
  err <- expect_error(
    oddity_abort("head", "r", x = "bad", i = "hint"),
    class = "oddity_error_r"
  )
  expect_match(conditionMessage(err), "bad")
  expect_match(conditionMessage(err), "hint")
})

test_that("oddity_warn() builds classed warnings", {
  w <- expect_warning(oddity_warn("careful", "some_reason"),
                      class = "oddity_warning_some_reason")
  expect_s3_class(w, "oddity_warning")
  expect_warning(oddity_warn("careful", "other"), class = "oddity_warning")
})

test_that("check_number() accepts valid values invisibly", {
  expect_invisible(check_number(1, "x"))
  expect_identical(withVisible(check_number(2L, "x"))$value, 2L)
  expect_no_error(check_number(-5, "x"))
  expect_no_error(check_number(0, "x", min = 0, max = 1))
  expect_no_error(check_number(1, "x", min = 0, max = 1))
})

test_that("check_number() rejects wrong types", {
  expect_error(check_number("a", "x"), class = "oddity_error_bad_type")
  expect_error(check_number(NULL, "x"), class = "oddity_error_bad_type")
  expect_error(check_number(TRUE, "x"), class = "oddity_error_bad_type")
  expect_error(check_number(list(1), "x"), class = "oddity_error_bad_type")
  expect_error(check_number(factor("a"), "x"), class = "oddity_error_bad_type")
})

test_that("check_number() rejects wrong lengths", {
  expect_error(check_number(c(1, 2), "x"), class = "oddity_error_bad_length")
  expect_error(check_number(numeric(0), "x"), class = "oddity_error_bad_length")
})

test_that("check_number() rejects missing values", {
  expect_error(check_number(NA_real_, "x"), class = "oddity_error_missing_value")
  expect_error(check_number(NA_integer_, "x"), class = "oddity_error_missing_value")
  expect_error(check_number(NaN, "x"), class = "oddity_error_missing_value")
})

test_that("check_number() rejects non-finite and out of range values", {
  expect_error(check_number(Inf, "x"), class = "oddity_error_out_of_range")
  expect_error(check_number(-Inf, "x"), class = "oddity_error_out_of_range")
  expect_error(check_number(2, "x", min = 0, max = 1),
               class = "oddity_error_out_of_range")
  expect_error(check_number(-1, "x", min = 0, max = 1),
               class = "oddity_error_out_of_range")
})

test_that("check_number() honours bound inclusion", {
  expect_error(check_number(0, "x", min = 0, include_min = FALSE),
               class = "oddity_error_out_of_range")
  expect_no_error(check_number(0.1, "x", min = 0, include_min = FALSE))
  expect_error(check_number(1, "x", max = 1, include_max = FALSE),
               class = "oddity_error_out_of_range")
  expect_no_error(check_number(0.9, "x", max = 1, include_max = FALSE))
})

test_that("check_proportion() enforces (0, max]", {
  expect_invisible(check_proportion(0.1, "p"))
  expect_no_error(check_proportion(0.5, "p"))
  expect_error(check_proportion(0, "p"), class = "oddity_error_out_of_range")
  expect_error(check_proportion(0.51, "p"), class = "oddity_error_out_of_range")
  expect_no_error(check_proportion(0.9, "p", max = 1))
  expect_error(check_proportion(1.1, "p", max = 1),
               class = "oddity_error_out_of_range")
  expect_error(check_proportion(NA_real_, "p"), class = "oddity_error_missing_value")
  expect_error(check_proportion(NULL, "p"), class = "oddity_error_bad_type")
  expect_error(check_proportion(c(0.1, 0.2), "p"), class = "oddity_error_bad_length")
  expect_error(check_proportion("a", "p"), class = "oddity_error_bad_type")
})

test_that("check_positive() requires a finite number > 0", {
  expect_invisible(check_positive(1e-8, "k"))
  expect_no_error(check_positive(100L, "k"))
  expect_error(check_positive(0, "k"), class = "oddity_error_out_of_range")
  expect_error(check_positive(-1, "k"), class = "oddity_error_out_of_range")
  expect_error(check_positive(Inf, "k"), class = "oddity_error_out_of_range")
  expect_error(check_positive(NA_real_, "k"), class = "oddity_error_missing_value")
  expect_error(check_positive(NULL, "k"), class = "oddity_error_bad_type")
  expect_error(check_positive(c(1, 2), "k"), class = "oddity_error_bad_length")
  expect_error(check_positive("1", "k"), class = "oddity_error_bad_type")
})

test_that("check_choice() accepts valid choices invisibly", {
  expect_invisible(check_choice("ecod", c("ecod", "copod"), "method"))
  expect_no_error(check_choice("copod", c("ecod", "copod"), "method"))
})

test_that("check_choice() rejects bad input", {
  ch <- c("ecod", "copod")
  expect_error(check_choice("zzzzzzzz", ch, "method"), class = "oddity_error_bad_choice")
  expect_error(check_choice(NULL, ch, "method"), class = "oddity_error_bad_type")
  expect_error(check_choice(1, ch, "method"), class = "oddity_error_bad_type")
  expect_error(check_choice(c("ecod", "copod"), ch, "method"),
               class = "oddity_error_bad_length")
  expect_error(check_choice(NA_character_, ch, "method"),
               class = "oddity_error_missing_value")
})

test_that("check_choice() suggests a close match", {
  err <- expect_error(check_choice("ecdo", c("ecod", "copod"), "method"),
                      class = "oddity_error_bad_choice")
  expect_match(conditionMessage(err), 'Did you mean "ecod"?', fixed = TRUE)
  err <- expect_error(check_choice("zzzzzzzz", c("ecod", "copod"), "method"),
                      class = "oddity_error_bad_choice")
  expect_no_match(conditionMessage(err), "Did you mean")
  expect_match(conditionMessage(err), "ecod", fixed = TRUE)
  expect_match(conditionMessage(err), "copod", fixed = TRUE)
})

test_that("check_data_frame() accepts data frames and tibbles", {
  expect_invisible(check_data_frame(data.frame(a = 1), "data"))
  expect_no_error(check_data_frame(structure(data.frame(a = 1), class = c("tbl_df", "tbl", "data.frame")), "data"))
})

test_that("check_data_frame() rejects other inputs", {
  expect_error(check_data_frame(matrix(1:4, 2), "data"),
               class = "oddity_error_not_data_frame")
  expect_error(check_data_frame(NULL, "data"), class = "oddity_error_not_data_frame")
  expect_error(check_data_frame(list(a = 1), "data"),
               class = "oddity_error_not_data_frame")
  expect_error(check_data_frame("a", "data"), class = "oddity_error_not_data_frame")
})

test_that("checkers report the caller's call", {
  f <- function(p) check_proportion(p, "p")
  err <- expect_error(f(2), class = "oddity_error_out_of_range")
  expect_identical(rlang::call_name(err$call), "f")
})

test_that("error messages are informative", {
  fn <- function(contamination) check_proportion(contamination, "contamination")
  expect_snapshot(fn(0.7), error = TRUE)
  fn <- function(method) check_choice(method, c("ecod", "copod"), "method")
  expect_snapshot(fn("ecdo"), error = TRUE)
  fn <- function(data) check_data_frame(data, "data")
  expect_snapshot(fn(1:3), error = TRUE)
  fn <- function(n) check_number(n, "n")
  expect_snapshot(fn(c(1, 2)), error = TRUE)
})
