# print: ecod

    Code
      print(fit)
    Output
      <oddity_fit: ECOD>
      n: 40, p: 2
      contamination: 0.1
      threshold: 4.634
      training outliers: 4

# print: copod

    Code
      print(fit)
    Output
      <oddity_fit: COPOD>
      n: 40, p: 2
      contamination: 0.1
      threshold: 3.69
      training outliers: 4

# augment refuses reserved column names

    Code
      augment(fit, both)
    Condition
      Error in `augment()`:
      ! `new_data` must not have columns named `.score` or `.outlier`.
      x Reserved names: `.score`, `.outlier`.
      i These names are reserved for the output of `augment()`; rename the columns.

