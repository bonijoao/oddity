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
      Caused by error in `step_oddity_score()`:
      ! The new column name `.oddity_ecod` is already used.
      x The training data already has a column `.oddity_ecod`.
      i Choose another `prefix`, or rename that column.

