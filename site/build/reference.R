# API reference from man/*.Rd: one page per topic and a grouped index.

rd_meta <- function(rd, field) tools:::.Rd_get_metadata(rd, field)

rd_topics <- function(pkg) {
  db <- tools::Rd_db(dir = pkg)
  lapply(names(db), function(f) {
    rd <- db[[f]]
    name <- rd_meta(rd, "name")
    stem <- sub("\\.Rd$", "", f)
    aliases <- rd_meta(rd, "alias")
    doctype <- rd_meta(rd, "docType")
    nav <- if ((length(doctype) && doctype %in% c("package", "data")) || grepl("-package$", stem)) name
      else if (stem == "reexports") "reexports"
      else {
        gen <- sub("\\..*$", "", name)
        if (grepl("^(predict|augment|tidy|print)\\.", name)) paste0(gen, "()") else paste0(name, "()")
      }
    list(file = f, stem = stem, name = name, aliases = aliases, rd = rd,
         nav = nav, key = paste0("ref-", stem),
         href = paste0("reference/", stem, ".html"),
         title = rd_meta(rd, "title") %||% name)
  })
}

# Groups from site/reference.yml, else one group.
ref_groups <- function(pkg, topics) {
  by_any <- function(x) {
    for (t in topics) if (x %in% c(t$stem, t$name, t$aliases)) return(t)
    NULL
  }
  yml <- file.path(SITE_DIR, "reference.yml")
  groups <- list()
  if (file.exists(yml)) {
    cfg <- yaml::read_yaml(yml)
    for (g in cfg$reference %||% list()) {
      ts <- Filter(Negate(is.null), lapply(g$contents, by_any))
      if (length(ts)) groups[[length(groups) + 1]] <- list(title = g$title, desc = g$desc, topics = ts)
    }
  }
  placed <- unlist(lapply(groups, function(g) vapply(g$topics, `[[`, "", "stem")))
  rest <- Filter(function(t) !t$stem %in% placed, topics)
  if (length(rest)) groups[[length(groups) + 1]] <- list(title = "Other topics", desc = NULL, topics = rest)
  groups
}

# Split Rd2HTML fragment output into named sections.
rd_sections <- function(rd) {
  tmp <- tempfile(fileext = ".html")
  tools::Rd2HTML(rd, out = tmp, fragment = TRUE, package = "oddity")
  html <- read_utf8(tmp)
  parts <- strsplit(html, "<h3>", fixed = TRUE)[[1]][-1]
  out <- list()
  for (p in parts) {
    head <- sub("</h3>.*", "", p)
    body <- sub("^[^<]*</h3>", "", p)
    out[[head]] <- trimws(body)
  }
  out
}

args_to_dl <- function(html) {
  doc <- xml2::read_html(paste0('<div id="r">', html, "</div>"), encoding = "UTF-8")
  rows <- xml2::xml_find_all(doc, "//tr")
  items <- vapply(rows, function(tr) {
    tds <- xml2::xml_find_all(tr, "./td")
    nm <- xml2::xml_text(tds[[1]])
    desc <- paste(vapply(xml2::xml_contents(tds[[2]]), as.character, ""), collapse = "")
    ids <- strsplit(nm, ",\\s*")[[1]]
    sprintf('<div class="arg" id="arg-%s"><dt>%s</dt><dd>%s</dd></div>',
            slugify(ids[1]) %||% "dots",
            paste(sprintf("<code>%s</code>", html_escape(ids)), collapse = ", "),
            trimws(desc))
  }, "")
  paste0('<dl class="args">', paste(items, collapse = ""), "</dl>")
}

run_examples <- function(rd, stem, work_dir) {
  tmp <- tempfile(fileext = ".R")
  tools::Rd2ex(rd, out = tmp, commentDontrun = TRUE, commentDonttest = FALSE)
  if (!file.exists(tmp)) return(NULL)
  code <- readLines(tmp, encoding = "UTF-8", warn = FALSE)
  code <- code[!grepl("^### ", code)]
  code <- sub("\\s+$", "", code)
  while (length(code) && !nzchar(code[1])) code <- code[-1]
  if (!length(code)) return(NULL)
  chunk <- paste0("```{r ex-", slugify(stem), ", error = TRUE, message = FALSE}\n",
                  paste(code, collapse = "\n"), "\n```\n")
  knit_md(text = chunk, stem = paste0("ref-", stem), work_dir = work_dir)
}

render_topic <- function(t, out_dir, work_dir) {
  s <- rd_sections(t$rd)
  options(downlit.rdname = t$stem)
  on.exit(options(downlit.rdname = ""), add = TRUE)
  skip <- c("Title", "Name", "Description", "Usage", "Arguments", "Examples")
  body <- character()
  if (!is.null(s$Usage)) body <- c(body, "<h2>Usage</h2>", s$Usage)
  if (!is.null(s$Arguments)) body <- c(body, "<h2>Arguments</h2>", args_to_dl(s$Arguments))
  for (nm in setdiff(names(s), skip)) body <- c(body, sprintf("<h2>%s</h2>", nm), s[[nm]])
  ex_md <- if (!is.null(s$Examples)) run_examples(t$rd, t$stem, work_dir) else NULL
  if (!is.null(ex_md)) {
    body <- c(body, "<h2>Examples</h2>",
              '<p class="ex-note">Run when the site was built; output below each line is real.</p>',
              md_to_html(ex_md))
  }
  html <- postprocess_html(paste(body, collapse = "\n"),
                           fig_dir = work_dir)
  # Headings from Rd2HTML (h4 inside sections) are left alone.
  desc_html <- postprocess_html(s$Description %||% "")
  aliases <- unique(t$aliases)
  fun_aliases <- aliases[!grepl("-package$|^reexports$", aliases)]
  opener_extra <- if (length(fun_aliases) && t$stem != "reexports") {
    sprintf('<p class="aliases">%s</p>', paste(sprintf("<code>%s</code>", html_escape(fun_aliases)), collapse = " "))
  } else ""
  desc_txt <- truncate_words(html_text(desc_html), 160)
  list(
    html = doc_page(
      title = html_escape(t$title), body = paste0('<div class="rd-desc">', desc_html, "</div>", html),
      root = "../", path = t$href, active = t$key, section = "reference",
      description = desc_txt, source = paste0("man/", t$file),
      toc = toc_from_html(html), opener_extra = opener_extra
    ),
    text = html_text(paste(desc_html, html)),
    headings = toc_from_html(html),
    desc = desc_txt
  )
}

render_reference_index <- function(groups) {
  rows <- vapply(groups, function(g) {
    items <- vapply(g$topics, function(t) {
      names <- unique(t$aliases)
      names <- names[!grepl("-package$|^reexports$", names)]
      label <- if (t$stem == "reexports") "augment, tidy (reexported)" else if (!length(names)) t$name else paste(head(names, 3), collapse = ", ")
      sprintf('<li><a href="%s.html"><code>%s</code><span>%s</span></a></li>',
              t$stem, html_escape(t$nav), html_escape(t$title))
    }, "")
    sprintf('<section class="ref-group"><h2 id="%s">%s<a class="anchor" href="#%s" aria-label="Link to this section">#</a></h2>%s<ul class="ref-list">%s</ul></section>',
            slugify(g$title), html_escape(g$title), slugify(g$title),
            if (!is.null(g$desc)) sprintf('<p class="group-desc">%s</p>', html_escape(g$desc)) else "",
            paste(items, collapse = ""))
  }, "")
  paste(rows, collapse = "\n")
}
