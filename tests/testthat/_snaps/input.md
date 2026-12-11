# input error messages are informative

    Code
      oddity_prepare_x(data.frame(a = 1:3, f = factor(1:3), s = c("u", "v", "w")))
    Condition
      Error:
      ! `x` must contain only numeric columns.
      x Non-numeric columns: `f` <factor>, `s` <character>.
      i Convert categorical and logical columns to numbers first, for example with `recipes::step_dummy()`.

---

    Code
      oddity_prepare_x(data.frame(a = c(1, NA, 3, NA), b = c(NaN, 2, 3, 4)))
    Condition
      Error:
      ! `x` must not contain missing values (`NA` or `NaN`).
      x 3 rows have missing values in columns `a`, `b`.
      i Impute or remove them first, for example with `recipes::step_impute_median()` or `stats::na.omit()`.

---

    Code
      oddity_prepare_x(data.frame(a = c(1, Inf, 3)))
    Condition
      Error:
      ! `x` must contain only finite values.
      x Infinite values in column `a`.

---

    Code
      oddity_prepare_x(data.frame(a = 1))
    Condition
      Error:
      ! `x` must have at least 2 rows.
      x It has 1 row.

---

    Code
      oddity_prepare_x(data.frame(row.names = 1:3))
    Condition
      Error:
      ! `x` must have at least one column.
      x It has 0 columns.

---

    Code
      oddity_prepare_x(list(a = 1:3))
    Condition
      Error:
      ! `x` must be a numeric matrix or a data frame.
      x You supplied a <list> of length 1.
      i Supply a numeric matrix, a data frame, or a tibble.

---

    Code
      invisible(oddity_prepare_x(data.frame(a = 1:3, k = c(2, 2, 2))))
    Condition
      Warning:
      Column `k` in `x` is constant.
      i It contributes 0 to every training score.
      i In new data, a different value in this column contributes log(n + 1) by default, where n is the number of training rows.

# duplicate-name errors are informative

    Code
      oddity_prepare_x(data.frame(a = 1:3, b = 4:6, a = 7:9, b = 1:3, check.names = FALSE))
    Condition
      Error:
      ! `x` must have unique column names.
      x Duplicated names: `a`, `b`.
      i Unnamed columns are called `V1`, `V2`, ... after their position.

