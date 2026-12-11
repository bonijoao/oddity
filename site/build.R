#!/usr/bin/env Rscript
# Build the oddity website into _site/ from the package sources.
#
#   Rscript site/build.R            # package at the repo root
#   ODDITY_PKG=/path/to/oddity Rscript build.R
#
# Needs: pkgload, knitr, commonmark, downlit, xml2, jsonlite, yaml, svglite,
# plus the package's Suggests (recipes, workflows, parsnip, yardstick) to run
# the guides. Pandoc is not needed. Microsoft Edge or Chrome, if found, renders
# the social card and PNG favicons; otherwise the copies in assets/ are used.

local({
  args <- commandArgs(trailingOnly = FALSE)
  f <- sub("^--file=", "", args[grepl("^--file=", args)])
  if (length(f)) setwd(dirname(normalizePath(f)))
})
SITE_DIR <- normalizePath(".", winslash = "/")
PKG <- normalizePath(Sys.getenv("ODDITY_PKG", file.path(SITE_DIR, "..")),
                     winslash = "/", mustWork = TRUE)
OUT <- file.path(SITE_DIR, "_site")
WORK <- file.path(tempdir(), "oddity-site-work")

for (p in c("pkgload", "knitr", "commonmark", "downlit", "xml2", "jsonlite",
            "yaml", "svglite")) {
  if (!requireNamespace(p, quietly = TRUE)) stop("Package '", p, "' is required.")
}
for (f in list.files(file.path(SITE_DIR, "build"), "\\.R$", full.names = TRUE)) source(f)

message("Loading oddity from ", PKG)
suppressMessages(pkgload::load_all(PKG, quiet = TRUE, export_all = FALSE,
                                   helpers = FALSE, attach_testthat = FALSE))

unlink(OUT, recursive = TRUE)
unlink(WORK, recursive = TRUE)
dir.create(OUT, recursive = TRUE)
dir.create(WORK, recursive = TRUE)

# ---- Site metadata from DESCRIPTION -------------------------------------
desc <- read.dcf(file.path(PKG, "DESCRIPTION"))[1, ]
authors <- eval(parse(text = desc[["Authors@R"]]))
urls <- trimws(strsplit(desc[["URL"]], ",")[[1]])
imports <- trimws(sub("\\(.*", "", strsplit(desc[["Imports"]], ",")[[1]]))

SITE <- list(
  version = desc[["Version"]],
  title = desc[["Title"]],
  url = paste0(sub("/?$", "/", urls[!grepl("github.com", urls)][1])),
  github = sub("/$", "", urls[grepl("github.com", urls)][1]),
  imports = imports[nzchar(imports)],
  authors = authors,
  authors_text = paste(vapply(authors, function(a) paste(a$given, a$family), ""), collapse = ", "),
  # Figures stated by the maintainer (PRODUCT.md), not computable at build time.
  claims = list(pyod = "3.6.9", tests = "1025", coverage = "99.9%", tol = "10<sup>\u221215</sup>"),
  build_date = paste(as.integer(format(Sys.Date(), "%d")), month.name[as.integer(format(Sys.Date(), "%m"))], format(Sys.Date(), "%Y")),
  asset_version = format(Sys.time(), "%Y%m%d%H%M")
)
SITE$authors_text <- sub(", ([^,]*)$", " and \\1", SITE$authors_text)

# ---- Topics, guides, page order ---------------------------------------
topics <- rd_topics(PKG)
groups <- ref_groups(PKG, topics)
SITE$guides <- list(
  list(key = "guide-oddity", rmd = "oddity.Rmd", file = "getting-started.html",
       href = "guides/getting-started.html", title = "Getting started"),
  list(key = "guide-recipes", rmd = "recipes.Rmd", file = "recipes.html",
       href = "guides/recipes.html", title = "Outlier scores and filtering with recipes")
)
SITE$ref_groups <- groups
ordered_topics <- unlist(lapply(groups, `[[`, "topics"), recursive = FALSE)
SITE$order <- c(
  lapply(SITE$guides, function(g) list(key = g$key, href = g$href, title = g$title)),
  list(list(key = "reference-index", href = "reference/index.html", title = "Reference")),
  lapply(ordered_topics, function(t) list(key = t$key, href = t$href, title = t$nav)),
  list(list(key = "changelog", href = "changelog.html", title = "Changelog"),
       list(key = "cite", href = "cite.html", title = "Cite and authors"))
)

topic_index <- unlist(lapply(topics, function(t) setNames(rep(t$stem, length(t$aliases)), t$aliases)))
set_links <- function(root) {
  options(
    downlit.package = "oddity",
    downlit.topic_index = topic_index,
    downlit.topic_path = paste0(root, "reference/"),
    downlit.article_index = c(oddity = "getting-started.html", recipes = "recipes.html"),
    downlit.article_path = paste0(root, "guides/"),
    downlit.rdname = ""
  )
}

