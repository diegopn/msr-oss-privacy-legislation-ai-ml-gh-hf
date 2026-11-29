FixtureFactory <- R6::R6Class("FixtureFactory",
  public = list(
    initialize = function(config) private$config <- config,
    create = function() {
      config <- ProjectConfig$new(private$config$root)
      config$root <- tempfile("privacy-test-")
      dir.create(config$root)
      store <- AuditStore$new(file.path(config$root, "test-collection"), config)
      list(config = config, store = store, cleanup = function() {
        store$close()
        unlink(config$root, recursive = TRUE)
      })
    },
    complete_catalog = function(fixture) {
      config <- fixture$config
      catalog <- CollectionCatalog$new(config)

      github_attempt <- catalog$begin("github", "full")
      github_manager <- DatabaseManager$new(config, platform = "github", fresh = TRUE,
        target_path = github_attempt$staging_path, staging_path = github_attempt$staging_path)
      github_store <- AuditStore$new(github_manager$staging, config)
      github_store$start("github")
      github_run_id <- github_store$run_id
      github_store$finish("completed")
      github_store$close()
      github_manager$promote()
      for (license in config$osi$licenses) catalog$record_scope("github", github_attempt$id,
        license = license$id, status = "completed")
      catalog$mark_attempt("github", github_attempt$id, "completed")
      github_latest <- catalog$activate("github", github_attempt$id)
      CollectionJournal$new(config)$record("github", github_run_id, "completed", config)

      huggingface_attempt <- catalog$begin("huggingface", "full")
      types <- c("model", "dataset", "space", "kernel")
      for (type in types) {
        folder <- c(model = "models", dataset = "datasets", space = "spaces", kernel = "kernels")[[type]]
        type_path <- file.path(huggingface_attempt$staging_path, folder)
        type_manager <- DatabaseManager$new(config, platform = "huggingface", type = type,
          fresh = TRUE, target_path = type_path, staging_path = type_path)
        type_store <- AuditStore$new(type_manager$staging, config)
        type_store$start("huggingface", type = type)
        type_store$finish("completed")
        type_store$close()
        type_manager$promote()
        licenses <- if (type == "space") "__all__" else vapply(config$osi$licenses, `[[`, "", "id")
        for (license in licenses) catalog$record_scope("huggingface", huggingface_attempt$id,
          type = type, license = license, status = "completed")
      }
      catalog$mark_attempt("huggingface", huggingface_attempt$id, "completed")
      huggingface_latest <- catalog$activate("huggingface", huggingface_attempt$id)
      generation <- HuggingFaceCollectionManifest$new(config)$activate_generation(
        list(id = huggingface_latest$id, types = huggingface_latest$type_paths))
      snapshot <- HuggingFaceSnapshotBuilder$new(config)$build(generation)
      list(paths = list(github = catalog$resolve_path(github_latest$path), huggingface = snapshot$path),
        generation = generation, github_run_id = github_run_id)
    },
    response = function(data = list(), status = 200L, headers = list(), text = NULL) {
      if (is.null(text)) {
        text <- ProtocolTools$new()$json(data)
        headers[["content-type"]] <- "application/json"
      }
      list(status = status, headers = headers, body = charToRaw(enc2utf8(text)))
    },
    http = function(fixture, platform, transport) {
      now <- 0
      HttpClient$new(platform, fixture$config, fixture$store, transport,
        clock = function() now, sleep = function(seconds) { now <<- now + seconds })
    }
  ), private = list(config = NULL),
  lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
