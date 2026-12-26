ParquetTableStore <- R6::R6Class("ParquetTableStore",
  public = list(
    path = NULL,
    initialize = function(path, config, readonly = FALSE) {
      self$path <- path.expand(as.character(path)[[1L]])
      private$config <- config
      private$readonly <- isTRUE(readonly)
      private$storage <- ParquetStorage$new(config)
      private$source_roots <- private$resolve_source_roots()
      private$buffers <- new.env(parent = emptyenv())
      private$key_indexes <- new.env(parent = emptyenv())
      private$sequences <- new.env(parent = emptyenv())
      if (private$readonly && !dir.exists(self$path)) stop("Coleta Parquet ausente: ", self$path, call. = FALSE)
      if (!private$readonly) dir.create(self$path, recursive = TRUE, showWarnings = FALSE)
      for (table in names(private$schema())) assign(table, private$empty_frame(table), private$buffers)
    },
    append = function(table, values, key_cols = character(), conflict = c("append", "ignore", "replace")) {
      if (private$readonly) stop("O armazenamento Parquet foi aberto somente para leitura.", call. = FALSE)
      conflict <- match.arg(conflict)
      private$validate_table(table)
      row <- private$normalize_record(table, values)
      key_cols <- as.character(key_cols)
      prior <- if (length(key_cols)) private$find_key(table, key_cols, row) else NULL
      if (!is.null(prior) && conflict == "ignore") return(invisible(FALSE))
      if (!is.null(prior) && conflict == "replace") row$._rowid <- prior$._rowid[[1L]]
      row$._rowid <- if (is.null(prior) || conflict != "replace") private$next_sequence(table, "rowid") else row$._rowid
      row$._sequence <- private$next_sequence(table, "sequence")
      row$._deleted <- FALSE
      private$mark_key(table, key_cols, row)
      assign(table, rbind(get(table, private$buffers, inherits = FALSE), row), private$buffers)
      if (private$should_flush(table)) private$flush_table(table)
      invisible(TRUE)
    },
    import_batch = function(table, data) {
      private$ensure_writable()
      private$validate_table(table)
      if (!is.data.frame(data)) stop("O lote de importação precisa ser um data.frame.", call. = FALSE)
      prototype <- private$schema()[[table]]
      unexpected <- setdiff(names(data), names(prototype))
      if (length(unexpected)) stop("Colunas não reconhecidas na tabela ", table, ": ",
        paste(unexpected, collapse = ", "), call. = FALSE)
      missing <- setdiff(names(prototype), names(data))
      for (name in missing) data[[name]] <- rep(prototype[[name]][NA_integer_], nrow(data))
      data <- data[, names(prototype), drop = FALSE]
      data <- private$cast_frame(data, prototype)
      if (nrow(data)) {
        data$._rowid <- private$sequence_range(table, "rowid", nrow(data))
        data$._sequence <- private$sequence_range(table, "sequence", nrow(data))
        data$._deleted <- rep(FALSE, nrow(data))
      } else {
        data$._rowid <- integer()
        data$._sequence <- integer()
        data$._deleted <- logical()
      }
      private$write_batch(table, data)
      invisible(nrow(data))
    },
    update = function(table, filters, updates) {
      private$ensure_writable()
      rows <- self$select(table, filters = filters)
      if (!nrow(rows)) return(invisible(0L))
      keys <- private$primary_keys(table)
      for (index in seq_len(nrow(rows))) {
        row <- as.list(rows[index, , drop = FALSE])
        for (name in names(updates)) row[[name]] <- updates[[name]]
        self$append(table, row, keys, "replace")
      }
      invisible(nrow(rows))
    },
    remove = function(table, filters) {
      private$ensure_writable()
      rows <- self$select(table, filters = filters)
      if (!nrow(rows)) return(invisible(0L))
      keys <- private$primary_keys(table)
      if (!length(keys)) stop("A tabela não tem chave para remoção lógica: ", table, call. = FALSE)
      for (index in seq_len(nrow(rows))) {
        row <- as.list(rows[index, , drop = FALSE])
        row$._deleted <- TRUE
        row$._sequence <- private$next_sequence(table, "sequence")
        assign(table, rbind(get(table, private$buffers, inherits = FALSE), private$normalize_record(table, row)),
          private$buffers)
      }
      if (private$should_flush(table)) private$flush_table(table)
      invisible(nrow(rows))
    },
    select = function(table, columns = NULL, filters = list(), order_by = NULL, limit = NULL,
                      distinct = FALSE) {
      private$validate_table(table)
      columns <- private$requested_columns(table, columns, filters, order_by)
      frame <- private$read_projected(table, columns, filters)
      frame <- private$latest_rows(table, frame)
      frame <- private$apply_filters(frame, filters)
      if (!is.null(order_by)) frame <- private$sort_rows(frame, order_by)
      if (isTRUE(distinct) && nrow(frame)) frame <- unique(frame)
      if (!is.null(limit)) frame <- head(frame, as.integer(limit))
      private$project_result(frame, columns)
    },
    flush = function() {
      if (private$readonly) return(invisible(TRUE))
      for (table in ls(private$buffers, all.names = TRUE)) private$flush_table(table)
      invisible(TRUE)
    },
    verify_integrity = function() {
      for (table in names(private$schema())) private$verify_table(table)
      TRUE
    },
    has_table = function(table) {
      private$validate_table(table)
      any(vapply(private$source_roots, function(root) {
        length(unlist(private$read_manifest(table, root)$files, use.names = FALSE)) > 0L
      }, logical(1))) ||
        nrow(get(table, private$buffers, inherits = FALSE)) > 0L
    },
    table_names = function() names(private$schema()),
    empty_table = function(table) {
      private$validate_table(table)
      private$empty_frame(table)
    },
    close = function() {
      self$flush()
      private$closed <- TRUE
      invisible(TRUE)
    }
  ),
  private = list(
    config = NULL, readonly = FALSE, storage = NULL, source_roots = NULL, buffers = NULL, key_indexes = NULL,
    sequences = NULL, closed = FALSE,
    schema = function() {
      text <- character()
      integer <- integer()
      base <- function(fields) {
        if (!"repo_type" %in% names(fields)) fields$repo_type <- text
        fields$license <- text
        fields$._rowid <- integer
        fields$._sequence <- integer
        fields$._deleted <- logical()
        fields
      }
      list(
        runs = base(list(run_id = text, platform = text, pilot = integer, status = text, cutoff = text,
          version = text, config_hash = text, started = text, finished = text, type = text)),
        repositories = base(list(repo_key = text, platform = text, repo_type = text, identifier = text,
          status = text, reason = text, payload = text, run_id = text)),
        artifacts = base(list(artifact_key = text, unit_key = text, repo_key = text, platform = text,
          kind = text, created = text, text = text, url = text, payload = text, run_id = text)),
        evidences = base(list(evidence_id = text, unit_key = text, artifact_key = text, platform = text,
          kind = text, label = text, term = text, vocabulary = text, payload = text, run_id = text)),
        problems = base(list(problem_id = integer, run_id = text, code = text, resource = text, detail = text,
          resolved = integer, created = text, recovery_key = text)),
        unavailable = base(list(id = integer, run_id = text, resource = text, reason = text, created = text)),
        responses = base(list(id = integer, run_id = text, url = text, status = integer, sha256 = text,
          path = text, headers = text, attempt = integer, created = text)),
        attempts = base(list(id = integer, run_id = text, url = text, number = integer, status = integer,
          detail = text, created = text)),
        recovery_items = base(list(run_id = text, item_key = text, kind = text, payload = text, status = text,
          created = text, updated = text)),
        recovery_attempts = base(list(attempt_id = integer, run_id = text, item_key = text, pass = integer,
          started = text, finished = text, outcome = text)),
        checkpoints = base(list(run_id = text, type = text, scope = text, cursor = text, item_key = text,
          updated = text)),
        recovery_summaries = base(list(run_id = text, initial_pending = integer, initial_diagnostics = integer,
          pass1_attempted = integer, pass1_resolved = integer, pass1_pending = integer, pass1_created = integer,
          pass2_attempted = integer, pass2_resolved = integer, pass2_created = integer, final_pending = integer,
          final_diagnostics = integer, budget_seconds = double(), elapsed_seconds = double(), started = text,
          finished = text))
      )
    },
    arrow_schema = function(table) {
      prototype <- private$schema()[[table]]
      fields <- lapply(prototype, function(value) {
        if (is.character(value)) return(arrow::utf8())
        if (is.integer(value)) return(arrow::int32())
        if (is.logical(value)) return(arrow::boolean())
        if (is.double(value)) return(arrow::float64())
        stop("Tipo de coluna sem schema Arrow: ", typeof(value), call. = FALSE)
      })
      do.call(arrow::schema, fields)
    },
    primary_keys = function(table) switch(table, runs = "run_id", repositories = "repo_key",
      artifacts = "artifact_key", evidences = "evidence_id", problems = "problem_id",
      unavailable = "id", responses = "id", attempts = "id",
      recovery_items = c("run_id", "item_key"), recovery_attempts = "attempt_id",
      checkpoints = c("run_id", "type", "scope"), recovery_summaries = "run_id", character()),
    validate_table = function(table) {
      if (length(table) != 1L || !table %in% names(private$schema())) stop("Tabela Parquet desconhecida: ", table, call. = FALSE)
      invisible(TRUE)
    },
    empty_frame = function(table) as.data.frame(private$schema()[[table]], stringsAsFactors = FALSE),
    normalize_record = function(table, values) {
      prototype <- private$schema()[[table]]
      row <- as.list(values)
      output <- lapply(names(prototype), function(name) private$cast_value(row[[name]], prototype[[name]]))
      names(output) <- names(prototype)
      as.data.frame(output, stringsAsFactors = FALSE, optional = TRUE)
    },
    cast_value = function(value, prototype) {
      if (is.null(value) || !length(value)) return(prototype[NA_integer_])
      value <- value[[1L]]
      if (is.character(prototype)) return(as.character(value))
      if (is.integer(prototype)) return(suppressWarnings(as.integer(value)))
      if (is.logical(prototype)) return(as.logical(value))
      if (is.double(prototype)) return(as.numeric(value))
      value
    },
    find_key = function(table, key_cols, row) {
      keys <- private$key_index(table, key_cols)
      key <- private$row_key(row, key_cols)
      if (!exists(key, keys, inherits = FALSE)) return(NULL)
      filters <- lapply(key_cols, function(name) list(column = name, operator = "==", value = row[[name]][[1L]]))
      columns <- unique(c(key_cols, "._rowid", "._sequence", "._deleted"))
      values <- private$read_projected(table, columns, filters)
      values <- private$latest_rows(table, values)
      values <- private$apply_filters(values, filters)
      if (nrow(values)) values[which.max(values$._sequence), , drop = FALSE] else NULL
    },
    key_index = function(table, key_cols) {
      index_name <- paste(table, paste(key_cols, collapse = ","), sep = "::")
      if (exists(index_name, private$key_indexes, inherits = FALSE)) return(get(index_name, private$key_indexes))
      keys <- new.env(parent = emptyenv(), hash = TRUE)
      if (length(private$manifest_files(table))) {
        rows <- private$read_projected(table, unique(c(key_cols, "._rowid", "._sequence", "._deleted")), list())
        rows <- private$latest_rows(table, rows)
        if (nrow(rows)) for (index in seq_len(nrow(rows))) assign(private$row_key(rows[index, , drop = FALSE], key_cols),
          as.list(rows[index, , drop = FALSE]), keys)
      }
      assign(index_name, keys, private$key_indexes)
      keys
    },
    row_key = function(row, columns) paste(vapply(columns, function(name) {
      value <- row[[name]][[1L]]
      if (is.na(value)) "<NA>" else enc2utf8(as.character(value))
    }, ""), collapse = "\034"),
    mark_key = function(table, key_cols, row) {
      if (!length(key_cols)) return(invisible(NULL))
      keys <- private$key_index(table, key_cols)
      assign(private$row_key(row, key_cols), as.list(row), keys)
      invisible(TRUE)
    },
    next_sequence = function(table, field) {
      counter_name <- paste(table, field, sep = "::")
      current <- if (exists(counter_name, private$sequences, inherits = FALSE)) get(counter_name, private$sequences) else
        private$max_sequence(table, field)
      current <- current + 1L
      assign(counter_name, current, private$sequences)
      as.integer(current)
    },
    sequence_range = function(table, field, count) {
      counter_name <- paste(table, field, sep = "::")
      current <- if (exists(counter_name, private$sequences, inherits = FALSE)) get(counter_name, private$sequences) else
        private$max_sequence(table, field)
      end <- current + as.integer(count)
      assign(counter_name, end, private$sequences)
      seq.int(current + 1L, end)
    },
    cast_frame = function(data, prototype) {
      for (name in names(prototype)) {
        value <- data[[name]]
        target <- prototype[[name]]
        if (is.character(target)) data[[name]] <- as.character(value)
        else if (is.integer(target)) data[[name]] <- suppressWarnings(as.integer(value))
        else if (is.logical(target)) data[[name]] <- as.logical(value)
        else if (is.double(target)) data[[name]] <- as.numeric(value)
      }
      data
    },
    max_sequence = function(table, field) {
      if (!length(private$manifest_files(table))) return(0L)
      rows <- private$read_projected(table, if (field == "rowid") "._rowid" else "._sequence", list())
      if (!nrow(rows)) return(0L)
      max(rows[[1L]], na.rm = TRUE)
    },
    should_flush = function(table) {
      frame <- get(table, private$buffers, inherits = FALSE)
      thresholds <- private$buffer_thresholds()
      nrow(frame) >= thresholds$rows || as.numeric(object.size(frame)) >= thresholds$bytes
    },
    buffer_thresholds = function() {
      settings <- private$config$settings$parquet
      rows <- if (is.null(settings$buffer_rows)) 25000L else settings$buffer_rows
      bytes <- if (is.null(settings$buffer_bytes)) 64 * 1024^2 else settings$buffer_bytes
      list(rows = as.integer(rows), bytes = as.numeric(bytes))
    },
    flush_table = function(table) {
      frame <- get(table, private$buffers, inherits = FALSE)
      if (!nrow(frame)) return(invisible(TRUE))
      private$write_batch(table, frame)
      assign(table, private$empty_frame(table), private$buffers)
      invisible(TRUE)
    },
    write_batch = function(table, frame) {
      stage <- tempfile(".batch-", self$path)
      if (!dir.create(stage, recursive = TRUE, showWarnings = FALSE)) {
        stop("Não foi possível criar staging de lote Parquet: ", table, call. = FALSE)
      }
      promoted <- character()
      published <- FALSE
      on.exit({
        if (dir.exists(stage)) unlink(stage, recursive = TRUE, force = TRUE)
        if (!published && length(promoted)) unlink(promoted, recursive = TRUE, force = TRUE)
      }, add = TRUE)
      entries <- list()
      groups <- private$license_groups(table, frame)
      for (group in groups) {
        staged_table <- file.path(stage, group$slug, table)
        result <- private$storage$write_parts(group$data, staged_table,
          sequence_col = "._sequence")
        if (!nrow(result$parts)) next
        batch <- private$batch_path(file.path(self$path, group$slug, table), group$data)
        dir.create(dirname(batch), recursive = TRUE, showWarnings = FALSE)
        if (dir.exists(batch) || !file.rename(staged_table, batch)) {
          stop("Não foi possível finalizar lote Parquet: ", table, call. = FALSE)
        }
        promoted <- c(promoted, batch)
        entries <- c(entries, lapply(seq_len(nrow(result$parts)), function(index) list(
          file = file.path(group$slug, table, basename(batch), basename(result$parts$file[[index]])),
          partition = group$slug, rows = as.integer(result$parts$rows[[index]]),
          bytes = as.numeric(result$parts$bytes[[index]]), sha256 = result$parts$sha256[[index]])))
      }
      if (!length(entries)) return(invisible(TRUE))
      private$append_manifest(table, entries)
      published <- TRUE
      invisible(TRUE)
    },
    license_groups = function(table, frame) {
      shared_tables <- c("runs", "problems", "unavailable", "responses", "attempts",
        "recovery_items", "recovery_attempts", "checkpoints", "recovery_summaries")
      slugs <- if (table %in% shared_tables) rep("_shared", nrow(frame)) else
        vapply(as.character(frame$license), private$storage$license_slug, "")
      indices <- split(seq_len(nrow(frame)), factor(slugs, levels = unique(slugs)))
      lapply(names(indices), function(slug) list(slug = slug,
        data = frame[indices[[slug]], , drop = FALSE]))
    },
    append_manifest = function(table, entries) {
      manifest <- private$read_manifest(table)
      manifest$parts <- c(manifest$parts, entries)
      manifest$files <- vapply(manifest$parts, `[[`, "", "file")
      manifest$row_count <- sum(vapply(manifest$parts, `[[`, numeric(1), "rows"))
      private$write_manifest(table, manifest)
      invisible(TRUE)
    },
    batch_path = function(root, frame) {
      sequence <- if (nrow(frame)) max(frame$._sequence, na.rm = TRUE) else 0L
      suffix <- substr(digest::digest(list(sequence, Sys.time(), Sys.getpid()), algo = "sha256"), 1L, 12L)
      file.path(root, sprintf("batch-%010d-%s", as.integer(sequence), suffix))
    },
    table_path = function(table, root = self$path) file.path(root, ".manifests", paste0(table, ".json")),
    manifest_path = function(table, root = self$path) private$table_path(table, root),
    read_manifest = function(table, root = self$path) {
      path <- private$manifest_path(table, root)
      if (!file.exists(path)) return(list(schema_version = 1L, table = table, files = character(), parts = list(), row_count = 0L))
      manifest <- jsonlite::fromJSON(paste(readLines(path, warn = FALSE), collapse = "\n"), simplifyVector = FALSE)
      private$validate_manifest(table, manifest, root)
      manifest
    },
    validate_manifest = function(table, manifest, root) {
      if (!is.list(manifest) || !identical(as.integer(manifest$schema_version), 1L) ||
          !identical(as.character(manifest$table), table) || !is.list(manifest$parts)) {
        stop("Manifesto Parquet inválido para tabela: ", table, call. = FALSE)
      }
      for (part in manifest$parts) private$validate_part(table, part, root)
      invisible(TRUE)
    },
    validate_part = function(table, part, root) {
      relative <- as.character(part$file)
      if (grepl("^/|(^|[/\\\\])\\.\\.([/\\\\]|$)", relative) || !file.exists(file.path(root, relative))) {
        stop("Parte Parquet ausente ou caminho inválido: ", table, "/", relative, call. = FALSE)
      }
      invisible(TRUE)
    },
    write_manifest = function(table, manifest) {
      path <- private$manifest_path(table)
      dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
      temporary <- tempfile(".manifest-", dirname(path))
      on.exit(unlink(temporary), add = TRUE)
      writeLines(jsonlite::toJSON(manifest, auto_unbox = TRUE, null = "null", digits = NA), temporary, useBytes = TRUE)
      if (!file.rename(temporary, path)) stop("Não foi possível atualizar o manifesto Parquet: ", table, call. = FALSE)
      invisible(TRUE)
    },
    read_projected = function(table, columns, filters) {
      physical <- private$dataset_rows(table, columns, filters)
      buffer <- get(table, private$buffers, inherits = FALSE)
      if (nrow(buffer)) physical <- private$bind_selected(physical, buffer, columns)
      physical
    },
    dataset_rows = function(table, columns, filters) {
      files <- private$manifest_files(table)
      if (!length(files)) return(private$empty_frame(table)[, columns, drop = FALSE])
      dataset <- arrow::open_dataset(files, format = "parquet", schema = private$arrow_schema(table))
      if (private$can_filter_before_collect(table, filters)) dataset <- private$filter_dataset(dataset, filters)
      dataset <- dplyr::select(dataset, dplyr::all_of(columns))
      as.data.frame(dplyr::collect(dataset), stringsAsFactors = FALSE)
    },
    manifest_files = function(table) unlist(lapply(private$source_roots, function(root) {
      manifest <- private$read_manifest(table, root)
      file.path(root, unlist(manifest$files, use.names = FALSE))
    }), use.names = FALSE),
    resolve_source_roots = function() {
      composite <- file.path(self$path, "parquet-snapshot.json")
      if (!file.exists(composite)) return(self$path)
      value <- jsonlite::fromJSON(paste(readLines(composite, warn = FALSE), collapse = "\n"), simplifyVector = FALSE)
      roots <- unlist(value$sources, use.names = FALSE)
      if (!identical(as.integer(value$schema_version), 1L) || !length(roots)) {
        stop("Manifesto de snapshot Parquet inválido.", call. = FALSE)
      }
      roots <- vapply(roots, function(path) {
        path <- as.character(path)
        if (grepl("^/|(^|[/\\\\])\\.\\.([/\\\\]|$)", path)) stop("Caminho de snapshot Parquet inválido.", call. = FALSE)
        private$config$path(path)
      }, "")
      if (any(!dir.exists(roots))) stop("Diretório de tipo Hugging Face ausente no snapshot.", call. = FALSE)
      unique(roots)
    },
    can_filter_before_collect = function(table, filters) {
      !table %in% c("runs", "repositories", "problems", "recovery_items", "recovery_attempts", "checkpoints") &&
        all(vapply(filters, function(item) item$operator %in% c("==", "!=", ">", ">=", "<", "<=", "%in%"), logical(1)))
    },
    filter_dataset = function(dataset, filters) {
      for (item in filters) {
        expression <- private$filter_expression(item)
        dataset <- dplyr::filter(dataset, !!expression)
      }
      dataset
    },
    filter_expression = function(item) {
      column <- item$column; value <- item$value
      switch(item$operator,
        `==` = rlang::expr(.data[[!!column]] == !!value),
        `!=` = rlang::expr(.data[[!!column]] != !!value),
        `>` = rlang::expr(.data[[!!column]] > !!value),
        `>=` = rlang::expr(.data[[!!column]] >= !!value),
        `<` = rlang::expr(.data[[!!column]] < !!value),
        `<=` = rlang::expr(.data[[!!column]] <= !!value),
        `%in%` = rlang::expr(.data[[!!column]] %in% !!value),
        stop("Operador de filtro Arrow não suportado.", call. = FALSE))
    },
    bind_selected = function(left, right, columns) {
      right <- right[, columns, drop = FALSE]
      if (!nrow(left)) return(right)
      if (!nrow(right)) return(left)
      dplyr::bind_rows(left, right)
    },
    requested_columns = function(table, columns, filters, order_by) {
      all <- names(private$schema()[[table]])
      internal <- private$primary_keys(table)
      requested <- if (is.null(columns) || identical(columns, "*")) all else as.character(columns)
      needed <- unique(c(requested, internal, "._rowid", "._sequence", "._deleted",
        vapply(filters, `[[`, "", "column"), if (is.null(order_by)) character() else vapply(order_by, `[[`, "", "column")))
      setdiff(intersect(all, needed), character())
    },
    latest_rows = function(table, frame) {
      keys <- private$primary_keys(table)
      if (!nrow(frame) || !length(keys) || !all(keys %in% names(frame))) return(frame)
      frame <- frame[order(frame$._sequence, seq_len(nrow(frame))), , drop = FALSE]
      id <- apply(frame[, keys, drop = FALSE], 1L, function(row) paste(ifelse(is.na(row), "<NA>", row), collapse = "\034"))
      frame <- frame[!duplicated(id, fromLast = TRUE), , drop = FALSE]
      frame[!frame$._deleted, , drop = FALSE]
    },
    apply_filters = function(frame, filters) {
      for (item in filters) frame <- private$filter_frame(frame, item)
      frame
    },
    filter_frame = function(frame, item) {
      column <- item$column
      if (!column %in% names(frame)) stop("Coluna desconhecida na consulta: ", column, call. = FALSE)
      value <- item$value; actual <- frame[[column]]
      keep <- switch(item$operator,
        `==` = !is.na(actual) & actual == value,
        `!=` = !is.na(actual) & actual != value,
        `>` = !is.na(actual) & actual > value,
        `>=` = !is.na(actual) & actual >= value,
        `<` = !is.na(actual) & actual < value,
        `<=` = !is.na(actual) & actual <= value,
        `%in%` = !is.na(actual) & actual %in% value,
        `NOT_NULL` = !is.na(actual),
        `LIKE` = grepl(private$like_regex(value), actual, perl = TRUE),
        `contains` = grepl(value, actual, ignore.case = TRUE, fixed = TRUE),
        stop("Operador de filtro não suportado.", call. = FALSE))
      frame[!is.na(keep) & keep, , drop = FALSE]
    },
    like_regex = function(value) paste0("^", gsub("%", ".*", gsub("([.()+*?^$|{}\\[\\]\\\\])", "\\\\\\1", value)), "$") ,
    sort_rows = function(frame, order_by) {
      columns <- vapply(order_by, `[[`, "", "column")
      descending <- vapply(order_by, function(item) identical(item$direction, "desc"), logical(1))
      values <- lapply(seq_along(columns), function(index) if (descending[[index]]) -xtfrm(frame[[columns[[index]]]]) else xtfrm(frame[[columns[[index]]]]))
      frame[do.call(order, c(values, list(na.last = TRUE, method = "radix"))), , drop = FALSE]
    },
    project_result = function(frame, columns) {
      frame <- private$restore_character_columns(frame)
      visible <- if (identical(columns, "*")) names(frame) else columns[!startsWith(columns, "._")]
      frame[, intersect(visible, names(frame)), drop = FALSE]
    },
    restore_character_columns = function(frame) {
      factors <- names(frame)[vapply(frame, is.factor, logical(1))]
      for (column in factors) frame[[column]] <- as.character(frame[[column]])
      frame
    },
    verify_table = function(table) {
      for (root in private$source_roots) {
        if (!file.exists(private$manifest_path(table, root))) next
        manifest <- private$read_manifest(table, root)
        for (part in manifest$parts) {
          path <- file.path(root, part$file)
          size <- as.numeric(file.info(path)$size)
          if (size >= 98 * 1024^2 || size != as.numeric(part$bytes)) stop("Parte Parquet excede o limite ou mudou: ", path, call. = FALSE)
          hash <- digest::digest(file = path, algo = "sha256", serialize = FALSE)
          if (!identical(hash, as.character(part$sha256))) stop("Hash da parte Parquet inválido: ", path, call. = FALSE)
        }
      }
      invisible(TRUE)
    },
    ensure_writable = function() {
      if (private$readonly) stop("O armazenamento Parquet foi aberto somente para leitura.", call. = FALSE)
      invisible(TRUE)
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
