---
name: oddity-expert
description: "Use when finding outliers or anomalies in tabular data in R, when working with the oddity package, ECOD or COPOD, when PyOD-style detectors are wanted in R without Python, when choosing a contamination rate or an outlier threshold, or when removing or scoring outlying training rows in a recipes or tidymodels workflow."
---

# Outlier detection with oddity

<!-- BEGIN KB-DERIVED: version -->
This skill matches oddity 0.1.0.
<!-- END KB-DERIVED: version -->

`ecod()` and `copod()` give each row a score: for every column, how far into
the tails of that column the value ranks, summed over the columns. No tuning,
no labels. Three consequences decide whether an analysis is right:

1. **Columns are scored one at a time.** A row that is odd only in the
   combination of its values gets an ordinary score.
2. **Only ranks count, not distances.** The largest value of a column scores
   the same whether it is twice or a thousand times the next one. One wild
   value can rank below a row with several mild ones.
3. **Labels are a quota.** `contamination = 0.05` labels about 5% of the rows
   in any data, clean data included.

## Does oddity fit?

| The outliers are | Do |
|---|---|
| Extreme in one or more columns | Use oddity |
| Odd only in a combination of columns (off a trend, on a ring, between clusters) | Not the raw columns. Say so, then follow [choosing.md](references/choosing.md): derive a column where they are extreme, or use another package |
| Isolated relative to their neighbourhood or cluster | `dbscan::lof()` |
| Unknown, many columns, interactions plausible | oddity, plus `isotree::isolation.forest()` or `solitude::isolationForest` as a second, different view |
| Odd for their moment in a time series | Neither: model the series, then score its residuals |
| In mostly categorical data | Ask first (see below) |

## Workflow

Go through all the steps without stopping, unless a row of "Stop and ask"
applies. Code for each step is in [workflow.md](references/workflow.md).

1. **Profile** every column: type, `NA`s, number of distinct values, range.
2. **Choose the columns.** Measurements only. Leave out identifiers, codes
   stored as numbers (region, postcode), constants and the outcome of a model.
   Factors are left out, or turned into dummies only if a rare level should
   itself count as odd.
3. **Handle `NA`s without losing rows**: impute the median, keep a flag of the
   imputed cells. Dropping rows hides the outliers in their other columns.
4. **Fit** `ecod()`. Switch to `copod()` only for the reason in "ECOD or COPOD".
5. **Check distances** column by column, since the score cannot see them. Add
   the rows this finds to the findings, whatever their score.
6. **Explain** each reported row: its contribution per column, its actual
   values, the usual values.
7. **Set the cut-off** from what the user wants to do, or look for a gap in the
   sorted scores. Never leave `contamination` at its default without saying so.
8. **Report** with the template below.

```r
library(oddity)

# Daily readings: Month and Day are codes, Ozone and Solar.R have NAs
cols <- c("Ozone", "Solar.R", "Wind", "Temp")
x <- airquality[cols]
imputed <- is.na(x)
x[] <- lapply(x, function(v) replace(v, is.na(v), median(v, na.rm = TRUE)))

fit <- ecod(x, contamination = 0.05)
score <- predict(fit)                         # training scores
by_column <- vapply(cols, function(v) predict(ecod(x[v])), score)
stopifnot(all.equal(unname(rowSums(by_column)), score)) # the score is this sum

distance <- vapply(x, function(v) abs(v - median(v)) / mad(v), score)

top <- head(order(score, decreasing = TRUE), 5)
data.frame(row = top, score = score[top], x[top, ], imputed = rowSums(imputed)[top])
round(by_column[top, ], 1)                    # which columns made each row odd
apply(distance, 2, function(d) head(order(d, decreasing = TRUE), 3)) # farthest rows
```

## ECOD or COPOD

Start with `ecod()`. In it both tails of a column count in full. In `copod()`
a value in the long (skewed) tail counts in full and one in the opposite tail
about half, so use it when only the long side of each column is suspicious,
and check with `tidy(fit)` that `tail` is the side you mean.

