# The analysis, step by step

<!-- Source: man/ecod.Rd, man/predict.oddity_fit.Rd, vignettes/oddity.Rmd -->

One data set goes through all the steps. It has an identifier, a code stored as
a number, a factor, a constant, `NA`s and five planted errors.

```r
set.seed(42)
n <- 300
orders <- data.frame(
  id = 1000 + seq_len(n),
  region = sample(c(11, 21, 35), n, replace = TRUE),
  channel = factor(sample(c("app", "store"), n, replace = TRUE)),
  currency = 100,
  age = round(rnorm(n, 41, 11)),
  income = round(rlnorm(n, 8.3, 0.4)),
  visits = rpois(n, 6),
  basket = round(rgamma(n, 4, scale = 18), 2)
)
orders$income[c(10, 20)] <- c(95000, 99000)                 # far in one column
orders$basket[30] <- 990
orders[c(40, 50), c("age", "income", "visits", "basket")] <- # high in all
  rep(c(88, 21000, 19, 300), each = 2)
orders$income[c(30, 101:115)] <- NA
orders$age[120:124] <- NA
```

## 1. Profile

```r
profile <- data.frame(
  type = vapply(orders, function(v) class(v)[1], ""),
  missing = vapply(orders, function(v) sum(is.na(v)), 0L),
  distinct = vapply(orders, function(v) length(unique(v)), 0L)
)
profile
summary(orders)
```

What to look for:

- `distinct` equal to the number of rows in a whole-number column: an identifier.
- Few distinct values in a numeric column: a code, a count or a constant. A code
  has no order, so "extreme" means nothing for it. A count can be kept.
- `distinct` of 1: a constant. It adds 0 to every training score and gives a
  warning of class `oddity_warning_constant_column`. Leave it out.
- Impossible values (age of 150, negative price). They are findings already.

## 2. Choose the columns

```r
cols <- c("age", "income", "visits", "basket")
```

- Use the columns where being extreme would interest the user, not all of them.
  Every column adds to the sum, so columns that do not matter push rows up for
  no reason and dilute a row that is wild in one column.
- Two columns that measure the same thing count twice. Keep one.
- Factors: leave out by default, and say so. To score a 0/1 dummy is to say that
  the rare level is odd in itself. See step 2 of "Order" in
  [recipes.md](recipes.md).

## 3. Missing values

oddity refuses `NA`. Impute the median and remember where.

```r
x <- orders[cols]
imputed <- is.na(x)
x[] <- lapply(x, function(v) replace(v, is.na(v), median(v, na.rm = TRUE)))
stopifnot(!anyNA(x), imputed[30, "income"])
```

An imputed value sits in the middle of its column, so it adds little to the
score: rows with imputed cells may be under-scored, and the report says which
they are. Dropping the rows is worse. Row 30 has no income, and dropping it
would lose the basket of 990.

Large shares of `NA` in a column (say a third): leave the column out, and say so.

## 4. Fit

```r
library(oddity)
fit <- ecod(x, contamination = 0.05)
fit
score <- predict(fit)
rank_of <- rank(-score, ties.method = "min")
rank_of[c(40, 50)]
stopifnot(rank_of[c(40, 50)] == 1)
```

The two rows that are high in every column come first.

## 5. Check distances

The errors in one column only do not come first, because the score has no
notion of how far they are:

```r
rank_of[c(10, 20, 30)]
stopifnot(rank_of[c(10, 20, 30)] > 5)
```

So look at the distance of every value from the median of its column, in units
of the median absolute deviation, and print the largest of each column.

```r
distance <- vapply(x, function(v) abs(v - median(v)) / mad(v), numeric(nrow(x)))
farthest <- do.call(rbind, lapply(cols, function(v) {
  rows <- head(order(distance[, v], decreasing = TRUE), 8)
  data.frame(
    column = v, row = rows, value = x[rows, v],
    distance = round(distance[rows, v], 1), score_rank = rank_of[rows]
  )
}))
farthest
far <- which(apply(distance, 1, max) > 8)
far
stopifnot(all(c(10, 20, 30) %in% far))
```

- Look for a gap in each column, not for a universal limit: 8 suits these data.
  A skewed column has large distances without errors; use `log()` of it first.
- `mad()` is 0 when over half of the values are equal. Read the sorted
  values instead.
- Report these rows whatever their score. If they are above what is possible,
  say so; otherwise say the data cannot tell an error from a rare case.

## 6. Explain the rows

The score is the sum of what each column gives when scored alone, so fitting one
column at a time splits it exactly.

```r
by_column <- vapply(cols, function(v) predict(ecod(x[v])), numeric(nrow(x)))
stopifnot(all.equal(unname(rowSums(by_column)), score))

report_rows <- unique(c(head(order(score, decreasing = TRUE), 10), far))
data.frame(
  id = orders$id[report_rows],
  rank = rank_of[report_rows],
  score = round(score[report_rows], 1),
  driven_by = cols[max.col(by_column[report_rows, ], ties.method = "first")],
  orders[report_rows, cols],
  imputed = rowSums(imputed)[report_rows]
)
vapply(x, quantile, numeric(3), probs = c(0.05, 0.5, 0.95)) # the usual values
```

Give the user the values, not only the scores: "income 95,000, where 95% of the
customers are below about 8,000".

## 7. The cut-off

```r
head(sort(score, decreasing = TRUE), 20)
table(predict(fit, type = "class"))
```

`contamination` only moves the threshold, so nothing has to be refitted to be
sure of the ranking. See "Choosing `contamination`" in
[choosing.md](choosing.md).

## 8. Is the result stable?

Before reporting, repeat the fit with one choice changed (a doubtful column in or
out, imputed or complete rows) and see whether the top rows stay. Report
the rows that come and go as borderline.

```r
without_visits <- predict(ecod(x[setdiff(cols, "visits")]))
top <- function(s, k = 10) head(order(s, decreasing = TRUE), k)
intersect(top(score), top(without_visits))
stopifnot(c(40, 50) %in% intersect(top(score), top(without_visits)))
```

Then fill in the report template of the skill.
