# Knit R Markdown, convert markdown to HTML and post-process it:
# syntax highlighting, autolinks, heading ids and inline SVG figures.

# Environment in which package code is run. `library(oddity)` is a no-op
# because the package is loaded with pkgload::load_all(), not installed.
run_env <- function() {
  env <- new.env(parent = globalenv())
  env$library <- function(package, ...) {
    p <- as.character(substitute(package))
    if (identical(p, "oddity")) return(invisible(NULL))
    suppressPackageStartupMessages(base::library(p, character.only = TRUE, ...))
  }
  env
}

# Knit an Rmd (or Rmd text) into markdown; figures go to `fig_dir` as SVG.
knit_md <- function(input = NULL, text = NULL, stem, work_dir) {
  dir.create(work_dir, recursive = TRUE, showWarnings = FALSE)
  old_wd <- setwd(work_dir)
  on.exit(setwd(old_wd), add = TRUE)
  knitr::opts_knit$set(progress = FALSE, verbose = FALSE)
  knitr::opts_chunk$restore()
  knitr::opts_chunk$set(
    dev = "svglite", fig.path = paste0("figures/", stem, "-"),
    fig.retina = NULL, collapse = TRUE, comment = "#>"
  )
  set.seed(NULL)
  out <- if (!is.null(input)) {
    knitr::knit(input, output = file.path(work_dir, paste0(stem, ".md")),
                envir = run_env(), quiet = TRUE, encoding = "UTF-8")
  } else {
    knitr::knit(text = text, envir = run_env(), quiet = TRUE)
  }
  if (!is.null(input)) read_utf8(out) else paste(out, collapse = "\n")
}

# Strip YAML front matter; return list(title, body).
split_front_matter <- function(md) {
  title <- NULL
  if (grepl("^---\\s*\n", md)) {
    m <- regmatches(md, regexec("^---\\s*\n(.*?)\n---\\s*\n", md))[[1]]
    if (length(m)) {
      meta <- yaml::yaml.load(m[2])
      title <- meta$title
      md <- substring(md, nchar(m[1]) + 1)
    }
  }
  list(title = title, body = md)
}

md_to_html <- function(md) {
  commonmark::markdown_html(md, extensions = TRUE, smart = FALSE,
                            footnotes = TRUE)
}

# Highlight R code with downlit; output lines (#>) get their own class.
highlight_r <- function(code) {
  code <- sub("\n+$", "", code)
  out <- tryCatch(
    downlit::highlight(code, classes = downlit::classes_pandoc()),
    error = function(e) NA_character_
  )
  if (is.na(out)) return(html_escape(code))
  out <- gsub("<span class='co'>#&gt;", "<span class='co out'>#&gt;", out,
              fixed = TRUE)
  out
}

code_block <- function(code_html, lang = "r", label = NULL) {
  lab <- if (!is.null(label)) sprintf(' aria-label="%s"', html_escape(label)) else ""
  sprintf('<div class="code" data-lang="%s"><pre%s tabindex="0"><code>%s</code></pre></div>',
          lang, lab, code_html)
}

# Link inline code that names a function or a vignette.
autolink_code <- function(text) {
  url <- tryCatch(downlit::autolink_url(text), error = function(e) NA)
  if (is.null(url) || length(url) == 0) NA_character_ else url
}

