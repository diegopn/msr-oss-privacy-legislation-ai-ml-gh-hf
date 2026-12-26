DatabaseManager <- R6::R6Class("DatabaseManager",
  public = list(
    staging = NULL, target = NULL,
    initialize = function(config, pilot = FALSE, platform = NULL, type = NULL,
                          target_path = NULL, staging_path = NULL, resume = FALSE) {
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
      private$initialize_staging_directory(resume)
    },
    promote = function() {
      target <- self$target
      if (identical(normalizePath(self$staging, mustWork = FALSE), normalizePath(target, mustWork = FALSE))) {
        return(invisible(target))
      }
      dir.create(dirname(target), recursive = TRUE, showWarnings = FALSE)
      previous <- NULL
      if (dir.exists(target)) {
        previous <- tempfile(paste0(".", basename(target), ".previous-"), dirname(target))
        if (!file.rename(target, previous)) stop("Não foi possível preservar a coleta ativa.", call. = FALSE)
      }
      if (!file.rename(self$staging, target)) {
        if (!is.null(previous)) file.rename(previous, target)
        stop("Não foi possível ativar a coleta Parquet.", call. = FALSE)
      }
      if (!is.null(previous)) unlink(previous, recursive = TRUE, force = TRUE)
      invisible(target)
    },
    preserve_failure = function() {
      if (!dir.exists(self$staging)) return(invisible(NULL))
      if (grepl("-failed$", self$staging)) {
        message("Coleta parcial preservada em: ", self$staging)
        return(invisible(self$staging))
      }
      destination <- paste0(self$staging, "-failed")
      if (!file.rename(self$staging, destination)) destination <- self$staging
      message("Coleta parcial preservada em: ", destination)
      invisible(destination)
    }
  ),
  private = list(
    config = NULL, pilot = FALSE, platform = NULL, type = NULL,
    new_staging_path = function() {
      label <- if (is.null(private$type)) private$platform else paste(private$platform, private$type, sep = "-")
      root <- private$config$path(file.path(private$config$settings$paths$parquet, "staging"))
      tempfile(paste0("staging-", label, "-"), root)
    },
    initialize_staging_directory = function(resume) {
      dir.create(dirname(self$target), recursive = TRUE, showWarnings = FALSE)
      if (dir.exists(self$staging) && length(list.files(self$staging, all.files = TRUE, no.. = TRUE)) &&
          !isTRUE(resume)) {
        stop("O diretório de staging já contém dados: ", self$staging, call. = FALSE)
      }
      if (!dir.exists(self$staging) && !dir.create(self$staging, recursive = TRUE, showWarnings = FALSE)) {
        stop("Não foi possível criar o staging Parquet.", call. = FALSE)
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
