SiteDataSource <- R6::R6Class("SiteDataSource",
  public = list(
    initialize = function(config) {
      private$config <- config
      private$tools <- ProtocolTools$new()
      private$marker <- config$path("site/collection-source.json")
      private$pilot_summary_path <- config$path("site/pilot-summary.json")
    },
    select = function() {
      state <- private$read_state()
      if (!isTRUE(state$official_locked)) {
        if (!identical(state$source, "pilot")) stop("Fonte do site inválida: esperava piloto antes da transição oficial.", call. = FALSE)
        if (!file.exists(private$pilot_summary_path)) {
          stop("Resumo do piloto ausente; o site não pode escolher dados por data nem usar uma fonte parcial.", call. = FALSE)
        }
        summary <- private$read_json(private$pilot_summary_path, "Resumo do piloto")
        private$validate_pilot(summary)
        return(list(source = "pilot", summary = summary, state = state))
      }
      if (!identical(state$source, "official") || !is.list(state$official)) {
        stop("Registro da fonte oficial inválido; geração interrompida sem retorno ao piloto.", call. = FALSE)
      }
      record <- state$official
      if (!is.list(record$snapshots) || !all(c("github", "huggingface") %in% names(record$snapshots))) {
        stop("A fonte oficial foi travada em formato de banco único; os dois bancos oficiais são necessários. O site não retornará ao piloto.", call. = FALSE)
      }
      paths <- lapply(c("github", "huggingface"), function(platform) {
        item <- record$snapshots[[platform]]
        snapshot <- private$config$path(private$tools$scalar(item$path))
        if (!dir.exists(snapshot)) {
          stop("Fonte oficial já travada, mas o snapshot de ", platform,
            " está indisponível. O site não retornará ao piloto.", call. = FALSE)
        }
        hash <- private$data_hash(snapshot)
        if (!identical(hash, private$tools$scalar(item$sha256))) {
          stop("Snapshot oficial de ", platform,
            " alterado ou corrompido; geração interrompida sem retorno ao piloto.", call. = FALSE)
        }
        snapshot
      })
      names(paths) <- c("github", "huggingface")
      stores <- PlatformStores$new(lapply(paths, AuditStore$new, config = private$config, readonly = TRUE))
      on.exit(stores$close(), add = TRUE)
      tryCatch(AnalysisGate$new(private$config, stores)$verify_recorded_runs(record$run_ids,
        record$huggingface_generation), error = function(error) {
        stop("Snapshot oficial indisponível ou inválido; geração interrompida sem retorno ao piloto: ",
          conditionMessage(error), call. = FALSE)
      })
      list(source = "official", paths = paths, record = record, state = state)
    },
    update_pilot = function(summary) {
      if (!file.exists(private$marker)) return(FALSE)
      state <- private$read_state()
      if (isTRUE(state$official_locked)) return(FALSE)
      private$validate_pilot(summary)
      private$write_json(private$pilot_summary_path, summary)
      TRUE
    },
    pilot_summary = function(store) {
      coverage <- private$coverage(store)
      runs <- store$query(paste("SELECT run_id,platform,status,cutoff,version,config_hash,started,finished",
        "FROM runs WHERE pilot=1 ORDER BY rowid"))
      if (!private$valid_pilot_runs(runs)) stop("Não há um piloto concluído das duas plataformas para resumir.", call. = FALSE)
      by_platform <- split(runs, runs$platform)
      run_ids <- lapply(c("github", "huggingface"), function(platform) {
        data <- by_platform[[platform]]
        if (is.null(data) || !nrow(data)) return("")
        data$run_id[[nrow(data)]]
      })
      names(run_ids) <- c("github", "huggingface")
      list(schema_version = 1L, source = "pilot", scope = "limited_pilot_not_scientific_population",
        protocol = list(version = as.character(runs$version[[1L]]), cutoff = as.character(runs$cutoff[[1L]]),
          config_hash = as.character(runs$config_hash[[1L]])),
        collected = list(started = min(runs$started), finished = max(runs$finished)),
        run_ids = run_ids, limits = private$config$settings$pilot, coverage = coverage,
        spaces_included = private$spaces_included(runs), kernels_included = private$kernels_included(runs))
    },
    lock_official = function(database_paths, complete_run = FALSE, huggingface_generation = NULL) {
      if (!isTRUE(complete_run)) stop("Apenas uma análise após as duas coletas pode travar a fonte oficial.", call. = FALSE)
      private$require_latest_attempts()
      database_paths <- private$validate_database_paths(database_paths)
      stores <- private$open_official_stores(database_paths)
      on.exit(stores$close(), add = TRUE)
      AnalysisGate$new(private$config, stores, huggingface_generation)$verify()
      latest <- private$latest_official_runs(stores)
      info <- private$official_info(database_paths, stores, latest, huggingface_generation)
      state <- private$save_official_state(info)
      invisible(list(locked = TRUE, state = state))
    }
  ),
  private = list(
    config = NULL, tools = NULL, marker = NULL, pilot_summary_path = NULL,
    require_latest_attempts = function() {
      catalog <- CollectionCatalog$new(private$config)
      for (platform in c("github", "huggingface")) {
        if (!catalog$latest_attempt_complete(platform)) stop("A última tentativa não está completa: ", platform, call. = FALSE)
      }
      invisible(TRUE)
    },
    read_json = function(path, label) tryCatch(private$tools$decode(paste(readLines(path, warn = FALSE), collapse = "\n")),
      error = function(error) stop(label, " inválido: ", conditionMessage(error), call. = FALSE)),
    validate_database_paths = function(database_paths) {
      platforms <- c("github", "huggingface")
      if (!is.list(database_paths) || !all(platforms %in% names(database_paths))) {
        stop("São necessários os bancos oficiais de GitHub e Hugging Face.", call. = FALSE)
      }
      database_paths <- database_paths[platforms]
      for (platform in platforms) {
        if (length(database_paths[[platform]]) != 1L || !dir.exists(database_paths[[platform]])) {
          stop("Banco da coleta oficial ausente: ", platform, call. = FALSE)
        }
      }
      database_paths
    },
    open_official_stores = function(database_paths) {
      PlatformStores$new(lapply(database_paths, AuditStore$new, config = private$config, readonly = TRUE))
    },
    latest_official_runs = function(stores) {
      platforms <- c("github", "huggingface")
      runs <- lapply(platforms, private$latest_official_run, stores = stores)
      names(runs) <- platforms
      runs
    },
    latest_official_run = function(platform, stores) {
      store <- stores$for_platform(platform)
      rows <- store$query(paste("SELECT run_id,platform,status,pilot,cutoff,version,config_hash,started,finished",
        "FROM runs WHERE pilot=0 AND platform=? ORDER BY rowid DESC LIMIT 1"), list(platform))
      if (nrow(rows) != 1L) stop("Coleta oficial ausente: ", platform, call. = FALSE)
      rows
    },
    official_info = function(database_paths, stores, latest, huggingface_generation = NULL) {
      run_ids <- private$official_run_ids(latest, huggingface_generation)
      snapshots <- lapply(names(database_paths), private$snapshot_metadata,
        database_paths = database_paths, run_ids = run_ids)
      names(snapshots) <- names(database_paths)
      list(snapshots = snapshots, saved_at = private$tools$now(),
        config_hash = as.character(latest$github$config_hash[[1L]]),
        protocol_version = as.character(latest$github$version[[1L]]),
        cutoff = as.character(latest$github$cutoff[[1L]]), run_ids = run_ids,
        huggingface_generation = huggingface_generation,
        coverage = private$coverage(stores))
    },
    official_run_ids = function(latest, generation) {
      if (is.null(generation)) return(lapply(latest, function(rows) rows$run_id[[1L]]) |>
        stats::setNames(c("github", "huggingface")))
      list(github = latest$github$run_id[[1L]],
        huggingface = stats::setNames(lapply(generation$types, function(item) item$run_id), names(generation$types)))
    },
    snapshot_metadata = function(platform, database_paths, run_ids) {
      path <- database_paths[[platform]]
      list(path = private$relative_path(path), sha256 = private$data_hash(path), run_ids = run_ids[[platform]])
    },
    relative_path = function(path) {
      absolute <- normalizePath(path, mustWork = TRUE)
      root <- paste0(normalizePath(private$config$root, mustWork = TRUE), "/")
      if (!startsWith(absolute, root)) stop("Fonte Parquet fora do projeto.", call. = FALSE)
      substring(absolute, nchar(root) + 1L)
    },
    data_hash = function(path) {
      files <- list.files(path, pattern = "^(part-[0-9]+\\.parquet|manifest\\.json|parquet-snapshot\\.json)$",
        recursive = TRUE, full.names = TRUE)
      files <- sort(files, method = "radix")
      relative <- substring(files, nchar(path) + 2L)
      hashes <- vapply(files, function(file) digest::digest(file = file, algo = "sha256", serialize = FALSE), "")
      digest::digest(list(files = relative, hashes = hashes), algo = "sha256")
    },
    save_official_state = function(info) {
      previous <- private$previous_state()
      history <- previous$history
      if (!is.list(history)) history <- list()
      history[[length(history) + 1L]] <- info
      state <- list(schema_version = 2L, policy = "permanent_official_after_verified_full_collection",
        source = "official", official_locked = TRUE,
        locked_at = if (isTRUE(previous$official_locked)) previous$locked_at else info$saved_at,
        official = info, history = history)
      private$write_json(private$marker, state)
      state
    },
    previous_state = function() {
      if (file.exists(private$marker)) return(private$read_state())
      list(official_locked = FALSE, history = list())
    },
    read_state = function() {
      if (!file.exists(private$marker)) stop("Registro persistente da fonte do site ausente: ", private$marker, call. = FALSE)
      state <- private$read_json(private$marker, "Registro persistente da fonte")
      private$validate_state(state)
      state
    },
    validate_state = function(state) {
      if (!private$valid_state_schema(state)) private$reject_invalid_state(state)
      if (identical(state$source, "pilot") && private$has_official_history(state)) {
        stop("O registro já contém uma transição oficial; retorno ao piloto é proibido.", call. = FALSE)
      }
      if (isTRUE(state$official_locked) != identical(state$source, "official")) {
        stop("Registro persistente da transição oficial inconsistente.", call. = FALSE)
      }
      invisible(TRUE)
    },
    reject_invalid_state = function(state) {
      if (is.list(state) && identical(state$source, "official") && isTRUE(state$official_locked) &&
          identical(as.integer(state$schema_version), 1L)) {
        stop("A fonte oficial está registrada no formato antigo de banco único. Os dois bancos precisam ser analisados novamente; o site não retornará ao piloto.", call. = FALSE)
      }
      stop("Registro persistente da fonte do site inválido.", call. = FALSE)
    },
    valid_state_schema = function(state) {
      is.list(state) && private$valid_state_version(state) &&
        private$valid_state_policy(state) && private$valid_state_source(state)
    },
    valid_state_version = function(state) {
      expected <- if (identical(state$source, "official")) 2L else 1L
      identical(as.integer(state$schema_version), expected)
    },
    valid_state_policy = function(state) identical(state$policy, "permanent_official_after_verified_full_collection"),
    valid_state_source = function(state) {
      state$source %in% c("pilot", "official") && is.logical(state$official_locked) && length(state$official_locked) == 1L
    },
    validate_pilot = function(summary) {
      if (!private$valid_pilot_summary(summary)) {
        stop("Resumo do piloto incompleto ou incompatível; site não será gerado.", call. = FALSE)
      }
      invisible(TRUE)
    },
    valid_pilot_summary = function(summary) {
      is.list(summary) && private$valid_pilot_identity(summary) &&
        private$valid_pilot_provenance(summary) && private$valid_pilot_coverage(summary)
    },
    valid_pilot_identity = function(summary) {
      identical(as.integer(summary$schema_version), 1L) &&
        identical(summary$source, "pilot") &&
        identical(summary$scope, "limited_pilot_not_scientific_population")
    },
    valid_pilot_provenance = function(summary) {
      is.list(summary$collected) && private$valid_pilot_run_ids(summary) &&
        private$valid_pilot_protocol(summary) && private$valid_pilot_limits(summary)
    },
    valid_pilot_run_ids = function(summary) {
      is.list(summary$run_ids) && all(c("github", "huggingface") %in% names(summary$run_ids)) &&
        all(nzchar(unlist(summary$run_ids[c("github", "huggingface")], use.names = FALSE)))
    },
    valid_pilot_protocol = function(summary) {
      is.list(summary$protocol) && all(c("version", "cutoff", "config_hash") %in% names(summary$protocol))
    },
    valid_pilot_limits = function(summary) {
      is.list(summary$limits) && is.logical(summary$spaces_included) && length(summary$spaces_included) == 1L
    },
    valid_pilot_coverage = function(summary) {
      is.list(summary$coverage) &&
        all(c("catalogued", "eligible", "legal_discussions", "github", "huggingface") %in% names(summary$coverage)) &&
        is.list(summary$coverage$huggingface) &&
        all(c("models", "datasets", "spaces") %in% names(summary$coverage$huggingface))
    },
    spaces_included = function(runs) {
      versions <- tryCatch(base::package_version(runs$version), error = function(error) NULL)
      !is.null(versions) && length(versions) == nrow(runs) &&
        all(versions >= base::package_version("1.2.0"))
    },
    kernels_included = function(runs) {
      versions <- tryCatch(base::package_version(runs$version), error = function(error) NULL)
      !is.null(versions) && length(versions) == nrow(runs) &&
        all(versions >= base::package_version("1.3.0"))
    },
    valid_pilot_runs = function(runs) {
      nrow(runs) > 0L && private$pilot_runs_completed(runs) &&
        private$pilot_platforms_complete(runs) && private$pilot_protocol_consistent(runs)
    },
    pilot_runs_completed = function(runs) !any(runs$status != "completed"),
    pilot_platforms_complete = function(runs) setequal(unique(runs$platform), c("github", "huggingface")),
    pilot_protocol_consistent = function(runs) {
      length(unique(runs$version)) == 1L && length(unique(runs$cutoff)) == 1L &&
        length(unique(runs$config_hash)) == 1L
    },
    has_official_history = function(state) {
      if (!is.list(state$history) || !length(state$history)) return(FALSE)
      any(vapply(state$history, function(item) is.list(item) &&
        is.list(item$run_ids) && (!is.null(item$snapshots) ||
          (!is.null(item$snapshot_path) && !is.null(item$sha256))), logical(1)))
    },
    write_json = function(path, value) {
      dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
      temporary <- tempfile(".site-source-", dirname(path))
      on.exit(unlink(temporary), add = TRUE)
      writeLines(private$tools$json(value), temporary, useBytes = TRUE)
      if (!file.rename(temporary, path)) stop("Falha ao atualizar o registro de fonte: ", path, call. = FALSE)
      invisible(path)
    },
    coverage = function(store) {
      counts <- store$counts()
      total <- function(table, platform, type = NULL) {
        rows <- table[table$platform == platform, , drop = FALSE]
        if (!is.null(type)) rows <- rows[rows$repo_type == type, , drop = FALSE]
        as.integer(sum(rows$n))
      }
      hf_type <- function(type) list(catalogued = total(counts$catalogued, "huggingface", type),
        eligible = total(counts$eligible, "huggingface", type),
        repositories_with_evidence = total(counts$repositories_with_evidence, "huggingface", type),
        legal_discussions = total(counts$legal_discussions, "huggingface", type))
      list(catalogued = as.integer(sum(counts$catalogued$n)),
        eligible = as.integer(sum(counts$eligible$n)),
        repositories_with_evidence = as.integer(sum(counts$repositories_with_evidence$n)),
        legal_discussions = as.integer(sum(counts$legal_discussions$n)),
        github = list(catalogued = total(counts$catalogued, "github"),
          eligible = total(counts$eligible, "github"),
          repositories_with_evidence = total(counts$repositories_with_evidence, "github"),
          legal_discussions = total(counts$legal_discussions, "github")),
        huggingface = list(catalogued = total(counts$catalogued, "huggingface"),
          eligible = total(counts$eligible, "huggingface"),
          repositories_with_evidence = total(counts$repositories_with_evidence, "huggingface"),
          legal_discussions = total(counts$legal_discussions, "huggingface"),
          models = hf_type("model"), datasets = hf_type("dataset"), spaces = hf_type("space"),
          kernels = hf_type("kernel")))
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
