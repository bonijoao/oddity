# a constant column warns at prep

    Code
      invisible(recipes::prep(score_recipe(df)))
    Condition
      Warning:
      Column `a` is constant.
      i It contributes 0 to every training score.
      i In new data, a different value in this column contributes log(n + 1) by default, where n is the number of training rows.

# print before and after prep

    Code
      print(rec$steps[[1]])
    Message
      * Outlier scores (ECOD) for: a, b, and c

---

    Code
      print(recipes::prep(rec)$steps[[1]])
    Message
      * Outlier scores (ECOD) for: a, b, and c | Trained

---

    Code
      print(score_recipe(df, method = "copod")$steps[[1]])
    Message
      * Outlier scores (COPOD) for: a, b, and c

# error messages

    Code
      step_oddity_score(rec, a, method = "hbos")
    Condition
      Error in `step_oddity_score()`:
      ! `method` must be one of "ecod", "copod".
      x You supplied "hbos".

---

    Code
      step_oddity_score(rec, a, method = "cood")
    Condition
      Error in `step_oddity_score()`:
      ! `method` must be one of "ecod", "copod".
      x You supplied "cood".
      i Did you mean "copod"?

---

    Code
      step_oddity_score(rec, a, prefix = "")
    Condition
      Error in `step_oddity_score()`:
      ! `prefix` must be a single non-empty string.
      x You supplied "".

---

    Code
      step_oddity_score(iris, a)
    Condition
      Error in `step_oddity_score()`:
      ! `recipe` must be a recipe.
      x You supplied a <data.frame> of length 5.
      i Create one with `recipes::recipe()`.

---

    Code
      recipes::prep(rec)
    Condition
      Error in `step_oddity_score()`:
      Caused by error:
      ! The new column name `.oddity_ecod` is already used.
      x The training data already has a column `.oddity_ecod`.
      i Choose another `prefix`, or rename that column.

---

    Code
      recipes::prep(rec)
    Condition
      Error in `step_oddity_score()`:
      Caused by error:
      ! The columns selected in `step_oddity_score()` must be numeric.
      x Non-numeric column: `f` <factor>.
      i Convert categorical and logical columns to numbers first, for example with `recipes::step_dummy()`.

