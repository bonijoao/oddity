# error messages are informative

    Code
      fn(0.7)
    Condition
      Error in `fn()`:
      ! `contamination` must be a single number in (0, 0.5].
      x You supplied 0.7.

---

    Code
      fn("ecdo")
    Condition
      Error in `fn()`:
      ! `method` must be one of "ecod", "copod".
      x You supplied "ecdo".
      i Did you mean "ecod"?

---

    Code
      fn(1:3)
    Condition
      Error in `fn()`:
      ! `data` must be a data frame or tibble.
      x You supplied a <integer> of length 3.

---

    Code
      fn(c(1, 2))
    Condition
      Error in `fn()`:
      ! `n` must be a single finite number.
      x You supplied a <numeric> of length 2.

