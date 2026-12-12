# Regenerate the KB-DERIVED blocks of the skill from the package sources.
#
#   Rscript skills/regen.R
#
# A block is everything between
#   <!-- BEGIN KB-DERIVED: name --> and <!-- END KB-DERIVED: name -->
# Only the text between the markers is rewritten; the rest of each file is
# hand-written and left alone. `skills/check.R` sources this file and fails
# when a block is out of date.

# Package access ---------------------------------------------------------------

load_oddity <- function(pkg_dir) {
  suppressMessages(pkgload::load_all(pkg_dir, quiet = TRUE, helpers = FALSE))
  invisible(asNamespace("oddity"))
}

# Exported functions and, for the generics, the methods oddity gives them.
# `name` is the function an agent calls; `methods` are the functions whose
# formals are its real arguments.
oddity_functions <- function(ns = asNamespace("oddity")) {
  s3 <- getNamespaceInfo(ns, "S3methods")
  methods_of <- function(generic) {
    found <- s3[s3[, 1L] == generic, 3L]
    sort(unique(found[vapply(found, exists, logical(1), envir = ns)]))
  }
  out <- list(
    ecod = setdiff(methods_of("ecod"), "ecod.default"),
    copod = setdiff(methods_of("copod"), "copod.default"),
    predict = methods_of("predict"),
    augment = methods_of("augment"),
    tidy = methods_of("tidy"),
    print = setdiff(methods_of("print"), grep("step_", methods_of("print"), value = TRUE)),
    step_oddity_score = "step_oddity_score",
    step_oddity_filter = "step_oddity_filter"
  )
  # A new export must be added above before the blocks can be regenerated.
  unknown <- setdiff(getNamespaceExports(ns), names(out))
  if (length(unknown) > 0L) {
    stop("Exports unknown to skills/regen.R: ", toString(unknown), call. = FALSE)
  }
  stopifnot(lengths(out) > 0L)
  out
}

signature_text <- function(fun_name, shown, ns = asNamespace("oddity")) {
  f <- formals(get(fun_name, envir = ns))
  args <- vapply(names(f), function(a) {
    # An argument without a default deparses to "".
    default <- paste(trimws(deparse(f[[a]], width.cutoff = 500L)), collapse = " ")
    if (nzchar(default)) paste(a, "=", default) else a
  }, character(1))
  sprintf("%s(%s)", shown, paste(args, collapse = ", "))
}

# Conditions -------------------------------------------------------------------

# The documented classes, from the bullets of R/oddity-package.R.
documented_conditions <- function(pkg_dir) {
  lines <- readLines(file.path(pkg_dir, "R", "oddity-package.R"), encoding = "UTF-8")
  lines <- sub("^#' ?", "", lines[grepl("^#'", lines)])
  start <- grep("^\\* `oddity_(error|warning)_[a-z_]+`:", lines)
  end <- vapply(start, function(i) {
    j <- i
    while (j < length(lines) && grepl("^  \\S", lines[[j + 1L]])) j <- j + 1L
    j
  }, integer(1))
  text <- vapply(seq_along(start), function(k) {
    paste(trimws(lines[start[[k]]:end[[k]]]), collapse = " ")
  }, character(1))
  pattern <- "^\\* `(oddity_[a-z_]+)`: (.*)$"
  data.frame(class = sub(pattern, "\\1", text), meaning = sub(pattern, "\\2", text))
}

# The classes the code signals: the `reason` string of every call to
# oddity_abort() and oddity_warn().
signalled_conditions <- function(pkg_dir) {
  found <- character()
  walk <- function(e) {
    if (is.call(e)) {
      head <- if (is.symbol(e[[1L]])) as.character(e[[1L]]) else ""
      prefix <- c(oddity_abort = "oddity_error_", oddity_warn = "oddity_warning_")[head]
      if (!is.na(prefix)) {
        args <- as.list(e)[-1L]
        nms <- names(args)
        reason <- if ("reason" %in% nms) {
          args[["reason"]]
        } else {
          plain <- if (is.null(nms)) args else args[nms == ""]
          plain[[2L]]
        }
        if (!is.character(reason)) {
          stop("Reason of ", head, "() is not a string literal.", call. = FALSE)
        }
        found <<- c(found, paste0(prefix, reason))
      }
    }
    if (is.call(e) || is.pairlist(e) || is.expression(e)) {
      for (i in seq_along(e)) {
        item <- e[[i]]
        if (!missing(item)) walk(item)
      }
    }
  }
  for (file in list.files(file.path(pkg_dir, "R"), "[.]R$", full.names = TRUE)) {
    walk(parse(file, keep.source = FALSE, encoding = "UTF-8"))
  }
  sort(unique(found))
}

