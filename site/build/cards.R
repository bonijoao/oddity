# Social card (og.png) and PNG icons, rendered by a headless Chromium browser.

browser_shot <- function(browser, html_path, png_path, w, h) {
  url <- paste0("file:///", normalizePath(html_path, winslash = "/"))
  args <- c("--headless=new", "--disable-gpu", "--hide-scrollbars",
            "--force-device-scale-factor=1", "--no-first-run",
            "--default-background-color=00000000",
            sprintf("--window-size=%d,%d", w, h),
            sprintf("--screenshot=%s", normalizePath(png_path, winslash = "/", mustWork = FALSE)),
            url)
  suppressWarnings(system2(browser, shQuote(args), stdout = FALSE, stderr = FALSE))
  file.exists(png_path)
}

render_cards <- function(browser, hero, out, site_dir, work) {
  css <- paste0("file:///", normalizePath(file.path(out, "assets", "site.css"), winslash = "/"))
  og_html <- file.path(work, "og.html")
  write_utf8(c(
    '<!doctype html><html lang="en" data-theme="light"><head><meta charset="utf-8">',
    sprintf('<link rel="stylesheet" href="%s">', css),
    "</head><body class=\"og\">",
    '<div class="og-card">',
    '<div class="og-copy">',
    sprintf('<p class="og-mark">%s</p>', logo_svg()),
    '<p class="wordmark og-word">oddity</p>',
    '<p class="og-claim">Parameter-free outlier detection for R.</p>',
    '<p class="og-sub">ECOD and COPOD from PyOD, in plain R.</p>',
    "</div>",
    sprintf('<div class="field og-field">%s</div>', hero_svg(hero)),
    "</div></body></html>"
  ), og_html)
  og_png <- file.path(out, "assets", "og.png")
  unlink(og_png)
  if (browser_shot(browser, og_html, og_png, 1200, 630)) {
    file.copy(og_png, file.path(site_dir, "assets", "og.png"), overwrite = TRUE)
  }
  ico_html <- file.path(work, "icon.html")
  svg <- read_utf8(file.path(out, "assets", "favicon.svg"))
  write_utf8(c('<!doctype html><html><head><meta charset="utf-8"><style>html,body{margin:0;background:transparent}svg{display:block;width:100vw;height:100vh}</style></head><body>',
               svg, "</body></html>"), ico_html)
  for (sz in list(c("favicon.png", 32), c("apple-touch-icon.png", 180))) {
    p <- file.path(out, "assets", sz[1])
    unlink(p)
    if (browser_shot(browser, ico_html, p, as.integer(sz[2]), as.integer(sz[2]))) {
      file.copy(p, file.path(site_dir, "assets", sz[1]), overwrite = TRUE)
    }
  }
  invisible(TRUE)
}
