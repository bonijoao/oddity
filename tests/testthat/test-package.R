test_that("the package namespace loads", {
  expect_true("oddity" %in% loadedNamespaces())
})