conditions <- function(pkg_dir) {
  documented <- documented_conditions(pkg_dir)
  signalled <- signalled_conditions(pkg_dir)
  odd <- c(
    setdiff(signalled, documented$class), setdiff(documented$class, signalled)
  )
  if (length(odd) > 0L) {
    stop("Condition classes documented but not signalled, or the reverse: ",
         toString(odd), call. = FALSE)
  }
  documented
}

# Blocks -----------------------------------------------------------------------

kb_blocks <- function(pkg_dir) {
  ns <- asNamespace("oddity")
  version <- read.dcf(file.path(pkg_dir, "DESCRIPTION"), "Version")[[1L]]
  functions <- oddity_functions(ns)
  signatures <- unlist(lapply(names(functions), function(shown) {
    unique(vapply(functions[[shown]], signature_text, character(1), shown = shown))
  }))
  cond <- conditions(pkg_dir)
  list(
    version = sprintf("This skill matches oddity %s.", version),
    functions = c("```text", unname(signatures), "```"),
    detectors = sprintf(
      "Detectors accepted by `method`: %s.",
      paste0("`\"", ns$oddity_methods, "\"`", collapse = ", ")
    ),
    conditions = c(
      "| Class | When |", "|---|---|",
      sprintf("| `%s` | %s |", cond$class, gsub("|", "\\|", cond$meaning, fixed = TRUE))
    )
  )
}

# Replace the body of every block of `lines`. Unknown names, unpaired markers
# and nested blocks are errors.
render_blocks <- function(lines, blocks, file = "") {
  fail <- function(...) stop(file, ": ", ..., call. = FALSE)
  pattern <- "^<!-- (BEGIN|END) KB-DERIVED: ([a-z-]+) -->$"
  if (any(grepl("KB-DERIVED:", lines) & !grepl(pattern, lines))) {
    fail("malformed KB-DERIVED marker")
  }
  marks <- grep(pattern, lines)
  kind <- sub(pattern, "\\1", lines[marks])
  name <- sub(pattern, "\\2", lines[marks])
  odd <- seq_along(marks) %% 2L == 1L
  if (length(marks) %% 2L != 0L || any(kind != ifelse(odd, "BEGIN", "END")) ||
      any(name[odd] != name[!odd])) {
    fail("unpaired KB-DERIVED markers")
  }
  unknown <- setdiff(name, names(blocks))
  if (length(unknown) > 0L) fail("unknown KB-DERIVED block: ", toString(unknown))
  for (k in rev(which(odd))) {
    before <- lines[seq_len(marks[[k]])]
    after <- lines[seq(marks[[k + 1L]], length(lines))]
    lines <- c(before, blocks[[name[[k]]]], after)
  }
  lines
}

block_names <- function(lines) {
  pattern <- "^<!-- BEGIN KB-DERIVED: ([a-z-]+) -->$"
  sub(pattern, "\\1", grep(pattern, lines, value = TRUE))
}

skill_files <- function(skill_dir) {
  list.files(skill_dir, "[.]md$", recursive = TRUE, full.names = TRUE)
}

read_utf8 <- function(file) readLines(file, encoding = "UTF-8", warn = FALSE)

# Folder of the running script, or `NULL` when R was not started by Rscript.
script_dir <- function() {
  file <- grep("^--file=", commandArgs(), value = TRUE)
  if (length(file) == 0L) return(NULL)
  dirname(normalizePath(sub("^--file=", "", file[[1L]]), winslash = "/"))
}

regen_main <- function() {
  skills <- script_dir()
  pkg_dir <- dirname(skills)
  load_oddity(pkg_dir)
  blocks <- kb_blocks(pkg_dir)
  for (file in skill_files(file.path(skills, "oddity-expert"))) {
    old <- read_utf8(file)
    new <- render_blocks(old, blocks, basename(file))
    changed <- !identical(enc2utf8(old), enc2utf8(new))
    if (changed) {
      con <- file(file, "wb")
      writeLines(enc2utf8(new), con, sep = "\n", useBytes = TRUE)
      close(con)
    }
    if (length(block_names(new)) > 0L) {
      cat(sprintf("%-10s %s (%s)\n", if (changed) "updated" else "unchanged",
                  basename(file), toString(block_names(new))))
    }
  }
}

if (sys.nframe() == 0L) regen_main()
