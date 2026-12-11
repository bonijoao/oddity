# oddity website

Static documentation and landing site for the R package
[oddity](https://github.com/bonijoao/oddity), generated from the package
sources by one R script. No pkgdown, no Quarto, no CSS framework: plain HTML,
one stylesheet and one small script.

## Build

From the package root:

```sh
Rscript site/build.R
```

The package is the parent folder of `site/`; point elsewhere with
`ODDITY_PKG=/path/to/oddity Rscript site/build.R`. The package is loaded with
`pkgload::load_all()`, never installed.

R packages needed: pkgload, knitr, commonmark, downlit, xml2, jsonlite, yaml,
svglite, plus the package's Suggests (recipes, workflows, parsnip, yardstick)
to run the guides. Pandoc is not used.

If Microsoft Edge or Chrome is found (or `CHROME_PATH` is set), the build also
renders the social card `assets/og.png` and the PNG favicons headlessly and
refreshes the copies in `assets/`. Set `ODDITY_SKIP_SHOTS=1` to skip that and
keep the committed copies.

Output goes to `_site/`, which is wiped and rebuilt every time. Open
`_site/index.html` directly (`file://` works: all links are relative and the
search index is a script, not fetched JSON).

## What the build does

| Page | Source | How |
|---|---|---|
| `index.html` | `README.md`, `vignettes/oddity.Rmd`, `DESCRIPTION` | Hero figure computed from the guide's simulated data with the package's own ECDF code; code samples knitted |
| `guides/*.html` | `vignettes/*.Rmd` | `knitr::knit()` to markdown, figures as SVG (svglite, inlined), `commonmark` to HTML |
| `reference/*.html` | `man/*.Rd` | `tools::Rd2HTML(fragment = TRUE)`, examples extracted with `tools::Rd2ex()` and run |
| `reference/index.html` | `site/reference.yml` | Groups and descriptions |
| `changelog.html` | `NEWS.md` | commonmark |
| `cite.html` | `DESCRIPTION` | `Authors@R`, `utils::citation()` |
| `assets/search-index.js` | all pages | Titles, headings, arguments and text |

Code is highlighted at build time by `downlit`, which also links function
names to their reference pages. Every number on the home page is computed
during the build; none is typed by hand.

## Layout

```
build.R            entry point
build/             helpers: layout, markdown, reference, home, cards, util
assets/            site.css, site.js, fonts (self-hosted Archivo, JetBrains Mono),
                   logo.svg, favicon.svg, og.png, favicon PNGs
PRODUCT.md         product facts the design rests on
DESIGN.md          the visual system
_site/             generated output (do not edit)
```

## Deploying

The workflow `.github/workflows/site.yaml` builds the site on every push to
`main` (with `ODDITY_SKIP_SHOTS=1`, so the committed `assets/og.png` and PNG
favicons are used) and pushes `_site/` to the `gh-pages` branch, served at
<https://bonijoao.github.io/oddity/>. Pull requests only build. Run the build
locally with Edge or Chrome installed to refresh the social card and icons,
then commit them.

