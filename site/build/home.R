# The landing page: hero figure computed from real data, real code output.

# Extract a named chunk's code from an Rmd file.
rmd_chunk <- function(path, label) {
  lines <- readLines(path, encoding = "UTF-8", warn = FALSE)
  start <- grep(sprintf("^```\\{r %s[,} ]", label), lines)
  if (!length(start)) stop("Chunk '", label, "' not found in ", path)
  end <- which(grepl("^```\\s*$", lines) & seq_along(lines) > start[1])[1]
  paste(lines[(start[1] + 1):(end - 1)], collapse = "\n")
}

# Extract the first ```r block after a heading of README.md.
readme_block <- function(path, heading) {
  lines <- readLines(path, encoding = "UTF-8", warn = FALSE)
  h <- grep(paste0("^#+\\s+", heading, "\\s*$"), lines)
  s <- which(grepl("^```r", lines) & seq_along(lines) > h[1])[1]
  e <- which(grepl("^```\\s*$", lines) & seq_along(lines) > s)[1]
  paste(lines[(s + 1):(e - 1)], collapse = "\n")
}

# Knit several chunks in one session; return list of highlighted HTML blocks.
knit_chunks <- function(chunks, work_dir, stem = "home") {
  marker <- "<!--oddity-split-->"
  txt <- paste(vapply(seq_along(chunks), function(i) {
    sprintf("```{r %s-%d, message = FALSE, warning = FALSE}\n%s\n```\n\n%s\n", stem, i, chunks[[i]], marker)
  }, ""), collapse = "\n")
  md <- knit_md(text = txt, stem = stem, work_dir = work_dir)
  parts <- strsplit(md, marker, fixed = TRUE)[[1]][seq_along(chunks)]
  setNames(lapply(parts, function(p) postprocess_html(md_to_html(p))), names(chunks))
}

hero_data <- function(pkg) {
  ns <- asNamespace("oddity")
  env <- run_env()
  eval(parse(text = rmd_chunk(file.path(pkg, "vignettes", "oddity.Rmd"), "simulate")), envir = env)
  sim <- env$sim
  truth <- env$truth
  fit <- oddity::ecod(~ x1 + x2, data = sim, contamination = 0.05)
  X <- as.matrix(sim)
  u <- ns$ecdf_reference_tails(fit$state, X, "fit")
  contrib <- pmax(u$left, u$right, u$skew)
  stopifnot(isTRUE(all.equal(rowSums(contrib), unname(fit$train_scores))))
  conts <- seq(0.01, 0.5, by = 0.01)
  thr <- vapply(conts, function(cc) ns$oddity_threshold(fit$train_scores, cc), 0)

  # Geometry (SVG user units)
  lim <- max(abs(X)) * 1.04
  x0 <- 64; x1 <- 524; y0 <- 20; y1 <- 480
  sx <- function(v) x0 + (v + lim) / (2 * lim) * (x1 - x0)
  sy <- function(v) y1 - (v + lim) / (2 * lim) * (y1 - y0)
  k <- 13.5
  base_b <- y1 + 14; base_r <- x1 + 14

  grid_n <- 500
  g1 <- seq(min(X[, 1]), max(X[, 1]), length.out = grid_n)
  g2 <- seq(min(X[, 2]), max(X[, 2]), length.out = grid_n)
  ug <- ns$ecdf_tail_scores(cbind(g1, g2), fit$state$sorted, fit$state$skewness, plus_one = FALSE)
  cg <- pmax(ug$left, ug$right, ug$skew)

  list(sim = sim, truth = truth, fit = fit, contrib = contrib, conts = conts, thr = thr,
       lim = lim, sx = sx, sy = sy, k = k, base_b = base_b, base_r = base_r,
       box = c(x0, x1, y0, y1), g1 = g1, g2 = g2, cg = cg)
}

