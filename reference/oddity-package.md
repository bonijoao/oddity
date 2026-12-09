# oddity: Parameter-Free Outlier Detection with Empirical Distributions

Parameter-free, unsupervised outlier detection for tabular data.
Provides native R implementations of two detectors from the Python
library 'PyOD', without depending on Python: Unsupervised Outlier
Detection Using Empirical Cumulative Distribution Functions ('ECOD'),
described in Li et al. (2022)
[doi:10.1109/TKDE.2022.3159580](https://doi.org/10.1109/TKDE.2022.3159580)
, and Copula-Based Outlier Detection ('COPOD'), described in Li et al.
(2020)
[doi:10.1109/ICDM50108.2020.00135](https://doi.org/10.1109/ICDM50108.2020.00135)
. Both methods estimate tail probabilities from empirical distributions
and require no tuning parameters. Also provides steps for 'recipes' that
add outlier scores as a predictor or remove outlying rows from the
training data.

## Conditions

Every error signalled by oddity has class `oddity_error` and a specific
class `oddity_error_<reason>`; every warning has class `oddity_warning`
and `oddity_warning_<reason>`. Catch them by class, for example with
`tryCatch(ecod(x), oddity_error_non_numeric = function(e) ...)`.

Errors:

- `oddity_error_bad_choice`: a string argument, such as `type`,
  `reference` or `method`, is not one of the valid choices.

- `oddity_error_bad_formula`: the formula can't be evaluated in `data`,
  or has interactions, offsets or matrix-valued terms such as
  `scale(a)`.

- `oddity_error_bad_generic`: internal error while registering methods
  for other packages.

- `oddity_error_bad_input`: the data is not a numeric matrix, a data
  frame or (for fitting) a formula.

- `oddity_error_bad_length`: a scalar argument has length other than 1.

- `oddity_error_bad_method`: internal error, unknown detector.

- `oddity_error_bad_type`: an argument has the wrong type.

- `oddity_error_bad_value`: an empty string where a name is required,
  such as `prefix = ""`.

- `oddity_error_dimension_mismatch`: `new_data` is an unnamed matrix
  with a different number of columns than the training data.

- `oddity_error_duplicate_columns`: the data has repeated column names.

- `oddity_error_exclusive_args`:
  [`step_oddity_filter()`](https://bonijoao.github.io/oddity/reference/step_oddity_filter.md)
  got both `contamination` and `threshold`.

- `oddity_error_formula_response`: the formula has a left-hand side.

- `oddity_error_infinite_values`: the data has `Inf` or `-Inf`.

- `oddity_error_missing_columns`: `new_data` lacks columns used in the
  fit.

- `oddity_error_missing_new_data`:
  [`augment()`](https://generics.r-lib.org/reference/augment.html) was
  called without `new_data`.

- `oddity_error_missing_threshold`:
  [`step_oddity_filter()`](https://bonijoao.github.io/oddity/reference/step_oddity_filter.md)
  got neither `contamination` nor `threshold`.

- `oddity_error_missing_values`: the data has `NA` or `NaN`.

- `oddity_error_na_argument`: a scalar argument is `NA` or `NaN`.

- `oddity_error_name_collision`: the data already has the column that
  [`step_oddity_score()`](https://bonijoao.github.io/oddity/reference/step_oddity_score.md)
  would add.

- `oddity_error_no_columns`: the data has no columns.

- `oddity_error_non_numeric`: the data has non-numeric columns (factor,
  character, logical, date, ...).

- `oddity_error_not_data_frame`: `data` of a formula fit is not a data
  frame.

- `oddity_error_not_recipe`: `recipe` of a step is not a recipe.

- `oddity_error_out_of_range`: a number is outside its allowed range (or
  not finite), such as `contamination = 0.7`.

- `oddity_error_reserved_names`: `new_data` of
  [`augment()`](https://generics.r-lib.org/reference/augment.html) has
  columns named `.score` or `.outlier`.

- `oddity_error_too_few_rows`: the training data has fewer than 2 rows.

- `oddity_error_unused_arguments`: `...` is not empty, as with a
  misspelled argument name.

Warnings:

- `oddity_warning_constant_column`: a training column is constant.

## See also

Useful links:

- <https://bonijoao.github.io/oddity/>

- <https://github.com/bonijoao/oddity>

- Report bugs at <https://github.com/bonijoao/oddity/issues>

## Author

**Maintainer**: João Paulo Assis Bonifácio <jpab.27@hotmail.com>
([ORCID](https://orcid.org/0009-0009-2335-8391)) \[copyright holder\]

Authors:

- Pedro Mambelli Fernandes
  ([ORCID](https://orcid.org/0009-0001-1695-279X)) \[copyright holder\]

- Geraldo Magela da Cruz Pereira <geraldo.pereira@ufla.br>
  ([ORCID](https://orcid.org/0000-0001-6280-4870)) \[copyright holder\]
