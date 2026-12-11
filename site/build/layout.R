# HTML shell shared by every page.

icon <- function(name) {
  paths <- list(
    github = '<svg class="i" viewBox="0 0 16 16" aria-hidden="true"><path fill="currentColor" d="M8 0C3.58 0 0 3.58 0 8c0 3.54 2.29 6.53 5.47 7.59.4.07.55-.17.55-.38 0-.19-.01-.82-.01-1.49-2.01.37-2.53-.49-2.69-.94-.09-.23-.48-.94-.82-1.13-.28-.15-.68-.52-.01-.53.63-.01 1.08.58 1.23.82.72 1.21 1.87.87 2.33.66.07-.52.28-.87.51-1.07-1.78-.2-3.64-.89-3.64-3.95 0-.87.31-1.59.82-2.15-.08-.2-.36-1.02.08-2.12 0 0 .67-.21 2.2.82.64-.18 1.32-.27 2-.27.68 0 1.36.09 2 .27 1.53-1.04 2.2-.82 2.2-.82.44 1.1.16 1.92.08 2.12.51.56.82 1.27.82 2.15 0 3.07-1.87 3.75-3.65 3.95.29.25.54.73.54 1.48 0 1.07-.01 1.93-.01 2.2 0 .21.15.46.55.38A8.013 8.013 0 0016 8c0-4.42-3.58-8-8-8z"/></svg>',
    search = '<svg class="i" viewBox="0 0 20 20" aria-hidden="true"><circle cx="8.5" cy="8.5" r="5.75" fill="none" stroke="currentColor" stroke-width="2"/><path d="M13 13l5 5" stroke="currentColor" stroke-width="2" stroke-linecap="square"/></svg>',
    theme = '<svg class="i" viewBox="0 0 20 20" aria-hidden="true"><circle cx="10" cy="10" r="7.25" fill="none" stroke="currentColor" stroke-width="2"/><path d="M10 2.75a7.25 7.25 0 010 14.5z" fill="currentColor"/></svg>',
    menu = '<svg class="i" viewBox="0 0 20 20" aria-hidden="true"><path d="M2 5h16M2 10h16M2 15h16" stroke="currentColor" stroke-width="2"/></svg>',
    arrow = '<svg class="i arrow" viewBox="0 0 20 20" aria-hidden="true"><path d="M3 10h13M11 5l5 5-5 5" fill="none" stroke="currentColor" stroke-width="2"/></svg>',
    back = '<svg class="i arrow" viewBox="0 0 20 20" aria-hidden="true"><path d="M17 10H4M9 5l-5 5 5 5" fill="none" stroke="currentColor" stroke-width="2"/></svg>'
  )
  paths[[name]]
}

logo_svg <- function(cls = "logo") {
  sprintf('<svg class="%s" viewBox="0 0 32 32" aria-hidden="true"><circle cx="13" cy="19" r="9" fill="none" stroke="currentColor" stroke-width="4.5"/><circle cx="26.5" cy="5.5" r="4.5" class="logo-dot"/></svg>', cls)
}

# The sidebar: guides, reference groups, project pages.
sidebar_html <- function(root, active) {
  item <- function(href, label, key, code = FALSE) {
    cur <- if (identical(key, active)) ' aria-current="page"' else ""
    lab <- if (code) sprintf("<code>%s</code>", label) else label
    sprintf('<li><a href="%s%s"%s>%s</a></li>', root, href, cur, lab)
  }
  guides <- vapply(SITE$guides, function(g) item(g$href, g$title, g$key), "")
  ref <- c(item("reference/index.html", "Overview", "reference-index"),
           unlist(lapply(SITE$ref_groups, function(gr) {
             c(sprintf('<li class="sub">%s</li>', html_escape(gr$title)),
               vapply(gr$topics, function(t) item(t$href, t$nav, t$key, code = TRUE), ""))
           })))
  proj <- c(item("changelog.html", "Changelog", "changelog"),
            item("cite.html", "Cite and authors", "cite"),
            sprintf('<li><a href="%s" rel="noopener">GitHub repository</a></li>', SITE$github),
            sprintf('<li><a href="%s/issues" rel="noopener">Report an issue</a></li>', SITE$github))
  paste0(
    '<nav class="sidebar" id="sidebar" aria-label="Documentation">',
    '<p class="side-h">Guides</p><ul>', paste(guides, collapse = ""), "</ul>",
    '<p class="side-h">Reference</p><ul>', paste(ref, collapse = ""), "</ul>",
    '<p class="side-h">Project</p><ul>', paste(proj, collapse = ""), "</ul>",
    "</nav>"
  )
}