search <- list()
add_search <- function(title, url, kind, text, headings = list(), extra = list()) {
  search[[length(search) + 1]] <<- list(t = title, u = url, k = kind,
                                        x = substr(text, 1, 4000))
  for (h in headings) {
    search[[length(search) + 1]] <<- list(t = html_text(h$label), u = paste0(url, "#", h$id),
                                          k = kind, p = title)
  }
  for (e in extra) search[[length(search) + 1]] <<- e
}

# ---- Guides ------------------------------------------------------------
message("Knitting guides")
set_links("../")
guide_links <- c("oddity.html" = "getting-started.html", "recipes.html" = "recipes.html")
for (g in SITE$guides) {
  md <- knit_md(input = file.path(PKG, "vignettes", g$rmd),
                stem = sub("\\.Rmd$", "", g$rmd), work_dir = WORK)
  fm <- split_front_matter(md)
  html <- postprocess_html(md_to_html(fm$body), fig_dir = WORK, link_map = guide_links)
  # First paragraph becomes the lede only if it is plain prose.
  desc_txt <- truncate_words(html_text(sub("(?s)^.*?<p>(.*?)</p>.*$", "\\1", html, perl = TRUE)), 160)
  toc <- toc_from_html(html)
  page <- doc_page(title = html_escape(g$title), body = html, root = "../",
                   path = g$href, active = g$key, section = "guides",
                   description = desc_txt,
                   source = paste0("vignettes/", g$rmd), toc = toc)
  write_utf8(page, file.path(OUT, g$href))
  add_search(g$title, g$href, "Guide", html_text(html), toc)
}

# ---- Reference -----------------------------------------------------------
message("Rendering reference")
set_links("../")
for (t in topics) {
  r <- render_topic(t, OUT, WORK)
  write_utf8(r$html, file.path(OUT, t$href))
  arg_entries <- {
    s <- rd_sections(t$rd)
    if (!is.null(s$Arguments)) {
      m <- regmatches(s$Arguments, gregexpr('<code id="[^"]*">([^<]*)</code>', s$Arguments))[[1]]
      nm <- sub('<code id="[^"]*">([^<]*)</code>', "\\1", m)
      lapply(nm, function(a) list(t = a, u = paste0(t$href, "#arg-", slugify(strsplit(a, ",\\s*")[[1]][1]) %||% "dots"),
                                  k = "Argument", p = t$nav))
    } else list()
  }
  add_search(paste(t$nav, "\u2014", t$title), t$href, "Reference", r$text, r$headings,
             c(list(list(t = paste(unique(t$aliases), collapse = " "), u = t$href, k = "Topic", p = t$nav, h = 1)), arg_entries))
}
idx_body <- render_reference_index(groups)
write_utf8(doc_page(
  title = "Reference", body = idx_body, root = "../", path = "reference/index.html",
  active = "reference-index", section = "reference",
  description = "Every exported function of oddity, grouped: detectors, prediction, tidy methods and recipes steps.",
  lede = "Every exported function, grouped by what it does. Examples on each page were run when the site was built.",
  toc = lapply(groups, function(g) list(id = slugify(g$title), label = html_escape(g$title)))
), file.path(OUT, "reference", "index.html"))
add_search("Reference", "reference/index.html", "Reference", html_text(idx_body))

# ---- Changelog -------------------------------------------------------------
message("Changelog and citation")
set_links("")
news <- read_utf8(file.path(PKG, "NEWS.md"))
# NEWS.md is written for the CRAN submission; the site must not claim a CRAN release.
news <- gsub("Initial CRAN release.", "Initial release, prepared for submission to CRAN (not on CRAN yet).", news, fixed = TRUE)
news_html <- postprocess_html(md_to_html(news), shift = 1L)
write_utf8(doc_page(
  title = "Changelog", body = news_html, root = "", path = "changelog.html",
  active = "changelog", section = "changelog",
  description = "What changed in each release of oddity.", source = "NEWS.md",
  toc = toc_from_html(news_html)
), file.path(OUT, "changelog.html"))
add_search("Changelog", "changelog.html", "Page", html_text(news_html), toc_from_html(news_html))

