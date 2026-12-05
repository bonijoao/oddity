# oddity: Parameter-Free Outlier Detection for R

**oddity** provides native R implementations of parameter-free,
unsupervised outlier detectors from the Python library ‘PyOD’, with no
Python dependency:

- **ECOD**, Unsupervised Outlier Detection Using Empirical Cumulative
  Distribution Functions (*Li et al., IEEE TKDE 2022*,
  <https://doi.org/10.1109/TKDE.2022.3159580>);
- **COPOD**, Copula-Based Outlier Detection (*Li et al., ICDM 2020*,
  <https://doi.org/10.1109/ICDM50108.2020.00135>).

**Status:** under development; not yet on CRAN.

## Installation

``` r

# install.packages("remotes")
remotes::install_github("bonijoao/oddity")
```
