# ecod() error messages are informative

    Code
      ecod(cbind(df, f = factor(1:8), s = letters[1:8]))
    Condition
      Error in `ecod()`:
      ! `x` must contain only numeric columns.
      x Non-numeric columns: `f` <factor>, `s` <character>.
      i Convert categorical and logical columns to numbers first, for example with `recipes::step_dummy()`.

---

    Code
      ecod(df_na)
    Condition
      Error in `ecod()`:
      ! `x` must not contain missing values (`NA` or `NaN`).
      x 2 rows have missing values in columns `a`, `c`.
      i Impute or remove them first, for example with `recipes::step_impute_median()` or `stats::na.omit()`.

---

    Code
      ecod(df, contamination = 0.6)
    Condition
      Error in `ecod()`:
      ! `contamination` must be a single number in (0, 0.5].
      x You supplied 0.6.

---

    Code
      ecod(list(a = 1:3))
    Condition
      Error in `ecod()`:
      ! `x` must be a numeric matrix, a data frame, or a formula.
      x You supplied a <list> of length 1.
      i Supply a numeric matrix, a data frame, a tibble, or a formula with `data`.

---

    Code
      ecod(a ~ b, df)
    Condition
      Error in `ecod()`:
      ! `formula` must not have a response (left-hand side).
      x It has `a` on the left of `~`.
      i Outlier detection is unsupervised: use a formula such as `~ a + b` or `~ .`.

---

    Code
      ecod(~ a + zzz, df)
    Condition
      Error in `ecod()`:
      ! Can't evaluate `formula` in `data`.
      x object 'zzz' not found

---

    Code
      ecod(~ scale(a) + poly(b, 2), df)
    Condition
      Error in `ecod()`:
      ! `formula` must not contain matrix-valued terms.
      x Matrix-valued terms: `scale(a)`, `poly(b, 2)`.
      i Matrix-valued terms such as `scale()` or `poly()` are not supported; transform the columns before fitting.

---

    Code
      ecod(df, contaminaton = 0.2)
    Condition
      Error in `ecod()`:
      ! `...` must be empty.
      x Unknown: `contaminaton`.
      i Did you misspell an argument name?

---

    Code
      invisible(ecod(cbind(df, k = 1)))
    Condition
      Warning in `ecod()`:
      Column `k` in `x` is constant.
      i It contributes 0 to every training score.
      i In new data, a different value in this column contributes log(n + 1) by default, where n is the number of training rows.

# formula term errors are informative

    Code
      ecod(~ a * b, df)
    Condition
      Error in `ecod()`:
      ! `formula` must not contain interactions.
      x Interaction term: `a:b`.
      i Use main effects only, such as `~ a + b`; compute products beforehand if needed.

---

    Code
      ecod(~ a + offset(b), df)
    Condition
      Error in `ecod()`:
      ! `formula` must not contain offsets.
      x Offset: `offset(b)`.