# ---- Cite and authors ------------------------------------------------------
role_names <- c(aut = "author", cre = "maintainer", cph = "copyright holder", ctb = "contributor")
author_items <- vapply(authors, function(a) {
  orcid <- a$comment[["ORCID"]] %||% NULL
  roles <- paste(role_names[a$role], collapse = ", ")
  sprintf('<li><span class="au-name">%s %s</span><span class="au-role">%s</span>%s</li>',
          a$given, a$family, roles,
          if (!is.null(orcid)) sprintf('<a class="au-orcid" href="https://orcid.org/%s" rel="noopener">ORCID %s</a>', orcid, orcid) else "")
}, "")
cit <- utils::citation(auto = as.list(c(desc, Date = format(Sys.Date()))))
cit_year <- format(Sys.Date(), "%Y")
cit_text <- gsub("--", "\u2013", format(cit, style = "text"), fixed = TRUE)
cit_bib <- paste(format(cit, style = "bibtex"), collapse = "\n")
cite_md <- paste0(
  "## Authors\n\n", "<ul class=\"authors\">", paste(author_items, collapse = ""), "</ul>\n\n",
  "## Citing the package\n\n",
  "If you use oddity, please cite the package and the paper of the method you used. ",
  "The entry below is generated from the package's `DESCRIPTION` by `utils::citation()`.\n\n",
  cit_text, "\n\n",
  "```bibtex\n", cit_bib, "\n```\n\n",
  "## Methods\n\n",
  "Li, Z., Zhao, Y., Hu, X., Botta, N., Ionescu, C. and Chen, G. H. (2022). ECOD: Unsupervised outlier detection using empirical cumulative distribution functions. *IEEE Transactions on Knowledge and Data Engineering*. <https://doi.org/10.1109/TKDE.2022.3159580>\n\n",
  "Li, Z., Zhao, Y., Botta, N., Ionescu, C. and Hu, X. (2020). COPOD: Copula-based outlier detection. In *2020 IEEE International Conference on Data Mining (ICDM)*, 1118\u20131123. <https://doi.org/10.1109/ICDM50108.2020.00135>\n\n",
  "## Licence and links\n\n",
  "oddity is released under the MIT licence. Source code, issues and pull requests live on GitHub:\n\n",
  "- Repository: <", SITE$github, ">\n",
  "- Report a bug: <", SITE$github, "/issues>\n"
)
cite_html <- postprocess_html(md_to_html(cite_md))
write_utf8(doc_page(
  title = "Cite and authors", body = cite_html, root = "", path = "cite.html",
  active = "cite", section = "cite",
  description = "Authors of oddity, how to cite the package and the ECOD and COPOD papers.",
  source = "DESCRIPTION", toc = toc_from_html(cite_html)
), file.path(OUT, "cite.html"))
add_search("Cite and authors", "cite.html", "Page", html_text(cite_html), toc_from_html(cite_html))

# ---- Home ------------------------------------------------------------------
message("Home")
set_links("")
home <- render_home(PKG, WORK)
write_utf8(home$html, file.path(OUT, "index.html"))
add_search("oddity", "index.html", "Page", home$text)

# ---- Assets ----------------------------------------------------------------
message("Assets")
dir.create(file.path(OUT, "assets", "fonts"), recursive = TRUE, showWarnings = FALSE)
for (f in list.files(file.path(SITE_DIR, "assets"), recursive = TRUE)) {
  dir.create(dirname(file.path(OUT, "assets", f)), recursive = TRUE, showWarnings = FALSE)
  file.copy(file.path(SITE_DIR, "assets", f), file.path(OUT, "assets", f), overwrite = TRUE)
}
write_utf8(paste0("window.ODDITY_INDEX=", jsonlite::toJSON(search, auto_unbox = TRUE), ";"),
           file.path(OUT, "assets", "search-index.js"))
write_utf8("", file.path(OUT, ".nojekyll"))
write_utf8(c(
  '<!doctype html><html lang="en"><head><meta charset="utf-8"><title>Not found \u00b7 oddity</title>',
  '<meta name="viewport" content="width=device-width, initial-scale=1">',
  '<base href="/oddity/"><link rel="stylesheet" href="assets/site.css"></head>',
  '<body class="doc"><main id="main" class="nf"><h1>No such page.</h1><p>The address may have changed. Try the <a href="index.html">home page</a> or the <a href="reference/index.html">reference</a>.</p></main></body></html>'
), file.path(OUT, "404.html"))

# ---- Social card and PNG icons (optional, needs a Chromium browser) -------
browser <- Filter(file.exists, c(
  Sys.getenv("CHROME_PATH"),
  "C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe",
  "C:/Program Files/Microsoft/Edge/Application/msedge.exe",
  "C:/Program Files/Google/Chrome/Application/chrome.exe",
  "/usr/bin/google-chrome", "/usr/bin/chromium", "/usr/bin/chromium-browser",
  "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
))
if (length(browser) && !identical(Sys.getenv("ODDITY_SKIP_SHOTS"), "1")) {
  message("Rendering social card with ", browser[1])
  render_cards(browser[1], home$hero, OUT, SITE_DIR, WORK)
} else {
  message("No browser found: keeping assets/og.png and PNG icons as they are")
}

message("Done: ", OUT, " (", length(list.files(OUT, recursive = TRUE)), " files)")
