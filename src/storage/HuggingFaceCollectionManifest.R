HuggingFaceCollectionManifest <- R6::R6Class("HuggingFaceCollectionManifest",
  public = list(
    initialize = function(config) {
      private$config <- config
      private$tools <- ProtocolTools$new()
      private$catalog <- CollectionCatalog$new(config)
      private$path <- config$path(file.path(config$settings$paths$huggingface_database, "collection-manifest.json"))
    },
    read = function() {
      if (!private$catalog$latest_collection_complete("huggingface")) return(NULL)
      latest <- private$catalog$latest("huggingface")
      if (is.null(latest)) return(NULL)
      if (!file.exists(private$path)) stop("Manifesto Hugging Face ausente para a coleta ativa.", call. = FALSE)
      manifest <- private$tools$decode(paste(readLines(private$path, warn = FALSE), collapse = "\n"))
      private$validate_manifest(manifest)
      private$validate_latest_generation(manifest, latest)
      manifest
    },
    run_compatible = function(type, run) private$valid_run(type, run),
    type_record = function(type, path) private$record(type, path),
    activate_generation = function(generation) {
      paths <- private$generation_types(generation)
      records <- lapply(private$required_types, function(type) private$record(type, paths[[type]]))
      names(records) <- private$required_types
      manifest <- list(schema_version = 1L, generation = as.character(generation$id),
        activated_at = private$tools$now(), types = records)
      private$validate_manifest(manifest)
      private$write_atomic(manifest)
      manifest
    },
    activate_type_update = function(type, path) {
      if (!type %in% private$required_types) stop("Tipo Hugging Face inválido.", call. = FALSE)
      current <- self$read()
      if (is.null(current)) return(invisible(FALSE))
      expected <- private$catalog$latest("huggingface")$type_paths[[type]]
      if (!identical(normalizePath(private$absolute_path(path), mustWork = TRUE),
          normalizePath(private$absolute_path(expected), mustWork = TRUE))) return(invisible(FALSE))
      self$activate_generation(list(id = current$generation,
        types = lapply(current$types, `[[`, "path")))
      invisible(TRUE)
    }
  ),
  private = list(
    config = NULL, tools = NULL, catalog = NULL, path = NULL,
    required_types = c("model", "dataset", "space", "kernel"),
    generation_types = function(generation) {
      types <- generation$types
      if (!is.list(types) || !setequal(names(types), private$required_types)) {
        stop("A geração Hugging Face precisa dos quatro tipos.", call. = FALSE)
      }
      types[private$required_types]
    },
    manifest_from_latest = function(latest) {
      types <- private$generation_types(list(types = latest$type_paths))
      records <- lapply(private$required_types, function(type) private$record(type, types[[type]]))
      names(records) <- private$required_types
      manifest <- list(schema_version = 1L, generation = as.character(latest$id),
        activated_at = as.character(latest$activated), types = records)
      private$validate_manifest(manifest)
      manifest
    },
    validate_latest_generation = function(manifest, latest) {
      if (!identical(as.character(manifest$generation), as.character(latest$id))) {
        stop("Manifesto Hugging Face diverge da coleta ativa.", call. = FALSE)
      }
      for (type in private$required_types) {
        actual <- private$absolute_path(manifest$types[[type]]$path)
        expected <- private$absolute_path(latest$type_paths[[type]])
        if (!identical(actual, expected)) stop("Manifesto Hugging Face diverge do catálogo no tipo: ", type, call. = FALSE)
      }
      invisible(TRUE)
    },
    record = function(type, path) {
      if (!type %in% private$required_types) stop("Tipo Hugging Face inválido.", call. = FALSE)
      absolute <- private$absolute_path(path)
      if (!dir.exists(absolute)) stop("Diretório Parquet Hugging Face ausente: ", type, call. = FALSE)
      store <- AuditStore$new(absolute, private$config, readonly = TRUE)
      on.exit(store$close(), add = TRUE)
      store$verify_integrity()
      run <- store$query(paste("SELECT run_id,platform,type,status,cutoff,version,config_hash,pilot",
        "FROM runs WHERE platform='huggingface' AND pilot=0 ORDER BY rowid DESC LIMIT 1"))
      if (!private$valid_run(type, run)) stop("Coleta Hugging Face incompleta ou incompatível: ", type, call. = FALSE)
      private$validate_raw_responses(store, type)
      list(type = type, path = private$relative_path(absolute), run_id = run$run_id[[1L]],
        status = run$status[[1L]], version = run$version[[1L]], config_hash = run$config_hash[[1L]],
        cutoff = run$cutoff[[1L]], sha256 = private$dataset_hash(absolute))
    },
    valid_run = function(type, run) nrow(run) == 1L && private$valid_run_identity(type, run) &&
      private$valid_run_protocol(run),
    valid_run_identity = function(type, run) identical(run$platform[[1L]], "huggingface") &&
      identical(run$type[[1L]], type) && identical(run$status[[1L]], "completed") &&
      identical(as.integer(run$pilot[[1L]]), 0L),
    valid_run_protocol = function(run) identical(run$version[[1L]], private$config$settings$protocol$version) &&
      identical(run$cutoff[[1L]], private$config$settings$protocol$cutoff) &&
      (identical(run$config_hash[[1L]], private$config$fingerprint) ||
        (identical(run$version[[1L]], "1.4.0") &&
          identical(run$config_hash[[1L]], "4612369d89c193389669614da93d4631ad86788bfe5ed0e52c032d0f24ac5954"))),
    validate_manifest = function(value) {
      valid <- is.list(value) && identical(as.integer(value$schema_version), 1L) &&
        !is.null(value$generation) && is.list(value$types)
      if (!valid) stop("Manifesto da geração Hugging Face inválido.", call. = FALSE)
      missing <- setdiff(private$required_types, names(value$types))
      if (length(missing)) stop("Manifesto Hugging Face sem tipo obrigatório: ", paste(missing, collapse = ", "), call. = FALSE)
      if (!setequal(names(value$types), private$required_types)) {
        stop("Manifesto da geração Hugging Face contém tipos inesperados.", call. = FALSE)
      }
      for (type in private$required_types) private$validate_record(type, value$types[[type]])
      invisible(TRUE)
    },
    validate_record = function(type, record) {
      fields <- c("type", "path", "run_id", "status", "version", "config_hash", "cutoff", "sha256")
      if (!is.list(record) || !all(fields %in% names(record)) || !identical(as.character(record$type), type)) {
        stop("Registro do tipo Hugging Face inválido: ", type, call. = FALSE)
      }
      current <- private$record(type, record$path)
      if (!all(vapply(c("run_id", "status", "version", "config_hash", "cutoff", "sha256"),
          function(field) identical(as.character(current[[field]]), as.character(record[[field]])), logical(1)))) {
        stop("Manifesto Hugging Face diverge dos dados Parquet: ", type, call. = FALSE)
      }
      invisible(TRUE)
    },
    validate_raw_responses = function(store, type) {
      rows <- store$query("SELECT DISTINCT path,sha256 FROM responses")
      if (!nrow(rows)) return(invisible(TRUE))
      raw_root <- normalizePath(private$config$path(private$config$settings$paths$raw), mustWork = FALSE)
      for (index in seq_len(nrow(rows))) {
        path <- private$safe_raw_path(rows$path[[index]], raw_root)
        if (is.null(path) || !file.exists(path)) stop("Evidência bruta ausente: ", type, call. = FALSE)
        actual <- digest::digest(file = path, algo = "sha256", serialize = FALSE)
        if (!identical(tolower(actual), tolower(rows$sha256[[index]]))) {
          stop("Evidência bruta alterada: ", type, call. = FALSE)
        }
      }
      invisible(TRUE)
    },
    safe_raw_path = function(relative, raw_root) {
      relative <- gsub("\\\\", "/", as.character(relative))
      parts <- strsplit(relative, "/", fixed = TRUE)[[1L]]
      if (grepl("^/|^[A-Za-z]:", relative) || ".." %in% parts) return(NULL)
      path <- normalizePath(private$config$path(relative), mustWork = FALSE)
      if (startsWith(path, paste0(raw_root, "/"))) path else NULL
    },
    dataset_hash = function(root) {
      files <- list.files(root, pattern = "^(part-[0-9]+\\.parquet|manifest\\.json)$",
        recursive = TRUE, full.names = TRUE)
      files <- sort(files, method = "radix")
      relative <- substring(files, nchar(root) + 2L)
      hashes <- vapply(files, function(path) digest::digest(file = path, algo = "sha256", serialize = FALSE), "")
      digest::digest(list(files = relative, hashes = hashes), algo = "sha256")
    },
    absolute_path = function(path) {
      path <- as.character(path)
      full <- normalizePath(if (grepl("^/", path)) path else private$config$path(path), mustWork = FALSE)
      root <- paste0(normalizePath(private$config$root, mustWork = TRUE), "/")
      if (!startsWith(full, root)) stop("Caminho Hugging Face fora do projeto.", call. = FALSE)
      full
    },
    relative_path = function(path) {
      full <- private$absolute_path(path)
      substring(full, nchar(normalizePath(private$config$root, mustWork = TRUE)) + 2L)
    },
    write_atomic = function(manifest) {
      dir.create(dirname(private$path), recursive = TRUE, showWarnings = FALSE)
      temporary <- tempfile(".huggingface-manifest-", dirname(private$path))
      on.exit(unlink(temporary), add = TRUE)
      writeLines(private$tools$json(manifest), temporary, useBytes = TRUE)
      if (!file.rename(temporary, private$path)) stop("Falha ao atualizar o manifesto Hugging Face.", call. = FALSE)
      invisible(private$path)
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
