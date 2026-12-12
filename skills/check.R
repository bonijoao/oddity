# Gate for the oddity-expert skill: nothing in it may be invented or stale.
#
#   Rscript skills/check.R [skill-dir]
#
# Checks, all against the package sources in the parent folder:
#   frontmatter  SKILL.md has YAML frontmatter with a name and a description
#   kb           every KB-DERIVED block equals what skills/regen.R writes
#   names        every function, argument, choice, condition class and fit
#                field mentioned exists; file links resolve
#   run          every ```r block runs, in order, in a fresh R process per file
# Exits with status 1 and a list of the problems when any check fails.
#
# Markers, as the first lines of an ```r block:
#   # error expected: <class>    the block must fail with that condition class
#   # warning expected: <class>  the block must give that warning
#   # requires: pkg, pkg         skipped with a note if a package is missing;
#                                a failure when SKILL_CHECK_STRICT=true (CI)
# A warning without a marker is a failure.

self <- sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)[[1L]])
self <- normalizePath(self, winslash = "/")
source(file.path(dirname(self), "regen.R"), encoding = "UTF-8")
pkg_dir <- dirname(dirname(self))
# In strict mode (CI), what cannot be checked for lack of a package fails.
strict <- identical(Sys.getenv("SKILL_CHECK_STRICT"), "true")

# Packages whose functions the skill may name without `pkg::`.
known_packages <- c(
  "base", "stats", "utils", "methods", "graphics", "recipes", "workflows",
  "parsnip", "yardstick", "rsample", "tune"
)
# Functions of other languages that the skill may mention.
foreign_functions <- "decision_function"

# Markdown ---------------------------------------------------------------------

# Splits a file into code fences and prose lines (with frontmatter removed).
parse_markdown <- function(file) {
  lines <- read_utf8(file)
  prose <- rep(TRUE, length(lines))
  fences <- list()
  open <- NULL
  for (i in seq_along(lines)) {
    if (!grepl("^\\s*```", lines[[i]])) {
      if (!is.null(open)) prose[[i]] <- FALSE
      next
    }
    prose[[i]] <- FALSE
    if (is.null(open)) {
      open <- i
    } else {
      body <- if (i > open + 1L) lines[seq(open + 1L, i - 1L)] else character()
      fences[[length(fences) + 1L]] <- list(
        lang = trimws(sub("^\\s*```", "", lines[[open]])), line = open, code = body
      )
      open <- NULL
    }
  }
  list(
    lines = lines, prose = which(prose), fences = fences,
    unclosed = if (is.null(open)) integer() else open
  )
}

marker <- function(code, name) {
  head <- code[cumsum(!grepl("^#", code)) == 0L]
  hit <- grep(paste0("^# ", name, ":"), head, value = TRUE)
  if (length(hit) == 0L) return(character())
  strsplit(trimws(sub("^[^:]*:", "", hit[[1L]])), "\\s*,\\s*")[[1L]]
}

# Names ------------------------------------------------------------------------

# Arguments accepted by a function of oddity. For predict(), augment() and
# tidy(), which the skill also calls on recipes and workflows, `extra` adds the
# arguments of those methods.
oddity_arguments <- function(functions) {
  ns <- asNamespace("oddity")
  args <- lapply(functions, function(methods) {
    unique(unlist(lapply(methods, function(m) names(formals(get(m, envir = ns))))))
  })
  extra <- list(
    predict = formals(getS3method("predict", "workflow", envir = asNamespace("workflows"))),
    tidy = formals(getS3method("tidy", "recipe", envir = asNamespace("recipes")))
  )
  for (f in names(extra)) args[[f]] <- union(args[[f]], names(extra[[f]]))
  lapply(args, setdiff, "...")
}

has_function <- function(name, package) {
  if (!requireNamespace(package, quietly = TRUE)) return(NA)
  if (package == "base") return(exists(name, envir = baseenv(), inherits = FALSE))
  name %in% getNamespaceExports(package)
}

