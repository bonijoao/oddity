# missing columns are a classed error naming them

    Code
      predict(fit, df["x2"])
    Condition
      Error in `predict()`:
      ! `new_data` must have the columns used in the fit.
      x Missing columns: `x1`, `x3`.
      i Columns are matched by name; their order doesn't matter.

# an unnamed matrix with the wrong number of columns is a classed error

    Code
      predict(fit, unname(ref$data$new[, 1:2]))
    Condition
      Error in `predict()`:
      ! `new_data` must have 3 columns, as the training data.
      x It has 2 columns and no column names.
      i Name the columns to select them by name: the fit uses `x1`, `x2`, `x3`.

# a formula fit given an unnamed matrix asks for column names

    Code
      predict(fit, m)
    Condition
      Error in `predict()`:
      ! `new_data` must have the columns used in the fit.
      x Missing columns: `a`, `b`.
      i Columns are matched by name; their order doesn't matter.
      i Formula fits match columns by name; name the matrix columns.

# formula fits report missing variables

    Code
      predict(fit, data.frame(a = 1, z = 2))
    Condition
      Error in `predict()`:
      ! `new_data` must have the columns used in the fit.
      x Missing column: `b`.
      i Columns are matched by name; their order doesn't matter.

# type and reference are validated

    Code
      predict(fit, type = "prob")
    Condition
      Error in `predict()`:
      ! `type` must be one of "score", "class".
      x You supplied "prob".

---

    Code
      predict(fit, reference = "pyod")
    Condition
      Error in `predict()`:
      ! `reference` must be one of "train", "train+new".
      x You supplied "pyod".

# bad new_data is a classed error

    Code
      predict(fit, df_na)
    Condition
      Error in `predict()`:
      ! `new_data` must not contain missing values (`NA` or `NaN`).
      x 1 row has missing values in column `b`.
      i Impute or remove them first, for example with `recipes::step_impute_median()` or `stats::na.omit()`.

---

    Code
      predict(fit, df_f)
    Condition
      Error in `predict()`:
      ! `new_data` must contain only numeric columns.
      x Non-numeric column: `a` <factor>.
      i Convert categorical and logical columns to numbers first, for example with `recipes::step_dummy()`.

