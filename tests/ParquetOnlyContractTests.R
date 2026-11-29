ParquetOnlyContractTests <- R6::R6Class("ParquetOnlyContractTests",
  public = list(
    initialize = function(root) private$root <- normalizePath(root, mustWork = TRUE),
    run = function() testthat::test_that("o runtime usa somente a camada Parquet", {
      files <- list.files(file.path(private$root, "src"), "\\.R$", recursive = TRUE, full.names = TRUE)
      pattern <- "RSQLite|DBI::db|(^|[^[:alnum:]])sqlite([^[:alnum:]]|$)|\\.(sqlite3?|db)([^[:alnum:]]|$)|(^|[^[:alnum:]])PRAGMA([[:space:]]|$)"
      matches <- lapply(files, function(path) {
        lines <- readLines(path, warn = FALSE)
        grep(pattern, lines, value = TRUE, ignore.case = TRUE)
      })
      offenders <- vapply(seq_along(files), function(index) {
        if (!length(matches[[index]])) return("")
        paste0(files[[index]], ": ", paste(matches[[index]], collapse = " | "))
      }, "")
      offenders <- offenders[nzchar(offenders)]
      if (length(offenders)) stop(paste("Referências SQLite no runtime:", paste(offenders, collapse = "\n")), call. = FALSE)
      testthat::expect_length(offenders, 0L)
    })
  ),
  private = list(root = NULL),
  lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
