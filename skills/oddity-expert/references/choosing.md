# Choosing the method and the cut-off

## Outliers that are odd only in combination

<!-- Source: Li et al. 2022, sections 2, 3.2.1, 4.3.2 (Fig. 3) and 5 -->

ECOD models every column on its own and multiplies the tail probabilities as if
the columns were independent. The paper says what follows: it works when outliers
"locate at the tails in at least some dimensions", degrades when they are hidden
among normal points in all dimensions, and is not designed for multimodal
distributions, where an outlier can lie between the modes (Li et al. 2022,
Sections 4.3.2 and 5). COPOD, as implemented, also adds up one column at a
time, and shares this.

```r
library(oddity)
set.seed(1)
temperature <- rnorm(300, 60, 10)
pressure <- 100 + 2 * (temperature - 60) + rnorm(300, sd = 2)
temperature[1:5] <- c(50, 52, 68, 70, 72)          # ordinary values ...
pressure[1:5] <- c(120, 116, 84, 80, 76)           # ... in impossible pairs
s <- data.frame(temperature, pressure)

rank_raw <- rank(-predict(ecod(s)))
rank_raw[1:5]
stopifnot(rank_raw[1:5] > 50)                      # ecod() misses all five
```

What to do, in this order:

1. **Tell the user** that oddity on the raw columns is the wrong tool for these
   outliers, and why. Do not hand over its list, not even with a warning.
2. **If one relation explains the normal rows, turn it into a column.** The
   outliers are then extreme in that column. Use a residual from a robust fit,
   a ratio or a difference. Give oddity *only* the derived column: with
   the raw columns next to it, ordinary high and low readings take the top places.

   ```r
   line <- MASS::rlm(pressure ~ temperature, data = s, method = "MM", maxit = 100)
   off_line <- data.frame(residual = residuals(line))

   rank_residual <- rank(-predict(ecod(off_line)))
   stopifnot(rank_residual[1:5] <= 10)

   # Adding the raw columns spoils it
   rank_mixed <- rank(-predict(ecod(cbind(s, off_line))))
   stopifnot(any(rank_mixed[1:5] > 10))

   # The ranks hide how far each row is: look at the residuals themselves
   head(sort(abs(off_line$residual), decreasing = TRUE), 8)
   stopifnot(setequal(head(order(-abs(off_line$residual)), 5), 1:5))
   ```

   ECOD takes both tails, so the row with the fifth largest residual need not
   have rank five. With one column, sort by the size of the residual and look for the gap;
   the detector adds nothing to that, and the report should say so.
3. **Otherwise use a method that looks at the columns together**, and say that
   the result is not from oddity:

| Situation | Function | Note |
|---|---|---|
| Linear relations, few columns | `stats::mahalanobis()` with the centre and covariance of `MASS::cov.rob()` | The classical estimates are pulled by the outliers |
| Local or cluster outliers | `dbscan::lof()` | Scale the columns first, choose `minPts` |
| Many columns, interactions | `isotree::isolation.forest()`, `solitude::isolationForest` | Trees; random, so set a seed |

```r
# requires: dbscan, MASS
lof <- dbscan::lof(scale(s), minPts = 20)
robust <- MASS::cov.rob(s)
d2 <- mahalanobis(s, robust$center, robust$cov)
stopifnot(
  setequal(head(order(-lof), 5), 1:5),
  setequal(head(order(-d2), 5), 1:5)
)
```

```r
# requires: isotree
set.seed(1)
forest <- isotree::isolation.forest(s, ndim = 2, seed = 1, nthreads = 1)
rank_forest <- rank(-predict(forest, s))
median(rank_forest[1:5])
stopifnot(median(rank_forest[1:5]) < median(rank_raw[1:5]))
```

```r
# requires: solitude
solitude_forest <- solitude::isolationForest$new(sample_size = 128, seed = 1)
```

Check whether a package is installed with `requireNamespace()`, and ask before
installing one.

Not sure whether the outliers are of this kind? Plot the pairs of columns, or
compare the top rows of `ecod()` with those of one method of the table. Rows
that only the second finds are odd in combination.

## ECOD or COPOD

<!-- Source: man/ecod.Rd, man/copod.Rd; Li et al. 2022, eq. 6; Li et al. 2020, Algorithm 1 -->

With L and R the negative logs of the left and right tail probabilities of a
value, what a column adds to the score is:

| | Skewness not 0 | Skewness 0 |
|---|---|---|
| `ecod()` | the larger of L and R | L + R |
| `copod()` | the larger of the skewed side and (L + R) / 2 | L + R |

- **Same family.** Both papers take the largest of three sums over the columns:
  left tails, right tails, tails picked by skewness (ECOD, equation 6; COPOD,
  Algorithm 1). PyOD, which oddity reproduces, takes the largest within each
  column before summing, with the difference shown in the table. ECOD's
  experiments do not include COPOD among the 11 competitors, so that paper gives no ground for
  calling one more accurate than the other. Do not claim it.
- **Default: `ecod()`**, when an extreme on either side is of interest.
- **`copod()`** when only the long tail is suspicious: amounts, waiting times,
  concentrations, where very small values are routine.
- Skewness picks the side. Near 0 its sign is chance; check with `tidy()`:

```r
set.seed(2)
amounts <- data.frame(amount = rlnorm(400))
amounts$amount[1] <- min(amounts$amount) / 10      # extreme on the short side
tidy(copod(amounts))
low <- c(ecod = predict(ecod(amounts))[1], copod = predict(copod(amounts))[1])
low
stopifnot(tidy(copod(amounts))$tail == "right", low[["copod"]] < 0.51 * low[["ecod"]])
```

A monotone transformation such as `log()` never changes an ECOD score of a
skewed column, but can flip the side COPOD favours by changing the skewness.

## Choosing `contamination`

<!-- Source: man/predict.oddity_fit.Rd, man/ecod.Rd -->

The threshold is the `1 - contamination` quantile (type 7) of the training
scores, and a row is an `"outlier"` when its score is strictly above it. The
value lies in (0, 0.5]. The scores do not depend on it.

```r
a <- ecod(iris[1:4], contamination = 0.02)
b <- ecod(iris[1:4], contamination = 0.2)
stopifnot(
  identical(predict(a), predict(b)),
  all.equal(a$threshold, unname(quantile(predict(a), 0.98, type = 7)))
)
```

In order of preference:

1. A rate the user knows, or measured on labelled rows.
2. What can be reviewed: 20 cases out of 1,000 is `contamination = 0.02`.
3. A visible gap in the sorted scores. Convert it to the share of rows above it.
4. None of these: give the ranking and no labels. If labels are needed, take a
   small value, say that it is arbitrary, and show the rows just below the line.

The default of 0.1 is the default of PyOD, not an estimate. Labels do not say
how many outliers there are: pure noise gets its share too.

```r
set.seed(3)
noise <- data.frame(a = rnorm(200), b = rnorm(200))
share <- mean(predict(ecod(noise, contamination = 0.05), type = "class") == "outlier")
stopifnot(share == 0.05)
```

## Papers

- Li, Z., Zhao, Y., Hu, X., Botta, N., Ionescu, C. and Chen, G. H. (2022). ECOD:
  Unsupervised outlier detection using empirical cumulative distribution
  functions. *IEEE TKDE*. <https://doi.org/10.1109/TKDE.2022.3159580>
- Li, Z., Zhao, Y., Botta, N., Ionescu, C. and Hu, X. (2020). COPOD: Copula-based
  outlier detection. *IEEE ICDM*, 1118-1123.
  <https://doi.org/10.1109/ICDM50108.2020.00135>
