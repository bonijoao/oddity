# Empirical distribution helpers shared by ECOD and COPOD.

#' Left and right empirical CDFs
#'
#' `ecdf_left()` is the proportion of reference values `<= v` and
#' `ecdf_right()` the proportion `>= v`; both are inclusive, so tied values
#' share the maximum rank (the convention of 'PyOD'). With `plus_one = TRUE`
#' both become `(count + 1) / (n + 1)`, which is never 0.
#'
#' @param x_sorted_col Reference values sorted increasingly, without `NA`.
#' @param v Values at which to evaluate the ECDF.
#' @param plus_one Whether to add one to the count and to `n`.
#' @return A numeric vector as long as `v`.
#' @noRd
ecdf_left <- function(x_sorted_col, v, plus_one) {
  count <- findInterval(v, x_sorted_col)
  ecdf_ratio(count, length(x_sorted_col), plus_one)
}

#' @rdname ecdf_left
#' @noRd
ecdf_right <- function(x_sorted_col, v, plus_one) {
  n <- length(x_sorted_col)
  count <- n - findInterval(v, x_sorted_col, left.open = TRUE)
  ecdf_ratio(count, n, plus_one)
}

ecdf_ratio <- function(count, n, plus_one) {
  if (plus_one) (count + 1) / (n + 1) else count / n
}

#' Column skewness as used by 'PyOD'
#'
#' Biased sample skewness `m3 / m2^1.5` of each column. Following
#' `scipy.stats.skew()`, columns with `m2 <= (eps * mean)^2` (constant or
#' nearly constant up to rounding) have no skewness; 'PyOD' turns that into 0.
#'
#' @param X A double matrix.
#' @return A numeric vector with one value per column, named after them.
#' @noRd
oddity_skew <- function(X) {
  eps <- .Machine$double.eps
  out <- vapply(
    seq_len(ncol(X)), function(j) {
      x <- X[, j]
      m <- mean(x)
      d <- x - m
      m2 <- mean(d^2)
      if (m2 <= (eps * m)^2) {
        return(0)
      }
      mean(d^3) / m2^1.5
    },
    numeric(1)
  )
  names(out) <- colnames(X)
  out
}

#' Tail used for each column
#'
#' @param skew Column skewness, from `oddity_skew()`.
#' @return `"left"` for negative skewness, `"right"` for positive, `"both"`
#'   for zero.
#' @noRd
oddity_tail <- function(skew) {
  out <- rep("both", length(skew))
  out[skew < 0] <- "left"
  out[skew > 0] <- "right"
  out
}

#' Tail scores of every cell
#'
#' Evaluates the empirical tail probabilities of the rows of `X` against the
#' sorted reference columns and returns their negative logs.
#'
#' @param X Double matrix whose rows are scored.
#' @param sorted List of sorted reference columns, in the order of `X`.
#' @param skewness Reference skewness, one per column.
#' @param plus_one Passed to `ecdf_left()` and `ecdf_right()`.
#' @return A list of three matrices shaped like `X`: `left` (`-log` of the
#'   left ECDF), `right` (`-log` of the right ECDF) and `skew` (`left`,
#'   `right` or their sum, according to the sign of the skewness).
#' @noRd
ecdf_tail_scores <- function(X, sorted, skewness, plus_one) {
  left <- right <- matrix(0, nrow = nrow(X), ncol = ncol(X))
  for (j in seq_len(ncol(X))) {
    left[, j] <- -log(ecdf_left(sorted[[j]], X[, j], plus_one))
    right[, j] <- -log(ecdf_right(sorted[[j]], X[, j], plus_one))
  }
  tail <- oddity_tail(skewness)
  skew <- left
  skew[, tail == "right"] <- right[, tail == "right"]
  skew[, tail == "both"] <- left[, tail == "both"] + right[, tail == "both"]
  list(left = left, right = right, skew = skew)
}

sort_columns <- function(X) {
  out <- lapply(seq_len(ncol(X)), function(j) sort(X[, j]))
  names(out) <- colnames(X)
  out
}

#' State of the ECDF-based detectors (ECOD and COPOD)
#'
#' @param X Training matrix, from `oddity_prepare_x()`.
#' @return A list with `sorted` (sorted training columns), `skewness` (from
#'   `oddity_skew()`) and `X_train`.
#' @noRd
ecdf_state <- function(X) {
  list(sorted = sort_columns(X), skewness = oddity_skew(X), X_train = X)
}

#' Tail scores of new rows under a reference
#'
#' * `"fit"`: training ECDF and skewness, 'PyOD' convention (`count / n`);
#'   used for the training scores.
#' * `"train"`: training ECDF with `(count + 1) / (n + 1)` in both tails and
#'   the training skewness; new rows don't influence each other.
#' * `"train+new"`: ECDF (`count / n`) and skewness recomputed on the
#'   training rows plus all rows of `X`, as 'PyOD' `decision_function()`.
#'
#' @param state From `ecdf_state()`.
#' @param X Double matrix with the training columns, in the same order.
#' @param reference One of `"train"`, `"train+new"` or `"fit"`.
#' @return As `ecdf_tail_scores()`, for the rows of `X`.
#' @noRd
ecdf_reference_tails <- function(state, X, reference) {
  check_choice(reference, c("train", "train+new", "fit"), "reference")
  switch(reference,
    fit = ecdf_tail_scores(X, state$sorted, state$skewness, plus_one = FALSE),
    train = ecdf_tail_scores(X, state$sorted, state$skewness, plus_one = TRUE),
    "train+new" = {
      all <- rbind(state$X_train, X)
      ecdf_tail_scores(X, sort_columns(all), oddity_skew(all), plus_one = FALSE)
    }
  )
}
