# copod() errors are reported from copod()

    Code
      copod(df, contamination = 0.6)
    Condition
      Error in `copod()`:
      ! `contamination` must be a single number in (0, 0.5].
      x You supplied 0.6.

---

    Code
      copod(list(a = 1:3))
    Condition
      Error in `copod()`:
      ! `x` must be a numeric matrix, a data frame, or a formula.
      x You supplied a <list> of length 1.
      i Supply a numeric matrix, a data frame, a tibble, or a formula with `data`.

---

    Code
      copod(a ~ b, df)
    Condition
      Error in `copod()`:
      ! `formula` must not have a response (left-hand side).
      x It has `a` on the left of `~`.
      i Outlier detection is unsupervised: use a formula such as `~ a + b` or `~ .`.

---

    Code
      copod(~ a * b, df)
    Condition
      Error in `copod()`:
      ! `formula` must not contain interactions.
      x Interaction term: `a:b`.
      i Use main effects only, such as `~ a + b`; compute products beforehand if needed.

---

    Code
      copod(df, contaminaton = 0.2)
    Condition
      Error in `copod()`:
      ! `...` must be empty.
      x Unknown: `contaminaton`.
      i Did you misspell an argument name?

