DatabaseManager <- R6::R6Class("DatabaseManager",
  public = list(
    staging = NULL, target = NULL,
    initialize = function(config, pilot = FALSE, fresh = FALSE, platform = NULL, type = NULL,
                          target_path = NULL, source_path = NULL, staging_path = NULL) {
      private$config <- config
      private$pilot <- isTRUE(pilot)
      if (!private$pilot && (length(platform) != 1L || !platform %in% c("github", "huggingface"))) {
        stop("Informe a plataforma da coleta.", call. = FALSE)
      }
      private$platform <- if (private$pilot) "pilot" else platform
      private$type <- type
      if (!is.null(type) && (!identical(platform, "huggingface") ||
          !type %in% c("model", "dataset", "space", "kernel"))) {
        stop("Tipo Hugging Face inválido.", call. = FALSE)
      }
      self$target <- if (is.null(target_path)) config$database_path(platform, type, private$pilot) else
        private$inside_project(target_path)
      self$staging <- if (is.null(staging_path)) private$new_staging_path() else private$inside_project(staging_path)
      private$source_path <- if (is.null(source_path)) NULL else private$inside_project(source_path)
      private$prepare_staging(isTRUE(fresh))
    },
    promote = function() {
      target <- self$target
      if (identical(normalizePath(self$staging, mustWork = FALSE), normalizePath(target, mustWork = FALSE))) {
        private$promoted <- TRUE
        return(invisible(target))
      }
      dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
      if (dir.exists(target)) {
        private$previous <- tempfile(paste0(".", basename(target), ".previous-"), dirname(target))
        if (!file.rename(target, private$previous)) stop("Não foi possível preservar a coleta ativa.", call. = FALSE)
      }
      private$had_target <- !is.null(private$previous)
      if (!file.rename(self$staging, target)) {
        if (!is.null(private$previous)) file.rename(private$previous, target)
        stop("Não foi possível ativar a coleta Parquet.", call. = FALSE)
      }
      private$promoted <- TRUE
      if (private$pilot && !is.null(private$previous)) {
        unlink(private$previous, recursive = TRUE, force = TRUE)
        private$previous <- NULL
      }
      invisible(target)
    },
    rollback_promotion = function() {
      if (!private$promoted) return(invisible(FALSE))
      if (private$had_target && !is.null(private$previous) && dir.exists(private$previous)) {
        if (dir.exists(self$target)) unlink(self$target, recursive = TRUE, force = TRUE)
        if (!file.rename(private$previous, self$target)) {
          stop("Falha ao restaurar a geração anterior: ", self$target, call. = FALSE)
        }
      } else if (!is.null(private$previous)) {
        unlink(self$target, recursive = TRUE, force = TRUE)
        file.rename(private$previous, self$target)
      } else unlink(self$target, recursive = TRUE, force = TRUE)
      private$promoted <- FALSE
      invisible(TRUE)
    },
    preserve_failure = function() {
      if (!dir.exists(self$staging)) return(invisible(NULL))
      destination <- paste0(self$staging, "-failed")
      if (!file.rename(self$staging, destination)) destination <- self$staging
      message("Coleta parcial preservada em: ", destination)
      invisible(destination)
    }
  ),
  private = list(
    config = NULL, pilot = FALSE, platform = NULL, type = NULL, source_path = NULL,
    previous = NULL, had_target = FALSE, promoted = FALSE,
    new_staging_path = function() {
      label <- if (is.null(private$type)) private$platform else paste(private$platform, private$type, sep = "-")
      tempfile(paste0(".staging-", label, "-"), dirname(self$target))
    },
    prepare_staging = function(fresh) {
      private$initialize_staging_directory()
      source <- private$staging_source(fresh)
      if (is.null(source)) return(invisible(TRUE))
      private$copy_staging_source(source)
    },
    initialize_staging_directory = function() {
      dir.create(dirname(self$target), recursive = TRUE, showWarnings = FALSE)
      if (dir.exists(self$staging) && length(list.files(self$staging, all.files = TRUE, no.. = TRUE))) {
        stop("O diretório de staging já contém dados: ", self$staging, call. = FALSE)
      }
      if (!dir.exists(self$staging) && !dir.create(self$staging, recursive = TRUE, showWarnings = FALSE)) {
        stop("Não foi possível criar o staging Parquet.", call. = FALSE)
      }
      invisible(TRUE)
    },
    staging_source = function(fresh) {
      if (fresh) return(NULL)
      if (!is.null(private$source_path)) return(private$source_path)
      if (dir.exists(self$target)) self$target else NULL
    },
    copy_staging_source = function(source) {
      if (!dir.exists(source)) stop("Uma fonte Parquet precisa ser um diretório: ", source, call. = FALSE)
      files <- list.files(source, all.files = TRUE, no.. = TRUE, full.names = TRUE)
      if (length(files) && !file.copy(files, self$staging, recursive = TRUE)) {
        stop("Não foi possível preparar staging a partir da geração anterior.", call. = FALSE)
      }
      invisible(TRUE)
    },
    inside_project = function(path) {
      value <- path.expand(as.character(path)[[1L]])
      if (grepl("(^|[/\\\\])\\.\\.([/\\\\]|$)", value)) {
        stop("Caminho de coleta fora do projeto.", call. = FALSE)
      }
      requested <- normalizePath(if (grepl("^/", value)) value else private$config$path(value),
        mustWork = FALSE)
      ancestor <- requested
      suffix <- character()
      while (!file.exists(ancestor) && !dir.exists(ancestor)) {
        name <- basename(ancestor)
        parent <- dirname(ancestor)
        if (identical(parent, ancestor)) stop("Caminho de coleta fora do projeto.", call. = FALSE)
        suffix <- c(name, suffix)
        ancestor <- parent
      }
      full <- normalizePath(ancestor, mustWork = TRUE)
      if (length(suffix)) full <- do.call(file.path, c(list(full), as.list(suffix)))
      root <- normalizePath(private$config$root, mustWork = TRUE)
      if (!startsWith(full, paste0(root, "/"))) stop("Caminho de coleta fora do projeto.", call. = FALSE)
      full
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
