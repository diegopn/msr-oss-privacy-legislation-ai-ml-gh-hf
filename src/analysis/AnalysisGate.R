AnalysisGate <- R6::R6Class("AnalysisGate",
  public = list(
    initialize = function(config, store, huggingface_generation = NULL) {
      private$config <- config
      private$stores <- PlatformStores$new(store)
      private$generation <- huggingface_generation
    },
    verify = function() {
      private$config$require_references()
      private$require_latest_collections()
      private$platform("github")
      generation <- if (is.null(private$generation)) HuggingFaceCollectionManifest$new(private$config)$read() else
        private$generation
      if (is.null(generation)) stop("Geração Hugging Face completa ausente.", call. = FALSE)
      private$verify_generation(generation)
      private$stores$verify_integrity()
      invisible(TRUE)
    },
    verify_recorded_runs = function(run_ids, huggingface_generation = NULL) {
      private$config$require_references()
      private$require_latest_collections(require_no_incomplete_attempt = TRUE)
      if (!is.null(huggingface_generation)) {
        private$verify_recorded_generation(run_ids, huggingface_generation)
        private$stores$verify_integrity()
        return(invisible(TRUE))
      }
      if (!is.list(run_ids) || !all(c("github", "huggingface") %in% names(run_ids))) {
        stop("Registro da fonte oficial sem identificadores das duas plataformas.", call. = FALSE)
      }
      for (platform in c("github", "huggingface")) {
        private$verify_recorded_platform(platform, as.character(run_ids[[platform]]))
      }
      private$stores$verify_integrity()
      invisible(TRUE)
    },
    verify_recovery = function(platform, run_id) {
      store <- private$stores$for_platform(platform)
      unresolved <- store$query("SELECT COUNT(*) n FROM problems WHERE run_id=? AND resolved=0", list(run_id))$n[[1L]]
      private$check_recovery(store, run_id, unresolved)
      invisible(TRUE)
    }
  ),
  private = list(
    config = NULL, stores = NULL, generation = NULL,
    require_latest_collections = function(require_no_incomplete_attempt = FALSE) {
      catalog <- CollectionCatalog$new(private$config)
      for (platform in c("github", "huggingface")) {
        complete <- if (isTRUE(require_no_incomplete_attempt)) catalog$latest_attempt_complete(platform) else
          catalog$latest_collection_complete(platform)
        if (!complete) stop("A última tentativa não concluiu uma coleta completa para: ", platform, call. = FALSE)
      }
      if (is.null(catalog$latest("github")) || is.null(catalog$latest("huggingface"))) {
        stop("A análise exige uma geração GitHub e uma geração Hugging Face completas.", call. = FALSE)
      }
      invisible(TRUE)
    },
    platform = function(platform) {
      store <- private$stores$for_platform(platform)
      runs <- store$query("SELECT * FROM runs WHERE platform=? AND pilot=0 ORDER BY rowid DESC LIMIT 1",
                                  list(platform))
      if (nrow(runs) != 1L) stop("Coleta científica ausente: ", platform, call. = FALSE)
      private$verify_protocol(runs, platform)
      if (!identical(runs$status[[1L]], "completed")) stop("A última tentativa não concluiu uma coleta completa para: ", platform, call. = FALSE)
      private$verify_responses(store, runs$run_id)
    },
    verify_protocol = function(runs, platform) {
      expected <- list(status = "completed", cutoff = private$config$settings$protocol$cutoff,
        version = private$config$settings$protocol$version, config_hash = private$config$fingerprint)
      actual <- as.list(runs[1L, names(expected), drop = FALSE])
      if (!identical(actual, expected)) {
        stop("Coleta incompleta ou incompatível: ", platform)
      }
    },
    verify_generation = function(generation) {
      types <- c("model", "dataset", "space", "kernel")
      if (!is.list(generation$types) || !setequal(names(generation$types), types)) {
        stop("É necessária uma geração HF completa com os quatro tipos.", call. = FALSE)
      }
      manifest <- HuggingFaceCollectionManifest$new(private$config)
      for (type in types) private$verify_generation_type(manifest, generation, type)
      invisible(TRUE)
    },
    verify_generation_type = function(manifest, generation, type) {
      record <- generation$types[[type]]
      verified <- manifest$type_record(type, record$path)
      fields <- c("path", "run_id", "status", "version", "config_hash", "cutoff", "sha256")
      if (any(!vapply(fields, function(field) identical(as.character(verified[[field]]),
          as.character(record[[field]])), logical(1)))) stop("Registro de geração divergente: ", type, call. = FALSE)
      run_id <- as.character(record$run_id)
      rows <- private$stores$huggingface_type_runs(type)
      rows <- rows[rows$run_id == run_id, , drop = FALSE]
      expected <- c(status = "completed", version = private$config$settings$protocol$version,
        cutoff = private$config$settings$protocol$cutoff, type = type)
      compatible <- nrow(rows) == 1L && manifest$run_compatible(type, rows)
      if (!compatible || !identical(as.list(rows[1L, names(expected), drop = FALSE]), as.list(expected))) {
        stop("Snapshot agregado incompleto ou incompatível: ", type, call. = FALSE)
      }
      invisible(TRUE)
    },
    verify_recorded_generation = function(run_ids, generation) {
      if (!private$valid_recorded_ids(run_ids)) stop("Registro oficial sem os quatro identificadores Hugging Face.", call. = FALSE)
      private$verify_recorded_platform("github", as.character(run_ids$github))
      manifest <- HuggingFaceCollectionManifest$new(private$config)
      for (type in c("model", "dataset", "space", "kernel")) private$verify_recorded_type(
        manifest, run_ids, generation, type)
      invisible(TRUE)
    },
    valid_recorded_ids = function(run_ids) is.list(run_ids) && !is.null(run_ids$github) &&
      is.list(run_ids$huggingface) && setequal(names(run_ids$huggingface),
        c("model", "dataset", "space", "kernel")),
    verify_recorded_type = function(manifest, run_ids, generation, type) {
      record <- generation$types[[type]]
      verified <- manifest$type_record(type, record$path)
      fields <- c("path", "run_id", "status", "version", "config_hash", "cutoff", "sha256")
      matches <- all(vapply(fields, function(field) identical(as.character(verified[[field]]),
        as.character(record[[field]])), logical(1)))
      matches <- matches && identical(as.character(run_ids$huggingface[[type]]), as.character(record$run_id))
      if (!matches) stop("Registro oficial divergente para o tipo Hugging Face: ", type, call. = FALSE)
      snapshot_id <- as.character(record$run_id)
      rows <- private$stores$huggingface_type_runs(type)
      rows <- rows[rows$run_id == snapshot_id & rows$status == "completed", , drop = FALSE]
      if (nrow(rows) != 1L) stop("Snapshot oficial sem o tipo Hugging Face: ", type, call. = FALSE)
      invisible(TRUE)
    },
    verify_responses = function(store, run_id) {
      responses <- store$query("SELECT DISTINCT path,sha256 FROM responses WHERE run_id=?", list(run_id))
      for (index in seq_len(nrow(responses))) {
        path <- private$config$path(responses$path[[index]])
        if (!file.exists(path)) stop("Evidência bruta ausente: ", path)
        hash <- digest::digest(file = path, algo = "sha256", serialize = FALSE)
        if (hash != responses$sha256[[index]]) stop("Evidência bruta alterada: ", path)
      }
    },
    verify_recorded_platform = function(platform, run_id) {
      store <- private$stores$for_platform(platform)
      runs <- store$query("SELECT * FROM runs WHERE run_id=? AND platform=? AND pilot=0", list(run_id, platform))
      if (nrow(runs) != 1L) stop("Snapshot oficial sem execução integral registrada: ", platform, call. = FALSE)
      private$verify_protocol(runs, platform)
      private$verify_responses(store, run_id)
    },
    check_recovery = function(store, run_id, unresolved) {
      summary <- store$recovery_summary(run_id)
      if (nrow(summary) == 0L) return(invisible(TRUE))
      if (nrow(summary) != 1L || !private$recovery_metrics_valid(store, run_id, summary, unresolved)) {
        stop("Resumo da recuperação não corresponde às pendências registradas.", call. = FALSE)
      }
      invisible(TRUE)
    },
    recovery_metrics_valid = function(store, run_id, summary, unresolved) {
      pending <- store$recovery_item_count(run_id)
      final <- as.integer(summary$final_pending[[1L]])
      diagnostics <- as.integer(summary$final_diagnostics[[1L]])
      all(c(is.finite(final), final >= 0L, final == pending, is.finite(diagnostics),
        diagnostics >= 0L, diagnostics == unresolved))
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
