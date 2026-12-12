# oddity: Parameter-Free Outlier Detection for R

<!-- badges: start -->
[![R-CMD-check](https://github.com/bonijoao/oddity/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/bonijoao/oddity/actions/workflows/R-CMD-check.yaml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](https://cran.r-project.org/web/licenses/MIT)
<!-- badges: end -->

**oddity** provides native R implementations of two parameter-free,
unsupervised outlier detectors for tabular data from the Python library
'PyOD':

- **ECOD**, Unsupervised Outlier Detection Using Empirical Cumulative
  Distribution Functions (*Li et al., IEEE TKDE 2022*);
- **COPOD**, Copula-Based Outlier Detection (*Li et al., ICDM 2020*).

Both score each row by how far into the tails of the empirical distributions
of the columns it falls, and neither has a tuning parameter. The code is
plain R, with no Python dependency, and its scores, thresholds and labels
reproduce those of 'PyOD'. Other detectors, such as Isolation Forest and the
Local Outlier Factor, are already available in R in
[isotree](https://CRAN.R-project.org/package=isotree),
[solitude](https://CRAN.R-project.org/package=solitude) and
[dbscan](https://CRAN.R-project.org/package=dbscan); oddity does not
duplicate them.

## Installation

Install the released version from CRAN:

```r
install.packages("oddity")
```

Or the development version from GitHub:

```r
# install.packages("remotes")
remotes::install_github("bonijoao/oddity")
```

## Example

```r
library(oddity)

# Fit ECOD; contamination only sets the threshold, not the scores
fit <- ecod(iris[1:4], contamination = 0.05)
fit

# Training scores and labels
head(predict(fit))
table(predict(fit, type = "class"))

# Score new rows; each is compared with the training data only
new <- data.frame(Sepal.Length = c(5.1, 12), Sepal.Width = c(3.5, 1),
                  Petal.Length = c(1.4, 9), Petal.Width = c(0.2, 4))
predict(fit, new)

# New data with a score (.score) and a label (.outlier) per row
augment(fit, new)

# COPOD is used in the same way
fit_copod <- copod(iris[1:4], contamination = 0.05)
```

With [recipes](https://recipes.tidymodels.org/), `step_oddity_score()` adds
the outlier score as a predictor and `step_oddity_filter()` removes outlying
rows from the training data.

## Learn more

- [Getting started](https://bonijoao.github.io/oddity/guides/getting-started.html):
  scores, thresholds, `contamination` and scoring new data.
- [Outlier scores and filtering with recipes](https://bonijoao.github.io/oddity/guides/recipes.html):
  the two recipes steps inside a tidymodels workflow.

## References

Li, Z., Zhao, Y., Hu, X., Botta, N., Ionescu, C. and Chen, G. H. (2022).
ECOD: Unsupervised outlier detection using empirical cumulative distribution
functions. *IEEE Transactions on Knowledge and Data Engineering*.
<https://doi.org/10.1109/TKDE.2022.3159580>

Li, Z., Zhao, Y., Botta, N., Ionescu, C. and Hu, X. (2020). COPOD:
Copula-based outlier detection. In *2020 IEEE International Conference on
Data Mining (ICDM)*, 1118--1123.
<https://doi.org/10.1109/ICDM50108.2020.00135>