# Post-process an HTML fragment.
#   link_map: named character vector, href rewrites (exact match)
#   fig_dir:  directory holding SVG figures referenced by <img src>
#   shift:    how many levels to demote headings (0 keeps h2 as h2)
postprocess_html <- function(html, fig_dir = NULL, link_map = character(),
                             shift = 0L) {
  doc <- xml2::read_html(paste0('<div id="pp-root">', html, "</div>"),
                         encoding = "UTF-8")
  root <- xml2::xml_find_first(doc, "//div[@id='pp-root']")
  slots <- list()

  # Code blocks
  pres <- xml2::xml_find_all(root, ".//pre[code]")
  for (pre in pres) {
    code <- xml2::xml_find_first(pre, "./code")
    cls <- xml2::xml_attr(code, "class")
    txt <- xml2::xml_text(code)
    is_r <- is.na(cls) || grepl("language-r$|language-R$", cls)
    lang <- if (is.na(cls)) "text" else sub("^language-", "", cls)
    inner <- if (is_r && !grepl("^(bibtex|text|sh|bash)$", lang)) highlight_r(txt) else html_escape(sub("\n+$", "", txt))
    id <- paste0("slot", length(slots) + 1)
    slots[[id]] <- code_block(inner, lang = if (is_r) "r" else lang)
    xml2::xml_replace(pre, xml2::read_xml(sprintf('<div data-slot="%s"/>', id)))
  }

  # Inline code autolinks
  codes <- xml2::xml_find_all(root, ".//code[not(ancestor::pre) and not(ancestor::a)]")
  for (cd in codes) {
    url <- autolink_code(xml2::xml_text(cd))
    if (!is.na(url)) {
      a <- xml2::read_xml(sprintf('<a href="%s"/>', html_escape(url)))
      a <- xml2::xml_add_sibling(cd, a, .where = "before")
      xml2::xml_add_child(a, cd)
      xml2::xml_remove(cd)
    }
  }

  # Link rewrites
  for (a in xml2::xml_find_all(root, ".//a[@href]")) {
    h <- xml2::xml_attr(a, "href")
    if (h %in% names(link_map)) xml2::xml_attr(a, "href") <- link_map[[h]]
    if (grepl("^https?://", h)) xml2::xml_attr(a, "rel") <- "noopener"
  }

  # knitr's placeholder captions ("plot of chunk x") carry no information.
  for (cap in xml2::xml_find_all(root, ".//p[@class='caption']")) {
    if (grepl("^plot of chunk", xml2::xml_text(cap))) xml2::xml_remove(cap)
  }

  # Figures: <p><img src=x.svg alt=...></p> -> inline SVG figure
  imgs <- xml2::xml_find_all(root, ".//img")
  for (img in imgs) {
    src <- xml2::xml_attr(img, "src")
    alt <- xml2::xml_attr(img, "alt") %||% ""
    path <- if (!is.null(fig_dir)) file.path(fig_dir, src) else src
    if (grepl("\\.svg$", src) && file.exists(path)) {
      id <- paste0("slot", length(slots) + 1)
      slots[[id]] <- inline_figure(path, alt)
      target <- img
      parent <- xml2::xml_parent(img)
      if (xml2::xml_name(parent) == "p" && length(xml2::xml_children(parent)) == 1)
        target <- parent
      xml2::xml_replace(target, xml2::read_xml(sprintf('<div data-slot="%s"/>', id)))
    }
  }

  # Headings: demote, add ids and self-links
  for (lvl in 6:1) {
    for (h in xml2::xml_find_all(root, sprintf(".//h%d", lvl))) {
      new_lvl <- min(lvl + shift, 6L)
      xml2::xml_name(h) <- paste0("h", new_lvl)
    }
  }
  used <- character()
  for (h in xml2::xml_find_all(root, ".//h2|.//h3")) {
    id <- slugify(xml2::xml_text(h))
    if (!nzchar(id)) id <- "section"
    base <- id; k <- 1
    while (id %in% used) { k <- k + 1; id <- paste0(base, "-", k) }
    used <- c(used, id)
    xml2::xml_attr(h, "id") <- id
    a <- xml2::read_xml(sprintf('<a class="anchor" href="#%s" aria-label="Link to this section">#</a>', id))
    xml2::xml_add_child(h, a)
  }

  # Wrap tables for horizontal scrolling
  for (tb in xml2::xml_find_all(root, ".//table")) {
    wrap <- xml2::read_xml('<div class="table-wrap"/>')
    wrap <- xml2::xml_add_sibling(tb, wrap, .where = "before")
    xml2::xml_add_child(wrap, tb)
    xml2::xml_remove(tb)
  }

  out <- paste(vapply(xml2::xml_contents(root), as.character, ""), collapse = "")
  for (id in names(slots)) {
    pat <- sprintf('<div data-slot="%s"></div>|<div data-slot="%s"/>', id, id)
    pos <- regexpr(pat, out)
    if (pos > 0) {
      out <- paste0(substr(out, 1, pos - 1), slots[[id]],
                    substr(out, pos + attr(pos, "match.length"), nchar(out)))
    }
  }
  out
}

# Read an svglite SVG and return an inline <figure>.
inline_figure <- function(path, alt) {
  svg <- read_utf8(path)
  svg <- sub("^<\\?xml[^>]*>\\s*", "", svg)
  svg <- sub("<svg ", sprintf('<svg role="img" aria-label="%s" ', html_escape(alt)), svg)
  svg <- sub(" width='[^']*pt'", "", svg)
  svg <- sub(" height='[^']*pt'", "", svg)
  # Unique clip-path ids per figure so several inline SVGs never collide.
  pre <- paste0("f", substr(digest_id(path), 1, 6))
  svg <- gsub("id='(c[^']*)'", paste0("id='", pre, "\\1'"), svg)
  svg <- gsub("url\\(#(c[^)]*)\\)", paste0("url(#", pre, "\\1)"), svg)
  sprintf('<figure class="plot">%s</figure>', svg)
}

digest_id <- function(x) {
  bits <- utf8ToInt(x)
  h <- sum(bits * seq_along(bits)) %% 16777213
  sprintf("%06x", h)
}

# Headings for the "On this page" list.
toc_from_html <- function(html) {
  m <- gregexpr('<h2 id="([^"]+)">(.*?)<a class="anchor"', html, perl = TRUE)
  hits <- regmatches(html, m)[[1]]
  if (!length(hits)) return(list())
  lapply(hits, function(h) {
    id <- sub('<h2 id="([^"]+)">.*', "\\1", h)
    label <- sub('<h2 id="[^"]+">(.*?)<a class="anchor"', "\\1", h, perl = TRUE)
    list(id = id, label = label)
  })
}
