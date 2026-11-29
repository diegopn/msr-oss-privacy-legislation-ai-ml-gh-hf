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
      private$adopt_migrated_model()
      private$incomplete_latest_blocks()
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
        testthat::expect_match(attempt$staging_path, "/inputs/data/\\.staging/github/")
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
        file.path("inputs/data/archive/collections/github", ids[[2L]]))
        testthat::expect_true(catalog$latest_attempt_complete("github"))
        completed <- catalog$latest("github")
        attempt <- catalog$begin("github", "full")
        catalog$mark_attempt("github", attempt$id, "failed")
        testthat::expect_false(catalog$latest_attempt_complete("github"))
        testthat::expect_true(catalog$latest_collection_complete("github"))
        testthat::expect_identical(catalog$latest("github")$id, completed$id)
        testthat::expect_true(dir.exists(catalog$resolve_path(completed$path)))
      testthat::expect_false(dir.exists(file.path(config$root, "inputs/data/archive/collections/github", ids[[1L]])))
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
          file.path("inputs/data/archive/collections/huggingface", previous_id))
        testthat::expect_identical(readLines(file.path(config$path(updated$target_type_path), "generation.marker")), "new-model")
        archived <- config$path(file.path(catalog$previous("huggingface")$path, "models", "generation.marker"))
        testthat::expect_identical(readLines(archived), "model")
        testthat::expect_identical(readLines(file.path(config$path(updated$target_path), "datasets", "generation.marker")), "dataset")
      }),
    adopt_migrated_model = function() testthat::test_that(
      "modelo HF migrado e completo permanece ativo ao iniciar outro tipo", {
        root <- tempfile("catalog-hf-migrated-"); dir.create(root)
        on.exit(unlink(root, recursive = TRUE), add = TRUE)
        config <- ProjectConfig$new(private$config$root)
        config$root <- root
        config$osi$licenses <- list(list(id = "MIT"), list(id = "Apache-2.0"))
        model <- config$path("inputs/data/huggingface/models")
        dir.create(model, recursive = TRUE)
        writeLines("retained model", file.path(model, "marker.txt"))
        catalog <- CollectionCatalog$new(config)
        catalog$adopt_migrated("huggingface", "model-run", model, type = "model")
        testthat::expect_null(catalog$latest("huggingface"))
        attempt <- catalog$begin("huggingface", "type", "dataset")
        testthat::expect_identical(readLines(file.path(attempt$staging_path, "models", "marker.txt")), "retained model")
        dir.create(attempt$type_path, recursive = TRUE, showWarnings = FALSE)
        writeLines("new dataset", file.path(attempt$type_path, "marker.txt"))
        for (license in c("MIT", "Apache-2.0")) catalog$record_scope("huggingface", attempt$id,
          type = "dataset", license = license, status = "completed")
        catalog$register_type_path("huggingface", attempt$id, "dataset", attempt$target_type_path)
        catalog$mark_attempt("huggingface", attempt$id, "completed")
        catalog$activate("huggingface", attempt$id)
        testthat::expect_identical(readLines(file.path(config$path("inputs/data/huggingface/models"), "marker.txt")), "retained model")
        testthat::expect_identical(readLines(file.path(config$path("inputs/data/huggingface/datasets"), "marker.txt")), "new dataset")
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
      })
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