# Problems in one expression: unknown functions, arguments and choices. Local
# functions (defined in the code blocks of the file) are in `local`.
check_expression <- function(expr, args, local = character()) {
  problems <- character()
  notes <- character()
  add <- function(...) problems <<- c(problems, paste0(...))
  ns <- asNamespace("oddity")
  own <- names(args)

  check_qualified <- function(package, name) {
    if (package == "oddity") {
      if (!name %in% getNamespaceExports("oddity")) {
        add("`oddity::", name, "` is not an export of oddity")
      }
      return(invisible())
    }
    found <- has_function(name, package)
    if (is.na(found)) {
      notes <<- c(notes, paste0(
        "package ", package, " is not installed: `", package, "::", name, "` not checked"
      ))
    } else if (!found) {
      add("`", package, "::", name, "` does not exist")
    }
  }

  check_call <- function(name, e) {
    given <- names(e)[-1L]
    for (arg in setdiff(given[nzchar(given)], args[[name]])) {
      add("`", name, "()` has no argument `", arg, "`")
    }
    choices <- list(
      method = ns$oddity_methods,
      reference = eval(formals(ns$predict.oddity_fit)$reference)
    )
    for (arg in intersect(given, names(choices))) {
      value <- e[[arg]]
      if (is.character(value) && !value %in% choices[[arg]]) {
        add("`", name, "()` does not accept `", arg, " = \"", value, "\"`")
      }
    }
  }

  walk <- function(e) {
    if (is.call(e)) {
      head <- e[[1L]]
      if (is.symbol(head)) {
        name <- as.character(head)
        if (name == ":::") {
          add("`", deparse(e), "` uses an unexported function")
          return(invisible())
        }
        if (name == "::") {
          check_qualified(as.character(e[[2L]]), as.character(e[[3L]]))
          return(invisible())
        }
        if (name %in% own) {
          check_call(name, e)
        } else if (!name %in% c(local, foreign_functions)) {
          found <- vapply(known_packages, has_function, logical(1), name = name)
          if (!any(found, na.rm = TRUE)) add("unknown function `", name, "()`")
        }
      } else if (is.call(head) && identical(head[[1L]], as.name("::")) &&
                 as.character(head[[2L]]) == "oddity" &&
                 as.character(head[[3L]]) %in% own) {
        check_call(as.character(head[[3L]]), e)
      }
    }
    if (is.call(e) || is.pairlist(e) || is.expression(e)) {
      for (i in seq_along(e)) {
        item <- e[[i]]
        if (!missing(item)) walk(item)
      }
    }
  }
  walk(expr)
  list(problems = unique(problems), notes = unique(notes))
}

# Names bound anywhere in the code: local functions and their arguments.
bound_names <- function(expr) {
  out <- character()
  walk <- function(e) {
    if (is.call(e)) {
      if (identical(e[[1L]], as.name("<-")) && is.symbol(e[[2L]])) {
        out <<- c(out, as.character(e[[2L]]))
      }
      if (identical(e[[1L]], as.name("function"))) out <<- c(out, names(e[[2L]]))
    }
    if (is.call(e) || is.expression(e)) {
      for (i in seq_along(e)) {
        item <- e[[i]]
        if (!missing(item)) walk(item)
      }
    }
  }
  walk(expr)
  unique(out)
}

