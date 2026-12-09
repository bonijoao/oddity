# print before and after prep

    Code
      print(rec$steps[[1]])
    Message
      * Outlier filter (ECOD, contamination = 0.1) for: a, b, and c

---

    Code
      print(recipes::prep(rec)$steps[[1]])
    Message
      * Outlier filter (ECOD, contamination = 0.1) for: a, b, and c | Trained

---

    Code
      print(filter_recipe(df, method = "copod", threshold = 4)$steps[[1]])
    Message
      * Outlier filter (COPOD, threshold = 4) for: a, b, and c

# error messages

    Code
      step_oddity_filter(rec, a)
    Condition
      Error in `step_oddity_filter()`:
      ! `step_oddity_filter()` needs `contamination` or `threshold`.
      x Neither was supplied.
      i Give the expected share of outliers, such as `contamination = 0.05`.
      i Or give the score above which rows are removed: `threshold = <score>`.

---

    Code
      step_oddity_filter(rec, a, contamination = 0.1, threshold = 3)
    Condition
      Error in `step_oddity_filter()`:
      ! `contamination` and `threshold` can't both be supplied.
      x You supplied `contamination = 0.1` and `threshold = 3`.
      i `contamination` sets the threshold from the training scores; `threshold` fixes it. Use one.

---

    Code
      step_oddity_filter(rec, a, contamination = 0.7)
    Condition
      Error in `step_oddity_filter()`:
      ! `contamination` must be a single number in (0, 0.5].
      x You supplied 0.7.

---

    Code
      step_oddity_filter(rec, a, threshold = -1)
    Condition
      Error in `step_oddity_filter()`:
      ! `threshold` must be a single number in (0, Inf).
      x You supplied -1.

---

    Code
      recipes::prep(rec)
    Condition
      Error in `step_oddity_filter()`:
      Caused by error:
      ! The columns selected in `step_oddity_filter()` must be numeric.
      x Non-numeric column: `f` <factor>.
      i Convert categorical and logical columns to numbers first, for example with `recipes::step_dummy()`.

