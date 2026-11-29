ProjectConfig <- R6::R6Class("ProjectConfig",
  public = list(
    root = NULL, settings = NULL, concepts = NULL, taxonomy = NULL, osi = NULL,
    fingerprint = NULL, stages = NULL, stage_fingerprint = NULL,
    initialize = function(root, file = "config/settings.yml") {
      self$root <- normalizePath(root, mustWork = TRUE)
      self$settings <- yaml::read_yaml(self$path(file))
      self$concepts <- yaml::read_yaml(self$path(self$settings$references$concepts))
      self$taxonomy <- yaml::read_yaml(self$path(self$settings$references$taxonomy))
      self$osi <- jsonlite::fromJSON(self$path(self$settings$eligibility$osi_file),
                                    simplifyVector = FALSE)
      self$stages <- yaml::read_yaml(self$path("config/development-stages.yml"))
      private$validate()
      private$validate_stages()
      self$stage_fingerprint <- digest::digest(self$stages, algo = "sha256")
      # O instrumento humano tem versão própria; não altera a identidade da coleta.
      self$fingerprint <- digest::digest(list(self$settings, self$concepts, self$taxonomy,
                                              self$osi), algo = "sha256")
    },
    path = function(relative) {
      if (grepl("^/", relative)) return(relative)
      file.path(self$root, relative)
    },
    database_path = function(platform = NULL, type = NULL, pilot = FALSE) {
      if (isTRUE(pilot)) return(private$pilot_database_path(type))
      if (length(platform) != 1L || !platform %in% c("github", "huggingface")) {
        stop("Informe a plataforma para localizar o banco oficial.", call. = FALSE)
      }
      if (!is.null(type)) return(private$typed_database_path(platform, type))
      private$platform_database_path(platform)
    },
    reference_status = function() {
      c(concepts = isTRUE(self$concepts$reviewed) && length(self$concepts$concepts) == 20L,
        taxonomy = isTRUE(self$taxonomy$reviewed) && length(self$taxonomy$categories) == 24L)
    },
    require_references = function() {
      status <- self$reference_status()
      if (!all(status)) stop("Referências pendentes: ", paste(names(status)[!status], collapse = ", "),
                            ". Importe e revise as listas do artigo antes da análise científica.",
                            call. = FALSE)
      private$validate_references()
      invisible(TRUE)
    },
    limit = function(name, pilot = FALSE) {
      if (!pilot) return(Inf)
      self$settings$pilot[[name]]
    }
  ),
  private = list(
    pilot_database_path = function(type) {
      if (!is.null(type)) stop("O piloto não aceita tipo Hugging Face.", call. = FALSE)
      catalog <- CollectionCatalog$new(self)
      latest <- catalog$latest("pilot")
      if (!is.null(latest)) return(catalog$resolve_path(latest$path))
      self$path(self$settings$paths$pilot_database)
    },
    typed_database_path = function(platform, type) {
      if (platform != "huggingface" || length(type) != 1L ||
          !type %in% c("model", "dataset", "space", "kernel")) {
        stop("Informe um tipo Hugging Face válido: model, dataset, space ou kernel.", call. = FALSE)
      }
      catalog <- CollectionCatalog$new(self)
      latest <- catalog$latest("huggingface")
      if (!is.null(latest) && !is.null(latest$type_paths[[type]])) {
        return(catalog$resolve_path(latest$type_paths[[type]]))
      }
      candidate <- catalog$read()$platforms$huggingface$types[[type]]
      if (!is.null(candidate$path)) return(catalog$resolve_path(candidate$path))
      key <- switch(type, model = "huggingface_model_database", dataset = "huggingface_dataset_database",
        space = "huggingface_space_database", kernel = "huggingface_kernel_database")
      self$path(self$settings$paths[[key]])
    },
    platform_database_path = function(platform) {
      catalog <- CollectionCatalog$new(self)
      latest <- catalog$latest(platform)
      if (!is.null(latest)) return(catalog$resolve_path(latest$path))
      key <- if (platform == "github") "github_database" else "huggingface_database"
      self$path(self$settings$paths[[key]])
    },
    validate_stages = function() {
      stopifnot(identical(vapply(self$stages$stages, function(x) x$id, ""), sprintf("S%02d", 1:9)),
        nzchar(self$stages$version), identical(self$stages$source_doi, "10.1109/ICSE-SEIP.2019.00042"))
      for (stage in self$stages$stages) {
        stopifnot(all(vapply(stage[c("label", "definition", "inclusion", "exclusion", "llm_adaptation")],
          function(value) is.character(value) && length(value) == 1L && nzchar(value), logical(1))))
      }
    },
    validate = function() {
      s <- self$settings
      database_keys <- c("github_database", "huggingface_database", "huggingface_model_database",
        "huggingface_dataset_database", "huggingface_space_database", "huggingface_kernel_database",
        "pilot_database")
      databases <- unlist(s$paths[database_keys], use.names = FALSE)
      canonical_databases <- vapply(databases, function(path) normalizePath(self$path(path), mustWork = FALSE), "")
      stopifnot(length(s$protocol$laws) == 4L,
                identical(vapply(s$protocol$laws, `[[`, "", "id"),
                          c("GDPR", "CCPA", "CPRA", "Data Protection Act")),
                sum(lengths(lapply(s$protocol$laws, `[[`, "search_terms"))) == 7L,
                sum(lengths(lapply(s$protocol$laws, `[[`, "match_terms"))) == 8L,
                identical(s$protocol$cutoff, "2026-09-22"),
                length(unique(s$ai$topics)) == 24L, s$http$page_size == 100L,
                s$http$attempts == 5L, s$http$timeout == 30L,
                s$parquet$compression %in% c("zstd", "brotli"),
                s$parquet$compression_level > 0L, s$parquet$chunk_size > 0L,
                s$parquet$target_size_bytes > 0L && s$parquet$target_size_bytes < 98 * 1024^2,
                s$sampling$confidence == 0.99, s$sampling$margin == 0.05,
                s$sampling$proportion == 0.5, s$sampling$seed == 20260920,
                length(s$sampling$reviewers) == 2L, !anyDuplicated(s$sampling$reviewers),
                all(nzchar(s$sampling$reviewers)), length(databases) == length(database_keys),
                all(nzchar(databases)),
                !anyDuplicated(canonical_databases))
    },
    validate_references = function() {
      categories <- self$taxonomy$categories
      ids <- vapply(categories, `[[`, "", "id")
      stopifnot(!anyDuplicated(ids), all(nzchar(ids)), nzchar(self$taxonomy$source),
                nzchar(self$concepts$source), nzchar(self$taxonomy$version))
      concepts <- self$concepts$concepts
      stopifnot(!anyDuplicated(vapply(concepts, `[[`, "", "id")))
      for (concept in concepts) {
        for (variant in c("original", "revised")) {
          vocabulary <- concept[[variant]]
          if (variant == "revised" && !length(vocabulary$terms)) next
          stopifnot(!is.null(vocabulary$source), nzchar(vocabulary$source),
                    length(vocabulary$terms) > 0L, all(nzchar(vocabulary$terms)))
        }
      }
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
