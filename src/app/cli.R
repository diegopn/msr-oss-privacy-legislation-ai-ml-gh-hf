ProjectApplication <- R6::R6Class("ProjectApplication",
  public = list(
    initialize = function(root, environment, http_factory = NULL, progress = NULL, started = NULL) {
      private$root <- root
      private$environment <- environment
      private$progress <- if (is.null(progress)) ConsoleProgress$new() else progress
      private$started <- started
      private$http_factory <- if (is.null(http_factory)) function(platform, config, store) {
        HttpClient$new(platform, config, store)
      } else http_factory
    },
    run = function(args) {
      options <- private$options(args)
      if (options$mode == "help") return(private$help())
      private$config <- ProjectConfig$new(private$root)
      private$begin(options$mode, options$type)
      completed <- FALSE
      on.exit(if (!completed) private$progress$finish("Execução interrompida"), add = TRUE)
      result <- private$execute(options)
      completed <- TRUE
      label <- if (private$site_failed) "Dados concluídos; geração do site falhou" else
        if (options$mode == "pilot") "Piloto concluído; resultados limitados ao piloto" else "Execução concluída"
      private$progress$finish(label)
      invisible(result)
    }
  ),
  private = list(
    root = NULL, environment = NULL, config = NULL, http_factory = NULL,
    progress = NULL, started = NULL, site_failed = FALSE,
    hf_dashboard_rows = function(types) {
      labels <- c(model = "Modelos", dataset = "Datasets", space = "Spaces", kernel = "Kernels")
      data.frame(id = types, label = unname(labels[types]), status = "Aguardando",
        detail = "", metrics = "", stringsAsFactors = FALSE)
    },
    hub_dashboard_rows = function() data.frame(id = c("github", "huggingface"),
      label = c("GitHub", "Hugging Face"), status = "Aguardando", detail = "", metrics = "",
      stringsAsFactors = FALSE),
    metric_total = function(counts, name, platform) {
      rows <- counts[[name]]
      sum(rows$n[rows$platform == platform])
    },
    collection_metric_summary = function(store, platform) {
      counts <- store$counts()
      paste("repositórios", private$metric_total(counts, "catalogued", platform),
        "· elegíveis", private$metric_total(counts, "eligible", platform),
        "· com menções", private$metric_total(counts, "repositories_with_evidence", platform))
    },
    begin = function(mode, type = NULL) {
      labels <- c(run = "Execução completa | GitHub + Hugging Face", pilot = "Piloto limitado | GitHub + Hugging Face",
        github = "Coleta GitHub", huggingface = "Coleta Hugging Face", huggingface_type = "Coleta Hugging Face por tipo",
        analyze = "Preparação dos dados e amostra")
      steps <- c(run = 7L, pilot = 2L, github = 1L, huggingface = 4L, huggingface_type = 1L, analyze = 2L)
      private$site_failed <- FALSE
      label <- if (mode == "huggingface_type") paste(labels[[mode]], type) else labels[[mode]]
      private$progress$begin(paste0(label, " | corte: ", private$config$settings$protocol$cutoff),
        steps[[mode]], private$started)
      private$progress$activity("Verificando configuração e referências")
    },
    execute = function(options) {
      platforms <- if (options$mode == "github") "github" else if (options$mode %in% c("huggingface", "huggingface_type")) {
        "huggingface"
      } else c("github", "huggingface")
      lock <- RunLock$new(private$root, platforms = platforms)
      on.exit(lock$release(), add = TRUE)
      if (options$mode == "analyze") return(private$analyze_data())
      private$collect(options)
    },
    options = function(args) {
      modes <- c("--pilot" = "pilot", "--run" = "run", "--github" = "github",
        "--huggingface" = "huggingface", "--analyze" = "analyze")
      types <- c("--huggingface-model" = "model", "--huggingface-dataset" = "dataset",
        "--huggingface-space" = "space", "--huggingface-kernel" = "kernel")
      if (!length(args)) return(list(mode = "help"))
      allowed <- c(names(modes), names(types), "--help", "-h")
      unknown <- args[!args %in% allowed]
      if (length(unknown)) stop("Opção inválida: ", unknown[[1L]])
      if (length(args) > 1L) stop("Selecione apenas uma modalidade por execução")
      if (args[[1L]] %in% c("--help", "-h")) return(list(mode = "help"))
      if (args[[1L]] %in% names(types)) return(list(mode = "huggingface_type", type = unname(types[[args[[1L]]]])))
      list(mode = unname(modes[[args[[1L]]]]))
    },
    help = function() {
      cat(paste(c("Projeto de discussões sobre legislação de privacidade em IA/ML",
        "Modalidades: --pilot | --run | --github | --huggingface | --huggingface-model | --huggingface-dataset | --huggingface-space | --huggingface-kernel | --analyze",
        "Ajuda: --help ou -h",
        "Sem argumentos: ajuda. Nunca inicia uma coleta por acidente.",
        "--github e --huggingface podem rodar ao mesmo tempo; cada coleta usa seus próprios bancos.",
        "--huggingface inicia uma geração nova; após uma interrupção, repetir o comando retoma a tentativa salva.",
        "Os comandos HF específicos coletam um tipo; repetir após falha retoma o staging preservado.",
        "--analyze exige GitHub concluído e os quatro bancos HF completos e compatíveis.",
        "--run coleta as duas plataformas, analisa e gera o site em uma única execução.",
        "O piloto usa um banco separado e não gera o site.",
        "Arquivos preenchidos de revisão são lidos de caminhos fixos em inputs/final/.",
        "O piloto substitui seus dados anteriores; coletas completas preservam histórico.",
        "Publicação é manual; nenhuma execução faz commit, push ou deploy."), collapse = "\n"), "\n")
    },
    collect = function(options) {
      if (options$mode == "pilot") return(private$collect_pilot())
      if (options$mode == "run") return(private$collect_complete())
      if (options$mode == "huggingface_type") return(private$collect_huggingface_type(options$type))
      if (options$mode == "huggingface") return(private$collect_huggingface_generation())
      private$collect_platform_only(options$mode)
    },
    collect_huggingface_type = function(type) {
      private$progress$set_dashboard("Hugging Face | por tipo", private$hf_dashboard_rows(type))
      catalog <- CollectionCatalog$new(private$config)
      attempt <- catalog$begin("huggingface", "type", type)
      succeeded <- FALSE
      on.exit(if (!succeeded) try(catalog$mark_attempt("huggingface", attempt$id, "failed"), silent = TRUE), add = TRUE)
      failed_path <- paste0(attempt$type_path, "-failed")
      resume <- dir.exists(failed_path)
      manager <- DatabaseManager$new(private$config, platform = "huggingface", type = type,
        target_path = attempt$type_path, staging_path = if (resume) failed_path else attempt$type_path,
        resume = resume)
      result <- private$collect_huggingface_bank(type, manager, catalog = catalog,
        attempt_id = attempt$id)
      catalog$mark_attempt("huggingface", attempt$id, "completed")
      latest <- catalog$activate("huggingface", attempt$id)
      if (is.null(latest)) {
        private$progress$event(paste("Coleta de", type,
          "concluída; a análise será liberada quando os quatro tipos estiverem completos."))
      } else {
        HuggingFaceCollectionManifest$new(private$config)$activate_generation(
          list(id = latest$id, types = latest$type_paths))
      }
      succeeded <- TRUE
      private$progress$event(paste("Dados Parquet da coleta Hugging Face", type, ":", result$path))
      invisible(result$path)
    },
    collect_huggingface_bank = function(type, manager, recover = TRUE, catalog = NULL,
                                        attempt_id = NULL) {
      store <- AuditStore$new(manager$staging, private$config, recover = recover)
      succeeded <- FALSE
      on.exit({
        try(store$close(), silent = TRUE)
        if (!succeeded) {
          manager$preserve_failure()
          if (!is.null(catalog)) try(catalog$mark_attempt("huggingface", attempt_id, "failed"), silent = TRUE)
        }
      }, add = TRUE)
      private$progress$stage(paste("Coleta Hugging Face:", type),
        function() private$collection_counts(store, "huggingface", type))
      http <- private$http_factory("huggingface", private$config, store)
      http$progress <- private$progress
      status <- HuggingFaceCollector$new(private$config, store, http)$run(type, resume = TRUE)
      CollectionJournal$new(private$config)$record("huggingface", store$run_id, status, private$config)
      if (status != "completed") stop("Coleta Hugging Face ", type,
        " parcial; banco ativo anterior preservado.", call. = FALSE)
      if (!is.null(catalog)) private$record_huggingface_scopes(catalog, attempt_id, store, type)
      store$close()
      manager$promote()
      if (!is.null(catalog)) catalog$register_type_path("huggingface", attempt_id, type, manager$target)
      succeeded <- TRUE
      list(path = manager$target, run_id = store$run_id)
    },
    collect_huggingface_generation = function() {
      private$config$require_references()
      catalog <- CollectionCatalog$new(private$config)
      attempt <- catalog$begin("huggingface", "full")
      types <- c("model", "dataset", "space", "kernel")
      private$progress$set_dashboard("Hugging Face | por tipo", private$hf_dashboard_rows(types))
      on.exit(if (!is.null(catalog$read()$platforms$huggingface$attempt)) {
        try(catalog$mark_attempt("huggingface", attempt$id, "failed"), silent = TRUE)
      }, add = TRUE)
      for (type in types) {
        if (!is.null(attempt$type_paths[[type]])) next
        folder <- switch(type, model = "models", dataset = "datasets", space = "spaces", kernel = "kernels")
        stage <- file.path(attempt$staging_path, folder)
        failed_stage <- paste0(stage, "-failed")
        resume <- dir.exists(failed_stage)
        manager <- DatabaseManager$new(private$config, platform = "huggingface", type = type,
          target_path = stage, staging_path = if (resume) failed_stage else stage, resume = resume)
        private$collect_huggingface_bank(type, manager, recover = FALSE, catalog = catalog,
          attempt_id = attempt$id)
      }
      catalog$mark_attempt("huggingface", attempt$id, "completed")
      active <- catalog$activate("huggingface", attempt$id)
      manifest <- HuggingFaceCollectionManifest$new(private$config)$activate_generation(
        list(id = active$id, types = active$type_paths))
      private$progress$event(paste("Geração Hugging Face Parquet ativada:", manifest$generation))
      invisible(manifest)
    },
    collect_pilot = function() {
      private$progress$set_dashboard("Piloto | por hub", private$hub_dashboard_rows())
      catalog <- CollectionCatalog$new(private$config)
      attempt <- catalog$begin("pilot", "pilot")
      manager <- DatabaseManager$new(private$config, pilot = TRUE,
        target_path = attempt$staging_path, staging_path = attempt$staging_path)
      store <- AuditStore$new(manager$staging, private$config)
      succeeded <- FALSE
      on.exit({
        try(store$close(), silent = TRUE)
        if (!succeeded) {
          manager$preserve_failure()
          try(catalog$mark_attempt("pilot", attempt$id, "failed"), silent = TRUE)
        }
      }, add = TRUE)
      private$collect_platforms(c("github", "huggingface"), store, TRUE)
      private$pilot_report(store)
      store$close()
      manager$promote()
      catalog$mark_attempt("pilot", attempt$id, "completed")
      catalog$activate("pilot", attempt$id)
      succeeded <- TRUE
      private$progress$event(paste("Banco do piloto:", manager$target))
      invisible(manager$target)
    },
    collect_platform_only = function(platform) {
      catalog <- CollectionCatalog$new(private$config)
      attempt <- catalog$begin(platform, "full")
      manager <- DatabaseManager$new(private$config, platform = platform,
        target_path = attempt$staging_path, staging_path = attempt$staging_path)
      store <- AuditStore$new(manager$staging, private$config)
      succeeded <- FALSE
      on.exit({
        try(store$close(), silent = TRUE)
        if (!succeeded) {
          manager$preserve_failure()
          try(catalog$mark_attempt(platform, attempt$id, "failed"), silent = TRUE)
        }
      }, add = TRUE)
      status <- private$platform(platform, store, FALSE)
      for (license in private$config$osi$licenses) catalog$record_scope(platform, attempt$id,
        license = license$id, status = if (identical(status, "completed")) "completed" else "partial")
      store$close()
      manager$promote()
      catalog$mark_attempt(platform, attempt$id, "completed")
      catalog$activate(platform, attempt$id)
      succeeded <- TRUE
      private$progress$event(paste("Dados Parquet da coleta", platform, ":", manager$target))
      invisible(manager$target)
    },
    collect_complete = function() {
      private$config$require_references()
      private$collect_platform_only("github")
      generation <- private$collect_huggingface_generation()
      private$analyze_data(generation)
    },
    collect_platforms = function(platforms, stores, pilot) {
      for (platform in platforms) {
        store <- if (inherits(stores, "PlatformStores")) stores$for_platform(platform) else stores
        private$platform(platform, store, pilot)
      }
      invisible(TRUE)
    },
    analyze_data = function(generation = NULL) {
      catalog <- CollectionCatalog$new(private$config)
      if (!catalog$latest_collection_complete("github") || !catalog$latest_collection_complete("huggingface")) {
        stop("A análise exige uma coleta completa de GitHub e os quatro tipos Hugging Face.", call. = FALSE)
      }
      github_path <- private$config$database_path("github")
      if (!dir.exists(github_path)) stop("Coleta Parquet GitHub ausente. Execute a coleta GitHub primeiro.", call. = FALSE)
      manifest <- HuggingFaceCollectionManifest$new(private$config)
      if (is.null(generation)) generation <- manifest$read()
      if (is.null(generation)) stop("Geração Hugging Face completa ausente. Conclua os quatro tipos antes da análise.", call. = FALSE)
      snapshot <- HuggingFaceSnapshotBuilder$new(private$config)$build(generation)
      paths <- list(github = github_path, huggingface = snapshot$path)
      stores <- PlatformStores$new(lapply(paths, AuditStore$new, config = private$config, readonly = TRUE))
      on.exit(stores$close(), add = TRUE)
      private$progress$stage("Preparação dos CSVs e amostra")
      private$progress$activity("Verificando coletas e preparando a amostra")
      result <- AnalysisExporter$new(private$config, stores)$run(private$review_file("coding_reviewed"),
        private$review_file("consensus_reviewed"), generation)
      private$progress$event(paste("CSVs e amostra preparados em:", result$path))
      stores$close()
      if (all(vapply(c("github", "huggingface"), catalog$latest_attempt_complete, logical(1)))) {
        private$record_site_source(paths, generation)
        private$site()
      } else private$progress$event("Site mantido; uma tentativa incompleta não alterou a última coleta completa.")
      invisible(result)
    },
    record_site_source = function(database_paths, generation = NULL) {
      transition <- SiteDataSource$new(private$config)$lock_official(database_paths,
        complete_run = TRUE, huggingface_generation = generation)
      if (isTRUE(transition$locked)) return(invisible(transition))
      retained <- if (identical(transition$source, "official"))
        "O último snapshot oficial válido será mantido." else "O resumo preliminar do piloto será mantido."
      private$progress$event(paste("Fonte do site mantida:", transition$reason, retained))
      invisible(transition)
    },
    review_file = function(name) {
      paths <- c(coding_reviewed = "inputs/final/coding-reviewed.csv",
        consensus_reviewed = "inputs/final/consensus-reviewed.csv")
      path <- private$config$path(unname(paths[[name]]))
      if (file.exists(path)) path else NULL
    },
    record_huggingface_scopes = function(catalog, attempt_id, store, type) {
      licenses <- if (type == "space") "__all__" else vapply(private$config$osi$licenses, `[[`, "", "id")
      for (license in licenses) {
        checkpoint_license <- if (type == "space") "all" else license
        scope <- paste("discovery", type, checkpoint_license, sep = ":")
        state <- store$checkpoint_state(type, scope)
        catalog$record_scope("huggingface", attempt_id, type = type, license = license,
          status = if (state$complete) "completed" else "partial")
      }
      invisible(TRUE)
    },
    pilot_report = function(store) {
      path <- private$config$path(private$config$settings$paths$pilot_summary)
      dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
      source <- SiteDataSource$new(private$config)
      summary <- list(scope = "limited_pilot_not_scientific_population",
        limits = private$config$settings$pilot, counts = store$counts(),
        runs = store$query("SELECT * FROM runs ORDER BY rowid"))
      writeLines(ProtocolTools$new()$json(summary), path)
      if (source$update_pilot(source$pilot_summary(store))) private$progress$event("Resumo preliminar do site atualizado com o piloto atual.")
      private$progress$event(paste("Resumo do piloto:", path))
    },
    platform = function(platform, store, pilot) {
      store$clear_platform(platform)
      label <- if (platform == "github") "GitHub" else "Hugging Face"
      if (pilot) private$progress$update_dashboard(platform, status = "Coletando",
        detail = "Iniciando hub", render = FALSE)
      private$progress$stage(paste("Coleta", label), function() private$collection_counts(store, platform))
      journal <- CollectionJournal$new(private$config)
      http <- private$http_factory(platform, private$config, store)
      http$progress <- private$progress
      collector <- if (platform == "github") GitHubCollector$new(private$config, store, http, pilot) else
        HuggingFaceCollector$new(private$config, store, http, pilot)
      if (!pilot) journal$record(platform, "pending", "running", private$config)
      status <- tryCatch(collector$run(), error = function(error) {
        if (pilot) private$progress$update_dashboard(platform, status = "Falhou",
          detail = conditionMessage(error))
        if (!is.null(store$run_id)) store$finish("failed")
        if (!pilot) journal$record(platform, ProtocolTools$new()$scalar(store$run_id), "failed", private$config)
        stop(error)
      })
      if (!pilot) journal$record(platform, store$run_id, status, private$config)
      problems <- private$problem_counts(store, platform, store$run_id)
      if (status != "completed") {
        if (pilot) private$progress$update_dashboard(platform, status = "Parcial",
          detail = "Coleta parcial", metrics = private$collection_metric_summary(store, platform))
        stop("Coleta ", label, " incompleta: ", problems$pending + problems$gaps,
          " diagnósticos sem verificação; banco oficial anterior preservado.")
      }
      if (pilot) private$progress$update_dashboard(platform, status = "Concluído",
        detail = "Hub concluído", metrics = private$collection_metric_summary(store, platform))
      unverified <- problems$pending + problems$gaps
      label_status <- if (unverified > 0L) paste0("concluída | ", unverified,
        " item(ns) pendente(s)/inconclusivo(s)") else "concluída"
      private$progress$report(paste("Coleta", label, label_status))
      private$report_unresolved_problems(store, store$run_id)
      invisible(status)
    },
    collection_counts = function(store, platform, type = NULL) {
      counts <- store$counts()
      total <- function(data, type = NULL) {
        rows <- data[data$platform == platform, , drop = FALSE]
        if (!is.null(type) && "repo_type" %in% names(rows)) rows <- rows[rows$repo_type == type, , drop = FALSE]
        sum(rows$n)
      }
      run_id <- ProtocolTools$new()$scalar(store$run_id)
      problems <- private$problem_counts(store, platform, run_id)
      requests <- store$query("SELECT COUNT(*) n FROM responses WHERE run_id=? AND attempt>0", list(run_id))$n
      reused <- store$query("SELECT COUNT(*) n FROM responses WHERE run_id=? AND attempt=0", list(run_id))$n
      paste0("Acumulado da plataforma: repositórios avaliados: ", total(counts$catalogued, type),
        " | elegíveis: ", total(counts$eligible, type), " | repositórios com menções a leis: ",
        total(counts$repositories_with_evidence, type), " | requisições: ", requests,
        if (reused > 0L) paste0(" | respostas reaproveitadas: ", reused) else "",
        " | diagnósticos registrados: ", problems$pending + problems$gaps)
    },
    problem_counts = function(store, platform, run_id) {
      codes <- store$query("SELECT code FROM problems WHERE run_id=? AND resolved=0", list(run_id))$code
      tolerated <- store$search_gap_codes(platform)
      list(pending = sum(!codes %in% tolerated), gaps = sum(codes %in% tolerated))
    },
    report_unresolved_problems = function(store, run_id) {
      rows <- store$query(paste(
        "SELECT code,resource,detail FROM problems WHERE run_id=? AND resolved=0",
        "ORDER BY code,resource,problem_id"), list(run_id))
      if (!nrow(rows)) return(invisible(NULL))
      format_value <- function(value) if (is.na(value) || !nzchar(value)) "(sem detalhe)" else value
      details <- vapply(seq_len(nrow(rows)), function(index) {
        paste0("- [", rows$code[[index]], "] ", format_value(rows$resource[[index]]),
          " — ", format_value(rows$detail[[index]]))
      }, "")
      private$progress$event(paste(c(paste0("Itens com erro ainda pendentes/inconclusivos (", nrow(rows), "):",
        " a coleta continua concluída"), details), collapse = "\n"))
      invisible(rows)
    },
    site = function() {
      private$progress$stage("Geração do site")
      private$progress$activity("Renderizando página")
      tryCatch({
        path <- SiteWriter$new(private$config)$render()
        private$progress$event(paste("Site gerado:", path))
      }, error = function(error) {
        private$site_failed <- TRUE
        path <- private$config$path("outputs/metadata/site-failure.txt")
        dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
        writeLines(c(ProtocolTools$new()$now(), conditionMessage(error)), path)
        private$progress$event(paste("Dados concluídos; geração do site falhou. Diagnóstico:", path))
      })
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
