ProjectBootstrap <- R6::R6Class("ProjectBootstrap",
  public = list(
    initialize = function(root) {
      private$root <- normalizePath(root, mustWork = TRUE)
    },
    run = function(args = character(), started = NULL) {
      if (length(args) && identical(args[[1L]], "--internal")) {
        if (length(args) < 2L) stop("Informe uma ação interna válida.", call. = FALSE)
        return(self$run_internal(args[[2L]], args[-c(1L, 2L)]))
      }
      help_requested <- !length(args) || (length(args) == 1L && args[[1L]] %in% c("--help", "-h"))
      environment <- private$load_environment(check_dependencies = !help_requested)
      environment$ProjectApplication$new(private$root, environment, started = started)$run(args)
    },
    run_internal = function(action, arguments = character()) {
      private$validate_internal(action, arguments)
      packages <- c("R6", "yaml", "jsonlite", "httr2", "digest", "arrow", "dplyr")
      if (action == "tests") packages <- c(packages, "testthat", "cyclocomp")
      private$dependencies(packages)
      environment <- private$load_environment(check_dependencies = FALSE)
      config <- environment$ProjectConfig$new(private$root)
      private$execute_internal(action, arguments, environment, config)
    }
  ), private = list(
    root = NULL,
    validate_internal = function(action, arguments) {
      actions <- c("tests", "prepare-site")
      if (!action %in% actions) stop("Ação interna inválida", call. = FALSE)
      private$validate_no_internal_args(arguments)
    },
    validate_no_internal_args = function(arguments) {
      if (length(arguments)) stop("A ação interna não recebe argumentos.", call. = FALSE)
      invisible(TRUE)
    },
    validate_inspect_args = function(arguments) {
      if (length(arguments) != 1L) stop("Informe o caminho do banco legado para inspeção.", call. = FALSE)
      invisible(TRUE)
    },
    validate_migration_args = function(arguments) {
      valid <- length(arguments) == 1L || (length(arguments) == 2L &&
        identical(arguments[[2L]], "--completed-model"))
      if (!valid) stop("Informe o banco legado e, opcionalmente, --completed-model com evidência de conclusão.", call. = FALSE)
      invisible(TRUE)
    },
    execute_internal = function(action, arguments, environment, config) {
      if (action == "tests") return(environment$TestRunner$new(config, environment)$run())
      if (action == "prepare-site") return(environment$SiteWriter$new(config)$prepare())
    },
    dependencies = function(packages = c("R6", "yaml", "jsonlite", "httr2", "digest", "arrow", "dplyr")) {
      missing <- packages[!vapply(packages, requireNamespace, logical(1), quietly = TRUE)]
      if (length(missing)) stop("Dependências ausentes: ", paste(missing, collapse = ", "),
                                ". Consulte a seção de instalação no README.", call. = FALSE)
    },
    load_environment = function(check_dependencies = TRUE) {
      if (check_dependencies) private$dependencies()
      environment <- new.env(parent = globalenv())
      files <- list.files(file.path(private$root, "src"), "\\.R$", recursive = TRUE,
                          full.names = TRUE)
      files <- files[basename(files) != "bootstrap.R"]
      for (file in sort(files)) sys.source(file, envir = environment)
      env_file <- file.path(private$root, ".env")
      if (file.exists(env_file)) readRenviron(env_file)
      environment
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