hero_svg <- function(d) {
  b <- d$box
  r1 <- function(v) round(v, 1)
  # Marginal tail-measure areas
  path_b <- paste0("M", r1(d$sx(d$g1[1])), ",", d$base_b, " ",
                   paste0("L", r1(d$sx(d$g1)), ",", r1(d$base_b + d$k * d$cg[, 1]), collapse = " "),
                   " L", r1(d$sx(d$g1[length(d$g1)])), ",", d$base_b, "Z")
  path_r <- paste0("M", d$base_r, ",", r1(d$sy(d$g2[1])), " ",
                   paste0("L", r1(d$base_r + d$k * d$cg[, 2]), ",", r1(d$sy(d$g2)), collapse = " "),
                   " L", d$base_r, ",", r1(d$sy(d$g2[length(d$g2)])), "Z")
  ticks <- c(-2, 0, 2)
  ticks <- ticks[abs(ticks) < d$lim]
  tick_x <- paste(sprintf('<text x="%s" y="%s" class="tk" text-anchor="middle">%s</text>',
                          r1(d$sx(ticks)), b[4] - 6, sub("^-", "−", ticks)), collapse = "")
  tick_y <- paste(sprintf('<text x="%s" y="%s" class="tk" text-anchor="start">%s</text>',
                          b[1] + 6, r1(d$sy(ticks)) + 4, sub("^-", "−", ticks[ticks != -4 | TRUE])), collapse = "")
  hit <- d$fit$train_scores > d$fit$threshold
  pts <- paste(sprintf('<circle class="pt%s" cx="%s" cy="%s" r="3" data-i="%d"/>',
                       ifelse(hit, " hit", ""), r1(d$sx(d$sim$x1)), r1(d$sy(d$sim$x2)),
                       seq_len(nrow(d$sim)) - 1L), collapse = "")
  w <- d$base_r + d$k * max(d$cg[, 2]) + 30
  h <- d$base_b + d$k * max(d$cg[, 1]) + 30
  paste0(
    sprintf('<svg class="hero-plot" viewBox="0 0 %d %d" preserveAspectRatio="xMinYMin meet" role="img" aria-labelledby="hero-cap">', ceiling(w), ceiling(h)),
    sprintf('<rect class="frame" x="%s" y="%s" width="%s" height="%s"/>', b[1], b[3], b[2] - b[1], b[4] - b[3]),
    sprintf('<line class="zero" x1="%s" x2="%s" y1="%s" y2="%s"/>', b[1], b[2], r1(d$sy(0)), r1(d$sy(0))),
    sprintf('<line class="zero" y1="%s" y2="%s" x1="%s" x2="%s"/>', b[3], b[4], r1(d$sx(0)), r1(d$sx(0))),
    tick_x, tick_y,
    sprintf('<text class="ax" x="%s" y="%s" text-anchor="end">x1</text>', b[2] - 8, b[4] - 6),
    sprintf('<text class="ax" x="%s" y="%s">x2</text>', b[1] + 8, b[3] + 18),
    sprintf('<line class="base" x1="%s" x2="%s" y1="%s" y2="%s"/>', b[1], b[2], d$base_b, d$base_b),
    sprintf('<line class="base" y1="%s" y2="%s" x1="%s" x2="%s"/>', b[3], b[4], d$base_r, d$base_r),
    sprintf('<path class="tail" d="%s"/>', path_b),
    sprintf('<path class="tail" d="%s"/>', path_r),
    sprintf('<text class="ax strip-l" x="%s" y="%s">tail measure of x1</text>', b[1], d$base_b + d$k * max(d$cg[, 1]) + 22),
    sprintf('<text class="ax strip-l" transform="translate(%s %s) rotate(-90)">tail measure of x2</text>', d$base_r + d$k * max(d$cg[, 2]) + 22, b[4]),
    '<g class="sel" aria-hidden="true">',
    '<line class="cross cx"/><line class="cross cy"/>',
    '<circle class="mk mk-b" r="4.5"/><circle class="mk mk-r" r="4.5"/>',
    '<text class="mk-t mk-tb" text-anchor="middle"></text><text class="mk-t mk-tr"></text>',
    '<circle class="ring" r="9"/>',
    "</g>",
    '<g class="pts">', pts, "</g>",
    "</svg>"
  )
}

hero_json <- function(d) {
  r1 <- function(v) round(v, 1)
  jsonlite::toJSON(list(
    x = round(d$sim$x1, 3), y = round(d$sim$x2, 3),
    px = r1(d$sx(d$sim$x1)), py = r1(d$sy(d$sim$x2)),
    c1 = round(d$contrib[, 1], 4), c2 = round(d$contrib[, 2], 4),
    # Scores and thresholds keep full precision so labels match R exactly.
    s = unname(d$fit$train_scores),
    cont = round(d$conts, 2), thr = d$thr,
    # For each row, the first contamination index (0-based) at which R labels
    # it an outlier (score strictly above the threshold); 99 if never.
    first = vapply(d$fit$train_scores, function(s) {
      k <- which(s > d$thr)
      if (length(k)) min(k) - 1L else 99L
    }, 0L),
    k = d$k, bb = d$base_b, br = d$base_r
  ), auto_unbox = TRUE, digits = NA)
}

