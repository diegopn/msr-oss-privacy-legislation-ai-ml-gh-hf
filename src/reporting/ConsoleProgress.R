ConsoleProgress <- R6::R6Class("ConsoleProgress",
  public = list(
    enabled = TRUE,
    initialize = function(clock = NULL, write = NULL, terminal = isatty(stdout()), enabled = TRUE) {
      private$clock <- if (is.null(clock)) function() as.numeric(Sys.time()) else clock
      private$write <- if (is.null(write)) function(text) { cat(text); flush.console() } else write
      private$terminal <- isTRUE(terminal)
      self$enabled <- isTRUE(enabled)
    },
    begin = function(label, steps, started = NULL) {
      now <- private$clock()
      private$started <- if (is.null(started)) now else started
      private$last_report <- now
      private$steps <- steps
      private$index <- 0L
      private$active <- TRUE
      private$stage_started <- NULL
      private$scope_started <- NULL
      private$stage_label <- ""
      private$context <- ""
      private$counts <- NULL
      self$event(label)
    },
    stage = function(label, counts = NULL) {
      private$index <- private$index + 1L
      private$stage_label <- label
      private$stage_started <- private$clock()
      private$scope_started <- NULL
      private$context <- ""
      private$counts <- counts
      self$event(sprintf("\n[%d/%d] %s", private$index, private$steps, label))
      self$activity("Iniciando")
    },
    scope = function(label, context = label, timer = "Busca") {
      private$scope_started <- private$clock()
      private$timer <- timer
      private$context <- context
      self$event(label)
    },
    activity = function(label, context = NULL) {
      private$activity_label <- label
      if (!is.null(context)) private$context <- context
      self$tick()
    },
    set_dashboard = function(title, rows) {
      required <- c("id", "label")
      if (!is.data.frame(rows) || !all(required %in% names(rows))) {
        stop("O painel exige uma tabela com id e label.", call. = FALSE)
      }
      self$clear()
      private$dashboard_title <- as.character(title[[1L]])
      private$dashboard_rows <- data.frame(id = as.character(rows$id),
        label = as.character(rows$label),
        status = private$row_values(rows, "status", "Aguardando"),
        detail = private$row_values(rows, "detail", ""),
        metrics = private$row_values(rows, "metrics", ""), stringsAsFactors = FALSE)
      private$dashboard_metrics <- data.frame(id = character(), label = character(), value = numeric(),
        stringsAsFactors = FALSE)
      private$render_dashboard()
      invisible(TRUE)
    },
    update_dashboard = function(id, status = NULL, detail = NULL, metrics = NULL, render = TRUE) {
      index <- match(as.character(id[[1L]]), private$dashboard_rows$id)
      if (is.na(index)) return(invisible(FALSE))
      if (!is.null(status)) private$dashboard_rows$status[[index]] <- as.character(status[[1L]])
      if (!is.null(detail)) private$dashboard_rows$detail[[index]] <- as.character(detail[[1L]])
      if (!is.null(metrics)) private$dashboard_rows$metrics[[index]] <- as.character(metrics[[1L]])
      if (isTRUE(render)) private$render_dashboard()
      invisible(TRUE)
    },
    update_dashboard_metric = function(id, label, value, render = TRUE) {
      metric_id <- as.character(id[[1L]])
      metric_value <- suppressWarnings(as.numeric(value[[1L]]))
      if (!nzchar(metric_id) || length(metric_value) != 1L || is.na(metric_value) || !is.finite(metric_value)) {
        stop("A métrica do painel exige um identificador e um valor numérico finito.", call. = FALSE)
      }
      index <- match(metric_id, private$dashboard_metrics$id)
      if (is.na(index)) {
        private$dashboard_metrics <- rbind(private$dashboard_metrics, data.frame(
          id = metric_id, label = as.character(label[[1L]]), value = metric_value,
          stringsAsFactors = FALSE))
      } else {
        private$dashboard_metrics$label[[index]] <- as.character(label[[1L]])
        private$dashboard_metrics$value[[index]] <- metric_value
      }
      if (isTRUE(render)) private$render_dashboard()
      invisible(TRUE)
    },
    dashboard_metric_total = function(ids) {
      indexes <- match(as.character(ids), private$dashboard_metrics$id)
      sum(private$dashboard_metrics$value[indexes[!is.na(indexes)]], na.rm = TRUE)
    },
    has_dashboard_row = function(id) as.character(id[[1L]]) %in% private$dashboard_rows$id,
    tick = function() {
      if (!self$enabled || !private$active) return(invisible(TRUE))
      now <- private$clock()
      if (is.null(private$dashboard_title) && now - private$last_report >= 300) self$report()
      if (private$terminal && now - private$last_frame >= 0.2) private$frame(now)
      invisible(TRUE)
    },
    report = function(label = "Progresso", counts = TRUE) {
      if (!self$enabled || !private$active) return(invisible(NULL))
      now <- private$clock()
      fields <- c(label, if (label == "Progresso") private$description(), private$timing(now))
      text <- paste(fields, collapse = " | ")
      if (counts && !is.null(private$counts)) text <- paste0(text, "\n  ", private$counts())
      self$event(text)
      if (!private$terminal && !is.null(private$dashboard_title)) private$render_dashboard()
      private$last_report <- now
    },
    event = function(text) {
      if (!self$enabled) return(invisible(NULL))
      self$clear()
      private$write(paste0(text, "\n"))
      if (private$terminal && !is.null(private$dashboard_title)) private$render_dashboard()
    },
    clear = function() {
      if (private$dashboard_visible) private$erase_dashboard() else if (private$visible) {
        private$write("\033[1G\033[2K")
      }
      private$visible <- FALSE
      private$last_frame <- -Inf
    },
    finish = function(label) {
      private$active <- FALSE
      message <- paste0(label, " | Total: ", private$format_duration(private$clock() - private$started))
      if (!is.null(private$dashboard_title)) {
        private$render_dashboard()
        private$write(paste0(message, "\n"))
      } else self$event(message)
    },
    wait = function(seconds, sleep, clock, reason = NULL) {
      until <- clock() + max(0, seconds)
      activity <- private$activity_label
      while ((remaining <- until - clock()) > 0) {
        if (!is.null(reason)) self$activity(paste(reason, "| faltam", private$format_duration(remaining)))
        interval <- if (!self$enabled) remaining else if (private$terminal) 0.2 else 300
        sleep(min(remaining, interval))
        self$tick()
      }
      private$activity_label <- activity
    },
    duration = function(seconds) private$format_duration(seconds)
  ),
  private = list(
    clock = NULL, write = NULL, terminal = FALSE, active = FALSE, visible = FALSE,
    started = NULL, stage_started = NULL, scope_started = NULL, steps = 0L, index = 0L,
    stage_label = "", context = "", activity_label = "", timer = "Busca", counts = NULL,
    last_report = 0, last_frame = -Inf, frame_index = 0L,
    dashboard_title = NULL, dashboard_rows = data.frame(id = character(), label = character(),
      status = character(), detail = character(), metrics = character()),
    dashboard_metrics = data.frame(id = character(), label = character(), value = numeric()),
    dashboard_visible = FALSE, dashboard_height = 0L,
    row_values = function(rows, field, default) {
      if (field %in% names(rows)) as.character(rows[[field]]) else rep(default, nrow(rows))
    },
    render_dashboard = function() {
      if (!self$enabled) return(invisible(NULL))
      now <- private$clock()
      if (private$terminal && private$dashboard_visible) private$erase_dashboard()
      lines <- private$dashboard_lines(now)
      private$write(paste0(paste(lines, collapse = "\n"), "\n"))
      private$dashboard_height <- length(lines)
      private$dashboard_visible <- private$terminal
      private$last_frame <- now
      invisible(TRUE)
    },
    erase_dashboard = function() {
      if (!private$dashboard_visible) return(invisible(NULL))
      private$write(paste0("\033[", private$dashboard_height, "A\033[J"))
      private$dashboard_visible <- FALSE
      invisible(TRUE)
    },
    dashboard_lines = function(now) {
      width <- private$line_width()
      label_width <- min(18L, max(8L, max(nchar(private$dashboard_rows$label, type = "width"), 0L)))
      status_width <- min(13L, max(8L, max(nchar(private$dashboard_rows$status, type = "width"), 0L)))
      detail_width <- max(8L, width - label_width - status_width - 9L)
      rows <- vapply(seq_len(nrow(private$dashboard_rows)), function(index) {
        private$dashboard_line(index, label_width, status_width, detail_width)
      }, "")
      metrics <- vapply(seq_len(nrow(private$dashboard_metrics)), private$dashboard_metric_line, "", width = width)
      lines <- c(private$dashboard_title, metrics, rows)
      if (private$active) lines <- c(lines, private$dashboard_activity(now, width))
      lines
    },
    dashboard_line = function(index, label_width, status_width, detail_width) {
      row <- private$dashboard_rows[index, , drop = FALSE]
      values <- c(row$detail[[1L]], row$metrics[[1L]])
      detail <- paste(values[nzchar(values)], collapse = " · ")
      detail <- private$truncate(detail, detail_width)
      paste0("  ", private$pad(row$label[[1L]], label_width), " | ",
        private$pad(row$status[[1L]], status_width), " | ", detail)
    },
    dashboard_metric_line = function(index, width) {
      metric <- private$dashboard_metrics[index, , drop = FALSE]
      value <- private$format_count(metric$value[[1L]])
      label_width <- max(1L, width - nchar(value, type = "width") - 4L)
      paste0("  ", private$truncate(metric$label[[1L]], label_width), ": ", value)
    },
    dashboard_activity = function(now, width) {
      frames <- c("⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏")
      private$frame_index <- private$frame_index %% length(frames) + 1L
      symbol <- if (private$terminal) frames[[private$frame_index]] else "Em andamento"
      description <- private$description()
      timer_start <- if (is.null(private$scope_started)) private$stage_started else private$scope_started
      timer_label <- if (is.null(private$scope_started)) "Etapa" else private$timer
      timing <- if (is.null(timer_start)) "" else paste0(timer_label, ": ",
        private$format_duration(now - timer_start))
      details <- c(description, timing)
      text <- paste(details[nzchar(details)], collapse = " | ")
      activity <- private$truncate(paste0("  ", symbol, " ", text), width)
      total <- paste0("     Tempo Total da Coleta: ", private$format_duration(now - private$started))
      c(activity, total)
    },
    line_width = function() {
      width <- suppressWarnings(as.integer(Sys.getenv("COLUMNS", "")))
      if (length(width) != 1L || is.na(width) || width < 40L) width <- getOption("width", 80L)
      min(100L, max(40L, width - 2L))
    },
    truncate = function(text, width) {
      if (width < 1L) return("")
      if (nchar(text, type = "width") <= width) return(text)
      if (width < 4L) return(substr(text, 1L, width))
      paste0(substr(text, 1L, width - 1L), "…")
    },
    pad = function(text, width) {
      value <- private$truncate(text, width)
      paste0(value, strrep(" ", max(0L, width - nchar(value, type = "width"))))
    },
    format_duration = function(seconds) {
      seconds <- floor(max(0, seconds))
      days <- seconds %/% 86400
      text <- sprintf("%02d:%02d:%02d", (seconds %% 86400) %/% 3600,
        (seconds %% 3600) %/% 60, seconds %% 60)
      if (days > 0) paste0(days, "d ", text) else text
    },
    format_count = function(value) format(value, big.mark = ".", decimal.mark = ",",
      scientific = FALSE, trim = TRUE),
    description = function() {
      fields <- c(private$stage_label, private$context, private$activity_label)
      paste(fields[nzchar(fields)], collapse = " | ")
    },
    timing = function(now) {
      total <- paste0("Total: ", private$format_duration(now - private$started))
      if (is.null(private$stage_started)) return(total)
      start <- if (is.null(private$scope_started)) private$stage_started else private$scope_started
      label <- if (is.null(private$scope_started)) "Etapa" else private$timer
      paste0(label, ": ", private$format_duration(now - start), " | ", total)
    },
    frame = function(now) {
      if (!is.null(private$dashboard_title)) {
        private$render_dashboard()
        return(invisible(NULL))
      }
      frames <- c("⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏")
      private$frame_index <- private$frame_index %% length(frames) + 1L
      tail <- paste0(" | ", private$timing(now))
      terminal_width <- suppressWarnings(as.integer(Sys.getenv("COLUMNS", "")))
      if (length(terminal_width) != 1L || is.na(terminal_width) || terminal_width < 20L) {
        terminal_width <- getOption("width", 80L)
      }
      # R and COLUMNS can over-report narrow terminal panes.
      terminal_width <- min(terminal_width, 72L)
      width <- max(1L, terminal_width - nchar(tail, type = "width") - 5L)
      available <- min(22L, max(0L, width - nchar(private$activity_label, type = "width") - 3L))
      context <- substr(private$context, 1L, available)
      if (nchar(private$context, type = "width") > available && available >= 4L) {
        context <- paste0(substr(context, 1L, available - 3L), "...")
      }
      fields <- c(context, private$activity_label)
      label <- paste(fields[nzchar(fields)], collapse = " | ")
      text <- paste0(frames[[private$frame_index]], " ", substr(label, 1L, width), tail)
      private$write(paste0("\033[1G\033[2K", text))
      private$visible <- TRUE
      private$last_frame <- now
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