masthead_html <- function(root, section) {
  nav <- function(href, label, key) {
    cur <- if (identical(key, section)) ' aria-current="true"' else ""
    sprintf('<a href="%s%s"%s>%s</a>', root, href, cur, label)
  }
  paste0(
    '<header class="masthead"><div class="mast-in">',
    sprintf('<a class="brand" href="%sindex.html" aria-label="oddity home">%s<span class="brand-name">oddity</span></a>', root, logo_svg()),
    sprintf('<span class="ver" title="Package version">%s</span>', SITE$version),
    '<nav class="primary" aria-label="Primary">',
    nav("guides/getting-started.html", "Guides", "guides"),
    nav("reference/index.html", "Reference", "reference"),
    nav("changelog.html", "Changelog", "changelog"),
    nav("cite.html", "Cite", "cite"),
    "</nav>",
    '<div class="tools">',
    sprintf('<button class="search-btn" type="button" data-search-open aria-haspopup="dialog">%s<span class="search-label">Search</span><kbd>/</kbd></button>', icon("search")),
    sprintf('<a class="tool" href="%s" rel="noopener" aria-label="oddity on GitHub">%s</a>', SITE$github, icon("github")),
    sprintf('<button class="tool" type="button" data-theme-toggle aria-label="Toggle dark theme">%s</button>', icon("theme")),
    "</div></div></header>"
  )
}

footer_html <- function(root) {
  paste0(
    '<footer class="site-foot"><div class="foot-in">',
    sprintf('<p class="foot-mark">%s<span>oddity %s</span></p>', logo_svg(), SITE$version),
    '<p class="foot-text">Native R implementations of ECOD and COPOD. MIT licence. ',
    sprintf('By %s.</p>', SITE$authors_text),
    '<ul class="foot-links">',
    sprintf('<li><a href="%s" rel="noopener">GitHub</a></li>', SITE$github),
    sprintf('<li><a href="%s/issues" rel="noopener">Issues</a></li>', SITE$github),
    sprintf('<li><a href="%schangelog.html">Changelog</a></li>', root),
    sprintf('<li><a href="%scite.html">Cite</a></li>', root),
    "</ul>",
    sprintf('<p class="foot-build">Built from the package sources by <code>build.R</code> on %s.</p>', SITE$build_date),
    "</div></footer>"
  )
}

search_dialog_html <- function() {
  paste0(
    '<dialog class="search" id="search" aria-label="Search the documentation">',
    '<form method="dialog" class="search-form" role="search">',
    icon("search"),
    '<label class="vh" for="search-input">Search</label>',
    '<input id="search-input" type="search" autocomplete="off" spellcheck="false" placeholder="Search functions, arguments, guides" aria-controls="search-results" aria-describedby="search-hint">',
    '<button type="submit" class="search-close" value="close" aria-label="Close search">Esc</button>',
    "</form>",
    '<p class="search-hint" id="search-hint">Type to search. Arrow keys move, Enter opens.</p>',
    '<ul class="search-results" id="search-results" role="listbox" aria-label="Results"></ul>',
    "</dialog>"
  )
}