check_names <- function(file, md, args, classes, fit_fields) {
  problems <- character()
  notes <- character()
  at <- function(line, ...) problems <<- c(problems, sprintf("line %d: %s", line, paste0(...)))
  merge <- function(result, line) {
    for (p in result$problems) at(line, p)
    notes <<- c(notes, result$notes)
  }

  # Code blocks
  code <- Filter(function(f) f$lang == "r", md$fences)
  parsed <- lapply(code, function(f) tryCatch(parse(text = f$code), error = identity))
  local <- unique(unlist(lapply(
    parsed, function(e) if (!inherits(e, "error")) bound_names(e)
  )))
  for (k in seq_along(code)) {
    if (inherits(parsed[[k]], "error")) {
      at(code[[k]]$line, "code block does not parse")
    } else {
      merge(check_expression(parsed[[k]], args, local), code[[k]]$line)
    }
  }
  for (f in md$fences) {
    if (!f$lang %in% c("r", "text", "sh", "markdown")) {
      at(f$line, "code fence must be ```r (run by this script), ```sh, ```markdown or ```text")
    }
  }

  # Code spans in the prose
  for (i in md$prose) {
    line <- md$lines[[i]]
    spans <- regmatches(line, gregexpr("`[^`]+`", line))[[1L]]
    for (span in substr(spans, 2L, nchar(spans) - 1L)) {
      if (!grepl("\\(|::", span)) next
      expr <- tryCatch(parse(text = span), error = function(e) NULL)
      if (!is.null(expr)) merge(check_expression(expr, args, local), i)
      # Not R code as a whole: still check the names called in it.
      if (is.null(expr) && grepl("[A-Za-z_.]+\\(", span)) {
        at(i, "code span `", span, "` does not parse as R")
      }
    }
  }

  # Everywhere: condition classes, fields of a fit, links to files
  for (i in seq_along(md$lines)) {
    line <- md$lines[[i]]
    found <- regmatches(line, gregexpr("oddity_(error|warning)_[a-z_]+", line))[[1L]]
    for (cls in setdiff(found, classes)) at(i, "unknown condition class `", cls, "`")
    fields <- regmatches(line, gregexpr("\\bfit\\$[A-Za-z_.]+", line))[[1L]]
    for (field in setdiff(sub("^fit\\$", "", fields), fit_fields)) {
      at(i, "a fit has no element `", field, "`")
    }
    links <- regmatches(line, gregexpr("\\]\\([^)]+\\)", line))[[1L]]
    for (link in gsub("^\\]\\(|\\)$", "", links)) {
      if (!grepl("^(https?:|#)", link) &&
          !file.exists(file.path(dirname(file), sub("#.*$", "", link)))) {
        at(i, "broken link ", link)
      }
    }
  }
  if (length(md$unclosed) > 0L) at(md$unclosed, "code fence is never closed")
  list(problems = unique(problems), notes = unique(notes))
}

# Running the blocks -----------------------------------------------------------

# Runs in its own R process: see `--run` at the end.
run_blocks <- function(file) {
  md <- parse_markdown(file)
  problems <- character()
  notes <- character()
  n_run <- 0L
  env <- new.env(parent = globalenv())
  for (f in Filter(function(f) f$lang == "r", md$fences)) {
    fail <- function(...) {
      problems <<- c(problems, sprintf("line %d: %s", f$line, paste0(...)))
    }
    needs <- marker(f$code, "requires")
    absent <- needs[!vapply(needs, requireNamespace, logical(1), quietly = TRUE)]
    if (length(absent) > 0L) {
      text <- sprintf("line %d: block not run, missing %s", f$line, toString(absent))
      if (strict) {
        problems <- c(problems, text)
      } else {
        notes <- c(notes, text)
      }
      next
    }
    want_error <- marker(f$code, "error expected")
    want_warning <- marker(f$code, "warning expected")
    warned <- list()
    error <- NULL
    n_run <- n_run + 1L
    tryCatch(
      withCallingHandlers(
        # Values are printed as at the console, and the output is dropped.
        utils::capture.output(for (e in as.list(parse(text = f$code))) {
          value <- withVisible(eval(e, env))
          if (value$visible) print(value$value)
        }),
        warning = function(w) {
          warned[[length(warned) + 1L]] <<- w
          invokeRestart("muffleWarning")
        }
      ),
      error = function(e) error <<- e
    )
    if (length(want_error) > 0L) {
      if (is.null(error)) {
        fail("expected an error of class ", want_error, ", got none")
      } else if (!rlang::cnd_inherits(error, want_error)) {
        fail("expected an error of class ", want_error, ", got ",
             class(error)[[1L]], ": ", conditionMessage(error))
      }
    } else if (!is.null(error)) {
      fail("block failed: ", conditionMessage(error))
    }
    for (w in warned) {
      if (!inherits(w, want_warning)) fail("unexpected warning: ", conditionMessage(w))
    }
    if (length(want_warning) > 0L &&
        !any(vapply(warned, inherits, logical(1), what = want_warning))) {
      fail("expected a warning of class ", want_warning, ", got none")
    }
  }
  list(problems = problems, notes = notes, n_run = n_run)
}

run_in_process <- function(file) {
  result <- tempfile(fileext = ".rds")
  rscript <- file.path(R.home("bin"), "Rscript")
  status <- system2(rscript, shQuote(c(self, "--run", file, result)))
  if (status != 0L || !file.exists(result)) {
    return(list(problems = "the R process running the blocks crashed", notes = NULL, n_run = 0L))
  }
  readRDS(result)
}