Both are built from the same ranks, so agreement between them is **not**
confirmation. For a second opinion use a method of another kind. The papers
and the details are in [choosing.md](references/choosing.md).

## Pitfalls

| Pitfall | What to do |
|---|---|
| Scoring new data with training rows in it: `predict(fit, train)` is not `predict(fit)` | `predict(fit)` for training rows, `predict(fit, new_data)` for other rows |
| `augment(fit, train)` used for training labels | It scores them as new rows, so it labels fewer. Use `predict(fit, type = "class")` |
| Calling a score a probability or comparing scores of different column sets | It is a sum over columns, good only for ranking rows of one fit |
| Reading "20 rows labelled" as "20 outliers found" | The count was set by `contamination` |
| Fewer rows labelled than `contamination` | Ties: a label needs a score strictly above the threshold |
| Reading `tail` in `tidy()` of an ECOD fit as the only side examined | ECOD examines both sides; the tail matters for COPOD |
| Scaling or centring first | Harmless and useless: ranks do not change |
| Dummies by default | A 0/1 column adds `-log(share)` to the rows of its rare level, which can outweigh the measurements |
| `fit$threshold` used as `threshold` of `step_oddity_filter()` | Another scale. Take it from `tidy()` of the prepared step |
| `step_oddity_filter()` without a cut-off | It has no default: give `contamination` or `threshold`, one only |
| Deleting labelled rows | The label says rare, not wrong. Report, and let the user decide |

Errors have classes such as `oddity_error_non_numeric`; all of them and every
function signature are in [api.md](references/api.md).

## With recipes or tidymodels

Read [recipes.md](references/recipes.md) before writing the recipe. In short:
impute, then `step_oddity_filter()` (training rows only, `skip = TRUE`) or
`step_oddity_score()` (a new column, for new data as well), then normalise.
Choose the cut-off on the training data, and compare the model with and without
the filter on the same untouched test rows.

## Stop and ask

Ask the user, with your recommendation, when:

- rows will be deleted from a table or acted on, there are no labels and nobody
  has said how many outliers to expect;
- the outliers are said or seen to be odd only in combination;
- most columns are categorical;
- there are few rows (below about 50, a rule of thumb): the score of a column
  cannot exceed `log(n)`, and a 5% label is one or two rows;
- most columns have few distinct values, so many rows tie;
- a column could be an identifier or a code and its name does not settle it.

If no answer can come, go on, and put the question and the choice under "What I
assumed":

- Removal was asked for, with no cut-off given: save no table with rows removed.
  List the candidate rows, and give what the user needs (means, plot, model)
  twice, with all rows and without the candidates. The user picks.
- The removal is a filter step in a recipe: carry it out. It leaves the data as
  they are.
- Anything else: rank and report.

## Report

Fill in every part; write "none" rather than leaving one out.

```markdown
**Finding**: the rows that stand out, and whether they look like errors, rare
  but plausible values, or cannot be told from the data.
**Rows**: row or id | score and rank | columns that drive it | value vs. usual range
**Far in one column but not high in the score**: from the distance check
**Method**: detector and why; columns used; columns left out and why; n; version
**Cut-off**: the value of `contamination` or the threshold, who chose it, and
  that it fixes how many rows are labelled
**What I assumed**: treatment of NAs (which rows), codes, factors, cut-off,
  anything I would have asked
**What this cannot see**: rows odd only in combination, and what was done about it
**Next step**: what to check at the source; no row was deleted unless asked
```

## References

- [workflow.md](references/workflow.md): every step, with code, on a data set
  with codes, factors, `NA`s and planted errors
- [choosing.md](references/choosing.md): outliers in combination, other
  packages, ECOD and COPOD in the papers, `contamination`
- [interpretation.md](references/interpretation.md): scores, contributions, new
  data, `reference`, evaluation with labels
- [recipes.md](references/recipes.md): the two steps, order, leakage, evaluation
- [api.md](references/api.md): signatures, condition classes, errors and fixes
