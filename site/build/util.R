# Small helpers shared by the build scripts.

`%||%` <- function(a, b) if (is.null(a) || length(a) == 0) b else a

html_escape <- function(x) {
  x <- gsub("&", "&amp;", x, fixed = TRUE)
  x <- gsub("<", "&lt;", x, fixed = TRUE)
  x <- gsub(">", "&gt;", x, fixed = TRUE)
  gsub("\"", "&quot;", x, fixed = TRUE)
}

slugify <- function(x) {
  if (identical(x, "...")) return("dots")
  x <- tolower(x)
  x <- iconv(x, to = "ASCII//TRANSLIT", sub = "")
  x <- gsub("[^a-z0-9]+", "-", x)
  gsub("^-|-$", "", x)
}

write_utf8 <- function(text, path) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  con <- file(path, open = "wb")
  on.exit(close(con))
  writeBin(charToRaw(enc2utf8(paste(text, collapse = "\n"))), con)
  invisible(path)
}

read_utf8 <- function(path) {
  paste(readLines(path, encoding = "UTF-8", warn = FALSE), collapse = "\n")
}

# Format a number for display with fixed decimals and a real minus sign.
fmt <- function(x, digits = 2) {
  out <- formatC(x, format = "f", digits = digits)
  sub("^-", "−", out)
}

# Plain text of an HTML fragment (for search and descriptions).
html_text <- function(html) {
  if (!nzchar(html)) return("")
  html <- gsub("<a class=\"anchor\"[^>]*>#</a>", "", html)
  doc <- xml2::read_html(paste0("<div>", html, "</div>"), encoding = "UTF-8")
  txt <- xml2::xml_text(doc)
  gsub("\\s+", " ", trimws(txt))
}

truncate_words <- function(x, n = 170) {
  if (nchar(x) <= n) return(x)
  cut <- substr(x, 1, n)
  paste0(sub("\\s+\\S*$", "", cut), "…")
}
