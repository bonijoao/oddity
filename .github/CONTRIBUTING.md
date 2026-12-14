# Contributing to oddity

Thank you for helping. oddity is small on purpose: parameter-free outlier
detectors for tabular data, in plain R, whose scores match those of 'PyOD'.
This guide says how to ask for help, report a problem and propose a change.

## Getting help

- Start with the [Getting started guide](https://bonijoao.github.io/oddity/guides/getting-started.html)
  and the [function reference](https://bonijoao.github.io/oddity/reference/index.html).
- For a question about how to use the package, open an
  [issue](https://github.com/bonijoao/oddity/issues/new/choose) and pick
  "Question". Include a small example.

## Reporting a bug

Open an issue with the "Bug report" form. A good report has a minimal
reproducible example made with the [reprex](https://reprex.tidyverse.org)
package, the full error or wrong output, and `sessionInfo()`. If a score
differs from 'PyOD', give the data (or how to simulate it), the 'PyOD' version
and both sets of scores.

## Proposing a change

For anything larger than a typo, open an issue first so that we can agree on
the approach before you write code. New detectors in particular need a short
discussion: they should be published, unsupervised, and usable without tuning
parameters (or with defaults that do not need tuning).

Then:

1. Fork the repository and create a branch from `main`.
2. Make the change, with tests (see below).
3. Run the checks locally:

   ```r
   devtools::document()
   devtools::test()
   devtools::check()
   ```

4. Add a bullet to the top section of `NEWS.md` describing the change for
   users, with your GitHub username and the issue number.
5. Open a pull request and fill in the template.

## What a change needs

- **Tests for valid and invalid input.** Every exported function is tested
  with matrices, data frames, tibbles and formulas, one column, two rows,
  integer and double columns and ties, and with wrong input: type, range,
  length, `NA`s and missing columns.
- **Classed conditions.** Errors and warnings go through the internal helpers
  `oddity_abort()` and `oddity_warn()`, which give them a class
  `oddity_error_<reason>` or `oddity_warning_<reason>` (plus the parent
  classes `oddity_error` and `oddity_warning`). Messages say which argument is
  wrong, what was given and what was expected. Tests use
  `expect_error(..., class = "oddity_error_<reason>")`, and the main messages
  have snapshot tests (`expect_snapshot(error = TRUE)`). New classes are listed
  in the "Conditions" section of `?oddity`.
- **Agreement with 'PyOD'.** Changes to scoring must keep
  `tests/testthat/test-pyod-reference.R` passing. Its fixture holds scores,
  thresholds and labels computed with 'PyOD' 3.6.9.
- **Documentation.** roxygen2 comments for every exported function, with a
  runnable example. Optional packages (those in `Suggests`) are used only
  behind `rlang::check_installed()`, `@examplesIf` or `skip_if_not_installed()`.
- **No new dependencies** without discussing them in the issue first.
- **Style.** The [tidyverse style guide](https://style.tidyverse.org).

## The website and the agent skill

The website is built from the package sources by `Rscript site/build.R` (see
`site/README.md`), and an AI-agent skill for the package lives in `skills/`.
If a change alters a function's arguments or behaviour, run
`Rscript skills/regen.R` and `Rscript skills/check.R`; continuous integration
runs the check on every pull request.

## Code of conduct

Please note that this project is released with a
[Contributor Code of Conduct](CODE_OF_CONDUCT.md). By contributing, you agree
to abide by its terms.