# Frontmatter and blocks -------------------------------------------------------

check_frontmatter <- function(file, dir_name) {
  lines <- read_utf8(file)
  marks <- which(lines == "---")
  if (length(marks) < 2L || marks[[1L]] != 1L) return("no YAML frontmatter")
  meta <- tryCatch(
    yaml::yaml.load(paste(lines[seq(2L, marks[[2L]] - 1L)], collapse = "\n")),
    error = identity
  )
  if (inherits(meta, "error")) {
    return(paste("frontmatter is not valid YAML:", conditionMessage(meta)))
  }
  if (!is.list(meta)) return("frontmatter is not a set of YAML fields")
  problems <- character()
  for (field in c("name", "description")) {
    if (!is.character(meta[[field]]) || !nzchar(meta[[field]])) {
      problems <- c(problems, sprintf("frontmatter has no `%s`", field))
    }
  }
  if (length(problems) > 0L) return(problems)
  if (meta$name != dir_name) {
    problems <- c(problems, sprintf("name `%s` is not the folder name", meta$name))
  }
  if (nchar(meta$description) > 1024L) {
    problems <- c(problems, "description is longer than 1024 characters")
  }
  problems
}

check_blocks <- function(file, blocks) {
  lines <- read_utf8(file)
  fresh <- tryCatch(render_blocks(lines, blocks, basename(file)), error = identity)
  if (inherits(fresh, "error")) return(conditionMessage(fresh))
  if (!identical(enc2utf8(lines), enc2utf8(fresh))) {
    return("stale KB-DERIVED block: run `Rscript skills/regen.R`")
  }
  character()
}

# Main -------------------------------------------------------------------------

check_main <- function(skill_dir) {
  skill_dir <- normalizePath(skill_dir, winslash = "/")
  load_oddity(pkg_dir)
  blocks <- kb_blocks(pkg_dir)
  args <- oddity_arguments(oddity_functions())
  classes <- conditions(pkg_dir)$class
  fit_fields <- names(oddity::ecod(data.frame(a = c(1, 2, 4))))

  problems <- character()
  report <- function(check, file, found) {
    if (length(found) > 0L) {
      problems <<- c(problems, sprintf("[%s] %s: %s", check, file, found))
    }
  }
  main <- file.path(skill_dir, "SKILL.md")
  if (!file.exists(main)) stop("No SKILL.md in ", skill_dir, call. = FALSE)
  report("frontmatter", "SKILL.md", check_frontmatter(main, basename(skill_dir)))

  present <- character()
  for (file in skill_files(skill_dir)) {
    short <- substring(file, nchar(skill_dir) + 2L)
    md <- parse_markdown(file)
    present <- c(present, block_names(md$lines))
    report("kb", short, check_blocks(file, blocks))
    named <- check_names(file, md, args, classes, fit_fields)
    report("names", short, named$problems)
    if (strict) {
      report("names", short, named$notes)
      named$notes <- NULL
    }
    ran <- run_in_process(file)
    report("run", short, ran$problems)
    cat(sprintf("%-28s %2d blocks run\n", short, ran$n_run))
    for (note in c(named$notes, ran$notes)) cat("  note:", note, "\n")
  }
  # Deleting a block's markers must not pass for being up to date.
  absent <- setdiff(names(blocks), present)
  if (length(absent) > 0L) {
    report("kb", "skill", paste("no file has the block", absent))
  }

  if (length(problems) > 0L) {
    cat("\nFAILED,", length(problems), "problem(s):\n")
    cat(paste0("  ", problems, "\n"), sep = "")
    quit(status = 1L)
  }
  cat("\nAll skill checks passed.\n")
}

cli <- commandArgs(trailingOnly = TRUE)
if (length(cli) > 0L && cli[[1L]] == "--run") {
  # Blocks run in an empty folder, with oddity attached as after library().
  grDevices::pdf(NULL)
  suppressMessages(pkgload::load_all(pkg_dir, quiet = TRUE, helpers = FALSE))
  setwd(tempdir())
  result <- run_blocks(cli[[2L]])
  saveRDS(result, cli[[3L]])
} else {
  check_main(if (length(cli) > 0L) cli[[1L]] else file.path(dirname(self), "oddity-expert"))
}
