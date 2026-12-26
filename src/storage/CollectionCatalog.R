CollectionCatalog <- R6::R6Class("CollectionCatalog",
  public = list(
    initialize = function(config) {
      private$config <- config
      private$tools <- ProtocolTools$new()
      private$root <- config$path(config$settings$paths$parquet)
      private$path <- config$path(config$settings$paths$catalog)
    },
    read = function() {
      if (!file.exists(private$path)) return(private$empty_catalog())
      value <- private$tools$decode(paste(readLines(private$path, warn = FALSE), collapse = "\n"))
      private$validate_catalog(value)
      value
    },
    begin = function(platform, mode = c("full", "type", "pilot"), type = NULL) {
      mode <- match.arg(mode)
      private$validate_scope(platform, mode, type)
      private$begin_attempt(self$read(), platform, mode, type)
    },
    record_scope = function(platform, attempt_id, type = NULL, license, status) {
      catalog <- self$read()
      attempt <- private$attempt(catalog, platform, attempt_id)
      license <- as.character(license)
      type <- if (is.null(type)) "__shared__" else as.character(type)
      key <- private$scope_key(type, license)
      scope <- list(type = type, license = license, status = as.character(status))
      attempt$scopes <- private$replace_scope(attempt$scopes, key, scope)
      catalog$platforms[[platform]]$attempt <- attempt
      private$write_atomic(catalog, platform)
      invisible(scope)
    },
    register_type_path = function(platform, attempt_id, type, path) {
      if (platform != "huggingface" || !type %in% private$types) stop("Tipo Hugging Face inválido.", call. = FALSE)
      catalog <- self$read()
      attempt <- private$attempt(catalog, platform, attempt_id)
      expected <- file.path(private$absolute(attempt$target_path), private$type_folder(type))
      attempt$type_paths[[type]] <- private$relative(expected)
      catalog$platforms[[platform]]$attempt <- attempt
      private$write_atomic(catalog, platform)
      invisible(path)
    },
    mark_attempt = function(platform, attempt_id, status) {
      if (!status %in% c("running", "partial", "failed", "completed")) stop("Status de tentativa inválido.", call. = FALSE)
      catalog <- self$read()
      attempt <- private$attempt(catalog, platform, attempt_id)
      attempt$status <- status
      if (identical(status, "failed") && !is.null(attempt$staging_path)) {
        staging <- private$absolute(attempt$staging_path)
        failed <- paste0(staging, "-failed")
        if (!dir.exists(staging) && dir.exists(failed)) attempt$staging_path <- private$relative(failed)
      }
      catalog$platforms[[platform]]$attempt <- attempt
      private$write_atomic(catalog, platform)
      invisible(status)
    },
    activate = function(platform, attempt_id) {
      catalog <- self$read()
      attempt <- private$attempt(catalog, platform, attempt_id)
      record <- catalog$platforms[[platform]]
      private$validate_activation(platform, attempt)
      promoted <- private$promote_attempt(platform, attempt, record)
      updated <- private$merge_promoted_types(platform, attempt, record, promoted)
      outcome <- private$activation_outcome(platform, updated$attempt, updated$record, promoted)
      private$save_activation(catalog, platform, outcome$attempt, outcome$record,
        outcome$latest, outcome$complete)
      outcome$latest
    },
    latest = function(platform) {
      if (!platform %in% names(private$empty_catalog()$platforms)) stop("Plataforma inválida.", call. = FALSE)
      self$read()$platforms[[platform]]$latest
    },
    previous = function(platform) self$read()$platforms[[platform]]$previous,
    latest_attempt_complete = function(platform) {
      record <- self$read()$platforms[[platform]]
      is.null(record$attempt) && !is.null(record$latest) && identical(record$latest$status, "completed")
    },
    latest_collection_complete = function(platform) {
      record <- self$read()$platforms[[platform]]
      !is.null(record$latest) && identical(record$latest$status, "completed")
    },
    resolve_path = function(relative) private$absolute(relative)
  ),
  private = list(
    config = NULL, tools = NULL, root = NULL, path = NULL,
    platforms = c("github", "huggingface", "pilot"),
    types = c("model", "dataset", "space", "kernel"),
    empty_catalog = function() list(schema_version = 1L, platforms = stats::setNames(
      lapply(c("github", "huggingface", "pilot"), function(platform) list(latest = NULL,
      previous = NULL, attempt = NULL, types = list())), c("github", "huggingface", "pilot"))),
    validate_catalog = function(value) {
      if (!is.list(value) || !identical(as.integer(value$schema_version), 1L) ||
          !is.list(value$platforms) || !setequal(names(value$platforms), private$platforms)) {
        stop("Catálogo de coletas inválido.", call. = FALSE)
      }
      invisible(TRUE)
    },
    validate_scope = function(platform, mode, type) {
      if (!private$valid_scope(platform, mode, type)) {
        stop("Plataforma, modalidade ou tipo incompatível no catálogo.", call. = FALSE)
      }
      invisible(TRUE)
    },
    begin_attempt = function(catalog, platform, mode, type) {
      record <- catalog$platforms[[platform]]
      if (private$resume_hf_attempt_required(platform, record$attempt)) {
        return(private$resume_hf_attempt(catalog, record, mode, type))
      }
      private$remove_attempt_directory(record$attempt, record)
      if (platform == "pilot") record <- private$prepare_pilot_attempt(record)
      private$create_attempt(catalog, record, platform, mode, type)
    },
    prepare_pilot_attempt = function(record) {
      record$latest <- NULL
      record$previous <- NULL
      private$clear_pilot_data(private$config$path(private$config$settings$paths$pilot_database))
      record
    },
    create_attempt = function(catalog, record, platform, mode, type) {
      id <- private$new_id(platform, type)
      paths <- private$attempt_paths(platform, mode, id, type)
      dir.create(paths$staging, recursive = TRUE, showWarnings = FALSE)
      if (mode == "type" && dir.exists(paths$target)) private$prepare_type_attempt(paths)
      scopes <- if (mode == "type" && !is.null(record$types[[type]])) record$types[[type]]$scopes else list()
      type_paths <- if (mode == "type") lapply(record$types, `[[`, "path") else list()
      record$attempt <- private$attempt_record(id, paths, mode, type, scopes, type_paths)
      catalog$platforms[[platform]] <- record
      private$write_atomic(catalog, platform)
      if (platform == "pilot") private$clear_pilot_artifacts()
      list(id = id, staging_path = paths$staging, target_path = paths$target,
        type_path = paths$type_path, target_type_path = paths$target_type_path, mode = mode, type = type)
    },
    prepare_type_attempt = function(paths) {
      private$clone_tree(paths$target, paths$staging)
      if (dir.exists(paths$type_path) && unlink(paths$type_path, recursive = TRUE) != 0L) {
        stop("Não foi possível preparar o tipo para uma nova coleta.", call. = FALSE)
      }
      invisible(TRUE)
    },
    attempt_record = function(id, paths, mode, type, scopes, type_paths) {
      list(id = id, mode = mode, type = type, status = "running", started = private$tools$now(),
        staging_path = private$relative(paths$staging), target_path = private$relative(paths$target),
        type_path = if (is.null(paths$type_path)) NULL else private$relative(paths$type_path),
        target_type_path = if (is.null(paths$target_type_path)) NULL else private$relative(paths$target_type_path),
        scopes = scopes, type_paths = type_paths)
    },
    clear_pilot_artifacts = function() {
      private$remove_pilot_raw()
      private$remove_pilot_summaries()
      invisible(TRUE)
    },
    valid_scope = function(platform, mode, type) {
      if (length(platform) != 1L || !platform %in% private$platforms) return(FALSE)
      switch(platform, pilot = mode == "pilot" && is.null(type),
        github = mode == "full" && is.null(type),
        huggingface = mode == "full" && is.null(type) || private$valid_huggingface_type(mode, type), FALSE)
    },
    valid_huggingface_type = function(mode, type) mode == "type" && length(type) == 1L &&
      type %in% private$types,
    incomplete_hf_attempt = function(attempt) !is.null(attempt) &&
      attempt$status %in% c("failed", "running"),
    resume_hf_attempt_required = function(platform, attempt) identical(platform, "huggingface") &&
      private$incomplete_hf_attempt(attempt),
    resume_hf_attempt = function(catalog, record, mode, type) {
      attempt <- record$attempt
      if (!identical(attempt$mode, mode) || !identical(attempt$type, type)) {
        command <- if (identical(attempt$mode, "type")) paste0("--huggingface-", attempt$type) else "--huggingface"
        stop("Há uma coleta Hugging Face incompleta. Retome com ", command,
          " para preservar os dados existentes.", call. = FALSE)
      }
      staging <- private$absolute(attempt$staging_path)
      if (!dir.exists(staging) && dir.exists(paste0(staging, "-failed"))) {
        staging <- paste0(staging, "-failed")
        attempt$staging_path <- private$relative(staging)
      }
      if (!dir.exists(staging)) stop("Staging da coleta incompleta não foi encontrado; o catálogo foi preservado.",
        call. = FALSE)
      attempt$status <- "running"
      record$attempt <- attempt
      catalog$platforms$huggingface <- record
      private$write_atomic(catalog, "huggingface")
      type_path <- if (identical(mode, "type")) private$absolute(attempt$type_path) else NULL
      target_type_path <- if (identical(mode, "type")) private$absolute(attempt$target_type_path) else NULL
      list(id = attempt$id, staging_path = staging, target_path = private$absolute(attempt$target_path),
        type_path = type_path, target_type_path = target_type_path, type_paths = attempt$type_paths,
        mode = mode, type = type)
    },
    new_id = function(platform, type) {
      label <- if (is.null(type)) platform else paste(platform, type, sep = "-")
      paste0(format(Sys.time(), "%Y%m%dT%H%M%OS6", tz = "UTC"), "-", label, "-", Sys.getpid(), "-",
        sample.int(999999L, 1L))
    },
    attempt_paths = function(platform, mode, id, type) {
      stage <- file.path(private$root, "staging", platform, id)
      target <- file.path(private$root, switch(platform, github = "github", huggingface = "huggingface", pilot = "pilot"))
      type_path <- if (platform == "huggingface" && mode == "type") file.path(stage, private$type_folder(type)) else NULL
      target_type_path <- if (mode == "type") file.path(target, private$type_folder(type)) else NULL
      list(staging = stage, target = target, type_path = type_path, target_type_path = target_type_path)
    },
    remove_attempt_directory = function(attempt, record) {
      if (is.null(attempt$staging_path)) return(invisible(TRUE))
      stage <- private$absolute(attempt$staging_path)
      private$remove_staging_paths(c(stage, paste0(stage, "-failed")))
      invisible(TRUE)
    },
    remove_staging_paths = function(paths) {
      for (path in paths) if (dir.exists(path) && unlink(path, recursive = TRUE) != 0L) {
        stop("Não foi possível remover staging incompleto: ", path, call. = FALSE)
      }
      invisible(TRUE)
    },
    validate_activation = function(platform, attempt) {
      if (!identical(attempt$status, "completed")) stop("A tentativa ainda não está concluída.", call. = FALSE)
      if (!private$complete_matrix(platform, attempt)) stop("A coleta não concluiu todos os escopos exigidos.", call. = FALSE)
      invisible(TRUE)
    },
    merge_promoted_types = function(platform, attempt, record, promoted) {
      if (platform != "huggingface") return(list(attempt = attempt, record = record))
      if (identical(attempt$mode, "type")) {
        for (type in names(record$types)) {
          if (!is.null(promoted$type_paths[[type]])) record$types[[type]]$path <- promoted$type_paths[[type]]
        }
        record$types[[attempt$type]] <- list(path = promoted$type_paths[[attempt$type]], scopes = attempt$scopes)
        attempt$type_paths <- promoted$type_paths
      } else {
        record$types <- lapply(private$types, function(type) list(path = promoted$type_paths[[type]],
          scopes = Filter(function(item) identical(item$type, type), attempt$scopes)))
        names(record$types) <- private$types
      }
      list(attempt = attempt, record = record)
    },
    activation_outcome = function(platform, attempt, record, promoted) {
      complete <- platform != "huggingface" || private$complete_type_set(record$types)
      latest <- NULL
      if (complete) {
        scopes <- if (platform == "huggingface") unlist(lapply(record$types, `[[`, "scopes"), recursive = FALSE) else attempt$scopes
        latest <- list(id = attempt$id, status = "completed", activated = private$tools$now(),
          path = promoted$root, type_paths = if (platform == "huggingface") lapply(record$types, `[[`, "path") else list(),
          scopes = scopes)
        if (!is.null(promoted$previous)) record$previous <- promoted$previous
        record$latest <- latest
      }
      if (platform == "huggingface" && !complete) attempt$status <- "partial" else attempt <- NULL
      list(attempt = attempt, record = record, latest = latest, complete = complete)
    },
    save_activation = function(catalog, platform, attempt, record, latest, complete) {
      record$attempt <- if (platform == "huggingface" && !complete) attempt else NULL
      catalog$platforms[[platform]] <- record
      private$write_atomic(catalog, platform)
      private$remove_unreferenced(catalog, platform)
      invisible(latest)
    },
    promote_attempt = function(platform, attempt, record) {
      staging <- private$absolute(attempt$staging_path)
      target <- private$absolute(attempt$target_path)
      if (platform == "huggingface" && identical(attempt$mode, "type")) {
        return(private$promote_type_attempt(platform, attempt, target, record))
      }
      private$promote_generation(platform, attempt, staging, target, record)
    },
    promote_type_attempt = function(platform, attempt, target, record) {
      staged_type <- private$absolute(attempt$type_path)
      if (!dir.exists(staged_type)) stop("O diretório Parquet do tipo não foi encontrado.", call. = FALSE)
      private$promote_generation(platform, attempt, private$absolute(attempt$staging_path), target, record)
    },
    promote_generation = function(platform, attempt, staging, target, record) {
      replacement <- private$prepare_replacement(platform, target, record)
      private$install_generation(staging, target, replacement, platform)
      private$preserve_pilot_files(platform, replacement$discarded, target)
      type_paths <- private$promoted_type_paths(platform, attempt, target)
      private$validate_promoted_types(platform, attempt, type_paths)
      private$discard_replaced_generation(replacement$discarded)
      list(root = private$relative(target), type_paths = type_paths, previous = replacement$previous)
    },
    prepare_replacement = function(platform, target, record) {
      previous <- NULL
      discarded <- NULL
      if (dir.exists(target)) {
        if (platform != "pilot" && !is.null(record$latest)) {
          previous <- private$archive_current(platform, record$latest, target)
        } else {
          discarded <- tempfile(paste0(".replaced-", platform, "-"), dirname(target))
          if (!file.rename(target, discarded)) stop("Não foi possível substituir a coleta ativa.", call. = FALSE)
        }
      }
      list(previous = previous, discarded = discarded)
    },
    install_generation = function(staging, target, replacement, platform) {
      if (!dir.exists(staging)) return(invisible(TRUE))
      dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
      if (file.rename(staging, target)) return(invisible(TRUE))
      private$restore_replacement(target, replacement, platform)
      stop("Não foi possível ativar a geração de coleta; a coleta anterior foi restaurada.", call. = FALSE)
    },
    restore_replacement = function(target, replacement, platform) {
      if (!is.null(replacement$previous)) {
        archive_path <- private$absolute(replacement$previous$path)
        if (file.rename(archive_path, target) && platform == "huggingface") {
          private$rewrite_snapshot_sources(target, platform, target)
        }
      }
      if (!is.null(replacement$discarded)) file.rename(replacement$discarded, target)
      invisible(TRUE)
    },
    preserve_pilot_files = function(platform, discarded, target) {
      if (platform != "pilot" || is.null(discarded) || !dir.exists(discarded)) return(invisible(TRUE))
      tryCatch(private$preserve_root_files(discarded, target), error = function(error) {
        unlink(target, recursive = TRUE, force = TRUE)
        if (!file.rename(discarded, target)) {
          stop("Falha ao preservar arquivos anteriores do piloto: ", conditionMessage(error),
            "; a restauração da pasta antiga também falhou.", call. = FALSE)
        }
        stop("Falha ao preservar arquivos anteriores do piloto: ", conditionMessage(error), call. = FALSE)
      })
      invisible(TRUE)
    },
    promoted_type_paths = function(platform, attempt, target) {
      if (platform != "huggingface") return(attempt$type_paths)
      stats::setNames(lapply(private$types, function(type) {
        path <- file.path(target, private$type_folder(type))
        if (dir.exists(path)) private$relative(path) else NULL
      }), private$types)
    },
    validate_promoted_types = function(platform, attempt, type_paths) {
      if (platform != "huggingface" || !identical(attempt$mode, "full")) return(invisible(TRUE))
      present <- !vapply(type_paths, is.null, logical(1))
      if (sum(present) != length(private$types)) stop("A geração Hugging Face não contém as quatro pastas Parquet.", call. = FALSE)
      paths <- vapply(type_paths[present], private$absolute, "")
      if (any(!dir.exists(paths))) stop("A geração Hugging Face não contém as quatro pastas Parquet.", call. = FALSE)
      invisible(TRUE)
    },
    discard_replaced_generation = function(path) {
      if (!is.null(path) && dir.exists(path) && unlink(path, recursive = TRUE) != 0L) {
        stop("Não foi possível descartar a coleta substituída.", call. = FALSE)
      }
      invisible(TRUE)
    },
    type_folder = function(type) switch(as.character(type), model = "models", dataset = "datasets",
      space = "spaces", kernel = "kernels", stop("Tipo Hugging Face inválido.", call. = FALSE)),
    clone_tree = function(source, destination) {
      entries <- list.files(source, all.files = TRUE, no.. = TRUE, full.names = TRUE)
      dir.create(destination, recursive = TRUE, showWarnings = FALSE)
      for (entry in entries) {
        target <- file.path(destination, basename(entry))
        if (isTRUE(file.info(entry)$isdir)) {
          private$clone_tree(entry, target)
        } else {
          linked <- file.link(entry, target)
          if (!linked && !file.copy(entry, target, overwrite = FALSE, copy.mode = TRUE, copy.date = TRUE)) {
            stop("Não foi possível preparar a geração candidata: ", target, call. = FALSE)
          }
        }
      }
      invisible(destination)
    },
    archive_current = function(platform, latest, active_path) {
      destination <- file.path(private$config$path(private$config$settings$paths$archive),
        platform, as.character(latest$id))
      if (dir.exists(destination)) stop("O arquivo da geração anterior já existe; coleta ativa preservada.", call. = FALSE)
      dir.create(dirname(destination), recursive = TRUE, showWarnings = FALSE)
      if (!file.rename(active_path, destination)) stop("Não foi possível arquivar a coleta completa anterior.", call. = FALSE)
      archived_successfully <- FALSE
      on.exit(if (!archived_successfully && dir.exists(destination) && !dir.exists(active_path)) {
        file.rename(destination, active_path)
      }, add = TRUE)
      archived <- latest
      archived$path <- private$relative(destination)
      if (platform == "huggingface") {
        manifest_source <- private$config$path(file.path(private$config$settings$paths$huggingface_final,
          "collection-manifest.json"))
        manifest_destination <- file.path(destination, "collection-manifest.json")
        if (file.exists(manifest_source) && !file.copy(manifest_source, manifest_destination)) {
          stop("Não foi possível arquivar o manifesto Hugging Face anterior.", call. = FALSE)
        }
        archived$type_paths <- stats::setNames(lapply(private$types, function(type) {
          path <- file.path(destination, private$type_folder(type))
          if (dir.exists(path)) private$relative(path) else NULL
        }), private$types)
        private$rewrite_snapshot_sources(destination, platform, destination)
      }
      archived_successfully <- TRUE
      archived
    },
    rewrite_snapshot_sources = function(root, platform, source_root) {
      descriptor_path <- file.path(root, "parquet-snapshot.json")
      if (file.exists(descriptor_path) && platform == "huggingface") {
        descriptor <- private$tools$decode(paste(readLines(descriptor_path, warn = FALSE), collapse = "\n"))
        descriptor$sources <- stats::setNames(lapply(private$types, function(type) {
          private$relative(file.path(source_root, private$type_folder(type)))
        }), private$types)
        private$write_json_atomic(descriptor, descriptor_path, ".snapshot-")
      }
      manifest_path <- file.path(root, "collection-manifest.json")
      if (file.exists(manifest_path) && platform == "huggingface") {
        manifest <- private$tools$decode(paste(readLines(manifest_path, warn = FALSE), collapse = "\n"))
        for (type in private$types) if (!is.null(manifest$types[[type]])) {
          manifest$types[[type]]$path <- private$relative(file.path(source_root, private$type_folder(type)))
        }
        private$write_json_atomic(manifest, manifest_path, ".collection-")
      }
      invisible(TRUE)
    },
    write_json_atomic = function(value, path, prefix) {
      temporary <- tempfile(prefix, dirname(path))
      on.exit(unlink(temporary), add = TRUE)
      writeLines(private$tools$json(value), temporary, useBytes = TRUE)
      if (!file.rename(temporary, path)) stop("Não foi possível atualizar metadados da coleta: ", path, call. = FALSE)
      invisible(path)
    },
    remove_pilot_raw = function() {
      path <- normalizePath(private$config$path(file.path(private$config$settings$paths$raw, "pilot")),
        mustWork = FALSE)
      root <- paste0(normalizePath(private$config$root, mustWork = TRUE), "/")
      if (!startsWith(path, root) || basename(path) != "pilot") stop("Caminho de respostas brutas do piloto inválido.", call. = FALSE)
      if (dir.exists(path)) {
        entries <- list.files(path, all.files = TRUE, no.. = TRUE, full.names = TRUE)
        for (entry in entries) if (unlink(entry, recursive = TRUE) != 0L) {
          stop("Não foi possível limpar respostas brutas antigas do piloto.", call. = FALSE)
        }
      }
      if (!dir.exists(path) && !dir.create(path, recursive = TRUE, showWarnings = FALSE)) {
        stop("Não foi possível recriar a pasta de respostas brutas do piloto.", call. = FALSE)
      }
      invisible(TRUE)
    },
    clear_pilot_data = function(path) {
      path <- normalizePath(path, mustWork = FALSE)
      root <- paste0(normalizePath(private$config$root, mustWork = TRUE), "/")
      if (!startsWith(path, root) || basename(path) != "pilot") stop("Caminho do banco do piloto inválido.", call. = FALSE)
      if (!dir.exists(path)) return(invisible(TRUE))
      entries <- list.files(path, all.files = TRUE, no.. = TRUE, full.names = TRUE)
      managed_files <- c("summary.json", "collection-manifest.json", "parquet-snapshot.json")
      for (entry in entries) {
        managed <- isTRUE(file.info(entry)$isdir) || basename(entry) %in% managed_files
        if (managed && unlink(entry, recursive = TRUE) != 0L) {
          stop("Não foi possível limpar os dados Parquet anteriores do piloto: ", entry, call. = FALSE)
        }
      }
      invisible(TRUE)
    },
    preserve_root_files = function(source, destination) {
      files <- list.files(source, all.files = TRUE, no.. = TRUE, full.names = TRUE)
      files <- files[!vapply(files, function(path) isTRUE(file.info(path)$isdir), logical(1))]
      for (file in files) {
        target <- file.path(destination, basename(file))
        if (file.exists(target)) next
        linked <- file.link(file, target)
        if (!linked && !file.copy(file, target, copy.mode = TRUE, copy.date = TRUE)) {
          stop("Não foi possível preservar um arquivo anterior do piloto: ", basename(file), call. = FALSE)
        }
      }
      invisible(TRUE)
    },
    remove_pilot_summaries = function() {
      paths <- c(private$config$settings$paths$pilot_summary,
        "site/pilot-summary.json")
      root <- paste0(normalizePath(private$config$root, mustWork = TRUE), "/")
      for (relative in paths) {
        path <- normalizePath(private$config$path(relative), mustWork = FALSE)
        if (!startsWith(path, root)) stop("Caminho do resumo do piloto fora do projeto.", call. = FALSE)
        if (file.exists(path) && unlink(path) != 0L) stop("Não foi possível remover resumo de piloto antigo: ", path, call. = FALSE)
      }
      invisible(TRUE)
    },
    attempt = function(catalog, platform, attempt_id) {
      value <- catalog$platforms[[platform]]$attempt
      if (is.null(value) || !identical(as.character(value$id), as.character(attempt_id))) {
        stop("Tentativa ausente ou divergente no catálogo: ", platform, call. = FALSE)
      }
      value
    },
    scope_key = function(type, license) paste(type, license, sep = "\034"),
    replace_scope = function(scopes, key, value) {
      keys <- vapply(scopes, function(item) private$scope_key(item$type, item$license), "")
      if (key %in% keys) scopes[[match(key, keys)]] <- value else scopes[[length(scopes) + 1L]] <- value
      scopes
    },
    complete_matrix = function(platform, attempt) {
      if (platform == "pilot") return(identical(attempt$status, "completed"))
      expected <- private$expected_scopes(platform, attempt)
      actual <- vapply(attempt$scopes, function(item) paste(private$scope_key(item$type, item$license), item$status, sep = "\035"), "")
      all(vapply(expected, function(key) paste(key, "completed", sep = "\035") %in% actual, logical(1)))
    },
    expected_scopes = function(platform, attempt) {
      if (platform == "github") return(vapply(private$config$osi$licenses, function(item)
        private$scope_key("__shared__", item$id), ""))
      types <- if (identical(attempt$mode, "type")) attempt$type else private$types
      unlist(lapply(types, function(type) {
        licenses <- if (type == "space") "__all__" else vapply(private$config$osi$licenses, `[[`, "", "id")
        vapply(licenses, function(license) private$scope_key(type, license), "")
      }), use.names = FALSE)
    },
    complete_type_set = function(type_records) {
      if (!setequal(names(type_records), private$types)) return(FALSE)
      all(vapply(private$types, function(type) {
        record <- type_records[[type]]
        if (is.null(record$path) || !nzchar(record$path) || !dir.exists(private$absolute(record$path))) return(FALSE)
        expected <- private$expected_scopes("huggingface", list(mode = "type", type = type))
        actual <- vapply(record$scopes, function(item) paste(private$scope_key(item$type, item$license),
          item$status, sep = "\035"), "")
        all(vapply(expected, function(key) paste(key, "completed", sep = "\035") %in% actual, logical(1)))
      }, logical(1)))
    },
    remove_unreferenced = function(catalog, platform) {
      keep <- private$collection_references(catalog, platform)
      root <- file.path(private$config$path(private$config$settings$paths$archive), platform)
      if (!dir.exists(root)) return(invisible(TRUE))
      private$prune_direct_children(root, keep)
      invisible(TRUE)
    },
    collection_references = function(catalog, platform) {
      record <- catalog$platforms[[platform]]
      referenced <- unlist(lapply(c("latest", "previous"), function(key) {
        item <- record[[key]]
        if (is.null(item)) character() else c(item$path, unlist(item$type_paths, use.names = FALSE))
      }), use.names = FALSE)
      type_paths <- unlist(lapply(record$types, `[[`, "path"), use.names = FALSE)
      unique(c(referenced, type_paths))
    },
    prune_direct_children = function(parent, keep) {
      candidates <- list.dirs(parent, recursive = FALSE, full.names = TRUE)
      candidates <- candidates[!startsWith(basename(candidates), ".")]
      for (path in candidates) {
        relative <- private$relative(path)
        referenced <- relative %in% keep || any(startsWith(keep, paste0(relative, "/")))
        if (!referenced) unlink(path, recursive = TRUE)
      }
      invisible(TRUE)
    },
    relative = function(path) {
      absolute <- normalizePath(path, mustWork = FALSE)
      root <- paste0(normalizePath(private$config$root, mustWork = TRUE), "/")
      if (!startsWith(absolute, root)) stop("Caminho do catálogo fora do projeto.", call. = FALSE)
      substring(absolute, nchar(root) + 1L)
    },
    absolute = function(path) {
      path <- as.character(path)
      if (grepl("^/|(^|[/\\\\])\\.\\.([/\\\\]|$)", path)) stop("Caminho de catálogo inválido.", call. = FALSE)
      private$config$path(path)
    },
    with_write_lock = function(action) {
      dir.create(private$root, recursive = TRUE, showWarnings = FALSE)
      lock_path <- file.path(private$root, ".catalog-write-lock")
      started <- Sys.time()
      repeat {
        if (dir.create(lock_path, showWarnings = FALSE)) break
        elapsed <- as.numeric(difftime(Sys.time(), started, units = "secs"))
        if (elapsed >= 30) stop("Catálogo ocupado; verifique .catalog-write-lock antes de tentar novamente.",
                                call. = FALSE)
        Sys.sleep(0.05)
      }
      on.exit(unlink(lock_path, recursive = TRUE), add = TRUE)
      writeLines(as.character(Sys.getpid()), file.path(lock_path, "pid"))
      action()
    },
    write_atomic = function(value, platform) {
      if (length(platform) != 1L || !platform %in% private$platforms) {
        stop("Plataforma inválida para atualizar o catálogo.", call. = FALSE)
      }
      private$with_write_lock(function() {
        current <- self$read()
        for (other in setdiff(private$platforms, platform)) {
          value$platforms[[other]] <- current$platforms[[other]]
        }
        dir.create(dirname(private$path), recursive = TRUE, showWarnings = FALSE)
        temporary <- tempfile(".catalog-", dirname(private$path))
        on.exit(unlink(temporary), add = TRUE)
        writeLines(private$tools$json(value), temporary, useBytes = TRUE)
        if (!file.rename(temporary, private$path)) stop("Não foi possível gravar o catálogo de coletas.", call. = FALSE)
        invisible(private$path)
      })
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