head_html <- function(title, description, root, path) {
  full_title <- if (identical(title, "oddity")) "oddity: parameter-free outlier detection for R" else paste0(title, " · oddity")
  url <- paste0(SITE$url, path)
  paste0(
    '<!doctype html><html lang="en"><head><meta charset="utf-8">',
    '<meta name="viewport" content="width=device-width, initial-scale=1">',
    sprintf("<title>%s</title>", html_escape(full_title)),
    sprintf('<meta name="description" content="%s">', html_escape(description)),
    sprintf('<link rel="canonical" href="%s">', url),
    '<meta name="color-scheme" content="light dark">',
    '<meta name="theme-color" content="#f3f3ef" media="(prefers-color-scheme: light)">',
    '<meta name="theme-color" content="#121211" media="(prefers-color-scheme: dark)">',
    '<meta property="og:type" content="website">',
    '<meta property="og:site_name" content="oddity">',
    sprintf('<meta property="og:title" content="%s">', html_escape(full_title)),
    sprintf('<meta property="og:description" content="%s">', html_escape(description)),
    sprintf('<meta property="og:url" content="%s">', url),
    sprintf('<meta property="og:image" content="%sassets/og.png">', SITE$url),
    '<meta property="og:image:width" content="1200"><meta property="og:image:height" content="630">',
    '<meta property="og:image:alt" content="oddity: a scatter of 300 points with the ECOD outliers ringed on a vermilion field.">',
    '<meta name="twitter:card" content="summary_large_image">',
    sprintf('<meta name="twitter:title" content="%s">', html_escape(full_title)),
    sprintf('<meta name="twitter:description" content="%s">', html_escape(description)),
    sprintf('<meta name="twitter:image" content="%sassets/og.png">', SITE$url),
    sprintf('<link rel="icon" href="%sassets/favicon.svg" type="image/svg+xml">', root),
    sprintf('<link rel="icon" href="%sassets/favicon.png" type="image/png" sizes="32x32">', root),
    sprintf('<link rel="apple-touch-icon" href="%sassets/apple-touch-icon.png">', root),
    sprintf('<link rel="preload" href="%sassets/fonts/archivo-var.woff2" as="font" type="font/woff2" crossorigin>', root),
    sprintf('<link rel="stylesheet" href="%sassets/site.css?v=%s">', root, SITE$asset_version),
    "<script>try{var t=localStorage.getItem('oddity-theme');if(t)document.documentElement.dataset.theme=t}catch(e){}</script>",
    sprintf('<script defer src="%sassets/search-index.js?v=%s"></script>', root, SITE$asset_version),
    sprintf('<script defer src="%sassets/site.js?v=%s"></script>', root, SITE$asset_version),
    "</head>"
  )
}

# A documentation page (guides, reference, changelog, cite).
doc_page <- function(title, body, root, path, active, section,
                     description, source = NULL, lede = NULL,
                     toc = list(), opener_extra = "") {
  toc_html <- if (length(toc) >= 2) {
    paste0('<aside class="toc" aria-labelledby="toc-h"><p class="toc-h" id="toc-h">On this page</p><ol>',
           paste(vapply(toc, function(t) sprintf('<li><a href="#%s">%s</a></li>', t$id, t$label), ""), collapse = ""),
           "</ol></aside>")
  } else '<aside class="toc toc-empty" aria-hidden="true"></aside>'
  src <- if (!is.null(source)) sprintf('<p class="source">Source <a href="%s/blob/main/%s" rel="noopener"><code>%s</code></a></p>', SITE$github, source, source) else ""
  led <- if (!is.null(lede)) sprintf('<p class="lede">%s</p>', lede) else ""
  pager <- pager_html(root, active)
  paste0(
    head_html(title, description, root, path),
    '<body class="doc">',
    '<a class="skip" href="#main">Skip to content</a>',
    masthead_html(root, section),
    sprintf('<button class="side-toggle" type="button" aria-expanded="false" aria-controls="sidebar">%s<span>Contents</span></button>', icon("menu")),
    '<div class="doc-grid">',
    sidebar_html(root, active),
    '<main id="main" tabindex="-1">',
    '<header class="opener">', sprintf("<h1>%s</h1>", title), led, opener_extra, src, "</header>",
    '<div class="doc-body">',
    '<article class="prose">', body, "</article>",
    toc_html,
    "</div>",
    pager,
    "</main></div>",
    footer_html(root),
    search_dialog_html(),
    "</body></html>"
  )
}

pager_html <- function(root, active) {
  keys <- vapply(SITE$order, `[[`, "", "key")
  i <- match(active, keys)
  if (is.na(i)) return("")
  link <- function(p, rel, lab) {
    sprintf('<a class="pg pg-%s" href="%s%s" rel="%s"><span class="pg-dir">%s</span><span class="pg-t">%s</span></a>',
            rel, root, p$href, rel, lab, p$title)
  }
  prev <- if (i > 1) link(SITE$order[[i - 1]], "prev", paste(icon("back"), "Previous")) else "<span></span>"
  nxt <- if (i < length(keys)) link(SITE$order[[i + 1]], "next", paste("Next", icon("arrow"))) else "<span></span>"
  paste0('<nav class="pager" aria-label="Previous and next page">', prev, nxt, "</nav>")
}