render_home <- function(pkg, work_dir) {
  d <- hero_data(pkg)
  readme_ex <- readme_block(file.path(pkg, "README.md"), "Example")
  ex_lines <- strsplit(readme_ex, "\n")[[1]]
  # The first part of the README example: fit, scores, labels.
  cut <- grep("^# Score new rows", ex_lines)
  part1 <- paste(ex_lines[seq_len(if (length(cut)) cut[1] - 2 else length(ex_lines))], collapse = "\n")
  part2 <- if (length(cut)) {
    stop_at <- grep("^# COPOD", ex_lines)
    paste(ex_lines[cut[1]:(if (length(stop_at)) stop_at[1] - 2 else length(ex_lines))], collapse = "\n")
  } else NULL

  sim_code <- rmd_chunk(file.path(pkg, "vignettes", "oddity.Rmd"), "simulate")
  chunks <- list(
    ex1 = part1,
    ex2 = part2,
    sim = paste0(sim_code, "\nfit <- ecod(~ x1 + x2, data = sim, contamination = 0.05)\nfit_10 <- ecod(~ x1 + x2, data = sim, contamination = 0.1)\nidentical(predict(fit_10), predict(fit))\nc(fit$threshold, fit_10$threshold)"),
    batch = 'new <- data.frame(x1 = c(0, 3, 6, 60), x2 = 0)\npredict(fit, new)\npredict(fit, new[4:1, ])',
    tidy = 'library(recipes)\nrec <- recipe(~ x1 + x2, data = sim) |>\n  step_oddity_filter(all_numeric_predictors(), contamination = 0.05)\nnrow(bake(prep(rec), new_data = NULL))\nlevels(predict(fit, type = "class"))',
    copod = 'fit_copod <- copod(~ x1 + x2, data = sim, contamination = 0.05)\ncor(predict(fit), predict(fit_copod), method = "spearman")'
  )
  chunks <- Filter(Negate(is.null), chunks)
  out <- knit_chunks(chunks, work_dir)
  rho <- {
    fc <- oddity::copod(~ x1 + x2, data = d$sim, contamination = 0.05)
    stats::cor(stats::predict(d$fit), stats::predict(fc), method = "spearman")
  }
  n_hit <- sum(d$fit$train_scores > d$fit$threshold)
  n_planted_caught <- sum(d$fit$train_scores > d$fit$threshold & d$truth == "outlier")
  imports <- SITE$imports

  install_gh <- highlight_r('remotes::install_github("bonijoao/oddity")')
  install_cran <- highlight_r('install.packages("oddity")')

  hero <- paste0(
    '<section class="hero" aria-labelledby="hero-h">',
    '<div class="hero-copy">',
    '<h1 id="hero-h" class="wordmark">oddity</h1>',
    '<p class="claim">Parameter-free outlier detection for&nbsp;R.</p>',
    paste0('<p class="pitch">Native R implementations of ECOD and COPOD from PyOD. Every row is scored by how far it falls into the tails of each column, so there is nothing to tune. Training scores reproduce PyOD&nbsp;', SITE$claims$pyod, " to about ", SITE$claims$tol, ", with no Python involved.</p>"),
    '<div class="install" data-tabs>',
    '<div class="tabs" role="tablist" aria-label="Install from">',
    '<button role="tab" id="t-gh" aria-selected="true" aria-controls="p-gh" type="button">GitHub</button>',
    '<button role="tab" id="t-cran" aria-selected="false" aria-controls="p-cran" tabindex="-1" type="button">CRAN</button>',
    "</div>",
    '<div role="tabpanel" id="p-gh" aria-labelledby="t-gh">', code_block(install_gh, label = "Install from GitHub"), '<p class="tab-note">Development version. Needs the <code>remotes</code> package.</p></div>',
    '<div role="tabpanel" id="p-cran" aria-labelledby="t-cran" hidden>', code_block(install_cran, label = "Install from CRAN"), '<p class="tab-note">oddity 0.1.0 is being submitted to CRAN. This line works once it is accepted.</p></div>',
    "</div>",
    '<p class="hero-links">',
    sprintf('<a class="btn" href="guides/getting-started.html">Get started %s</a>', icon("arrow")),
    '<a class="btn btn-quiet" href="reference/index.html">Reference</a>',
    "</p>",
    "</div>",
    '<figure class="field" id="explorer">',
    hero_svg(d),
    '<div class="readout" aria-live="polite">',
    '<div class="ro-nav"><button type="button" class="ro-btn" data-step="-1" aria-label="Previous row by score">', icon("back"), '</button>',
    '<p class="ro-rank"><span class="ro-k">rank</span> <span data-ro="rank">1</span><span class="ro-of"> of ', nrow(d$sim), '</span></p>',
    '<button type="button" class="ro-btn" data-step="1" aria-label="Next row by score">', icon("arrow"), '</button></div>',
    '<dl class="ro-dl">',
    '<div><dt>x1</dt><dd><span data-ro="x">', fmt(d$sim$x1[which.max(d$fit$train_scores)]), '</span></dd></div>',
    '<div><dt>x2</dt><dd><span data-ro="y">', fmt(d$sim$x2[which.max(d$fit$train_scores)]), '</span></dd></div>',
    '<div class="ro-sum"><dt>score</dt><dd><span data-ro="c1">', fmt(d$contrib[which.max(d$fit$train_scores), 1]), '</span> + <span data-ro="c2">', fmt(d$contrib[which.max(d$fit$train_scores), 2]), '</span> = <strong data-ro="s">', fmt(max(d$fit$train_scores)), "</strong></dd></div>",
    '<div><dt>label</dt><dd data-ro="lab">outlier</dd></div>',
    "</dl></div>",
    '<div class="dial">',
    '<label for="cont">contamination</label>',
    '<input id="cont" type="range" min="1" max="50" step="1" value="5" aria-describedby="dial-out">',
    sprintf('<output id="dial-out" for="cont"><span data-ro="cont">0.05</span><span class="dial-sep"> sets threshold </span><span data-ro="thr">%s</span><span class="dial-sep"> · </span><span data-ro="n">%d</span> of %d rows above it <span class="dial-sep">· scores unchanged</span></output>', fmt(d$fit$threshold), n_hit, nrow(d$sim)),
    "</div>",
    sprintf('<figcaption id="hero-cap">The 300 simulated points of the Getting started guide, fitted with <code>ecod(~ x1 + x2, contamination = 0.05)</code>. Each strip is a column’s tail measure, −log of its empirical tail probability; a row’s score is the sum of its two. Ringed rows score above the threshold: %d rows, %d of them among the 15 planted outliers. Drag contamination and only the threshold moves.</figcaption>', n_hit, n_planted_caught),
    sprintf('<script type="application/json" id="hero-data">%s</script>', hero_json(d)),
    "</figure>",
    "</section>"
  )

  row <- function(id, title, text, code) {
    sprintf('<div class="why-row" id="%s"><div class="why-h"><h3>%s</h3></div><div class="why-b"><p>%s</p>%s</div></div>', id, title, text, code)
  }

  example <- paste0(
    '<section class="band band-example" aria-labelledby="ex-h">',
    '<div class="band-head"><h2 id="ex-h">Fit, score, label.</h2>',
    '<p>The README example, run when this page was built. Scores come from <code>predict()</code>; <code>type = "class"</code> gives labels; new rows are scored against the training data only.</p></div>',
    '<div class="band-body">', out$ex1, if (!is.null(out$ex2)) out$ex2 else "", "</div>",
    "</section>"
  )

  why <- paste0(
    '<section class="band band-why" aria-labelledby="why-h">',
    '<div class="band-head"><h2 id="why-h">Why oddity</h2></div>',
    '<div class="why">',
    row("no-tuning", "Nothing to tune.",
        "No neighbours, no bandwidth, no trees. <code>contamination</code> only places the threshold, at the <code>1 − contamination</code> quantile of the training scores. Change it and every score stays the same.",
        out$sim),
    row("native", "Plain R, PyOD’s numbers.",
        sprintf("No Python and no reticulate. oddity imports only %s. Scores, thresholds and labels reproduce PyOD; training scores agree with PyOD %s to about %s. The package has %s tests, with about %s coverage.", paste(sprintf("<code>%s</code>", imports), collapse = ", "), SITE$claims$pyod, SITE$claims$tol, SITE$claims$tests, SITE$claims$coverage),
        ""),
    row("batch", "Same row, same score.",
        "With <code>reference = \"train\"</code>, the default, a new row is compared with the training data only, so it gets the same score alone, in a batch or reordered. Choose <code>\"train+new\"</code> to reproduce PyOD’s <code>decision_function()</code>.",
        out$batch),
    row("tidy", "Made for tidymodels.",
        "<code>augment()</code> and <code>tidy()</code> methods, a recipes step that adds the score as a predictor and one that drops outlying training rows. Labels are a factor with <code>\"outlier\"</code> first, so yardstick metrics need no extra arguments.",
        out$tidy),
    "</div></section>"
  )

  methods <- paste0(
    '<section class="band band-methods" aria-labelledby="m-h">',
    '<div class="band-head"><h2 id="m-h">Two detectors, one idea</h2>',
    sprintf('<p>ECOD and COPOD differ only in how a column’s left, right and skewness-guided tail measures combine. On the guide’s data their scores have a Spearman correlation of %s.</p></div>', formatC(rho, format = "f", digits = 3)),
    '<div class="methods">',
    '<article class="method"><h3><a href="reference/ecod.html"><code>ecod()</code></a></h3>',
    '<p>Each cell contributes the largest of its left, right and skewness-guided tail measures, so a value far out in either tail counts in full.</p>',
    '<p class="paper">Li, Zhao, Hu, Botta, Ionescu and Chen (2022). ECOD: Unsupervised outlier detection using empirical cumulative distribution functions. <em>IEEE TKDE</em>. <a href="https://doi.org/10.1109/TKDE.2022.3159580" rel="noopener">doi:10.1109/TKDE.2022.3159580</a></p></article>',
    '<article class="method"><h3><a href="reference/copod.html"><code>copod()</code></a></h3>',
    '<p>Each cell contributes the larger of the skewness-guided measure and the mean of the left and right ones, so the tail opposite to the skewness counts about half.</p>',
    '<p class="paper">Li, Zhao, Botta, Ionescu and Hu (2020). COPOD: Copula-based outlier detection. <em>ICDM 2020</em>, 1118–1123. <a href="https://doi.org/10.1109/ICDM50108.2020.00135" rel="noopener">doi:10.1109/ICDM50108.2020.00135</a></p></article>',
    "</div>",
    '<div class="band-aside">', out$copod, "</div>",
    "</section>"
  )

  nxt <- paste0(
    '<section class="band band-next" aria-labelledby="n-h">',
    '<div class="band-head"><h2 id="n-h">Read next</h2>',
    '<p>Planned for later releases: HBOS and LODA. Not available yet.</p></div>',
    '<ul class="next-list">',
    sprintf('<li><a href="guides/getting-started.html"><span class="nl-t">Getting started</span><span class="nl-d">Scores, thresholds, <code>contamination</code>, scoring new data, yardstick.</span>%s</a></li>', icon("arrow")),
    sprintf('<li><a href="guides/recipes.html"><span class="nl-t">Outlier scores and filtering with recipes</span><span class="nl-d">The two steps inside a tidymodels workflow.</span>%s</a></li>', icon("arrow")),
    sprintf('<li><a href="reference/index.html"><span class="nl-t">Reference</span><span class="nl-d">Every exported function, with examples run at build time.</span>%s</a></li>', icon("arrow")),
    sprintf('<li><a href="cite.html"><span class="nl-t">Cite oddity</span><span class="nl-d">Authors, citation, papers and licence.</span>%s</a></li>', icon("arrow")),
    "</ul></section>"
  )

  body <- paste0(
    head_html("oddity", "Parameter-free outlier detection for R: native implementations of ECOD and COPOD from PyOD, with tidymodels support.", "", "index.html"),
    '<body class="home">',
    '<a class="skip" href="#main">Skip to content</a>',
    masthead_html("", "home"),
    '<main id="main" tabindex="-1">', hero, example, why, methods, nxt, "</main>",
    footer_html(""),
    search_dialog_html(),
    "</body></html>"
  )
  list(html = body, hero = d,
       text = "oddity parameter-free outlier detection for R. ECOD COPOD PyOD install remotes install_github contamination threshold tidymodels recipes yardstick")
}
