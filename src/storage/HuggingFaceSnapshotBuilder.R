HuggingFaceSnapshotBuilder <- R6::R6Class("HuggingFaceSnapshotBuilder",
  public = list(
    initialize = function(config) {
      private$config <- config
      private$tools <- ProtocolTools$new()
    },
    build = function(manifest) {
      private$validate_manifest(manifest)
      target <- private$target_path(manifest$generation)
      descriptor <- private$descriptor(manifest)
      if (!dir.exists(target)) stop("A coleta Hugging Face ativa não foi encontrada.", call. = FALSE)
      private$write_descriptor(target, descriptor)
      store <- AuditStore$new(target, private$config, readonly = TRUE)
      on.exit(store$close(), add = TRUE)
      store$verify_integrity()
      list(path = target, generation = manifest$generation, run_ids = private$snapshot_run_ids(manifest))
    }
  ),
  private = list(
    config = NULL, tools = NULL,
    required_types = c("model", "dataset", "space", "kernel"),
    validate_manifest = function(manifest) {
      if (!is.list(manifest$types) || !setequal(names(manifest$types), private$required_types)) {
        stop("A geração Hugging Face precisa dos quatro tipos completos.", call. = FALSE)
      }
      for (type in private$required_types) {
        private$validate_record(type, manifest$types[[type]])
      }
      invisible(TRUE)
    },
    validate_record = function(type, record) {
      fields <- c("type", "path", "run_id", "status", "version", "config_hash", "cutoff", "sha256")
      valid <- is.list(record) && all(fields %in% names(record)) &&
        identical(as.character(record$type), type) && identical(as.character(record$status), "completed")
      if (!valid) stop("Registro de snapshot inválido: ", type, call. = FALSE)
      HuggingFaceCollectionManifest$new(private$config)$type_record(type, record$path)
      invisible(TRUE)
    },
    descriptor = function(manifest) list(schema_version = 1L, generation = as.character(manifest$generation),
      sources = lapply(private$required_types, function(type) as.character(manifest$types[[type]]$path)) |>
        stats::setNames(private$required_types)),
    reusable = function(target, descriptor) {
      path <- file.path(target, "parquet-snapshot.json")
      if (!file.exists(path)) return(FALSE)
      existing <- private$tools$decode(paste(readLines(path, warn = FALSE), collapse = "\n"))
      identical(existing, descriptor)
    },
    write_descriptor = function(stage, descriptor) {
      path <- file.path(stage, "parquet-snapshot.json")
      temporary <- tempfile(".snapshot-", dirname(path))
      on.exit(unlink(temporary), add = TRUE)
      writeLines(private$tools$json(descriptor), temporary, useBytes = TRUE)
      if (!file.rename(temporary, path)) stop("Não foi possível atualizar o descritor Hugging Face.", call. = FALSE)
      invisible(path)
    },
    snapshot_run_ids = function(manifest) stats::setNames(lapply(private$required_types, function(type) {
      as.character(manifest$types[[type]]$run_id)
    }), private$required_types),
    target_path = function(generation) {
      private$config$path(private$config$settings$paths$huggingface_database)
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
