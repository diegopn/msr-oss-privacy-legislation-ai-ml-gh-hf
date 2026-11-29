AuditStoreParquetContractTests <- R6::R6Class("AuditStoreParquetContractTests",
  public = list(
    initialize = function(config, environment) {
      private$config <- config
      private$environment <- environment
    },
    run = function() private$roundtrip_and_partitions()
  ),
  private = list(
    config = NULL, environment = NULL,
    roundtrip_and_partitions = function() testthat::test_that(
      "AuditStore persiste e consulta somente Parquet particionado", {
        root <- tempfile("audit-parquet-"); dir.create(root)
        on.exit(unlink(root, recursive = TRUE), add = TRUE)
        path <- file.path(root, "collection")
        store <- AuditStore$new(path, private$config)
        store$start("github")
        repository <- list(key = "gh:repository:org/repo", platform = "github", type = "repository",
          id = "org/repo", status = "eligible", reason = "", license = "MIT", created = "2026-01-01",
          private = FALSE, disabled = FALSE, available = TRUE, fork = FALSE, archived = FALSE,
          metadata = list(), ai = list(signals = list()))
        store$repository(repository)
        apache_repository <- repository
        apache_repository$key <- "gh:repository:org/other"
        apache_repository$id <- "org/other"
        apache_repository$license <- "Apache-2.0"
        store$repository(apache_repository)
        replacement <- repository
        replacement$status <- "excluded"
        replacement$reason <- "changed"
        store$repository(replacement)
        testthat::expect_setequal(store$select("repositories", "status")$status,
          c("excluded", "eligible"))
        artifact <- list(key = "gh:issue:1", unit_key = "gh:issue:1", repo_key = repository$key,
          platform = "github", kind = "issue", created = "2026-01-02", text = "GDPR applies",
          url = "https://example.org/issues/1", metadata = list())
        store$artifact(artifact)
        duplicate <- artifact
        duplicate$text <- "replacement must be ignored"
        store$artifact(duplicate)
        testthat::expect_identical(store$select("artifacts", "text")$text, "GDPR applies")
        store$evidence(list(unit_key = artifact$key, artifact_key = artifact$key,
          kind = "legal", label = "GDPR", term = "GDPR", vocabulary = "protocol"), "github")
        store$finish("completed")
        testthat::expect_identical(store$query("SELECT run_id, status FROM runs")$status, "completed")
        testthat::expect_identical(store$query("SELECT * FROM runs WHERE run_id=?", list(store$run_id))$status,
          "completed")
        testthat::expect_identical(store$query("SELECT run_id FROM runs WHERE finished IS NOT NULL")$run_id,
          store$run_id)
        store$close()

        testthat::expect_true(dir.exists(path))
        files <- list.files(path, pattern = "^part-[0-9]+\\.parquet$", recursive = TRUE,
          full.names = TRUE)
        testthat::expect_gt(length(files), 0L)
        testthat::expect_true(all(file.info(files)$size < 98 * 1024^2))
        testthat::expect_true(any(grepl("/mit/repositories/", files, fixed = TRUE)))
        testthat::expect_true(any(grepl("/apache/repositories/", files, fixed = TRUE)))
        testthat::expect_true(any(grepl("/_shared/runs/", files, fixed = TRUE)))
        testthat::expect_length(list.files(root, pattern = "\\.sqlite$", recursive = TRUE), 0L)

        readonly <- AuditStore$new(path, private$config, readonly = TRUE)
        on.exit(readonly$close(), add = TRUE)
        testthat::expect_error(readonly$start("github"), "somente para leitura")
        testthat::expect_equal(readonly$query("SELECT COUNT(*) n FROM repositories")$n, 2L)
        testthat::expect_setequal(readonly$select("repositories", "license")$license,
          c("MIT", "Apache-2.0"))
        testthat::expect_equal(readonly$query("SELECT COUNT(*) n FROM evidences WHERE kind='legal'")$n, 1L)
        run <- readonly$query("SELECT status FROM runs WHERE run_id=?", list(store$run_id))
        testthat::expect_identical(run$status, "completed")
        testthat::expect_identical(readonly$verify_integrity(), TRUE)
        testthat::expect_error(readonly$query("SELECT * FROM repositories JOIN artifacts"), "não suportada")

        pilot <- AuditStore$new(file.path(root, "pilot"), private$config)
        pilot$start("github", pilot = TRUE); pilot$finish()
        for (type in c("model", "dataset", "space", "kernel")) {
          pilot$start("huggingface", pilot = TRUE, type = type); pilot$finish()
        }
        pilot_runs <- pilot$query("SELECT platform,type FROM runs ORDER BY rowid")
        testthat::expect_equal(nrow(pilot_runs), 5L)
        testthat::expect_identical(sum(pilot_runs$platform == "github"), 1L)
        testthat::expect_setequal(pilot_runs$type[pilot_runs$platform == "huggingface"],
          c("model", "dataset", "space", "kernel"))
        pilot$close()
      })
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
