test_that("ecdf_left() counts values <= v with ties at maximum rank", {
  x <- c(3, 1, 2, 2, 5, 2)
  s <- sort(x)
  v <- c(1, 2, 3, 5)
  # hand count of #{x <= v}: 1, 4, 5, 6
  expect_identical(ecdf_left(s, v, plus_one = FALSE), c(1, 4, 5, 6) / 6)
  # each training value gets max rank / n
  expect_equal(ecdf_left(s, x, plus_one = FALSE), rank(x, ties.method = "max") / 6)
})

test_that("ecdf_right() counts values >= v with ties included", {
  x <- c(3, 1, 2, 2, 5, 2)
  s <- sort(x)
  v <- c(1, 2, 3, 5)
  # hand count of #{x >= v}: 6, 5, 2, 1
  expect_identical(ecdf_right(s, v, plus_one = FALSE), c(6, 5, 2, 1) / 6)
  expect_equal(ecdf_right(s, x, plus_one = FALSE), rank(-x, ties.method = "max") / 6)
})

test_that("plus_one = TRUE gives (count + 1) / (n + 1) in both tails", {
  s <- sort(c(3, 1, 2, 2, 5, 2))
  v <- c(0, 1, 2, 2.5, 5, 9)
  # #{x <= v}: 0, 1, 4, 4, 6, 6;  #{x >= v}: 6, 6, 5, 2, 1, 0
  expect_identical(ecdf_left(s, v, plus_one = TRUE), (c(0, 1, 4, 4, 6, 6) + 1) / 7)
  expect_identical(ecdf_right(s, v, plus_one = TRUE), (c(6, 6, 5, 2, 1, 0) + 1) / 7)
})

test_that("ECDF values outside the training range", {
  s <- c(1, 2, 3)
  expect_identical(ecdf_left(s, c(-10, 10), plus_one = FALSE), c(0, 1))
  expect_identical(ecdf_right(s, c(-10, 10), plus_one = FALSE), c(1, 0))
  expect_true(all(ecdf_left(s, c(-10, 10), plus_one = TRUE) > 0))
  expect_true(all(ecdf_right(s, c(-10, 10), plus_one = TRUE) > 0))
})

test_that("oddity_skew() is the biased sample skewness", {
  x <- c(1, 2, 2, 3, 10)
  d <- x - mean(x)
  g1 <- mean(d^3) / mean(d^2)^1.5
  X <- cbind(a = x, b = -x)
  expect_equal(oddity_skew(X), c(a = g1, b = -g1))
  expect_identical(names(oddity_skew(X)), c("a", "b"))
})

test_that("oddity_skew() of a constant column is 0, not NaN", {
  X <- cbind(a = c(1, 2, 5), k = c(3, 3, 3), z = c(0, 0, 0))
  out <- oddity_skew(X)
  expect_identical(unname(out[c("k", "z")]), c(0, 0))
  expect_false(anyNA(out))
})

test_that("oddity_skew() follows scipy's precision-loss rule", {
  # m2 <= (eps * mean)^2: scipy returns NaN, PyOD turns it into 0
  x <- 1e10 + c(0, 0, 2^-19)
  d <- x - mean(x)
  expect_true(mean(d^3) != 0)
  expect_identical(unname(oddity_skew(cbind(x))), 0)
})

test_that("oddity_skew() of a symmetric column is 0", {
  expect_identical(unname(oddity_skew(cbind(c(-1, 0, 1)))), 0)
})

test_that("oddity_tail() maps the skewness sign to a tail", {
  expect_identical(
    oddity_tail(c(-0.3, 0.2, 0)),
    c("left", "right", "both")
  )
})

test_that("ecdf_tail_scores() picks the tail by the skewness sign", {
  X <- cbind(a = c(1, 2, 3, 10), b = c(-10, 1, 2, 3), c = c(-1, 0, 0, 1))
  sorted <- lapply(seq_len(ncol(X)), function(j) sort(X[, j]))
  skew <- oddity_skew(X)
  expect_identical(oddity_tail(skew), c("right", "left", "both"))
  u <- ecdf_tail_scores(X, sorted, skew, plus_one = FALSE)
  left <- sapply(1:3, function(j) -log(rank(X[, j], ties.method = "max") / 4))
  right <- sapply(1:3, function(j) -log(rank(-X[, j], ties.method = "max") / 4))
  expect_equal(u$left, left)
  expect_equal(u$right, right)
  expect_equal(u$skew, cbind(right[, 1], left[, 2], left[, 3] + right[, 3]))
})

test_that("ecdf_tail_scores() with plus_one stays finite outside the range", {
  sorted <- list(c(1, 2, 3))
  u <- ecdf_tail_scores(cbind(c(-100, 100)), sorted, 0, plus_one = TRUE)
  expect_true(all(is.finite(u$left)))
  expect_true(all(is.finite(u$right)))
  expect_equal(u$left[, 1], -log(c(1, 4) / 4))
})
