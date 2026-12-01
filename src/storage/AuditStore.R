AuditStore <- R6::R6Class("AuditStore",
  public = list(
    run_id = NULL, path = NULL,
    initialize = function(path, config, recover = FALSE, readonly = FALSE) {
      self$path <- path
      private$config <- config
      private$tools <- ProtocolTools$new()
      private$recover <- isTRUE(recover)
      private$readonly <- isTRUE(readonly)
      private$cache <- new.env(parent = emptyenv())
      private$repositories <- new.env(parent = emptyenv())
      private$table_store <- ParquetTableStore$new(path, config, readonly)
    },
    close = function() {
      private$table_store$close()
      invisible(TRUE)
    },
    flush = function() private$table_store$flush(),
    verify_integrity = function() private$table_store$verify_integrity(),
    has_table = function(table) private$table_store$has_table(table),
    import_batch = function(table, data) private$table_store$import_batch(table, data),
    table_names = function() private$table_store$table_names(),
    empty_table = function(table) private$table_store$empty_table(table),
    select = function(table, columns = NULL, filters = list(), order_by = NULL, limit = NULL,
                      distinct = FALSE) {
      private$table_store$select(table, columns, filters, order_by, limit, distinct)
    },
    query = function(sql, params = NULL) private$query_adapter(sql, params),
    search_gap_codes = function(platform) {
      if (platform == "github") c("search_empty_second", "search_saturated_second") else character()
    },
    start = function(platform, pilot = FALSE, type = NULL, resume = TRUE) {
      if (!private$valid_run_type(platform, pilot, type)) {
        stop("Informe um tipo Hugging Face válido somente para coletas Hugging Face.", call. = FALSE)
      }
      private$pilot <- isTRUE(pilot)
      private$current_platform <- platform
      private$current_type <- type
      private$recovery_context <- NULL
      existing <- if (!is.null(type) && isTRUE(resume) && !pilot) private$resumable_run(platform, type) else NULL
      if (!is.null(existing)) {
        self$run_id <- existing$run_id[[1L]]
        private$table_store$update("runs", private$filters(run_id = self$run_id),
          list(status = "running", finished = NA_character_))
      } else {
        if (!is.null(type)) self$clear_type(type) else self$clear_platform(platform)
        private$create_run(platform, pilot, type)
      }
      private$load_replay_cache(platform, type)
      invisible(self$run_id)
    },
    replay = function(url) {
      record <- private$cache[[url]]
      if (is.null(record)) return(NULL)
      tryCatch({
        path <- private$config$path(record$path)
        if (!file.exists(path) || isTRUE(file.info(path)$isdir)) return(NULL)
        body <- readBin(path, "raw", n = file.info(path)$size)
        if (!identical(private$tools$hash(body), record$sha256)) return(NULL)
        list(status = record$status, headers = private$tools$decode(record$headers), body = body)
      }, error = function(error) NULL)
    },
    finish = function(status = NULL) {
      if (is.null(status)) status <- "completed"
      private$table_store$update("runs", private$filters(run_id = self$run_id),
        list(status = status, finished = private$tools$now()))
      private$table_store$flush()
      invisible(status)
    },
    clear_platform = function(platform) {
      run_ids <- private$table_store$select("runs", columns = "run_id",
        filters = private$filters(platform = platform))$run_id
      for (table in c("evidences", "artifacts", "repositories")) {
        private$table_store$remove(table, private$filters(platform = platform))
      }
      private$remove_run_rows(run_ids)
      invisible(TRUE)
    },
    clear_type = function(type) {
      if (!type %in% c("model", "dataset", "space", "kernel")) stop("Tipo Hugging Face inválido.", call. = FALSE)
      run_ids <- private$table_store$select("runs", columns = "run_id",
        filters = private$filters(type = type, platform = "huggingface"))$run_id
      for (table in c("evidences", "artifacts", "repositories")) {
        private$table_store$remove(table, private$filters(repo_type = type, platform = "huggingface"))
      }
      private$table_store$remove("runs", private$filters(run_id = run_ids))
      private$remove_run_rows(run_ids)
      private$table_store$remove("checkpoints", private$filters(type = type))
      invisible(TRUE)
    },
    checkpoint = function(type, scope, cursor = NULL, item_key = NULL) {
      if (!private$valid_checkpoint(type, scope)) stop("Checkpoint Hugging Face inválido.", call. = FALSE)
      self$append_record("checkpoints", list(run_id = self$run_id, type = type, scope = scope,
        cursor = if (is.null(cursor)) NA_character_ else cursor,
        item_key = if (is.null(item_key)) NA_character_ else item_key, updated = private$tools$now()),
        c("run_id", "type", "scope"), "replace", type, "__shared__")
      invisible(TRUE)
    },
    checkpoint_state = function(type, scope) {
      if (!private$valid_checkpoint(type, scope)) stop("Checkpoint Hugging Face inválido.", call. = FALSE)
      row <- private$table_store$select("checkpoints", c("cursor", "item_key"),
        private$filters(run_id = self$run_id, type = type, scope = scope))
      if (!nrow(row)) return(list(cursor = NULL, item_key = NULL, complete = FALSE))
      cursor <- if (is.na(row$cursor[[1L]])) NULL else row$cursor[[1L]]
      item_key <- if (is.na(row$item_key[[1L]])) NULL else row$item_key[[1L]]
      list(cursor = cursor, item_key = item_key, complete = identical(cursor, "__complete__"))
    },
    repository_record = function(repo_key) {
      row <- private$table_store$select("repositories", "payload",
        private$filters(repo_key = repo_key, platform = "huggingface"))
      if (nrow(row) != 1L) return(NULL)
      value <- private$tools$decode(row$payload[[1L]])
      private$remember_repository(value$key, value$type, value$license)
      value
    },
    repository = function(record) {
      license <- private$repository_license(record$license)
      self$append_record("repositories", list(repo_key = record$key, platform = record$platform,
        repo_type = record$type, identifier = record$id, status = record$status, reason = record$reason,
        payload = private$tools$json(record), run_id = self$run_id), "repo_key", "replace",
        record$type, license)
      private$remember_repository(record$key, record$type, record$license)
      for (evidence in record$ai$signals) {
        evidence$unit_key <- record$key
        evidence$artifact_key <- record$key
        self$evidence(evidence, record$platform)
      }
      invisible(record)
    },
    artifact = function(record) {
      identity <- private$repository_identity(record$repo_key)
      self$append_record("artifacts", list(artifact_key = record$key, unit_key = record$unit_key,
        repo_key = record$repo_key, platform = record$platform, kind = record$kind, created = record$created,
        text = record$text, url = record$url, payload = private$tools$json(record), run_id = self$run_id),
        "artifact_key", "ignore", identity$type, identity$license)
      invisible(record)
    },
    evidence = function(record, platform) {
      id <- private$tools$hash(private$tools$json(record))
      identity <- private$repository_identity_for_artifact(record$artifact_key)
      self$append_record("evidences", list(evidence_id = id, unit_key = record$unit_key,
        artifact_key = record$artifact_key, platform = platform, kind = record$kind,
        label = record$label, term = record$term, vocabulary = record$vocabulary,
        payload = private$tools$json(record), run_id = self$run_id), "evidence_id", "ignore",
        identity$type, identity$license)
      invisible(id)
    },
    problem = function(code, resource, detail, resolved = FALSE) {
      recovery_key <- private$problem_recovery_key(code, resource, detail, resolved)
      private$save_problem(code, resource, detail, resolved, recovery_key)
      invisible(recovery_key)
    },
    with_recovery_item = function(kind, item_key, payload, action) {
      previous <- private$recovery_context
      private$recovery_context <- list(kind = kind, key = item_key, payload = payload)
      on.exit(private$recovery_context <- previous, add = TRUE)
      action()
    },
    pending_recovery_items = function(run_id = self$run_id) {
      if (is.null(run_id) || !private$table_store$has_table("recovery_items")) {
        return(data.frame(item_key = character(), kind = character(), payload = character(), stringsAsFactors = FALSE))
      }
      private$table_store$select("recovery_items", c("item_key", "kind", "payload"),
        private$filters(run_id = run_id, status = "pending"),
        order_by = list(list(column = "item_key", direction = "asc")))
    },
    recovery_item_count = function(run_id = self$run_id) {
      if (is.null(run_id)) return(0L)
      nrow(private$table_store$select("recovery_items", "item_key", private$filters(run_id = run_id, status = "pending")))
    },
    resolve_recovery_item = function(item_key, run_id = self$run_id) {
      private$table_store$update("recovery_items", private$filters(run_id = run_id, item_key = item_key),
        list(status = "resolved", updated = private$tools$now()))
      private$table_store$update("problems", private$filters(run_id = run_id, recovery_key = item_key,
        resolved = 0L), list(resolved = 1L))
      invisible(TRUE)
    },
    keep_recovery_item_pending = function(item_key, run_id = self$run_id) {
      private$table_store$update("recovery_items", private$filters(run_id = run_id, item_key = item_key),
        list(status = "pending", updated = private$tools$now()))
      invisible(TRUE)
    },
    update_recovery_problems = function(item_key, resolved, run_id = self$run_id) {
      private$table_store$update("problems", private$filters(run_id = run_id,
        recovery_key = item_key), list(resolved = as.integer(isTRUE(resolved))))
      invisible(TRUE)
    },
    begin_recovery_attempt = function(item_key, pass, run_id = self$run_id) {
      id <- private$next_id("recovery_attempts", "attempt_id")
      self$append_record("recovery_attempts", list(attempt_id = id, run_id = run_id, item_key = item_key,
        pass = as.integer(pass), started = private$tools$now(), finished = NA_character_, outcome = "running"),
        character(), "append", private$current_type, "__shared__")
      id
    },
    finish_recovery_attempt = function(attempt_id, outcome, run_id = self$run_id) {
      private$table_store$update("recovery_attempts", private$filters(attempt_id = attempt_id, run_id = run_id),
        list(finished = private$tools$now(), outcome = outcome))
      invisible(outcome)
    },
    recovery_summary = function(run_id = self$run_id) {
      if (is.null(run_id)) return(data.frame())
      private$table_store$select("recovery_summaries", filters = private$filters(run_id = run_id))
    },
    save_recovery_summary = function(summary) {
      values <- summary
      values$repo_type <- private$current_type
      values$license <- "__shared__"
      self$append_record("recovery_summaries", values, "run_id", "replace", private$current_type, "__shared__")
      invisible(summary)
    },
    problem_count = function(run_id = self$run_id, unresolved_only = FALSE) {
      if (is.null(run_id)) return(0L)
      filters <- private$filters(run_id = run_id)
      if (unresolved_only) filters <- c(filters, private$filters(resolved = 0L))
      nrow(private$table_store$select("problems", "problem_id", filters))
    },
    unavailable = function(resource, reason) {
      id <- private$next_id("unavailable", "id")
      self$append_record("unavailable", list(id = id, run_id = self$run_id, resource = resource,
        reason = reason, created = private$tools$now()), character(), "append",
        private$current_type, "__shared__")
      invisible(FALSE)
    },
    response = function(url, result, attempt) {
      raw <- result$body
      if (is.character(raw)) raw <- charToRaw(enc2utf8(raw))
      sha <- private$tools$hash(raw)
      root <- private$config$settings$paths$raw
      platform <- if (private$pilot) "pilot" else private$current_platform
      parts <- c(root, platform)
      if (!private$pilot && identical(platform, "huggingface") && !is.null(private$current_type)) {
        parts <- c(parts, private$current_type)
      }
      relative <- do.call(file.path, c(as.list(parts), list(self$run_id, paste0(sha, ".body"))))
      path <- private$config$path(relative)
      dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
      if (!file.exists(path)) writeBin(raw, path)
      headers <- result$headers
      headers <- headers[!tolower(names(headers)) %in% c("set-cookie", "authorization", "cookie")]
      id <- private$next_id("responses", "id")
      self$append_record("responses", list(id = id, run_id = self$run_id, url = url,
        status = as.integer(result$status), sha256 = sha, path = relative,
        headers = private$tools$json(headers), attempt = as.integer(attempt), created = private$tools$now()),
        character(), "append", private$current_type, "__shared__")
      invisible(sha)
    },
    attempt = function(url, number, status, detail = "") {
      id <- private$next_id("attempts", "id")
      self$append_record("attempts", list(id = id, run_id = self$run_id, url = url,
        number = as.integer(number), status = as.integer(status), detail = detail, created = private$tools$now()),
        character(), "append", private$current_type, "__shared__")
      invisible(id)
    },
    counts = function() private$count_tables(),
    append_record = function(table, values, key_cols = character(), conflict = "append",
                             repo_type = NULL, license = NULL) {
      values$repo_type <- private$default_value(repo_type,
        private$default_value(private$current_type, "__shared__"))
      values$license <- private$default_value(license, "__shared__")
      private$table_store$append(table, values, key_cols, conflict)
    }
  ),
  private = list(
    config = NULL, tools = NULL, table_store = NULL, pilot = FALSE, recover = FALSE, readonly = FALSE,
    cache = NULL, repositories = NULL, recovery_context = NULL, current_type = NULL,
    current_platform = NULL,
    valid_checkpoint = function(type, scope) !is.null(self$run_id) && identical(private$current_type, type) &&
      private$valid_scope(scope),
    valid_scope = function(scope) length(scope) == 1L && is.character(scope) && !is.na(scope) && nzchar(scope),
    valid_run_type = function(platform, pilot, type) {
      if (length(platform) != 1L || !platform %in% c("github", "huggingface")) return(FALSE)
      if (is.null(type)) return(TRUE)
      platform == "huggingface" && length(type) == 1L && type %in% c("model", "dataset", "space", "kernel")
    },
    filters = function(...) {
      values <- list(...)
      Filter(Negate(is.null), lapply(names(values), function(name) {
        value <- values[[name]]
        if (!length(value) || length(value) > 1L) list(column = name, operator = "%in%", value = value) else
          list(column = name, operator = "==", value = value)
      }))
    },
    resumable_run = function(platform, type) {
      rows <- private$table_store$select("runs", c("run_id", "status"),
        private$filters(platform = platform, type = type, pilot = 0L,
          version = private$config$settings$protocol$version, config_hash = private$config$fingerprint,
          status = c("running", "failed", "partial")),
        order_by = list(list(column = "._rowid", direction = "desc")), limit = 1L)
      if (nrow(rows)) rows else NULL
    },
    create_run = function(platform, pilot, type) {
      self$run_id <- paste0(format(Sys.time(), "%Y%m%dT%H%M%OS6", tz = "UTC"), "-", platform,
        if (is.null(type)) "" else paste0("-", type), "-", Sys.getpid())
      private$table_store$append("runs", list(run_id = self$run_id, platform = platform,
        pilot = as.integer(pilot), status = "running", cutoff = private$config$settings$protocol$cutoff,
        version = private$config$settings$protocol$version, config_hash = private$config$fingerprint,
        started = private$tools$now(), finished = NA_character_, type = if (is.null(type)) NA_character_ else type,
        repo_type = if (is.null(type)) "__shared__" else type, license = "__shared__"), "run_id", "ignore")
      invisible(self$run_id)
    },
    load_replay_cache = function(platform, type) {
      private$cache <- new.env(parent = emptyenv())
      if (!private$recover || private$pilot) return(invisible(NULL))
      rows <- private$table_store$select("responses", c("url", "status", "sha256", "path", "headers", "id"),
        private$filters(run_id = self$run_id), order_by = list(list(column = "id", direction = "desc")))
      if (!nrow(rows)) return(invisible(NULL))
      rows <- rows[!duplicated(rows$url), , drop = FALSE]
      bad <- private$table_store$select("problems", "resource", private$filters(run_id = self$run_id, resolved = 0L))$resource
      invalid <- vapply(rows$url, function(url) any(url == bad | startsWith(url, paste0(bad, "/"))), logical(1))
      rows <- rows[rows$status >= 200L & rows$status < 300L & !invalid, , drop = FALSE]
      for (index in seq_len(nrow(rows))) assign(rows$url[[index]], as.list(rows[index, , drop = FALSE]), private$cache)
      invisible(NULL)
    },
    remove_run_rows = function(run_ids) {
      if (!length(run_ids)) return(invisible(TRUE))
      for (table in c("attempts", "responses", "problems", "unavailable",
          "recovery_items", "recovery_attempts", "checkpoints", "recovery_summaries")) {
        private$table_store$remove(table, private$filters(run_id = run_ids))
      }
      invisible(TRUE)
    },
    repository_license = function(value) {
      if (is.null(value) || !length(value)) return(NA_character_)
      values <- sort(unique(as.character(unlist(value, use.names = FALSE))))
      values <- values[!is.na(values) & nzchar(values)]
      if (!length(values)) return(NA_character_)
      if (length(values) == 1L) values[[1L]] else "__multi__"
    },
    remember_repository = function(key, type, license) {
      private$repositories[[key]] <- list(type = type, license = private$repository_license(license))
      invisible(TRUE)
    },
    repository_identity = function(key) {
      value <- private$repositories[[key]]
      if (!is.null(value)) return(value)
      row <- private$table_store$select("repositories", c("repo_type", "license"),
        private$filters(repo_key = key))
      if (!nrow(row)) return(list(type = private$current_type, license = "__unknown__"))
      value <- list(type = row$repo_type[[1L]], license = row$license[[1L]])
      private$repositories[[key]] <- value
      value
    },
    repository_identity_for_artifact = function(key) {
      value <- private$repositories[[key]]
      if (!is.null(value)) return(value)
      artifact <- private$table_store$select("artifacts", "repo_key", private$filters(artifact_key = key))
      if (!nrow(artifact)) return(list(type = private$current_type, license = "__unknown__"))
      private$repository_identity(artifact$repo_key[[1L]])
    },
    default_value = function(value, fallback) if (is.null(value) || !length(value)) fallback else value[[1L]],
    next_id = function(table, column) {
      rows <- private$table_store$select(table, column, order_by = list(list(column = column, direction = "desc")), limit = 1L)
      if (!nrow(rows) || is.na(rows[[column]][[1L]])) 1L else as.integer(rows[[column]][[1L]]) + 1L
    },
    problem_recovery_key = function(code, resource, detail, resolved) {
      if (isTRUE(resolved) || is.null(self$run_id)) return(NULL)
      run <- private$table_store$select("runs", "platform", private$filters(run_id = self$run_id))
      if (nrow(run) != 1L || !identical(run$platform[[1L]], "github")) return(NULL)
      context <- private$recovery_context
      if (!is.null(context)) {
        private$ensure_recovery_item(context$kind, context$key, context$payload)
        return(context$key)
      }
      identity <- as.character(resource)
      if (!grepl("^https://api\\.github\\.com/", identity)) identity <- paste(code, identity, sep = "|")
      item_key <- paste0("unmapped:", private$tools$hash(enc2utf8(identity)))
      private$ensure_recovery_item("unmapped", item_key, list(code = code, resource = identity, detail = as.character(detail)))
      item_key
    },
    ensure_recovery_item = function(kind, item_key, payload) {
      current <- private$table_store$select("recovery_items", "status",
        private$filters(run_id = self$run_id, item_key = item_key))
      private$table_store$append("recovery_items", list(run_id = self$run_id, item_key = item_key,
        kind = kind, payload = private$tools$json(payload), status = "pending",
        created = if (nrow(current)) NA_character_ else private$tools$now(), updated = private$tools$now(),
        repo_type = private$default_value(private$current_type, "__shared__"), license = "__shared__"),
        c("run_id", "item_key"), "replace")
      invisible(item_key)
    },
    save_problem = function(code, resource, detail, resolved, recovery_key) {
      filters <- private$filters(run_id = self$run_id, recovery_key = recovery_key, code = code, resource = resource)
      existing <- if (!is.null(recovery_key)) private$table_store$select("problems", "problem_id", filters) else data.frame()
      if (nrow(existing)) {
        private$table_store$update("problems", private$filters(problem_id = existing$problem_id[[1L]]),
          list(detail = as.character(detail), resolved = as.integer(resolved), created = private$tools$now()))
        return(invisible(existing$problem_id[[1L]]))
      }
      id <- private$next_id("problems", "problem_id")
      self$append_record("problems", list(problem_id = id, run_id = self$run_id, code = code,
        resource = resource, detail = as.character(detail), resolved = as.integer(resolved),
        created = private$tools$now(), recovery_key = if (is.null(recovery_key)) NA_character_ else recovery_key),
        character(), "append", private$current_type, "__shared__")
      invisible(TRUE)
    },
    count_tables = function() {
      repositories <- private$table_store$select("repositories", c("platform", "repo_type", "repo_key", "status"))
      artifacts <- private$table_store$select("artifacts", c("platform", "kind", "artifact_key", "unit_key", "repo_key"))
      evidences <- private$table_store$select("evidences", c("platform", "kind", "unit_key", "artifact_key"),
        private$filters(kind = "legal"))
      pending <- private$table_store$select("recovery_items", "item_key", private$filters(kind = "issue", status = "pending"))$item_key
      linked <- private$link_evidence(evidences, artifacts, repositories, pending)
      list(catalogued = private$group_count(repositories, c("platform", "repo_type")),
        eligible = private$group_count(repositories[repositories$status == "eligible", , drop = FALSE], c("platform", "repo_type")),
        artifacts = private$group_count(artifacts, c("platform", "kind")),
        repositories_with_evidence = private$group_count(linked, c("platform", "repo_type"), "repo_key"),
        legal_discussions = private$group_count(linked, c("platform", "repo_type"), "unit_key"))
    },
    link_evidence = function(evidences, artifacts, repositories, pending) {
      if (!nrow(evidences) || !nrow(artifacts) || !nrow(repositories)) return(data.frame())
      artifacts <- artifacts[!artifacts$artifact_key %in% pending, , drop = FALSE]
      first <- merge(evidences, artifacts, by.x = "unit_key", by.y = "artifact_key")
      linked <- merge(first, repositories[repositories$status == "eligible", , drop = FALSE], by = "repo_key")
      if (!nrow(linked)) return(linked)
      output <- unique(linked[c("platform.x", "repo_type", "repo_key", "unit_key")])
      names(output)[[1L]] <- "platform"
      output
    },
    group_count = function(rows, groups, distinct = NULL) {
      if (!nrow(rows)) return(private$empty_group(groups))
      identity <- if (is.null(distinct)) rep("all", nrow(rows)) else as.character(rows[[distinct]])
      keys <- do.call(paste, c(lapply(rows[groups], as.character), list(sep = "\034")))
      combinations <- unique(keys)
      output <- lapply(combinations, function(key) {
        indexes <- which(keys == key)
        values <- rows[indexes[[1L]], groups, drop = FALSE]
        values$n <- as.integer(length(unique(identity[indexes])))
        values
      })
      result <- do.call(rbind, output)
      rownames(result) <- NULL
      result
    },
    empty_group = function(groups) {
      result <- as.data.frame(setNames(replicate(length(groups), character(), simplify = FALSE), groups),
        stringsAsFactors = FALSE)
      result$n <- integer()
      result
    },
    query_adapter = function(sql, params = NULL) {
      sql <- gsub("\\s+", " ", trimws(paste(sql, collapse = " ")))
      if (grepl("\\bJOIN\\b|\\bATTACH\\b|\\bUPDATE\\b|\\bDELETE\\b|\\bINSERT\\b", sql, ignore.case = TRUE)) {
        stop("A consulta SQL contém operação não suportada pelo adaptador Parquet.", call. = FALSE)
      }
      private$query_select(sql, params)
    },
    query_select = function(sql, params) {
      parsed <- private$parse_select(sql)
      filters <- private$parse_filters(parsed$where, params)
      projection <- private$parse_projection(parsed$select)
      projection$group <- private$parse_group(parsed$group)
      order <- private$parse_order(parsed$order)
      private$execute_select(parsed, filters, projection, order)
    },
    execute_select = function(parsed, filters, projection, order) {
      if (parsed$impossible) return(private$empty_query(projection, parsed$table))
      aggregate_query <- private$is_aggregate(projection)
      aggregate_column <- if (!is.null(projection$aggregate) && projection$aggregate$distinct) projection$aggregate$column else character()
      columns <- private$query_columns(projection, aggregate_column, filters, order)
      rows <- private$select_query_table(parsed, columns, filters, order, projection, aggregate_query)
      private$finish_query(rows, parsed, projection, order, aggregate_query)
    },
    is_aggregate = function(projection) !is.null(projection$aggregate) || length(projection$group) > 0L,
    query_columns = function(projection, aggregate_column, filters, order) {
      projected <- if (identical(projection$columns, "*")) character() else projection$columns
      unique(c(projected, projection$group, aggregate_column,
        vapply(filters, `[[`, "", "column"), vapply(order, `[[`, "", "column")))
    },
    select_query_table = function(parsed, columns, filters, order, projection, aggregate_query) {
      requested <- if (identical(projection$columns, "*")) NULL else columns
      rows <- private$table_store$select(parsed$table, requested, filters,
        order_by = if (!aggregate_query && length(order)) order else NULL,
        limit = if (!aggregate_query) parsed$limit else NULL, distinct = projection$distinct)
      if (aggregate_query) private$aggregate(rows, projection) else rows
    },
    finish_query = function(rows, parsed, projection, order, aggregate_query) {
      if (projection$distinct && nrow(rows)) rows <- unique(rows[intersect(projection$names, names(rows))])
      if (aggregate_query) return(private$finish_aggregate(rows, parsed, order, projection))
      private$rename_projection(rows, projection)
    },
    finish_aggregate = function(rows, parsed, order, projection) {
      if (length(order)) rows <- private$sort_result(rows, order)
      if (!is.null(parsed$limit)) rows <- head(rows, parsed$limit)
      private$rename_projection(rows, projection)
    },
    parse_select = function(sql) {
      match <- regexec("^SELECT\\s+(.*?)\\s+FROM\\s+([A-Za-z_][A-Za-z0-9_]*)\\b(.*)$", sql,
        ignore.case = TRUE, perl = TRUE)
      parts <- regmatches(sql, match)[[1L]]
      if (length(parts) != 4L) stop("SQL não suportado pelo adaptador Parquet.", call. = FALSE)
      select <- parts[[2L]]; table <- tolower(parts[[3L]]); tail <- trimws(parts[[4L]])
      if (grepl("\\bJOIN\\b", tail, ignore.case = TRUE)) stop("Consultas com JOIN devem usar dplyr sobre os Datasets.", call. = FALSE)
      tail <- private$remove_alias(tail)
      where <- private$take_clause("WHERE", tail); tail <- where$rest
      group <- private$take_clause("GROUP BY", tail); tail <- group$rest
      order <- private$take_clause("ORDER BY", tail); tail <- order$rest
      limit <- private$take_clause("LIMIT", tail)
      limit_value <- if (nzchar(limit$value)) suppressWarnings(as.integer(limit$value)) else NULL
      if (nzchar(limit$value) && (is.na(limit_value) || limit_value < 0L)) stop("LIMIT inválido.", call. = FALSE)
      list(select = select, table = table, where = where$value, group = group$value,
        order = order$value, limit = limit_value, impossible = identical(trimws(where$value), "0"))
    },
    remove_alias = function(tail) {
      first <- sub("^([A-Za-z_][A-Za-z0-9_]*).*$", "\\1", tail)
      if (first %in% c("WHERE", "GROUP", "ORDER", "LIMIT", "")) return(tail)
      sub("^[A-Za-z_][A-Za-z0-9_]*", "", tail)
    },
    take_clause = function(key, text) {
      hit <- regexpr(paste0("\\b", key, "\\b"), text, ignore.case = TRUE, perl = TRUE)
      if (hit[[1L]] < 0L) return(list(value = "", rest = text))
      start <- hit[[1L]] + attr(hit, "match.length")
      remaining <- substring(text, start)
      next_clause <- regexpr("\\b(WHERE|GROUP BY|ORDER BY|LIMIT)\\b", remaining, ignore.case = TRUE, perl = TRUE)
      if (next_clause[[1L]] < 0L) return(list(value = trimws(remaining), rest = ""))
      value <- trimws(substr(remaining, 1L, next_clause[[1L]] - 1L))
      list(value = value, rest = substring(remaining, next_clause[[1L]]))
    },
    parse_filters = function(where, params) {
      if (!nzchar(where)) return(list())
      if (identical(trimws(where), "0")) return(list())
      state <- new.env(parent = emptyenv()); state$params <- as.list(params); state$index <- 0L
      parts <- strsplit(where, "(?i)\\s+AND\\s+", perl = TRUE)[[1L]]
      lapply(parts, private$parse_filter, state = state)
    },
    parse_filter = function(text, state) {
      text <- trimws(text)
      contains <- regexec("^instr\\s*\\(\\s*lower\\s*\\(\\s*([A-Za-z_.]+)\\s*\\)\\s*,\\s*lower\\s*\\(\\s*\\?\\s*\\)\\s*\\)\\s*>\\s*0$",
        text, ignore.case = TRUE, perl = TRUE)
      found <- regmatches(text, contains)[[1L]]
      if (length(found)) return(list(column = private$column_name(found[[2L]]), operator = "contains", value = private$next_parameter(state)))
      private$parse_simple_filter(text, state)
    },
    parse_simple_filter = function(text, state) {
      pattern <- "^([A-Za-z_.]+)\\s*(=|!=|<>|>=|<=|>|<|LIKE|IS NOT NULL)\\s*(.*)$"
      found <- regmatches(text, regexec(pattern, text, ignore.case = TRUE, perl = TRUE))[[1L]]
      if (!length(found)) return(private$parse_in_filter(text, state))
      column <- private$column_name(found[[2L]]); operator <- toupper(found[[3L]])
      if (operator == "IS NOT NULL") return(list(column = column, operator = "NOT_NULL", value = NULL))
      value <- private$parse_value(found[[4L]], state)
      operator <- switch(operator, "=" = "==", "<>" = "!=", "LIKE" = "LIKE", operator)
      list(column = column, operator = operator, value = value)
    },
    parse_in_filter = function(text, state) {
      found <- regmatches(text, regexec("^([A-Za-z_.]+)\\s+IN\\s*\\((.*)\\)$", text,
        ignore.case = TRUE, perl = TRUE))[[1L]]
      if (!length(found)) stop("Condição SQL não suportada: ", text, call. = FALSE)
      tokens <- trimws(strsplit(found[[3L]], ",", fixed = TRUE)[[1L]])
      values <- lapply(tokens, private$parse_value, state = state)
      list(column = private$column_name(found[[2L]]), operator = "%in%", value = unlist(values, use.names = FALSE))
    },
    parse_value = function(token, state) {
      token <- trimws(token)
      if (identical(token, "?")) return(private$next_parameter(state))
      if (grepl("^'.*'$", token)) return(gsub("''", "'", substring(token, 2L, nchar(token) - 1L), fixed = TRUE))
      if (toupper(token) == "NULL") return(NA)
      number <- suppressWarnings(as.numeric(token))
      if (is.finite(number)) return(number)
      stop("Valor SQL não suportado: ", token, call. = FALSE)
    },
    next_parameter = function(state) {
      state$index <- state$index + 1L
      if (state$index > length(state$params)) stop("Parâmetros SQL insuficientes.", call. = FALSE)
      state$params[[state$index]]
    },
    column_name = function(value) {
      value <- sub("^.*\\.", "", value)
      if (tolower(value) == "rowid") "._rowid" else value
    },
    parse_projection = function(expression) {
      expression <- trimws(expression)
      distinct <- grepl("^DISTINCT\\s+", expression, ignore.case = TRUE)
      expression <- sub("^DISTINCT\\s+", "", expression, ignore.case = TRUE)
      fields <- private$split_csv(expression)
      if (identical(fields, "*")) return(list(distinct = distinct, aggregate = NULL,
        group = character(), columns = "*", names = character(), rename = NULL))
      aggregate_indexes <- which(grepl("^COUNT\\s*\\(", fields, ignore.case = TRUE))
      if (length(aggregate_indexes)) return(private$projection_with_aggregate(fields, aggregate_indexes, distinct))
      parsed <- lapply(fields, private$projection_field)
      private$projection_from_fields(parsed, distinct)
    },
    projection_with_aggregate = function(fields, indexes, distinct) {
      if (length(indexes) != 1L) stop("A consulta precisa conter no máximo uma agregação COUNT.", call. = FALSE)
      aggregate <- private$parse_aggregate_field(fields[[indexes]])
      dimensions <- lapply(fields[-indexes], private$projection_field)
      projected <- private$projection_from_fields(dimensions, distinct)
      projected$aggregate <- aggregate
      projected$names <- c(projected$names, aggregate$name)
      projected
    },
    parse_aggregate_field = function(value) {
      found <- regmatches(value, regexec("^COUNT\\s*\\(\\s*(DISTINCT\\s+)?([A-Za-z_][A-Za-z0-9_.]*|\\*)\\s*\\)\\s*(?:AS\\s+)?([A-Za-z_][A-Za-z0-9_]*)?$",
        trimws(value), ignore.case = TRUE, perl = TRUE))[[1L]]
      if (!length(found)) stop("Agregação SQL não suportada: ", value, call. = FALSE)
      list(distinct = nzchar(found[[2L]]), column = private$column_name(found[[3L]]),
        name = if (nzchar(found[[4L]])) found[[4L]] else "COUNT(*)")
    },
    projection_from_fields = function(parsed, distinct) {
      names <- if (length(parsed)) vapply(parsed, `[[`, "", "name") else character()
      columns <- if (length(parsed)) vapply(parsed, `[[`, "", "column") else character()
      rename <- if (length(names)) stats::setNames(columns, names) else NULL
      list(distinct = distinct, aggregate = NULL, group = character(), columns = columns,
        names = names, rename = rename)
    },
    projection_field = function(value) {
      value <- trimws(value)
      found <- regmatches(value, regexec("^([A-Za-z_][A-Za-z0-9_.]*|\\*)\\s+(?:AS\\s+)?([A-Za-z_][A-Za-z0-9_]*)$",
        value, ignore.case = TRUE, perl = TRUE))[[1L]]
      if (length(found)) return(list(column = private$column_name(found[[2L]]), name = found[[3L]]))
      column <- private$column_name(value)
      list(column = column, name = if (column == "._rowid") "rowid" else column)
    },
    split_csv = function(text) trimws(strsplit(text, ",", fixed = TRUE)[[1L]]),
    parse_order = function(value) {
      if (!nzchar(value)) return(list())
      lapply(private$split_csv(value), function(item) {
        found <- regmatches(item, regexec("^([A-Za-z_.]+)(?:\\s+(ASC|DESC))?$", item,
          ignore.case = TRUE, perl = TRUE))[[1L]]
        if (!length(found)) stop("ORDER BY não suportado: ", item, call. = FALSE)
        list(column = private$column_name(found[[2L]]), direction = tolower(if (nzchar(found[[3L]])) found[[3L]] else "asc"))
      })
    },
    aggregate = function(rows, projection) {
      if (is.null(projection$aggregate)) return(private$group_aggregate(rows, projection$group))
      aggregate <- projection$aggregate
      if (!length(projection$group)) return(data.frame(setNames(list(private$count_value(rows, aggregate)), aggregate$name)))
      private$group_aggregate(rows, projection$group, aggregate)
    },
    count_value = function(rows, aggregate) {
      if (identical(aggregate$column, "*") || !isTRUE(aggregate$distinct)) return(as.integer(nrow(rows)))
      as.integer(length(unique(rows[[aggregate$column]][!is.na(rows[[aggregate$column]])])))
    },
    group_aggregate = function(rows, groups, aggregate = NULL) {
      if (!length(groups)) return(rows)
      if (!nrow(rows)) {
        output <- rows[FALSE, groups, drop = FALSE]
        if (!is.null(aggregate)) output[[aggregate$name]] <- integer()
        return(output)
      }
      keys <- do.call(paste, c(lapply(rows[groups], as.character), list(sep = "\034")))
      output <- lapply(unique(keys), function(key) {
        indexes <- which(keys == key); row <- rows[indexes[[1L]], groups, drop = FALSE]
        if (!is.null(aggregate)) row[[aggregate$name]] <- private$count_value(rows[indexes, , drop = FALSE], aggregate)
        row
      })
      do.call(rbind, output)
    },
    parse_group = function(text) if (!nzchar(text)) character() else vapply(private$split_csv(text), private$column_name, ""),
    sort_result = function(rows, order) {
      columns <- vapply(order, `[[`, "", "column")
      directions <- vapply(order, `[[`, "", "direction")
      for (column in columns) if (!column %in% names(rows)) stop("ORDER BY desconhecido: ", column, call. = FALSE)
      indexes <- lapply(seq_along(columns), function(index) {
        values <- xtfrm(rows[[columns[[index]]]])
        if (directions[[index]] == "desc") -values else values
      })
      rows[do.call(base::order, c(indexes, list(na.last = TRUE, method = "radix"))), , drop = FALSE]
    },
    rename_projection = function(rows, projection) {
      if (is.null(projection$rename)) return(rows)
      output_names <- names(rows)
      for (alias in names(projection$rename)) {
        index <- match(unname(projection$rename[[alias]]), output_names)
        if (!is.na(index)) output_names[[index]] <- alias
      }
      names(rows) <- output_names
      rows
    },
    empty_query = function(projection, table) {
      if (!is.null(projection$aggregate) && !length(projection$group)) {
        return(data.frame(setNames(list(0L), projection$aggregate$name)))
      }
      if (!length(projection$names) && identical(projection$columns, "*")) {
        return(private$table_store$select(table)[FALSE, , drop = FALSE])
      }
      columns <- projection$names
      types <- private$table_store$select(table, columns = columns)[FALSE, , drop = FALSE]
      if (!length(columns)) return(data.frame())
      as.data.frame(types,
        stringsAsFactors = FALSE)
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
