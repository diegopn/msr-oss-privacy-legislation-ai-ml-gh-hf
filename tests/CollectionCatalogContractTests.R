CollectionCatalogContractTests <- R6::R6Class("CollectionCatalogContractTests",
  public = list(
    initialize = function(config, environment) {
      private$config <- config
      private$environment <- environment
    },
    run = function() {
      private$github_rotation()
      private$hf_type_matrix()
      private$latest_complete_archive()
      private$incomplete_latest_blocks()
      private$visible_staging_paths()
      private$failed_huggingface_full_resumes()
      private$parallel_catalog_updates()
    }
  ),
  private = list(
    config = NULL, environment = NULL,
    github_rotation = function() testthat::test_that(
      "catálogo retém somente duas coletas completas do GitHub", {
        root <- tempfile("catalog-github-"); dir.create(root)
        on.exit(unlink(root, recursive = TRUE), add = TRUE)
        config <- ProjectConfig$new(private$config$root)
        config$root <- root
        catalog <- CollectionCatalog$new(config)
        ids <- character()
        for (index in 1:3) {
          attempt <- catalog$begin("github", "full")
          ids <- c(ids, attempt$id)
        testthat::expect_match(attempt$target_path, "/inputs/data/github$")
        testthat::expect_match(attempt$staging_path, "/inputs/data/staging/github/")
        testthat::expect_false(grepl("/\\.staging/", attempt$staging_path))
        store <- AuditStore$new(attempt$staging_path, config)
        store$start("github")
        store$finish("completed")
        store$close()
          for (license in config$osi$licenses) catalog$record_scope("github", attempt$id,
            license = license$id, status = "completed")
          catalog$mark_attempt("github", attempt$id, "completed")
          catalog$activate("github", attempt$id)
        }
        testthat::expect_identical(catalog$latest("github")$id, ids[[3L]])
        testthat::expect_identical(catalog$previous("github")$id, ids[[2L]])
      testthat::expect_identical(catalog$latest("github")$path, "inputs/data/github")
      testthat::expect_identical(catalog$previous("github")$path,
        file.path("inputs/archive/github", ids[[2L]]))
        testthat::expect_true(catalog$latest_attempt_complete("github"))
        completed <- catalog$latest("github")
        attempt <- catalog$begin("github", "full")
        catalog$mark_attempt("github", attempt$id, "failed")
        testthat::expect_false(catalog$latest_attempt_complete("github"))
        testthat::expect_true(catalog$latest_collection_complete("github"))
        testthat::expect_identical(catalog$latest("github")$id, completed$id)
        testthat::expect_true(dir.exists(catalog$resolve_path(completed$path)))
      testthat::expect_false(dir.exists(file.path(config$root, "inputs/archive/github", ids[[1L]])))
      for (path in c(catalog$latest("github")$path, catalog$previous("github")$path)) {
        store <- AuditStore$new(catalog$resolve_path(path), config, readonly = TRUE)
        testthat::expect_equal(nrow(store$query("SELECT * FROM runs WHERE platform='github'")), 1L)
        store$close()
      }
      }),
    hf_type_matrix = function() testthat::test_that(
      "coletas HF por tipo preservam irmãos e ativam após quatro tipos", {
        root <- tempfile("catalog-hf-"); dir.create(root)
        on.exit(unlink(root, recursive = TRUE), add = TRUE)
        config <- ProjectConfig$new(private$config$root)
        config$root <- root
        config$osi$licenses <- list(list(id = "MIT"), list(id = "Apache-2.0"))
        catalog <- CollectionCatalog$new(config)
        for (type in c("model", "dataset", "space", "kernel")) {
          attempt <- catalog$begin("huggingface", "type", type)
          folder <- c(model = "models", dataset = "datasets", space = "spaces", kernel = "kernels")[[type]]
          testthat::expect_match(attempt$type_path, paste0("/", folder, "$"))
          testthat::expect_match(attempt$target_type_path, paste0("/inputs/data/huggingface/", folder, "$"))
          licenses <- if (type == "space") "__all__" else vapply(config$osi$licenses, `[[`, "", "id")
          for (license in licenses) catalog$record_scope("huggingface", attempt$id, type = type,
            license = license, status = "completed")
          store <- AuditStore$new(attempt$type_path, config)
          store$start("huggingface", type = type)
          store$finish("completed")
          store$close()
          catalog$register_type_path("huggingface", attempt$id, type, attempt$target_type_path)
          catalog$mark_attempt("huggingface", attempt$id, "completed")
          catalog$activate("huggingface", attempt$id)
          if (type != "kernel") {
            testthat::expect_false(catalog$latest_attempt_complete("huggingface"))
            testthat::expect_null(catalog$latest("huggingface"))
          }
        }
        latest <- catalog$latest("huggingface")
        testthat::expect_identical(latest$path, "inputs/data/huggingface")
        testthat::expect_true(setequal(names(latest$type_paths), c("model", "dataset", "space", "kernel")))
        testthat::expect_identical(unname(unlist(latest$type_paths, use.names = FALSE)),
          file.path("inputs/data/huggingface", c("models", "datasets", "spaces", "kernels")))
        testthat::expect_true(catalog$latest_attempt_complete("huggingface"))
        for (type in names(latest$type_paths)) {
          store <- AuditStore$new(catalog$resolve_path(latest$type_paths[[type]]), config, readonly = TRUE)
          testthat::expect_identical(store$query("SELECT type FROM runs WHERE platform='huggingface'")$type, type)
          store$close()
        }
      }),
    latest_complete_archive = function() testthat::test_that(
      "recoleta de tipo arquiva a geração HF completa e mantém o novo tipo ativo", {
        root <- tempfile("catalog-hf-archive-"); dir.create(root)
        on.exit(unlink(root, recursive = TRUE), add = TRUE)
        config <- ProjectConfig$new(private$config$root)
        config$root <- root
        config$osi$licenses <- list(list(id = "MIT"))
        catalog <- CollectionCatalog$new(config)
        for (type in c("model", "dataset", "space", "kernel")) {
          attempt <- catalog$begin("huggingface", "type", type)
          license <- if (type == "space") "__all__" else "MIT"
          catalog$record_scope("huggingface", attempt$id, type = type, license = license, status = "completed")
          dir.create(attempt$type_path, recursive = TRUE, showWarnings = FALSE)
          writeLines(type, file.path(attempt$type_path, "generation.marker"))
          catalog$register_type_path("huggingface", attempt$id, type, attempt$target_type_path)
          catalog$mark_attempt("huggingface", attempt$id, "completed")
          catalog$activate("huggingface", attempt$id)
        }
        previous_id <- catalog$latest("huggingface")$id
        updated <- catalog$begin("huggingface", "type", "model")
        dir.create(updated$type_path, recursive = TRUE, showWarnings = FALSE)
        writeLines("new-model", file.path(updated$type_path, "generation.marker"))
        catalog$record_scope("huggingface", updated$id, type = "model", license = "MIT", status = "completed")
        catalog$register_type_path("huggingface", updated$id, "model", updated$target_type_path)
        catalog$mark_attempt("huggingface", updated$id, "completed")
        current <- catalog$activate("huggingface", updated$id)
        testthat::expect_identical(current$path, "inputs/data/huggingface")
        testthat::expect_identical(catalog$previous("huggingface")$path,
          file.path("inputs/archive/huggingface", previous_id))
        testthat::expect_identical(readLines(file.path(config$path(updated$target_type_path), "generation.marker")), "new-model")
        archived <- config$path(file.path(catalog$previous("huggingface")$path, "models", "generation.marker"))
        testthat::expect_identical(readLines(archived), "model")
        testthat::expect_identical(readLines(file.path(config$path(updated$target_path), "datasets", "generation.marker")), "dataset")
      }),
    incomplete_latest_blocks = function() testthat::test_that(
      "tentativa incompleta não substitui nem seleciona a última coleta", {
        root <- tempfile("catalog-incomplete-"); dir.create(root)
        on.exit(unlink(root, recursive = TRUE), add = TRUE)
        config <- ProjectConfig$new(private$config$root)
        config$root <- root
        catalog <- CollectionCatalog$new(config)
        attempt <- catalog$begin("github", "full")
        catalog$record_scope("github", attempt$id, license = config$osi$licenses[[1L]]$id, status = "partial")
        catalog$mark_attempt("github", attempt$id, "partial")
        testthat::expect_null(catalog$latest("github"))
        testthat::expect_false(catalog$latest_attempt_complete("github"))
        testthat::expect_error(catalog$activate("github", attempt$id), "não está concluída")
      }),
    visible_staging_paths = function() testthat::test_that(
      "staging fica visível e o catálogo aponta para a pasta que falhou", {
        root <- tempfile("catalog-visible-staging-"); dir.create(root)
        on.exit(unlink(root, recursive = TRUE), add = TRUE)
        config <- ProjectConfig$new(private$config$root)
        config$root <- root
        catalog <- CollectionCatalog$new(config)
        attempt <- catalog$begin("github", "full")
        testthat::expect_true(file.exists(file.path(root, "inputs/catalog.json")))
        testthat::expect_false(file.exists(file.path(root, "inputs/data/catalog.json")))
        testthat::expect_match(attempt$staging_path, "/inputs/data/staging/github/")
        testthat::expect_false(grepl("/\\.staging/", attempt$staging_path))
        failed <- paste0(attempt$staging_path, "-failed")
        testthat::expect_true(file.rename(attempt$staging_path, failed))
        catalog$mark_attempt("github", attempt$id, "failed")
        recorded <- catalog$read()$platforms$github$attempt
        testthat::expect_identical(catalog$resolve_path(recorded$staging_path), failed)
        replacement <- catalog$begin("github", "full")
        testthat::expect_false(dir.exists(failed))
        testthat::expect_true(dir.exists(replacement$staging_path))
      }),
    failed_huggingface_full_resumes = function() testthat::test_that(
      "tentativa HF completa com falha reutiliza o staging e bloqueia modo incompatível", {
        root <- tempfile("catalog-hf-resume-"); dir.create(root)
        on.exit(unlink(root, recursive = TRUE), add = TRUE)
        config <- ProjectConfig$new(private$config$root)
        config$root <- root
        catalog <- CollectionCatalog$new(config)
        attempt <- catalog$begin("huggingface", "full")
        failed_model <- file.path(attempt$staging_path, "models-failed")
        dir.create(failed_model, recursive = TRUE)
        marker <- file.path(failed_model, "resume.marker")
        writeLines("preservar", marker)
        catalog$mark_attempt("huggingface", attempt$id, "failed")
        resumed <- catalog$begin("huggingface", "full")
        testthat::expect_identical(resumed$id, attempt$id)
        testthat::expect_identical(resumed$staging_path, attempt$staging_path)
        testthat::expect_true(file.exists(marker))
        testthat::expect_identical(catalog$read()$platforms$huggingface$attempt$status, "running")
        catalog$mark_attempt("huggingface", resumed$id, "failed")
        testthat::expect_error(catalog$begin("huggingface", "type", "model"), "--huggingface")
        testthat::expect_true(file.exists(marker))
      }),
    parallel_catalog_updates = function() testthat::test_that(
      "gravação de um hub preserva a tentativa concorrente do outro", {
        root <- tempfile("catalog-parallel-"); dir.create(root)
        on.exit(unlink(root, recursive = TRUE), add = TRUE)
        config <- ProjectConfig$new(private$config$root)
        config$root <- root
        catalog <- CollectionCatalog$new(config)
        github <- catalog$begin("github", "full")
        stale <- catalog$read()
        stale$platforms$github$attempt$status <- "failed"
        huggingface <- catalog$begin("huggingface", "full")
        testthat::expect_silent(catalog$.__enclos_env__$private$write_atomic(stale, "github"))
        current <- catalog$read()
        testthat::expect_identical(current$platforms$github$attempt$id, github$id)
        testthat::expect_identical(current$platforms$github$attempt$status, "failed")
        testthat::expect_identical(current$platforms$huggingface$attempt$id, huggingface$id)
        testthat::expect_identical(current$platforms$huggingface$attempt$status, "running")
      })
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
