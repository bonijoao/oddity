# Registration of the methods for generics of suggested packages.
#
# 'recipes' is only suggested, so its generics `prep()` and `bake()` can't be
# imported and their methods for the oddity steps can't be registered in
# NAMESPACE with a plain `S3method()`. `.onLoad()` registers them with
# `s3_register()`: right away if 'recipes' is already loaded, and otherwise
# when it gets loaded. The other step methods (`print()`, and `tidy()` and
# `required_pkgs()` from 'generics', which is imported) are registered in
# NAMESPACE as usual.
#
# Error classes (every error also inherits from `oddity_error`):
#   oddity_error_bad_generic  `generic` is not a "pkg::generic" string
#   oddity_error_bad_type     `class` is not a single string

.onLoad <- function(libname, pkgname) {
  for (cls in c("step_oddity_score", "step_oddity_filter")) {
    s3_register("recipes::prep", cls)
    s3_register("recipes::bake", cls)
  }
  invisible()
}

#' Register an S3 method for a generic of another package
#'
#' Registers `method` for `generic` and `class` in the namespace of the
#' package that owns the generic: now, if that package is loaded, and again
#' every time it is loaded (through a package hook), so that the method
#' survives the package being unloaded and loaded again. This is the technique
#' of `vctrs::s3_register()`, written here to avoid a dependency.
#'
#' @param generic `"pkg::generic"`.
#' @param class Class name.
#' @param method The method; by default the function `<generic>.<class>`
#'   of the calling package, looked up when the registration happens, so the
#'   newest definition is used after the package is reloaded.
#' @return `NULL`, invisibly.
#' @noRd
s3_register <- function(generic, class, method = NULL) {
  pieces <- if (is.character(generic) && length(generic) == 1L) {
    strsplit(generic, "::", fixed = TRUE)[[1L]]
  }
  if (length(pieces) != 2L || !all(nzchar(pieces))) {
    oddity_abort(
      "`generic` must be a string of the form \"pkg::generic\".",
      "bad_generic",
      x = supplied(generic),
      i = "This is an internal error in oddity."
    )
  }
  if (!is.character(class) || length(class) != 1L) {
    oddity_abort(
      "`class` must be a single string.", "bad_type",
      x = supplied(class),
      i = "This is an internal error in oddity."
    )
  }
  package <- pieces[[1L]]
  generic <- pieces[[2L]]
  home <- topenv(parent.frame())

  register <- function(...) {
    # A hook left behind by an unloaded oddity must not load it again.
    if (isNamespace(home) && !isNamespaceLoaded(getNamespaceName(home))) {
      return(invisible())
    }
    fun <- method
    if (is.null(fun)) {
      # The namespace of the calling package as it is now: after a reload,
      # this is the new namespace, not the one this closure was created in.
      env <- if (isNamespace(home)) asNamespace(getNamespaceName(home)) else home
      fun <- get(paste0(generic, ".", class), envir = env)
    }
    registerS3method(generic, class, fun, envir = asNamespace(package))
  }

  # Replace a previous hook for the same method instead of stacking them, so
  # loading oddity several times doesn't accumulate hooks.
  event <- packageEvent(package, "onLoad")
  key <- paste0("oddity:", generic, ".", class)
  hooks <- getHook(event)
  keep <- !vapply(hooks, function(h) identical(attr(h, "oddity_key"), key), logical(1))
  setHook(event, hooks[keep], "replace")
  setHook(event, structure(register, oddity_key = key))

  if (isNamespaceLoaded(package)) {
    register()
  }
  invisible()
}
