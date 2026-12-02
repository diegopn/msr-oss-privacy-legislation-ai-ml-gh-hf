HuggingFaceCollector <- R6::R6Class("HuggingFaceCollector",
  public = list(
    initialize = function(config, store, http, pilot = FALSE) {
      private$config <- config
      private$store <- store
      private$progress <- http$progress
      private$pilot <- pilot
      private$client <- HuggingFaceClient$new(http, config, store)
      private$policy <- EligibilityPolicy$new(config)
      private$ai <- AIClassifier$new(config)
      private$matcher <- TextMatcher$new(config)
      private$tools <- ProtocolTools$new()
      private$time <- TimePolicy$new(config$settings$protocol$cutoff)
    },
    run = function(type = NULL, resume = TRUE) {
      types <- if (is.null(type)) c("model", "dataset", "space", "kernel") else type
      if (!length(types) || any(!vapply(types, private$valid_type, logical(1)))) {
        stop("Informe um tipo Hugging Face válido: model, dataset, space ou kernel.", call. = FALSE)
      }
      if (!private$pilot && !all(vapply(types, private$progress$has_dashboard_row, logical(1)))) {
        private$progress$set_dashboard("Hugging Face | por tipo", private$type_rows(types))
      }
      for (selected in types) {
        status <- private$run_type(selected, resume)
        if (status != "completed") return(invisible(status))
      }
      if (private$pilot) private$progress$update_dashboard("huggingface", status = "Concluído",
        detail = paste(length(types), "tipos concluídos"), metrics = "modelos · datasets · spaces · kernels")
      invisible("completed")
    }
  ),
  private = list(
    config = NULL, store = NULL, pilot = FALSE, client = NULL, policy = NULL,
    ai = NULL, matcher = NULL, tools = NULL, time = NULL, progress = NULL,
    valid_type = function(type) length(type) == 1L && is.character(type) && !is.na(type) &&
      type %in% c("model", "dataset", "space", "kernel"),
    type_rows = function(types) {
      labels <- c(model = "Modelos", dataset = "Datasets", space = "Spaces", kernel = "Kernels")
      data.frame(id = types, label = unname(labels[types]), status = "Aguardando",
        detail = "", metrics = "", stringsAsFactors = FALSE)
    },
    dashboard_row = function(type) if (private$pilot) "huggingface" else type,
    run_type = function(type, resume) {
      private$store$start("huggingface", private$pilot, type = type, resume = resume)
      status <- private$collect_status(type, resume)
      private$store$finish(status)
      status
    },
    collect_status = function(type, resume) {
      tryCatch(if (private$collect_type(type, resume)) "completed" else "partial",
        error = function(error) {
          tryCatch(private$store$finish("failed"), error = function(finish_error) NULL)
          private$progress$update_dashboard(private$dashboard_row(type), status = "Falhou",
            detail = conditionMessage(error))
          stop(error)
        })
    },
    collect_type = function(type, resume) {
      progress <- new.env(parent = emptyenv())
      progress$seen <- new.env(parent = emptyenv())
      progress$discovered <- 0L
      progress$processed <- 0L
      progress$eligible <- private$eligible_count(type)
      maximum <- private$config$limit("hf_discovered_per_type", private$pilot)
      label <- c(model = "modelos", dataset = "datasets", space = "Spaces", kernel = "Kernels")[[type]]
      private$progress$update_dashboard(private$dashboard_row(type), status = "Coletando",
        detail = label, metrics = "descobertos 0", render = FALSE)
      private$update_dashboard_progress(type, progress, label, render = FALSE)
      private$progress$scope(paste("Tipo:", label), label, timer = "Tipo")
      licenses <- if (type == "space") list(NULL) else private$config$osi$licenses
      complete <- private$collect_scopes(type, licenses, progress, maximum, label, resume)
      private$progress$update_dashboard(private$dashboard_row(type),
        status = if (complete) "Concluída" else "Parcial",
        detail = if (complete) "tipo concluído" else "coleta parcial",
        metrics = paste("descobertos", progress$discovered, "· elegíveis processados:", progress$processed))
      if (complete) private$progress$report(paste("Coleta de", label, "concluída"), counts = FALSE) else {
        private$progress$report(paste("Coleta de", label, "parcial"), counts = FALSE)
      }
      complete
    },
    collect_scopes = function(type, licenses, progress, maximum, label, resume) {
      for (license in licenses) {
        if (progress$discovered >= maximum) break
        scope <- if (is.null(license)) paste(label, "| listagem geral") else paste(label, "| licença:", license$id)
        private$update_dashboard_progress(type, progress, scope)
        private$progress$activity("Descobrindo projetos", scope)
        if (!private$collect_scope(type, license, progress, maximum, scope, resume)) return(FALSE)
      }
      TRUE
    },
    collect_scope = function(type, license, progress, maximum, label, resume) {
      scope <- private$scope_key(type, license)
      state <- if (resume) private$store$checkpoint_state(type, scope) else
        list(cursor = NULL, item_key = NULL, complete = FALSE)
      if (state$complete) return(TRUE)
      cursor <- if (identical(state$cursor, "__complete__")) NULL else state$cursor
      resume_item <- state$item_key
      checkpoint <- function(event) {
        if (event$event == "page_complete") resume_item <<- NULL
        private$save_checkpoint(type, scope, event, resume_item)
      }
      private$client$walk_discovery(type, if (is.null(license)) NULL else license$hf_filter,
        function(item) {
          id <- private$item_id(item)
          if (!is.null(resume_item) && identical(id, resume_item)) {
            resume_item <<- NULL
            return(TRUE)
          }
          if (!is.null(resume_item)) return(TRUE)
          private$process_item(item, progress, type)
          private$update_dashboard_progress(type, progress, scope, render = FALSE)
          progress$discovered < maximum
        }, checkpoint = checkpoint, resume_cursor = cursor)
      private$store$checkpoint_state(type, scope)$complete
    },
    scope_key = function(type, license) paste("discovery", type,
      if (is.null(license)) "all" else license$id, sep = ":"),
    update_dashboard_progress = function(type, progress, detail, render = FALSE) {
      if (private$pilot) detail <- paste(type, "·", detail)
      metrics <- paste("descobertos", progress$discovered, "· elegíveis processados:", progress$processed)
      labels <- c(model = "Modelos", dataset = "Datasets", space = "Spaces", kernel = "Kernels")
      private$progress$update_dashboard_metric(paste0("hf_", type),
        paste(unname(labels[[type]]), "elegíveis"), progress$eligible, render = FALSE)
      types <- names(labels)
      total <- private$progress$dashboard_metric_total(paste0("hf_", types))
      private$progress$update_dashboard_metric("hf_total", "Projetos elegíveis HF",
        total, render = FALSE)
      private$progress$update_dashboard(private$dashboard_row(type), status = "Coletando",
        detail = detail, metrics = metrics, render = render)
    },
    eligible_count = function(type) {
      result <- private$store$query(paste(
        "SELECT COUNT(*) n FROM repositories WHERE platform=? AND repo_type=? AND status='eligible'"),
        list("huggingface", type))
      if (!nrow(result) || is.na(result$n[[1L]])) 0L else as.integer(result$n[[1L]])
    },
    item_id = function(item) private$tools$scalar(item$id, private$tools$scalar(item$modelId)),
    save_checkpoint = function(type, scope, event, resume_item) {
      if (event$event == "page_start") return(invisible(NULL))
      if (event$event == "item") {
        id <- private$item_id(event$item)
        if (!is.null(id) && nzchar(id) && is.null(resume_item)) {
          private$store$checkpoint(type, scope, event$cursor, id)
        }
      } else if (event$event == "page_complete") {
        private$store$checkpoint(type, scope, event$cursor)
      } else if (event$event %in% c("complete", "stopped")) {
        private$store$checkpoint(type, scope, "__complete__")
      }
      invisible(NULL)
    },
    process_item = function(item, progress, type) {
      id <- private$item_id(item)
      if (!nzchar(id)) {
        private$store$problem("invalid_repository_response", "Hugging Face discovery",
          "Projeto sem identificador; item descartado")
        return(progress)
      }
      if (exists(id, progress$seen, inherits = FALSE)) return(progress)
      progress$seen[[id]] <- TRUE
      progress$discovered <- progress$discovered + 1L
      repo_key <- private$tools$key("huggingface", type, id)
      repo <- private$store$repository_record(repo_key)
      is_new <- is.null(repo)
      if (is.null(repo)) repo <- private$repository(type, item)
      if (is.null(repo)) return(progress)
      if (is_new && repo$status == "eligible") progress$eligible <- progress$eligible + 1L
      complete <- private$store$checkpoint_state(type, paste0("repo:", repo_key))$complete
      if (complete) return(progress)
      if (repo$status != "eligible") {
        private$store$checkpoint(type, paste0("repo:", repo_key), "__complete__")
        return(progress)
      }
      eligible_limit <- private$config$limit("hf_eligible_per_type", private$pilot)
      if (progress$processed < eligible_limit) {
        if (private$discussions(repo)) {
          progress$processed <- progress$processed + 1L
        } else if (repo$status != "eligible") {
          progress$eligible <- max(0L, progress$eligible - 1L)
        }
      }
      private$store$checkpoint(type, paste0("repo:", repo_key), "__complete__")
      progress
    },
    repository = function(type, item) {
      repo <- private$client$repository(type, item)
      if (is.null(repo)) return(NULL)
      ai <- private$ai$huggingface(repo$metadata, repo$card)
      decision <- private$policy$assess(repo, ai)
      repo$status <- decision$status
      repo$reason <- decision$reason
      repo$ai <- ai
      private$store$repository(repo)
      repo
    },
    excluded_discussion = function(item) {
      any(c(isTRUE(item$isPullRequest), !identical(item$status, "closed"),
        private$policy$bot(item$author, "huggingface"), !private$time$eligible(item$createdAt)))
    },
    discussions = function(repo) {
      problems_before <- private$store$problem_count()
      discussions <- private$client$discussions(repo,
        private$config$limit("hf_discussions_per_repo", private$pilot))
      if (is.null(discussions)) {
        if (private$store$problem_count() == problems_before) {
          repo$status <- "excluded"
          repo$reason <- "discussions_unavailable"
          private$store$repository(repo)
          return(FALSE)
        }
        return(TRUE)
      }
      seen <- character()
      for (item in discussions) {
        if (private$excluded_discussion(item)) next
        if (item$num %in% seen) next
        seen <- c(seen, item$num)
        discussion <- private$client$discussion(repo, item$num)
        if (is.null(discussion) || private$excluded_discussion(discussion)) next
        private$discussion(repo, discussion)
      }
      TRUE
    },
    discussion = function(repo, item) {
      if (!private$time$eligible(item$createdAt)) return(invisible(NULL))
      key <- private$tools$key("huggingface", "discussion", paste(repo$type, repo$id, item$num, sep = ":"))
      prefix <- switch(repo$type, dataset = "datasets/", space = "spaces/", kernel = "kernels/", "")
      url <- paste0("https://huggingface.co/", prefix, repo$id, "/discussions/", item$num)
      main <- list(key = key, unit_key = key, repo_key = repo$key, platform = "huggingface",
        kind = "discussion", created = item$createdAt, text = private$tools$scalar(item$title),
        url = url, metadata = item)
      private$save(main, main$created)
      for (event in item$events) private$event(event, main)
    },
    event = function(event, main) {
      if (!private$time$eligible(event$createdAt)) return(invisible(NULL))
      text <- private$tools$text(list(event$data$latest$raw, event$data$content, event$data$title,
                                      event$data$oldTitle, event$data$newTitle))
      if (!nzchar(text)) return(invisible(NULL))
      id <- private$tools$scalar(event$id)
      if (!nzchar(id)) {
        private$store$problem("event_id_missing", main$url, "Evento textual sem identificador")
        return(invisible(NULL))
      }
      artifact <- list(key = paste0(main$key, ":event:", id), unit_key = main$key,
        repo_key = main$repo_key, platform = "huggingface", kind = "event",
        created = event$createdAt, text = text, url = main$url, metadata = event)
      private$save(artifact, main$created)
    },
    save = function(artifact, created) {
      private$store$artifact(artifact)
      for (evidence in private$matcher$find(artifact, created)) private$store$evidence(evidence, "huggingface")
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
