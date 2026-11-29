ParquetStorageContractTests <- R6::R6Class("ParquetStorageContractTests",
  public = list(
    initialize = function(environment) private$environment <- environment,
    run = function() {
      private$settings()
      private$compact_encoding()
      private$compression_sort()
      private$partition_names()
      private$license_paths()
      private$empty_table()
      private$split_with_fake_writer()
      private$arrow_roundtrip()
      private$reject_oversize_row()
      private$cleanup_failed_write()
    }
  ),
  private = list(
    environment = NULL,
    storage = function(...) {
      storage_class <- private$environment[["ParquetStorage"]]
      storage_class$new(...)
    },
    settings = function() testthat::test_that("Parquet usa compressão máxima e limite físico estrito", {
      settings <- private$storage()$settings()
      testthat::expect_equal(settings$compression, "zstd")
      testthat::expect_equal(settings$compression_level, 19L)
      testthat::expect_true(settings$use_dictionary)
      testthat::expect_false(settings$write_statistics)
      testthat::expect_gte(settings$chunk_size, 100000L)
      testthat::expect_equal(settings$hard_limit_bytes, 98 * 1024^2)
      testthat::expect_lt(settings$target_size_bytes, settings$hard_limit_bytes)
    }),
    compact_encoding = function() testthat::test_that("colunas compactáveis usam factor e int32 sem perda", {
      storage <- private$storage()
      rows <- data.frame(category = rep(c("a", "b"), each = 8L),
        small_integer = as.numeric(seq_len(16L)), high_cardinality = paste0("id-", seq_len(16L)),
        stringsAsFactors = FALSE)
      encoded <- storage$.__enclos_env__$private$compact_data(rows)
      testthat::expect_true(is.factor(encoded$category))
      testthat::expect_type(encoded$small_integer, "integer")
      testthat::expect_type(encoded$high_cardinality, "character")
      testthat::expect_identical(as.character(encoded$category), rows$category)
      testthat::expect_identical(encoded$small_integer, seq_len(16L))
    }),
    compression_sort = function() testthat::test_that("ordenação prioriza cardinalidade crescente e deixa sequência por último", {
      storage <- private$storage()
      rows <- data.frame(sequence = 4:1, broad = c("d", "c", "b", "a"),
        narrow = c("x", "x", "y", "y"), stringsAsFactors = FALSE)
      sorted <- storage$.__enclos_env__$private$sort_for_compression(rows, "sequence")
      testthat::expect_identical(sorted$narrow, c("x", "x", "y", "y"))
      testthat::expect_identical(sorted$sequence, c(3:4, 1:2))
      testthat::expect_identical(sorted$broad, c("c", "d", "a", "b"))
    }),
    partition_names = function() testthat::test_that("partições são seguras e valores ausentes são explícitos", {
      storage <- private$storage()
      encoded <- storage$normalize_partition("MIT license/extra %")
      testthat::expect_false(grepl("[/\\\\]", encoded))
      testthat::expect_match(encoded, "%2F")
      testthat::expect_match(encoded, "%25")
      testthat::expect_identical(storage$normalize_partition(NA_character_), "__unknown__")
      testthat::expect_identical(storage$normalize_partition(""), "__unknown__")
    }),
    license_paths = function() testthat::test_that("partes usam slugs estáveis de licença", {
      root <- tempfile("parquet-license-paths-"); dir.create(root)
      on.exit(unlink(root, recursive = TRUE), add = TRUE)
      rows <- data.frame(license = c("GPL-3.0", "Apache-2.0", "MIT", NA_character_),
        row_id = 1:4, text = letters[1:4], stringsAsFactors = FALSE)
      writer <- function(data, path, options) writeBin(serialize(data, NULL, version = 2L), path)
      written <- private$storage(write_function = writer)$write_parts(rows,
        file.path(root, "github"), partition_cols = "license")
      paths <- normalizePath(written$files, mustWork = FALSE)
      for (slug in c("gpl3", "apache", "mit", "unknown")) {
        testthat::expect_true(any(grepl(paste0("/", slug, "/"), paths, fixed = TRUE)),
          info = paste(paths, collapse = "\n"))
      }
    }),
    empty_table = function() testthat::test_that("tabelas vazias não criam partes inválidas nem mantêm partes antigas", {
      root <- tempfile("parquet-empty-"); dir.create(root)
      on.exit(unlink(root, recursive = TRUE), add = TRUE)
      writer <- function(data, path, options) writeBin(as.raw(1:32), path)
      storage <- private$storage(write_function = writer)
      table_path <- file.path(root, "artifacts")
      dir.create(file.path(table_path, "license=MIT"), recursive = TRUE)
      writeBin(as.raw(1:32), file.path(table_path, "license=MIT", "part-000001.parquet"))
      empty <- data.frame(license = character(), row_id = integer(), text = character(),
        stringsAsFactors = FALSE)
      result <- storage$write_parts(empty, table_path, partition_cols = "license")
      testthat::expect_equal(result$rows, 0)
      testthat::expect_length(result$files, 0L)
      testthat::expect_length(list.files(table_path, pattern = "^part-[0-9]+\\.parquet$",
        recursive = TRUE), 0L)
      testthat::expect_error(storage$open_table(table_path), "não contém partes")
    }),
    fixture_rows = function() {
      set.seed(31)
      data.frame(license = rep(c("MIT", "Apache-2.0"), each = 64L),
        row_id = as.numeric(seq_len(128L)), text = vapply(seq_len(128L), function(index) {
          paste(sample(c(letters, as.character(0:9)), 50L, replace = TRUE), collapse = "")
        }, ""), stringsAsFactors = FALSE)
    },
    split_with_fake_writer = function() testthat::test_that("o escritor divide lotes e publica partes abaixo do teto", {
      root <- tempfile("parquet-contract-"); dir.create(root)
      on.exit(unlink(root, recursive = TRUE), add = TRUE)
      rows <- private$fixture_rows()
      writer <- function(data, path, options) writeBin(serialize(data, NULL, version = 2L), path)
      storage <- private$storage(test_limit_bytes = 4096L, write_function = writer)
      table_path <- file.path(root, "artifacts")
      written <- storage$write_parts(rows, table_path, partition_cols = "license", sequence_col = "row_id")
      testthat::expect_gt(length(written$files), 2L)
      testthat::expect_true(all(file.info(written$files)$size < 4096L))
      testthat::expect_true(any(grepl("/mit/", written$files, fixed = TRUE)))
      testthat::expect_true(any(grepl("/apache/", written$files, fixed = TRUE)))
      testthat::expect_equal(sum(written$parts$rows), nrow(rows))
      testthat::expect_true(all(written$parts$sha256 != ""))
    }),
    arrow_roundtrip = function() testthat::test_that("Arrow reabre as partições com tipos e linhas preservados", {
      root <- tempfile("parquet-roundtrip-"); dir.create(root)
      on.exit(unlink(root, recursive = TRUE), add = TRUE)
      rows <- private$fixture_rows()
      storage <- private$storage()
      table_path <- file.path(root, "artifacts")
      written <- storage$write_parts(rows, table_path, partition_cols = "license", sequence_col = "row_id")
      testthat::expect_true(all(file.info(written$files)$size < 98 * 1024^2))
      actual <- dplyr::collect(storage$open_table(table_path))
      testthat::expect_equal(nrow(actual), nrow(rows))
      testthat::expect_setequal(actual$license, rows$license)
      testthat::expect_equal(sort(actual$row_id), rows$row_id)
      testthat::expect_type(actual$row_id, "integer")
    }),
    reject_oversize_row = function() testthat::test_that("uma linha que não cabe falha sem publicar parte", {
      root <- tempfile("parquet-oversize-"); dir.create(root)
      on.exit(unlink(root, recursive = TRUE), add = TRUE)
      writer <- function(data, path, options) writeBin(as.raw(rep(1L, 1024L)), path)
      storage <- private$storage(test_limit_bytes = 512L, write_function = writer)
      table_path <- file.path(root, "artifacts")
      row <- data.frame(license = "MIT", row_id = 1L,
        text = paste(sample(c(letters, as.character(0:9)), 2000L, replace = TRUE), collapse = ""),
        stringsAsFactors = FALSE)
      testthat::expect_error(storage$write_parts(row, table_path, "license"),
        "single row.*98 MiB|single row.*limit", ignore.case = TRUE)
      testthat::expect_length(list.files(root, pattern = "\\.parquet$", recursive = TRUE), 0L)
    }),
    cleanup_failed_write = function() testthat::test_that("falha de escrita remove arquivos temporários e partes finais", {
      root <- tempfile("parquet-failure-"); dir.create(root)
      on.exit(unlink(root, recursive = TRUE), add = TRUE)
      writer <- function(data, path, options) stop("forced parquet writer failure")
      storage <- private$storage(write_function = writer)
      table_path <- file.path(root, "artifacts")
      rows <- data.frame(license = "MIT", row_id = 1L, text = "body", stringsAsFactors = FALSE)
      testthat::expect_error(storage$write_parts(rows, table_path, "license"),
        "forced parquet writer failure")
      testthat::expect_length(list.files(root, recursive = TRUE, all.files = TRUE,
        pattern = "part-|\\.tmp$"), 0L)
    })
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
