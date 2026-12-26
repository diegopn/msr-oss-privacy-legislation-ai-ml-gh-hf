ProtocolContractTests <- R6::R6Class("ProtocolContractTests",
  public = list(
    initialize = function(config, environment) {
      private$config <- config
      private$environment <- environment
      private$factory <- FixtureFactory$new(config)
    },
    run = function() {
      private$cli_help()
      private$huggingface_help_contract()
      private$huggingface_cli_validation()
      private$configuration()
      private$legacy_hf_storage_hash()
      private$time()
      private$license()
      private$ai()
      private$http()
      private$pagination()
      private$hf_throttle()
      private$hf_discussion_pagination()
      private$search()
      private$search_last_page()
      private$search_overlap()
      private$search_unresolved()
      private$search_empty_retry()
      private$search_gap_handling()
      private$search_invalid_pages()
      private$acquisition_gaps()
      private$github_recovery()
      private$pending_issue_exclusion()
      private$collectors()
      private$site_repository_metrics()
      private$collection_optimization()
      private$hf_recovery()
      private$github_cutoff()
      private$hf_filters()
      private$hf_spaces()
      private$hf_kernels()
      private$hf_type_only()
      private$hf_type_resume()
      private$hf_type_partial()
      private$pilot_limits()
      private$site_source()
      private$unavailability()
      private$github_failures()
      private$storage()
      private$huggingface_type_paths()
      private$typed_runs()
      private$pilot_retention()
      private$sampling()
      private$agreement()
      private$analysis()
      private$pipeline()
      private$application()
      private$huggingface_orchestration()
      private$analysis_requires_typed_huggingface()
      private$progress()
      private$structure()
    }
  ),
  private = list(
    config = NULL, environment = NULL, factory = NULL,
    legacy_hf_storage_hash = function() testthat::test_that(
      "coleta HF v1.4 anterior à mudança de armazenamento continua reconhecida", {
        config <- ProjectConfig$new(private$config$root)
        manifest <- HuggingFaceCollectionManifest$new(config)
        run <- data.frame(platform = "huggingface", type = "model", status = "completed", pilot = 0L,
          version = "1.4.0", config_hash = "4612369d89c193389669614da93d4631ad86788bfe5ed0e52c032d0f24ac5954",
          cutoff = config$settings$protocol$cutoff, stringsAsFactors = FALSE)
        testthat::expect_true(manifest$run_compatible("model", run))
        run$config_hash <- "incompatible"
        testthat::expect_false(manifest$run_compatible("model", run))
      }),
    parquet_directory_hash = function(path) {
      files <- list.files(path, pattern = "^(part-[0-9]+\\.parquet|manifest\\.json|parquet-snapshot\\.json)$",
        recursive = TRUE, full.names = TRUE)
      files <- sort(files, method = "radix")
      relative <- substring(files, nchar(path) + 2L)
      hashes <- vapply(files, function(file) digest::digest(file = file, algo = "sha256", serialize = FALSE), "")
      digest::digest(list(files = relative, hashes = hashes), algo = "sha256")
    },
    cli_help = function() testthat::test_that("ajuda pública funciona sem dependências de coleta", {
      library <- tempfile("privacy-cli-library-"); dir.create(library)
      on.exit(unlink(library, recursive = TRUE), add = TRUE)
      testthat::expect_true(file.symlink(find.package("R6"), file.path(library, "R6")))
      command <- file.path(R.home("bin"), "Rscript")
      script <- shQuote(private$config$path("main.R"))
      for (args in list("--help", character())) {
        output <- system2(command, c(script, args), env = c(paste0("R_LIBS_USER=", library),
          paste0("R_LIBS_SITE=", library)), stdout = TRUE, stderr = TRUE)
        status <- attr(output, "status")
        testthat::expect_equal(if (is.null(status)) 0L else status, 0L,
          info = paste(output, collapse = "\n"))
        testthat::expect_true(any(grepl("Modalidades:", output, fixed = TRUE)))
        testthat::expect_false(any(grepl("--internal", output, fixed = TRUE)))
      }
      output <- suppressWarnings(system2(command, c(script, "--internal", "invalid"),
        env = c(paste0("R_LIBS_USER=", library), paste0("R_LIBS_SITE=", library)),
        stdout = TRUE, stderr = TRUE))
      status <- attr(output, "status")
      testthat::expect_equal(if (is.null(status)) 0L else status, 1L,
        info = paste(output, collapse = "\n"))
      testthat::expect_true(any(grepl("Ação interna inválida", output, fixed = TRUE)))
    }),
    huggingface_help_contract = function() testthat::test_that(
      "ajuda CLI lista os quatro comandos HF específicos", {
        app <- ProjectApplication$new(private$config$root, private$environment)
        output <- capture.output(app$run("--help"))
        for (type in c("model", "dataset", "space", "kernel")) {
          testthat::expect_true(any(grepl(paste0("--huggingface-", type), output, fixed = TRUE)))
        }
      }),
    huggingface_cli_validation = function() testthat::test_that(
      "comandos HF inválidos falham antes de abrir bancos", {
        root <- tempfile("privacy-invalid-hf-cli-"); dir.create(root)
        on.exit(unlink(root, recursive = TRUE), add = TRUE)
        file.copy(private$config$path("config"), root, recursive = TRUE)
        app <- ProjectApplication$new(root, private$environment)
        testthat::expect_error(app$run("--huggingface-invalid"), "Opção inválida")
        testthat::expect_error(app$run(c("--huggingface-model", "--huggingface-dataset")), "apenas uma")
        testthat::expect_false(dir.exists(file.path(root, "inputs/data")))
        testthat::expect_false(dir.exists(file.path(root, ".run-lock/huggingface")))
      }),
    configuration = function() testthat::test_that("protocolo e fontes permanecem explícitos", {
      c <- private$config
      testthat::expect_length(c$settings$protocol$laws, 4L)
      testthat::expect_length(c$settings$ai$topics, 24L)
      testthat::expect_equal(sum(lengths(lapply(c$settings$protocol$laws, `[[`, "search_terms"))), 7L)
      testthat::expect_equal(sum(lengths(lapply(c$settings$protocol$laws, `[[`, "match_terms"))), 8L)
      testthat::expect_length(c$concepts$concepts, 20L)
      testthat::expect_length(c$taxonomy$categories, 24L)
      testthat::expect_true(all(c$reference_status()))
      testthat::expect_silent(c$require_references())
      testthat::expect_equal(c$limit("github_comments", TRUE), 20L)
      testthat::expect_equal(c$limit("github_comments", FALSE), Inf)
      testthat::expect_equal(unlist(c$settings$pilot, use.names = FALSE), c(1000, 100, 20, 1000, 1000, 20))
      source <- jsonlite::fromJSON(c$path("inputs/reference/replication/manifest.json"))
      for (i in seq_len(nrow(source$files))) {
        testthat::expect_identical(digest::digest(file = c$path(source$files$local[i]), algo = "sha256", serialize = FALSE), source$files$sha256[i])
      }
    }),
    time = function() testthat::test_that("datas são estritas e o corte inclui o último dia", {
      time <- TimePolicy$new("2026-09-22")
      testthat::expect_true(time$eligible("2026-09-22T23:59:59.999Z"))
      testthat::expect_false(time$eligible("2026-09-23T00:00:00Z"))
      testthat::expect_true(time$eligible("2026-09-22T20:59:59-03:00"))
      testthat::expect_false(time$eligible("2026-09-22T21:00:00-03:00"))
      for (date in list(NULL, "", NA, "2026-02-30", "2026-01-01T00:00:00", "2026-01-01garbage", "2026-01-01T00:00:00+99:00")) {
        testthat::expect_false(time$eligible(date))
      }
      testthat::expect_true(time$eligible("2016-04-14", "2016-04-14"))
      testthat::expect_false(time$eligible("2016-04-13T23:59:59Z", "2016-04-14"))
    }),
    license = function() testthat::test_that("todos os identificadores SPDX precisam ser OSI", {
      policy <- LicensePolicy$new(private$config$osi)
      for (value in c("MIT", "MIT OR Apache-2.0", "(MIT AND Apache-2.0) OR BSD-3-Clause")) testthat::expect_true(policy$accepts(value))
      for (value in c("", "NOASSERTION", "MIT OR LicenseRef-Proprietary", "MIT OR", "(MIT", "MIT Apache-2.0", "mit", "MIT WITH NotAnException")) testthat::expect_false(policy$accepts(value))
      testthat::expect_false(policy$accepts(NULL))
      testthat::expect_true(policy$accepts(policy$canonical("mit OR apache-2.0")))
    }),
    ai = function() testthat::test_that("IA exige descoberta e prova técnica no GitHub e estrutura no Hub", {
      classifier <- AIClassifier$new(private$config)
      metadata <- list(name = "demo", topics = list("machine-learning"))
      testthat::expect_identical(classifier$github(metadata)$status, "excluded")
      testthat::expect_identical(classifier$github(metadata, list("requirements.txt" = "torch>=2"))$status, "eligible")
      testthat::expect_identical(classifier$github(list(name = "demo"), list("requirements.txt" = "torch"))$status, "excluded")
      testthat::expect_identical(classifier$github(metadata, list("requirements.txt" = "array"))$status, "excluded")
      testthat::expect_identical(classifier$github(metadata, code = list("model.py" = "fit(x); predict(x)"))$status, "eligible")
      testthat::expect_identical(classifier$github(metadata, code = list("model.py" = "fit(x)"))$status, "excluded")
      testthat::expect_identical(classifier$huggingface(list(tags = list("machine-learning", "transformers")))$status, "excluded")
      testthat::expect_identical(classifier$huggingface(list(cardData = list(description = "transformers")))$status, "excluded")
      testthat::expect_identical(classifier$huggingface(list(pipeline_tag = "text-generation"))$status, "eligible")
      testthat::expect_identical(classifier$huggingface(list(), list(task_categories = list("text-classification")))$status, "eligible")
      policy <- EligibilityPolicy$new(private$config)
      repo <- list(platform = "github", private = FALSE, available = TRUE, created = "2020-01-01",
        disabled = FALSE, license = "MIT", fork = TRUE, archived = TRUE)
      testthat::expect_identical(policy$assess(repo, list(status = "eligible"))$status, "eligible")
      repo_without_disabled <- repo; repo_without_disabled$disabled <- NULL
      testthat::expect_identical(policy$assess(repo_without_disabled, list(status = "eligible"))$reason,
        "disabled_or_unknown")
      kernel <- list(platform = "huggingface", type = "kernel", private = FALSE, available = TRUE,
        gated = FALSE, license = "MIT")
      testthat::expect_identical(policy$assess(kernel, list(status = "eligible"))$status, "eligible")
      kernel$disabled <- TRUE
      testthat::expect_identical(policy$assess(kernel, list(status = "eligible"))$reason, "disabled_or_unknown")
      repo_without_date <- repo; repo_without_date$created <- NULL
      testthat::expect_identical(policy$assess(repo_without_date, list(status = "eligible"))$status, "eligible")
      testthat::expect_identical(policy$assess(repo, list(status = "excluded"))$reason, "insufficient_ai")
      repo$private <- NULL
      testthat::expect_identical(policy$assess(repo, list(status = "eligible"))$reason, "visibility_unknown_or_private")
      repo$private <- FALSE; repo$platform <- "huggingface"; repo$gated <- "auto"
      testthat::expect_identical(policy$assess(repo, list(status = "eligible"))$status, "eligible")
      testthat::expect_true(policy$bot(list(type = "Bot", login = "person")))
      testthat::expect_true(policy$bot(list(type = "User", login = "build-bot")))
      testthat::expect_false(policy$bot(list(type = "User", login = "robotics")))
    }),
    http = function() {
      private$http_retries()
      private$http_quotas()
    },
    http_retries = function() testthat::test_that("HTTP preserva respostas e limita falhas transitórias", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("github")
      calls <- 0L
      transport <- function(url, headers, timeout) {
        calls <<- calls + 1L
        testthat::expect_equal(timeout, 30)
        private$factory$response(list(ok = TRUE), if (calls < 3L) 503L else 200L)
      }
      http <- private$factory$http(fixture, "github", transport)
      testthat::expect_true(http$get("https://api.github.com/test")$data$ok)
      testthat::expect_equal(calls, 3L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM responses")$n, 3L)
      for (path in fixture$store$query("SELECT path FROM responses")$path) testthat::expect_true(file.exists(fixture$config$path(path)))
      classed <- private$factory$http(fixture, "github", function(url, headers, timeout) {
        response <- private$factory$response(list(ok = TRUE))
        response$headers <- structure(response$headers, class = "httr2_headers")
        response
      })
      testthat::expect_true(classed$get("https://api.github.com/classed-headers")$data$ok)
      testthat::expect_match(tail(fixture$store$query("SELECT headers FROM responses")$headers, 1L), "content-type")
      mixed <- private$factory$http(fixture, "huggingface", function(url, headers, timeout) list(
        status = 200L, headers = list(`content-type` = "text/markdown; charset=utf-8"),
        body = c(charToRaw("---\nlicense: mit\n---\n"), as.raw(c(0x68, 0, 0x69, 0)))))
      testthat::expect_match(mixed$get("https://huggingface.co/card")$text, "license: mit")
      calls <- 0L
      failing <- private$factory$http(fixture, "github", function(url, headers, timeout) {
        calls <<- calls + 1L; private$factory$response(status = 503L)
      })
      testthat::expect_null(failing$get("https://api.github.com/fail"))
      testthat::expect_equal(calls, 5L)
      forbidden <- private$factory$http(fixture, "github", function(url, headers, timeout) private$factory$response(status = 403L))
      testthat::expect_null(forbidden$get("https://api.github.com/forbidden"))
      invalid_json <- private$factory$http(fixture, "github", function(url, headers, timeout) list(
        status = 200L, headers = list(`content-type` = "application/json"), body = charToRaw("{")))
      testthat::expect_null(invalid_json$get("https://api.github.com/invalid-json"))
      testthat::expect_true(all(c("http_failure", "invalid_json") %in%
        fixture$store$query("SELECT code FROM problems")$code))
      testthat::expect_null(http$get("https://attacker.test/next"))
      testthat::expect_true("invalid_cursor" %in% fixture$store$query("SELECT code FROM problems")$code)
    }),
    http_quotas = function() testthat::test_that("cotas usam headers, orçamento e repetições independentes", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("huggingface")
      calls <- 0L; waits <- numeric(); now <- 0
      transport <- function(url, headers, timeout) {
        calls <<- calls + 1L
        private$factory$response(list(ok = TRUE), if (calls %% 2L == 1L) 429L else 200L,
          list(ratelimit = '"api";r=0;t=12'))
      }
      http <- HttpClient$new("huggingface", fixture$config, fixture$store, transport,
        function() now, function(seconds) { waits <<- c(waits, seconds); now <<- now + seconds })
      testthat::expect_true(http$get("https://huggingface.co/api/test")$data$ok)
      testthat::expect_true(any(waits >= 13))
      now <- 4000
      testthat::expect_true(http$get("https://huggingface.co/api/test2")$data$ok)
      quota <- private$factory$http(fixture, "huggingface", function(url, headers, timeout) private$factory$response(status = 429L))
      testthat::expect_null(quota$get("https://huggingface.co/api/quota"))
      gh_calls <- 0L; now <- 0
      gh <- HttpClient$new("github", fixture$config, fixture$store, function(url, headers, timeout) {
        gh_calls <<- gh_calls + 1L
        private$factory$response(list(ok = TRUE), if (gh_calls %% 2L == 1L) 403L else 200L,
          list(`x-ratelimit-remaining` = "0", `x-ratelimit-reset` = "20"))
      }, function() now, function(seconds) now <<- now + seconds)
      testthat::expect_true(gh$get("https://api.github.com/search/issues", "search")$data$ok)
      now <- 22000
      testthat::expect_true(gh$get("https://api.github.com/search/issues", "search")$data$ok)
      testthat::expect_equal(gh_calls, 4L)
      exhausted <- HttpClient$new("github", fixture$config, fixture$store, function(url, headers, timeout)
        private$factory$response(status = 403L, headers = list(`x-ratelimit-remaining` = "0",
          `x-ratelimit-reset` = "21601")), function() 0, function(seconds) NULL)
      testthat::expect_error(exhausted$get("https://api.github.com/repos/org/demo"), "Cota do GitHub")
    }),
    pagination = function() testthat::test_that("paginação continua além de 100 e rejeita cursores repetidos", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("huggingface")
      transport <- function(url, headers, timeout) {
        if (endsWith(url, "page=2")) return(private$factory$response(list(list(id = "last"))))
        private$factory$response(lapply(1:100, function(i) list(id = i)), headers = list(link = '<https://huggingface.co/api/test?page=2>; rel="next"'))
      }
      pages <- Pagination$new(private$factory$http(fixture, "huggingface", transport), fixture$store)
      testthat::expect_length(pages$collect("https://huggingface.co/api/test"), 101L)
      testthat::expect_length(pages$collect("https://huggingface.co/api/test", limit = 50), 50L)
      repeated <- private$factory$http(fixture, "huggingface", function(url, headers, timeout)
        private$factory$response(list(list(id = 1L)), headers = list(link = '<https://huggingface.co/api/repeat>; rel="next"')))
      testthat::expect_length(Pagination$new(repeated, fixture$store)$collect("https://huggingface.co/api/repeat"), 1L)
      testthat::expect_null(pages$next_url('broken; rel="next"'))
      testthat::expect_true(all(c("repeated_cursor", "invalid_cursor") %in%
        fixture$store$query("SELECT code FROM problems")$code))
    }),
    hf_throttle = function() testthat::test_that("descoberta e páginas de Discussions respeitam o intervalo HF", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("huggingface")
      now <- 0; times <- numeric()
      transport <- function(url, headers, timeout) {
        times <<- c(times, now)
        if (grepl("/api/models?", url, fixed = TRUE)) {
          if (grepl("page=2", url, fixed = TRUE)) return(private$factory$response(list(list(id = "last"))))
          return(private$factory$response(list(list(id = "first")), headers = list(link =
            '<https://huggingface.co/api/models?page=2>; rel="next"')))
        }
        start <- if (grepl("p=1", url, fixed = TRUE)) 1L else 0L
        private$factory$response(list(start = start, count = 2L, discussions = list(list(num = start + 1L))))
      }
      http <- HttpClient$new("huggingface", fixture$config, fixture$store, transport,
        function() now, function(seconds) now <<- now + seconds)
      client <- HuggingFaceClient$new(http, fixture$config, fixture$store)
      client$walk_discovery("model", "mit", function(item) TRUE)
      client$discussions(list(type = "model", id = "org/demo"))
      testthat::expect_equal(length(times), 4L)
      testthat::expect_true(all(diff(times) >= fixture$config$settings$http$hf_intervals$pages))
    }),
    hf_discussion_pagination = function() testthat::test_that("páginas de Discussions com lacunas são rejeitadas", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("huggingface")
      transport <- function(url, headers, timeout) {
        if (grepl("p=0", url, fixed = TRUE)) return(private$factory$response(list(
          start = 0L, count = 3L, discussions = list(list(num = 1L)))))
        private$factory$response(list(start = 2L, count = 3L, discussions = list(list(num = 3L))))
      }
      http <- private$factory$http(fixture, "huggingface", transport)
      discussions <- HuggingFaceClient$new(http, fixture$config, fixture$store)$discussions(
        list(type = "model", id = "org/demo"))
      testthat::expect_length(discussions, 1L)
      testthat::expect_true("invalid_discussion_cursor" %in%
        fixture$store$query("SELECT code FROM problems")$code)
    }),
    search = function() testthat::test_that("intervalos saturados são subdivididos e lacunas locais não interrompem a busca", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("github")
      saturated <- private$factory$http(fixture, "github", function(url, headers, timeout)
        private$factory$response(list(total_count = 1001L, incomplete_results = FALSE, items = list())))
      search <- GitHubSearch$new(saturated, fixture$config, fixture$store)
      testthat::expect_identical(search$walk("GDPR", "2026-09-22T23:59:58Z", function(item) NULL), 0L)
      testthat::expect_true("search_saturated_second" %in% fixture$store$query("SELECT code FROM problems")$code)
      count <- 0L
      paged <- private$factory$http(fixture, "github", function(url, headers, timeout) {
        ids <- if (endsWith(url, "page=1")) 1:100 else 101:150
        link <- if (endsWith(url, "page=1")) paste0('<', sub("&page=1$", "&page=2", url), '>; rel="next"') else NULL
        private$factory$response(list(total_count = 150L, incomplete_results = FALSE,
          items = lapply(ids, function(i) list(id = i))), headers = list(link = link))
      })
      GitHubSearch$new(paged, fixture$config, fixture$store)$walk("GDPR", "2026-09-22", function(item) count <<- count + 1L)
      testthat::expect_equal(count, 150L)
      count <- 0L
      GitHubSearch$new(paged, fixture$config, fixture$store)$walk("GDPR", "2026-09-22", function(item) count <<- count + 1L, limit = 100)
      testthat::expect_equal(count, 100L)
    }),
    search_last_page = function() testthat::test_that("a busca reconcilia 949 resultados com 948 itens sem solicitar a página 11", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("github")
      full_range <- "created:2026-09-22T23:59:58Z..2026-09-22T23:59:59Z"
      left_range <- "created:2026-09-22T23:59:58Z..2026-09-22T23:59:58Z"
      for (mode in c("last", "over_limit", "absent")) {
        requests <- character(); ids <- integer()
        transport <- function(url, headers, timeout) {
          requests <<- c(requests, url)
          page <- as.integer(sub(".*&page=", "", url))
          if (page > 10L) return(private$factory$response(list(message = "Only the first 1000 search results are available"), status = 422L))
          parent <- grepl(full_range, utils::URLdecode(url), fixed = TRUE)
          pool <- if (parent) 1:948 else if (grepl(left_range, utils::URLdecode(url), fixed = TRUE)) 1:474 else 475:949
          total <- if (parent) 949L else length(pool)
          first <- if (parent && page > 1L) (page - 1L) * 100L else (page - 1L) * 100L + 1L
          last <- min(if (parent) page * 100L - 1L else page * 100L, length(pool))
          next_page <- page * 100L < total || (parent && mode == "over_limit")
          link <- if (next_page) paste0('<', sub("&page=[0-9]+$", paste0("&page=", page + 1L), url), '>; rel="next"') else
            paste0('<', sub("&page=[0-9]+$", "&page=1", url), '>; rel="first"')
          response_headers <- if (parent && mode == "absent") list() else list(link = link)
          private$factory$response(list(total_count = total, incomplete_results = FALSE,
            items = lapply(pool[first:last], function(id) list(id = id))), headers = response_headers)
        }
        search <- GitHubSearch$new(private$factory$http(fixture, "github", transport), fixture$config, fixture$store)
        received <- search$walk("GDPR", "2026-09-22T23:59:58Z", function(item) ids <<- c(ids, item$id))
        testthat::expect_equal(received, 949L, info = mode)
        testthat::expect_identical(sort(ids), 1:949, info = mode)
        testthat::expect_equal(anyDuplicated(ids), 0L, info = mode)
        testthat::expect_false(any(endsWith(requests, "&page=11")), info = mode)
        parent_pages <- requests[grepl(full_range, utils::URLdecode(requests), fixed = TRUE)]
        testthat::expect_length(parent_pages, if (mode == "absent") 1L else 10L)
        testthat::expect_length(requests, if (mode == "absent") 11L else 20L)
        requests <- character(); ids <- integer()
        testthat::expect_equal(search$walk("GDPR", "2026-09-22T23:59:58Z", function(item) ids <<- c(ids, item$id), limit = 100L), 100L)
        testthat::expect_identical(ids, 1:100)
        testthat::expect_false(any(endsWith(requests, "&page=11")))
      }
      testthat::expect_length(fixture$store$query("SELECT code FROM problems")$code, 0L)
    }),
    search_overlap = function() testthat::test_that("repetições e mudanças de total entre páginas não mascaram uma busca incompleta", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("github")
      for (mode in c("overlap", "changed_total")) {
        requests <- character(); ids <- integer()
        expected <- if (mode == "overlap") 150L else 151L
        transport <- function(url, headers, timeout) {
          requests <<- c(requests, url)
          query <- utils::URLdecode(url)
          parent <- grepl("23:59:58Z..2026-09-22T23:59:59Z", query, fixed = TRUE)
          first_page <- endsWith(url, "page=1")
          pool <- if (parent) {
            if (first_page) 1:100 else if (mode == "overlap") 100:149 else 101:150
          } else if (grepl("created:2026-09-22T23:59:58Z", query, fixed = TRUE)) 1:75 else 76:expected
          total <- if (parent) { if (first_page) 150L else expected } else length(pool)
          link <- if (parent && first_page) paste0('<', sub("&page=1$", "&page=2", url), '>; rel="next"') else NULL
          private$factory$response(list(total_count = total, incomplete_results = FALSE,
            items = lapply(pool, function(id) list(id = id))), headers = list(link = link))
        }
        search <- GitHubSearch$new(private$factory$http(fixture, "github", transport), fixture$config, fixture$store)
        testthat::expect_equal(search$walk("GDPR", "2026-09-22T23:59:58Z", function(item) ids <<- c(ids, item$id)), expected)
        testthat::expect_identical(sort(ids), seq_len(expected))
        testthat::expect_length(requests, 4L)
      }
    }),
    search_unresolved = function() testthat::test_that("divergência irredutível vira lacuna local sem interromper a busca", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("github")
      requests <- character(); ids <- integer()
      transport <- function(url, headers, timeout) {
        requests <<- c(requests, url)
        private$factory$response(list(total_count = 2L, incomplete_results = FALSE, items = list(list(id = 1L))))
      }
      http <- private$factory$http(fixture, "github", transport)
      events <- character()
      http$progress <- ConsoleProgress$new(terminal = FALSE, write = function(text) events <<- c(events, text))
      search <- GitHubSearch$new(http, fixture$config, fixture$store)
      testthat::expect_identical(search$walk("GDPR", "2026-09-22T23:59:58Z", function(item) ids <<- c(ids, item$id)), 0L)
      testthat::expect_length(requests, 3L)
      testthat::expect_length(ids, 0L)
      testthat::expect_false(any(grepl("divergente|vazia persistente|um segundo", events)))
      testthat::expect_identical(fixture$store$query("SELECT code FROM problems")$code, rep("search_saturated_second", 2L))
    }),
    search_empty_retry = function() testthat::test_that("resposta vazia transitória é confirmada novamente antes de registrar lacuna", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("github")
      requests <- 0L; ids <- integer()
      transport <- function(url, headers, timeout) {
        requests <<- requests + 1L
        items <- if (requests <= 3L) list() else list(list(id = 700L))
        private$factory$response(list(total_count = 1L, incomplete_results = FALSE, items = items))
      }
      http <- private$factory$http(fixture, "github", transport)
      search <- GitHubSearch$new(http, fixture$config, fixture$store)
      received <- search$walk("CCPA", "2026-09-22T23:59:59Z", function(item) ids <<- c(ids, item$id))
      testthat::expect_identical(received, 1L)
      testthat::expect_equal(requests, 4L)
      testthat::expect_identical(ids, 700L)
      testthat::expect_equal(fixture$store$query(
        "SELECT COUNT(*) n FROM problems WHERE code='search_empty_second' AND resolved=0")$n, 0L)
    }),
    search_gap_handling = function() testthat::test_that("intervalos sem resposta verificável ficam registrados sem bloquear a análise", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("github")
      events <- character(); requests <- 0L
      http <- private$factory$http(fixture, "github", function(url, headers, timeout) {
        requests <<- requests + 1L
        private$factory$response(list(total_count = 1L, incomplete_results = FALSE, items = list()))
      })
      http$progress <- ConsoleProgress$new(terminal = FALSE, write = function(text) events <<- c(events, text))
      search <- GitHubSearch$new(http, fixture$config, fixture$store)
      testthat::expect_identical(search$walk("GDPR", "2026-09-22T23:59:58Z", function(item) NULL), 0L)
      testthat::expect_equal(requests, 12L)
      testthat::expect_length(events, 0L)
      codes <- fixture$store$query("SELECT code FROM problems WHERE run_id=? ORDER BY problem_id", list(fixture$store$run_id))$code
      testthat::expect_identical(codes, rep("search_empty_second", 2L))
      testthat::expect_identical(fixture$store$finish(), "completed")
      testthat::expect_identical(fixture$store$query("SELECT status FROM runs WHERE run_id=?", list(fixture$store$run_id))$status, "completed")
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM problems WHERE run_id=? AND resolved=0", list(fixture$store$run_id))$n, 2L)
      fixture$store$start("huggingface")
      fixture$store$problem("http_failure", "https://huggingface.co", "HTTP 503")
      testthat::expect_identical(fixture$store$finish(), "completed")
    }),
    search_invalid_pages = function() testthat::test_that("páginas inválidas são registradas e descartadas sem interromper outras buscas", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      cases <- list(
        repeated = list(total_count = 150L, incomplete_results = FALSE, items = lapply(1:100, function(id) list(id = id))),
        empty = list(total_count = 150L, incomplete_results = FALSE, items = list()),
        incomplete = list(total_count = 150L, incomplete_results = TRUE, items = list(list(id = 101L))),
        invalid = list(items = list(list(id = 101L))))
      for (name in names(cases)) {
        fixture$store$start("github")
        ids <- integer()
        transport <- function(url, headers, timeout) {
          if (endsWith(url, "page=2")) return(private$factory$response(cases[[name]]))
          private$factory$response(list(total_count = 150L, incomplete_results = FALSE,
            items = lapply(1:100, function(id) list(id = id))), headers = list(link =
              paste0('<', sub("&page=1$", "&page=2", url), '>; rel="next"')))
        }
        search <- GitHubSearch$new(private$factory$http(fixture, "github", transport), fixture$config, fixture$store)
        testthat::expect_silent(search$walk("GDPR", "2026-09-22", function(item) ids <<- c(ids, item$id)))
        testthat::expect_length(ids, 0L)
        testthat::expect_identical(fixture$store$query("SELECT code FROM problems WHERE run_id=?", list(fixture$store$run_id))$code,
          if (name == "incomplete") "incomplete_search_page" else "invalid_search_page")
      }
    }),
    acquisition_gaps = function() testthat::test_that("falha HTTP transitória é revisada ao fim da coleta GitHub", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("github")
      mock <- MockHubTransport$new(private$factory)
      search_failed <- FALSE
      http <- private$factory$http(fixture, "github", function(url, headers, timeout) {
        if (!search_failed && grepl("/search/issues?", url, fixed = TRUE)) {
          search_failed <<- TRUE
          return(private$factory$response(status = 422L))
        }
        mock$perform(url, headers, timeout)
      })
      testthat::expect_identical(GitHubCollector$new(fixture$config, fixture$store, http)$run(), "completed")
      testthat::expect_true(fixture$store$query("SELECT COUNT(*) n FROM problems WHERE code='http_failure'")$n > 0L)
      recovery <- fixture$store$recovery_summary(fixture$store$run_id)
      testthat::expect_equal(recovery$initial_pending[[1L]], 1L)
      testthat::expect_equal(recovery$pass1_resolved[[1L]], 1L)
      testthat::expect_equal(recovery$final_pending[[1L]], 0L)
      journal <- CollectionJournal$new(fixture$config)
      journal$record("github", fixture$store$run_id, "completed", fixture$config)
      mock <- MockHubTransport$new(private$factory)
      hf <- private$factory$http(fixture, "huggingface", mock$perform)
      fixture$config$osi$licenses <- Filter(function(x) x$id %in% c("MIT", "Apache-2.0"), fixture$config$osi$licenses)
      testthat::expect_identical(HuggingFaceCollector$new(fixture$config, fixture$store, hf)$run(), "completed")
      journal$record("huggingface", fixture$store$run_id, "completed", fixture$config)
      hf_client <- HuggingFaceClient$new(hf, fixture$config, fixture$store)
      testthat::expect_null(hf_client$repository("model", list()))
      malformed_detail <- private$factory$http(fixture, "huggingface", function(url, headers, timeout)
        private$factory$response(list(events = "not-a-list")))
      testthat::expect_null(HuggingFaceClient$new(malformed_detail, fixture$config, fixture$store)$discussion(
        list(type = "model", id = "org/demo"), 1L))
      testthat::expect_error(AnalysisGate$new(fixture$config, fixture$store)$verify(), "última tentativa")
      testthat::expect_error(AnalysisExporter$new(fixture$config, fixture$store)$run(), "última tentativa")
      testthat::expect_gt(fixture$store$query("SELECT COUNT(*) n FROM problems WHERE code='http_failure' AND resolved=1")$n, 0L)
    }),
    github_recovery = function() testthat::test_that("GitHub registra buscas pendentes sem invalidar a coleta", {
      run_case <- function(persistent, pilot = FALSE) {
        fixture <- private$factory$create()
        fixture$config$settings$protocol$laws <- list(list(id = "Teste", start = "2020-01-01",
          search_terms = c("GDPR", "CCPA", "CPRA", "DPA"),
          match_terms = c("GDPR", "CCPA", "CPRA", "DPA")))
        calls <- new.env(parent = emptyenv())
        events <- character()
        http <- private$factory$http(fixture, "github", function(url, headers, timeout) {
          query <- utils::URLdecode(sub(".*[?&]q=([^&]+).*", "\\1", url))
          term <- sub('.*"([^"]+)".*', "\\1", query)
          count <- if (exists(term, calls, inherits = FALSE)) calls[[term]] + 1L else 1L
          calls[[term]] <- count
          if (count == 1L || (term %in% persistent && count <= 3L)) {
            return(private$factory$response(status = 422L))
          }
          private$factory$response(list(total_count = 0L, incomplete_results = FALSE, items = list()))
        })
        http$progress <- ConsoleProgress$new(terminal = FALSE, write = function(text) events <<- c(events, text))
        collector <- GitHubCollector$new(fixture$config, fixture$store, http, pilot = pilot)
        status <- collector$run()
        run_status <- fixture$store$query("SELECT status FROM runs WHERE run_id=?", list(fixture$store$run_id))$status[[1L]]
        summary <- fixture$store$recovery_summary(fixture$store$run_id)
        diagnostics <- fixture$store$query(paste("SELECT code,COUNT(*) n FROM problems WHERE run_id=? AND resolved=0",
          "GROUP BY code ORDER BY code"), list(fixture$store$run_id))
        if (!pilot) {
          gate <- AnalysisGate$new(fixture$config, fixture$store)
          testthat::expect_silent(gate$verify_recovery("github", fixture$store$run_id))
        }
        output <- paste(events, collapse = "\n")
        fixture$cleanup()
        list(status = status, run_status = run_status, summary = summary, diagnostics = diagnostics, output = output)
      }
      quarter <- run_case("GDPR")
      testthat::expect_identical(quarter$status, "completed")
      testthat::expect_identical(quarter$run_status, "completed")
      testthat::expect_equal(quarter$summary$initial_pending[[1L]], 4L)
      testthat::expect_equal(quarter$summary$pass1_attempted[[1L]], 4L)
      testthat::expect_equal(quarter$summary$pass1_resolved[[1L]], 3L)
      testthat::expect_equal(quarter$summary$pass1_pending[[1L]], 1L)
      testthat::expect_equal(quarter$summary$pass2_attempted[[1L]], 1L)
      testthat::expect_equal(quarter$summary$final_pending[[1L]], 1L)
      testthat::expect_equal(quarter$summary$final_diagnostics[[1L]], 2L)
      testthat::expect_identical(quarter$diagnostics$code, c("http_failure", "search_request_failed"))
      testthat::expect_identical(quarter$diagnostics$n, c(1L, 1L))
      testthat::expect_false(any(c("final_share", "threshold", "accepted") %in% names(quarter$summary)))
      testthat::expect_match(quarter$output, "Pendências finais")
      half <- run_case(c("GDPR", "CCPA"))
      testthat::expect_identical(half$status, "completed")
      testthat::expect_identical(half$run_status, "completed")
      testthat::expect_equal(half$summary$final_pending[[1L]], 2L)
      testthat::expect_equal(half$summary$final_diagnostics[[1L]], 4L)
      testthat::expect_identical(half$diagnostics$code, c("http_failure", "search_request_failed"))
      testthat::expect_identical(half$diagnostics$n, c(2L, 2L))
      pilot <- run_case(character(), pilot = TRUE)
      testthat::expect_identical(pilot$status, "completed")
      testthat::expect_identical(pilot$run_status, "completed")
      testthat::expect_equal(pilot$summary$initial_pending[[1L]], 4L)
      testthat::expect_equal(pilot$summary$pass1_resolved[[1L]], 4L)
      testthat::expect_equal(pilot$summary$final_pending[[1L]], 0L)
      testthat::expect_equal(pilot$summary$final_diagnostics[[1L]], 0L)
      testthat::expect_equal(nrow(pilot$diagnostics), 0L)
      ignored_pilot <- run_case("GDPR", pilot = TRUE)
      testthat::expect_identical(ignored_pilot$status, "completed")
      testthat::expect_identical(ignored_pilot$run_status, "completed")
      testthat::expect_equal(ignored_pilot$summary$final_pending[[1L]], 1L)
      testthat::expect_equal(ignored_pilot$summary$final_diagnostics[[1L]], 2L)
      testthat::expect_identical(ignored_pilot$diagnostics$code, c("http_failure", "search_request_failed"))
    }),
    pending_issue_exclusion = function() testthat::test_that("issues ainda pendentes são retiradas da população analítica", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      store <- fixture$store
      store$start("github")
      repository <- list(key = "github:repository:org/demo", platform = "github", type = "repository",
        id = "org/demo", status = "eligible", reason = "eligible", ai = list(signals = list()))
      store$repository(repository)
      key <- "github:issue:42"
      store$artifact(list(key = key, unit_key = key, repo_key = repository$key, platform = "github",
        kind = "issue", created = "2022-01-01", text = "GDPR", url = "https://github.com/org/demo/issues/42",
        metadata = list()))
      store$evidence(list(unit_key = key, artifact_key = key, kind = "legal", label = "GDPR",
        term = "GDPR", vocabulary = "legal-laws"), "github")
      store$with_recovery_item("issue", key, list(item = list(id = 42L)), function() {
        store$problem("comments_incomplete", "https://github.com/org/demo/issues/42",
          "Contagem de comentários incompleta")
      })
      testthat::expect_equal(nrow(PopulationBuilder$new(store)$build()), 0L)
      testthat::expect_equal(sum(store$counts()$legal_discussions$n), 0L)
      store$resolve_recovery_item(key)
      testthat::expect_equal(nrow(PopulationBuilder$new(store)$build()), 1L)
      testthat::expect_equal(sum(store$counts()$legal_discussions$n), 1L)
      store$with_recovery_item("issue", key, list(item = list(id = 42L)), function() {
        store$problem("comments_incomplete", "https://github.com/org/demo/issues/42",
          "Contagem de comentários incompleta")
      })
      store$finish("incomplete")
      store$start("github")
      store$clear_platform("github")
      store$repository(repository)
      store$artifact(list(key = key, unit_key = key, repo_key = repository$key, platform = "github",
        kind = "issue", created = "2022-01-01", text = "GDPR", url = "https://github.com/org/demo/issues/42",
        metadata = list()))
      store$evidence(list(unit_key = key, artifact_key = key, kind = "legal", label = "GDPR",
        term = "GDPR", vocabulary = "legal-laws"), "github")
      testthat::expect_equal(nrow(PopulationBuilder$new(store)$build()), 1L)
    }),
    collectors = function() testthat::test_that("coletores reais operam sobre respostas simuladas e deduplicam", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      mock <- MockHubTransport$new(private$factory)
      gh <- private$factory$http(fixture, "github", mock$perform)
      testthat::expect_identical(GitHubCollector$new(fixture$config, fixture$store, gh)$run(), "completed")
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='issue'")$n, 1L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='comment'")$n, 2L)
      testthat::expect_false("CPRA" %in% fixture$store$query("SELECT label FROM evidences WHERE platform='github' AND kind='legal'")$label)
      fixture$config$osi$licenses <- Filter(function(x) x$id %in% c("MIT", "Apache-2.0"), fixture$config$osi$licenses)
      hf <- private$factory$http(fixture, "huggingface", mock$perform)
      testthat::expect_identical(HuggingFaceCollector$new(fixture$config, fixture$store, hf)$run(), "completed")
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='discussion'")$n, 4L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='event'")$n, 4L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM repositories WHERE platform='huggingface'")$n, 4L)
      testthat::expect_equal(sum(fixture$store$counts()$legal_discussions$n), 5L)
      testthat::expect_equal(nrow(PopulationBuilder$new(fixture$store)$build()), 18L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM repositories WHERE status='review'")$n, 0L)
      testthat::expect_true(any(grepl("api/spaces", mock$requests)))
      testthat::expect_false(any(grepl("commits", mock$requests)))
    }),
    site_repository_metrics = function() testthat::test_that("contagens exibidas no site deduplicam repositórios com evidência", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      store <- fixture$store
      store$start("github")
      store$repository(list(key = "github:repository:org/demo", platform = "github", type = "repository",
        id = "org/demo", status = "eligible", reason = "eligible", ai = list(signals = list())))
      for (number in 1:2) {
        key <- paste0("unit-", number)
        store$artifact(list(key = key, unit_key = key, repo_key = "github:repository:org/demo",
          platform = "github", kind = "issue", created = "2022-01-01", text = "GDPR",
          url = paste0("https://github.com/org/demo/issues/", number), metadata = list()))
        store$evidence(list(unit_key = key, artifact_key = key, kind = "legal", label = "GDPR",
          term = "GDPR", vocabulary = "legal-laws"), "github")
      }
      counts <- store$counts()
      testthat::expect_equal(sum(counts$legal_discussions$n), 2L)
      testthat::expect_equal(sum(counts$repositories_with_evidence$n), 1L)
    }),
    collection_optimization = function() {
      testthat::test_that("GitHub descarta itens inelegíveis antes de consultar seus repositórios", {
        fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
        mock <- MockHubTransport$new(private$factory)
        requests <- character()
        transport <- function(url, headers, timeout) {
          requests <<- c(requests, url)
          response <- mock$perform(gsub("org/(bot|pull|late|open)", "org/demo", url), headers, timeout)
          if (!grepl("/search/issues?", url, fixed = TRUE)) return(response)
          data <- jsonlite::fromJSON(rawToChar(response$body), simplifyVector = FALSE)
          for (i in 2:4) data$items[[i]]$repository_url <- paste0("https://api.github.com/repos/org/", c("bot", "pull", "late")[[i - 1L]])
          open <- data$items[[1L]]; open$id <- 5L; open$state <- "open"
          open$repository_url <- "https://api.github.com/repos/org/open"
          data$items <- c(data$items, list(open)); data$total_count <- 5L
          private$factory$response(data)
        }
        http <- private$factory$http(fixture, "github", transport)
        testthat::expect_identical(GitHubCollector$new(fixture$config, fixture$store, http)$run(), "completed")
        testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM repositories")$n, 1L)
        testthat::expect_false(any(grepl("/repos/org/(bot|pull|late|open)", requests)))
        testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='issue'")$n, 1L)
        searches <- utils::URLdecode(requests[grepl("/search/issues?", requests, fixed = TRUE)])
        testthat::expect_length(searches, 7L)
        terms <- c('"GDPR"', '"General Data Protection Regulation"', '"CCPA"',
          '"California Consumer Privacy Act"', '"CPRA"', '"California Privacy Rights Act"',
          '"Data Protection Act"')
        for (i in seq_along(terms)) testthat::expect_match(searches[[i]], terms[[i]], fixed = TRUE)
        testthat::expect_false(any(grepl(" OR ", searches, fixed = TRUE)))
        testthat::expect_false(any(grepl("advanced_search=", searches, fixed = TRUE)))
        requests <- character(); fixture$store$clear_platform("github")
        GitHubCollector$new(fixture$config, fixture$store, http, pilot = TRUE)$run()
        testthat::expect_equal(sum(grepl("/search/issues?", requests, fixed = TRUE)), 7L)
      })
      testthat::test_that("HF aproveita metadados completos e mantém consulta de detalhe e card como alternativa", {
        fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
        fixture$store$start("huggingface")
        mock <- MockHubTransport$new(private$factory)
        http <- private$factory$http(fixture, "huggingface", mock$perform)
        client <- HuggingFaceClient$new(http, fixture$config, fixture$store)
        rich <- list(id = "org/demo", createdAt = "2021-01-01T00:00:00Z", private = FALSE,
          gated = FALSE, disabled = FALSE, cardData = list(license = "mit", library_name = "transformers"))
        repo <- client$repository("model", rich)
        testthat::expect_true(repo$available)
        testthat::expect_identical(unname(repo$license), "MIT")
        testthat::expect_identical(AIClassifier$new(fixture$config)$huggingface(repo$metadata, repo$card)$status, "eligible")
        testthat::expect_length(mock$requests, 0L)
        repo <- client$repository("dataset", list(id = "org/demo"))
        testthat::expect_true(repo$available)
        testthat::expect_identical(unname(repo$license), "MIT")
        testthat::expect_equal(sum(grepl("/api/datasets/org/demo$", mock$requests)), 1L)
        unresolved <- rich; unresolved$cardData <- list(license = "mit")
        repo <- client$repository("dataset", unresolved)
        testthat::expect_identical(AIClassifier$new(fixture$config)$huggingface(repo$metadata, repo$card)$status, "eligible")
        testthat::expect_equal(sum(grepl("/resolve/main/README.md$", mock$requests)), 1L)
        client$walk_discovery("model", "mit", function(item) FALSE)
        client$walk_discovery("dataset", "mit", function(item) FALSE)
        discovery <- mock$requests[grepl("?filter=", mock$requests, fixed = TRUE)]
        testthat::expect_length(discovery, 2L)
        testthat::expect_true(all(grepl("expand=createdAt", discovery, fixed = TRUE)))
        testthat::expect_true(all(grepl("expand=cardData", discovery, fixed = TRUE)))
        testthat::expect_false(any(grepl("full=true", discovery, fixed = TRUE)))
        testthat::expect_false(any(grepl("pipeline_tag=|filter=transformers|filter=task", discovery)))
        malformed <- rich; malformed$cardData <- "invalid"
        testthat::expect_silent(repo <- client$repository("model", malformed))
        testthat::expect_true(repo$available)
        testthat::expect_identical(AIClassifier$new(fixture$config)$huggingface(repo$metadata, repo$card)$status, "eligible")
        invalid <- private$factory$http(fixture, "huggingface", function(url, headers, timeout)
          private$factory$response(list(cardData = "invalid")))
        testthat::expect_silent(repo <- HuggingFaceClient$new(invalid, fixture$config, fixture$store)$repository("model", list(id = "org/invalid")))
        testthat::expect_false(repo$available)
        testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM problems WHERE code='invalid_repository_response'")$n, 1L)
      })
      testthat::test_that("buscas combinadas preservam os termos ao dividir intervalos e paginar com sobreposição", {
        fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
        fixture$config$settings$http$page_size <- 2L
        fixture$store$start("github")
        urls <- character(); ids <- integer()
        http <- private$factory$http(fixture, "github", function(url, headers, timeout) {
          urls <<- c(urls, utils::URLdecode(url))
          if (grepl("23:59:58Z..2026-09-22T23:59:59Z", utils::URLdecode(url), fixed = TRUE)) {
            return(private$factory$response(list(total_count = 1001L, incomplete_results = FALSE, items = list())))
          }
          second <- grepl("&page=2", url, fixed = TRUE)
          last <- grepl("created:2026-09-22T23:59:59Z", utils::URLdecode(url), fixed = TRUE)
          page_ids <- if (last) 4L else if (second) c(2L, 3L) else c(1L, 2L)
          link <- if (!last && !second) list(link = paste0("<", sub("&page=1", "&page=2", url, fixed = TRUE), '>; rel="next"')) else list()
          private$factory$response(list(total_count = if (last) 1L else 3L, incomplete_results = FALSE,
            items = lapply(page_ids, function(id) list(id = id))), headers = link)
        })
        received <- GitHubSearch$new(http, fixture$config, fixture$store)$walk(
          c("GDPR", "General Data Protection Regulation"), "2026-09-22T23:59:58Z", function(item) ids <<- c(ids, item$id))
        testthat::expect_identical(ids, 1:4)
        testthat::expect_equal(received, 4L)
        testthat::expect_length(urls, 4L)
        testthat::expect_true(all(grepl('(\"GDPR\" OR \"General Data Protection Regulation\")', urls, fixed = TRUE)))
        testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM problems")$n, 0L)
      })
      testthat::test_that("OR saturado em um segundo recorre aos termos separados sem perder resultados nem duplicar", {
        fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
        fixture$store$start("github")
        urls <- character()
        http <- private$factory$http(fixture, "github", function(url, headers, timeout) {
          query <- utils::URLdecode(url); urls <<- c(urls, query)
          combined <- grepl(" OR ", query, fixed = TRUE)
          parent <- grepl("23:59:58Z..2026-09-22T23:59:59Z", query, fixed = TRUE)
          last <- grepl("created:2026-09-22T23:59:59Z", query, fixed = TRUE)
          if (combined && !last) return(private$factory$response(list(total_count = if (parent) 1101L else 1100L,
            incomplete_results = FALSE, items = list())))
          page <- as.integer(sub(".*&page=", "", url))
          pool <- if (last) { if (combined) 1101L else integer() } else
            if (grepl('"General Data Protection Regulation"', query, fixed = TRUE)) 501:1100 else 1:600
          first <- (page - 1L) * 100L + 1L
          ids <- head(pool[seq_along(pool) >= first], 100L)
          link <- if (page * 100L < length(pool)) list(link = paste0('<', sub("&page=[0-9]+$", paste0("&page=", page + 1L), url), '>; rel="next"')) else list()
          private$factory$response(list(total_count = length(pool), incomplete_results = FALSE,
            items = lapply(ids, function(id) list(id = id))), headers = link)
        })
        search <- GitHubSearch$new(http, fixture$config, fixture$store)
        for (limit in c(Inf, 1000L)) {
          ids <- integer(); urls <- character()
          received <- search$walk(c("GDPR", "General Data Protection Regulation"),
            "2026-09-22T23:59:58Z", function(item) ids <<- c(ids, item$id), limit)
          testthat::expect_equal(received, min(1101L, limit))
          testthat::expect_identical(sort(ids), seq_len(min(1101L, limit)))
          testthat::expect_equal(anyDuplicated(ids), 0L)
          last_urls <- urls[grepl("created:2026-09-22T23:59:59Z", urls, fixed = TRUE)]
          if (is.infinite(limit)) testthat::expect_true(length(last_urls) == 1L && grepl(" OR ", last_urls, fixed = TRUE))
        }
        testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM problems")$n, 0L)
      })
    },
    collection_recovery = function() testthat::test_that("retomada reaproveita respostas válidas sem reutilizar falhas, buscas ou outro protocolo", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      manager <- DatabaseManager$new(fixture$config, platform = "github")
      source <- AuditStore$new(manager$staging, fixture$config)
      source$start("github")
      urls <- paste0("https://api.github.com/repos/org/", c("valid", "invalid", "failed", "tampered", "missing"))
      for (i in seq_along(urls)) source$response(urls[[i]], private$factory$response(list(name = paste0("repo", i))), 1L)
      source$problem("invalid_repository_response", urls[[2L]], "Metadados inválidos")
      source$response(urls[[3L]], private$factory$response(status = 503L), 2L)
      raw <- source$query("SELECT url,path FROM responses")
      writeBin(charToRaw("changed"), fixture$config$path(raw$path[match(urls[[4L]], raw$url)]))
      unlink(fixture$config$path(raw$path[match(urls[[5L]], raw$url)]))
      refreshed <- c("https://api.github.com/search/issues?q=GDPR",
        "https://api.github.com/repos/org/demo/issues/1/comments?per_page=100")
      for (url in refreshed) source$response(url, private$factory$response(list(name = "old")), 1L)
      source$finish("failed"); source$close()
      snapshot <- manager$preserve_failure()
      original_hash <- digest::digest(file = snapshot, algo = "sha256", serialize = FALSE)
      recovered <- AuditStore$new(DatabaseManager$new(fixture$config, platform = "github")$staging, fixture$config, recover = TRUE)
      on.exit(recovered$close(), add = TRUE)
      recovered$start("github")
      calls <- character()
      http <- private$factory$http(list(config = fixture$config, store = recovered), "github", function(url, headers, timeout) {
        calls <<- c(calls, url)
        private$factory$response(list(name = "fresh"))
      })
      testthat::expect_identical(http$get(urls[[1L]])$data$name, "repo1")
      testthat::expect_length(calls, 0L)
      for (url in urls[-1L]) testthat::expect_identical(http$get(url)$data$name, "fresh")
      for (url in refreshed) testthat::expect_identical(http$get(url, if (grepl("/search/", url)) "search" else "api")$data$name, "fresh")
      testthat::expect_length(calls, 6L)
      testthat::expect_equal(recovered$query("SELECT COUNT(*) n FROM responses WHERE attempt=0")$n, 1L)
      testthat::expect_equal(recovered$query("SELECT COUNT(*) n FROM attempts")$n, 6L)
      testthat::expect_identical(digest::digest(file = snapshot, algo = "sha256", serialize = FALSE), original_hash)
      recovered$start("huggingface")
      testthat::expect_null(recovered$replay(urls[[1L]]))
      recovered$start("github", pilot = TRUE)
      testthat::expect_null(recovered$replay(urls[[1L]]))
      changed <- ProjectConfig$new(private$config$root)
      changed$root <- fixture$config$root; changed$fingerprint <- "another-protocol"
      different <- AuditStore$new(file.path(changed$root, "different-parquet"), changed, recover = TRUE)
      on.exit(different$close(), add = TRUE); different$start("github")
      testthat::expect_null(different$replay(urls[[1L]]))
      official <- AuditStore$new(fixture$config$database_path("github"), fixture$config)
      official$start("github"); official$finish(); official$close()
      # O snapshot antigo deve anteceder o banco de uma coleta concluída.
      Sys.setFileTime(snapshot, Sys.time() - 60)
      newer <- AuditStore$new(file.path(fixture$config$root, "newer-parquet"), fixture$config, recover = TRUE)
      on.exit(newer$close(), add = TRUE); newer$start("github")
      testthat::expect_null(newer$replay(urls[[1L]]))
    }),
    hf_recovery = function() testthat::test_that("HF retoma metadados e cards e consulta Discussions novamente", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      manager <- DatabaseManager$new(fixture$config, platform = "huggingface", type = "dataset")
      source <- AuditStore$new(manager$staging, fixture$config)
      source$start("huggingface", type = "dataset")
      api <- "https://huggingface.co/api/datasets/org/demo"
      source$response(api, private$factory$response(list(id = "org/demo", createdAt = "2021-01-01T00:00:00Z",
        private = FALSE, gated = FALSE, disabled = FALSE)), 1L)
      source$response("https://huggingface.co/datasets/org/demo/resolve/main/README.md",
        private$factory$response(text = "---\nlicense: mit\ntask_categories: [text-classification]\n---\nCard"), 1L)
      discussion <- paste0(api, "/discussions/1")
      source$response(discussion, private$factory$response(list(events = list(), title = "old")), 1L)
      source$close()
      store <- AuditStore$new(manager$staging, fixture$config, recover = TRUE)
      on.exit(store$close(), add = TRUE); store$start("huggingface", type = "dataset", resume = TRUE)
      calls <- character()
      http <- private$factory$http(list(config = fixture$config, store = store), "huggingface", function(url, headers, timeout) {
        calls <<- c(calls, url)
        private$factory$response(list(events = list(), title = "fresh"))
      })
      client <- HuggingFaceClient$new(http, fixture$config, store)
      repo <- client$repository("dataset", list(id = "org/demo"))
      testthat::expect_length(calls, 0L)
      testthat::expect_identical(unname(repo$license), "MIT")
      testthat::expect_identical(AIClassifier$new(fixture$config)$huggingface(repo$metadata, repo$card)$status, "eligible")
      testthat::expect_identical(client$discussion(repo, 1L)$title, "fresh")
      testthat::expect_identical(calls, discussion)
      testthat::expect_equal(store$query("SELECT COUNT(*) n FROM responses WHERE attempt=0")$n, 2L)
    }),
    github_cutoff = function() testthat::test_that("menções posteriores ao corte são exclusões, mantendo falhas de coleta distintas", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      mock <- MockHubTransport$new(private$factory)
      late <- list(id = 10L, created_at = "2026-09-23T00:00:00Z", body = "xgDpRy")
      boundary <- list(id = 11L, created_at = "2026-09-22T23:59:59.999Z", body = "GDPR")
      unknown <- list(id = 12L, body = "GDPR")
      cases <- list(
        list(comments = list(late), expected = 1L, status = "completed", population = 0L, code = "search_hit_after_cutoff", pending = 0L),
        list(comments = list(boundary), expected = 1L, status = "completed", population = 1L, code = character(), pending = 0L),
        list(comments = list(list(id = 13L, created_at = "2022-01-01T00:00:00Z", body = "consent")), expected = 1L,
          status = "completed", population = 0L, code = "unconfirmed_search_hit", pending = 0L),
        list(comments = list(unknown), expected = 1L, status = "completed", population = 0L, code = "unconfirmed_search_hit", pending = 0L),
        list(comments = list(late, unknown), expected = 2L, status = "completed", population = 0L, code = "unconfirmed_search_hit", pending = 0L),
        list(comments = list(late), expected = 2L, status = "completed", population = 0L, code = "comments_incomplete", pending = 1L),
        list(comments = list(), expected = 0L, status = "completed", population = 0L, code = "unconfirmed_search_hit", pending = 0L))
      for (case in cases) {
        fixture$store$clear_platform("github")
        transport <- function(url, headers, timeout) {
          if (grepl("/search/issues?", url, fixed = TRUE)) return(private$factory$response(list(
            total_count = 1L, incomplete_results = FALSE, items = list(list(id = 101L, number = 1L,
              title = "Data handling", body = "No legal term here", state = "closed", created_at = "2022-01-01T00:00:00Z",
              repository_url = "https://api.github.com/repos/org/demo", comments_url = "https://api.github.com/repos/org/demo/issues/1/comments",
              html_url = "https://github.com/org/demo/issues/1", comments = case$expected, user = list(type = "User", login = "person"))))))
          if (grepl("/comments?", url, fixed = TRUE)) return(private$factory$response(case$comments))
          mock$perform(url, headers, timeout)
        }
        http <- private$factory$http(fixture, "github", transport)
        testthat::expect_identical(GitHubCollector$new(fixture$config, fixture$store, http)$run(), case$status)
        testthat::expect_equal(nrow(PopulationBuilder$new(fixture$store)$build()), case$population)
        problems <- fixture$store$query("SELECT code,resolved FROM problems WHERE run_id=?", list(fixture$store$run_id))
        testthat::expect_identical(problems$code, case$code)
        testthat::expect_equal(sum(problems$resolved == 0L), case$pending)
        testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='comment' AND created>'2026-09-22T23:59:59.999Z'")$n, 0L)
      }
    }),
    hf_filters = function() testthat::test_that("HF exige Discussions fechadas sem bots na listagem e nos detalhes", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$config$osi$licenses <- Filter(function(x) x$id == "MIT", fixture$config$osi$licenses)
      fixture$config$settings$eligibility$hf_bot_accounts <- list("parquet-converter")
      mock <- MockHubTransport$new(private$factory)
      human <- list(name = "person", type = "user")
      items <- lapply(1:9, function(number) list(num = number, createdAt = "2022-01-01T00:00:00Z",
        isPullRequest = FALSE, status = "closed", author = human))
      items[[2L]]$status <- "open"
      items[[3L]]$author$name <- "parquet-converter"
      items[[4L]]$author$type <- "bot"
      items[[5L]]$author$name <- "build-bot"
      items[[8L]]$status <- NULL
      items[[9L]]$isPullRequest <- TRUE
      requests <- character()
      transport <- function(url, headers, timeout) {
        requests <<- c(requests, url)
        if (grepl("/api/models?", url, fixed = TRUE) || grepl("/api/datasets?", url, fixed = TRUE) ||
            grepl("/api/kernels?", url, fixed = TRUE)) {
          return(private$factory$response(list()))
        }
        if (grepl("/discussions?p=", url, fixed = TRUE)) return(private$factory$response(list(start = 0L, count = 9L, discussions = items)))
        if (grepl("/discussions/", url, fixed = TRUE)) {
          number <- as.integer(sub(".*/discussions/", "", url))
          detail <- items[[number]]
          detail$title <- "GDPR"
          detail$events <- list()
          if (number == 6L) detail$status <- "open"
          if (number == 7L) detail$author$name <- "parquet-converter"
          return(private$factory$response(detail))
        }
        mock$perform(url, headers, timeout)
      }
      http <- private$factory$http(fixture, "huggingface", transport)
      testthat::expect_identical(HuggingFaceCollector$new(fixture$config, fixture$store, http)$run(), "completed")
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='discussion'")$n, 1L)
      testthat::expect_equal(nrow(PopulationBuilder$new(fixture$store)$build()), 1L)
      requested <- sort(unique(as.integer(sub(".*/discussions/", "", requests[grepl("/discussions/", requests, fixed = TRUE)]))))
      testthat::expect_identical(requested, c(1L, 6L, 7L))
      policy <- EligibilityPolicy$new(fixture$config)
      testthat::expect_false(policy$bot(list(login = "parquet-converter", type = "User")))
      testthat::expect_true(policy$bot(list(name = "PARQUET-CONVERTER", type = "user"), "huggingface"))
      testthat::expect_false(policy$bot(list(name = "parquet-converter-human", type = "user"), "huggingface"))
      testthat::expect_false(policy$bot(list(name = "robotics", type = "user"), "huggingface"))
    }),
    hf_spaces = function() testthat::test_that("Spaces usam metadados próprios, paginação, README, Discussions e comentários de bots", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$config$osi$licenses <- Filter(function(x) x$id == "MIT", fixture$config$osi$licenses)
      fixture$store$start("huggingface")
      requests <- character()
      transport <- function(url, headers, timeout) {
        requests <<- c(requests, url)
        if (grepl("/api/models?", url, fixed = TRUE) || grepl("/api/datasets?", url, fixed = TRUE) ||
            grepl("/api/kernels?", url, fixed = TRUE)) {
          return(private$factory$response(list()))
        }
        if (grepl("/api/spaces?", url, fixed = TRUE)) {
          if (grepl("page=2", url, fixed = TRUE)) return(private$factory$response(list(
            list(id = "org/space-two", createdAt = "2021-01-01T00:00:00Z", private = FALSE,
              disabled = FALSE, sdk = "gradio", tags = list("gradio"), cardData = list()),
            list(id = "org/space-unlicensed", createdAt = "2021-01-01T00:00:00Z", private = FALSE,
              disabled = FALSE, gated = FALSE, sdk = "gradio", tags = list("gradio"), cardData = list()),
            list(id = "org/space-gated", createdAt = "2021-01-01T00:00:00Z", private = FALSE,
              disabled = FALSE, gated = "manual", sdk = "gradio", tags = list("gradio"), cardData = list()))))
          return(private$factory$response(list(list(id = "org/space-one", createdAt = "2021-01-01T00:00:00Z",
            private = FALSE, disabled = FALSE, gated = FALSE, sdk = "gradio", tags = list("gradio"), cardData = list())), headers = list(link =
            '<https://huggingface.co/api/spaces?limit=100&page=2&expand=createdAt&expand=private&expand=disabled&expand=cardData&expand=tags&expand=sdk>; rel="next"')))
        }
        if (grepl("/api/spaces/org/", url, fixed = TRUE) && !grepl("/discussions", url, fixed = TRUE)) {
          id <- sub(".*/api/spaces/", "", url)
          metadata <- list(id = id, createdAt = "2021-01-01T00:00:00Z", private = FALSE,
            disabled = FALSE, sdk = "gradio", tags = list("gradio"), cardData = list())
          if (grepl("space-gated", id, fixed = TRUE)) metadata$gated <- "manual"
          else if (!grepl("space-two", id, fixed = TRUE)) metadata$gated <- FALSE
          return(private$factory$response(metadata))
        }
        if (grepl("/spaces/org/", url, fixed = TRUE) && grepl("/resolve/main/README.md", url, fixed = TRUE)) {
          if (grepl("space-unlicensed", url, fixed = TRUE)) return(private$factory$response(
            text = "---\ntask_categories: [text-classification]\n---\nNo license declared"))
          return(private$factory$response(text = "---\nlicense: mit\ntask_categories: [text-classification]\n---\nSpace README"))
        }
        if (grepl("/api/spaces/org/", url, fixed = TRUE) && grepl("/discussions?p=", url, fixed = TRUE)) return(private$factory$response(list(
          start = 0L, count = 4L, discussions = list(
            list(num = 1L, createdAt = "2022-01-01T00:00:00Z", isPullRequest = FALSE, status = "closed", author = list(name = "person", type = "user")),
            list(num = 2L, createdAt = "2022-01-01T00:00:00Z", isPullRequest = FALSE, status = "closed", author = list(name = "build-bot", type = "bot")),
            list(num = 3L, createdAt = "2022-01-01T00:00:00Z", isPullRequest = TRUE, status = "closed", author = list(name = "person", type = "user")),
            list(num = 4L, createdAt = "2022-01-01T00:00:00Z", isPullRequest = FALSE, status = "open", author = list(name = "person", type = "user"))))))
        if (grepl("/api/spaces/org/.*/discussions/1$", url)) return(private$factory$response(list(
          num = 1L, title = "Privacy", createdAt = "2022-01-01T00:00:00Z", isPullRequest = FALSE,
          status = "closed", author = list(name = "person", type = "user"),
          events = list(list(id = "bot-comment", createdAt = "2022-01-02T00:00:00Z", type = "comment",
            author = list(name = "helper-bot", type = "bot"), data = list(latest = list(raw = "GDPR")))))))
        stop("Rota Spaces simulada desconhecida: ", url)
      }
      http <- private$factory$http(fixture, "huggingface", transport)
      testthat::expect_identical(HuggingFaceCollector$new(fixture$config, fixture$store, http)$run(), "completed")
      repos <- fixture$store$query("SELECT identifier,repo_type,status,payload FROM repositories ORDER BY identifier")
      testthat::expect_identical(repos$repo_type, rep("space", 4L))
      testthat::expect_identical(repos$status, c("excluded", "eligible", "eligible", "excluded"))
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='discussion'")$n, 2L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='event'")$n, 2L)
      testthat::expect_true(all(grepl("helper-bot", fixture$store$query("SELECT payload FROM artifacts WHERE kind='event'")$payload, fixed = TRUE)))
      population <- PopulationBuilder$new(fixture$store)$build()
      testthat::expect_true(all(population$repo_type == "space"))
      testthat::expect_true(all(grepl("huggingface.co/spaces/org/space-", population$url, fixed = TRUE)))
      testthat::expect_equal(sum(grepl("/api/spaces?", requests, fixed = TRUE)), 2L)
      discovery <- requests[grepl("/api/spaces?", requests, fixed = TRUE)]
      testthat::expect_false(any(grepl("filter=license", discovery, fixed = TRUE)))
      testthat::expect_true(all(grepl("expand=", discovery, fixed = TRUE)))
      testthat::expect_true(all(grepl("sdk", discovery, fixed = TRUE)))
      testthat::expect_false(any(grepl("gated|pipeline_tag|library_name", discovery)))
      testthat::expect_true(any(grepl("/spaces/org/space-one/resolve/main/README.md", requests, fixed = TRUE)))
      testthat::expect_true(any(grepl("/spaces/org/space-two/resolve/main/README.md", requests, fixed = TRUE)))
      testthat::expect_false(any(grepl("/spaces/org/space-gated/resolve/main/README.md", requests, fixed = TRUE)))
      testthat::expect_false(any(grepl("/api/spaces/org/space-two$", requests)))
      discussion_requests <- requests[grepl("/discussions/[234]$", requests)]
      testthat::expect_length(discussion_requests, 0L)
      urls <- fixture$store$query("SELECT url FROM artifacts WHERE kind='discussion'")$url
      testthat::expect_true(all(grepl("huggingface.co/spaces/org/space-", urls, fixed = TRUE)))

      policy <- EligibilityPolicy$new(fixture$config)
      repo <- list(platform = "huggingface", type = "space", private = FALSE, available = TRUE,
        created = "2021-01-01T00:00:00Z", license = "MIT", disabled = FALSE)
      testthat::expect_identical(policy$assess(repo, list(status = "eligible"))$status, "eligible")
      repo$gated <- "manual"
      testthat::expect_identical(policy$assess(repo, list(status = "eligible"))$status, "eligible")
      repo$gated <- FALSE
      testthat::expect_identical(policy$assess(repo, list(status = "eligible"))$status, "eligible")
      testthat::expect_identical(AIClassifier$new(fixture$config)$huggingface(
        list(sdk = "gradio", tags = list("gradio")))$status, "excluded")
    }),
    hf_kernels = function() testthat::test_that("Kernels usam rota, metadados, README, Discussions e URLs próprios", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$config$osi$licenses <- Filter(function(x) x$id == "MIT", fixture$config$osi$licenses)
      requests <- character()
      transport <- function(url, headers, timeout) {
        requests <<- c(requests, url)
        if (grepl("/api/models?", url, fixed = TRUE) || grepl("/api/datasets?", url, fixed = TRUE) ||
            grepl("/api/spaces?", url, fixed = TRUE)) return(private$factory$response(list()))
        if (grepl("/api/kernels?", url, fixed = TRUE)) {
          if (grepl("page=2", url, fixed = TRUE)) return(private$factory$response(list(list(id = "org/kernel-two"))))
          return(private$factory$response(list(list(id = "org/kernel-one")), headers = list(link =
            '<https://huggingface.co/api/kernels?filter=license%3Amit&page=2>; rel="next"')))
        }
        if (grepl("/api/kernels/org/kernel-", url, fixed = TRUE) && !grepl("/discussions", url, fixed = TRUE)) {
          id <- sub(".*/api/kernels/", "", url)
          metadata <- list(id = id, private = FALSE, gated = FALSE, lastModified = "2024-01-01T00:00:00Z",
            tags = list("license:mit"), cardData = list(license = "mit"))
          if (id == "org/kernel-one") metadata$cardData$library_name <- "pytorch"
          return(private$factory$response(metadata))
        }
        if (grepl("/kernels/org/kernel-two/resolve/main/README.md", url, fixed = TRUE)) {
          return(private$factory$response(text = "---\nlicense: mit\ntask_categories: [text-generation]\n---\nKernel card"))
        }
        if (grepl("/api/kernels/org/kernel-", url, fixed = TRUE) && grepl("/discussions?p=", url, fixed = TRUE)) {
          return(private$factory$response(list(start = 0L, count = 3L, discussions = list(
            list(num = 1L, createdAt = "2022-01-01T00:00:00Z", isPullRequest = FALSE, status = "closed", author = list(name = "person", type = "user")),
            list(num = 2L, createdAt = "2022-01-01T00:00:00Z", isPullRequest = FALSE, status = "closed", author = list(name = "helper-bot", type = "bot")),
            list(num = 3L, createdAt = "2022-01-01T00:00:00Z", isPullRequest = TRUE, status = "closed", author = list(name = "person", type = "user"))))))
        }
        if (grepl("/api/kernels/org/kernel-one/discussions/1$", url)) return(private$factory$response(list(
          num = 1L, title = "Privacy", createdAt = "2022-01-01T00:00:00Z", isPullRequest = FALSE,
          status = "closed", author = list(name = "person", type = "user"),
          events = list(list(id = "kernel-bot-comment", createdAt = "2022-01-02T00:00:00Z", type = "comment",
            author = list(name = "helper-bot", type = "bot"), data = list(latest = list(raw = "GDPR")))))))
        if (grepl("/api/kernels/org/kernel-two/discussions/1$", url)) return(private$factory$response(list(
          num = 1L, title = "Privacy", createdAt = "2022-01-01T00:00:00Z", isPullRequest = FALSE,
          status = "closed", author = list(name = "person", type = "user"), events = list())))
        stop("Rota de Kernels simulada desconhecida: ", url)
      }
      http <- private$factory$http(fixture, "huggingface", transport)
      testthat::expect_identical(HuggingFaceCollector$new(fixture$config, fixture$store, http)$run(), "completed")
      repos <- fixture$store$query("SELECT repo_type,status FROM repositories WHERE platform='huggingface' ORDER BY identifier")
      testthat::expect_identical(repos$repo_type, c("kernel", "kernel"))
      testthat::expect_true(all(repos$status == "eligible"))
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='discussion'")$n, 2L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='event'")$n, 1L)
      testthat::expect_true(grepl("helper-bot", fixture$store$query("SELECT payload FROM artifacts WHERE kind='event'")$payload[[1L]], fixed = TRUE))
      testthat::expect_true(any(grepl("/api/kernels?", requests, fixed = TRUE)))
      testthat::expect_true(any(grepl("/kernels/org/kernel-two/resolve/main/README.md", requests, fixed = TRUE)))
      testthat::expect_true(all(grepl("huggingface.co/kernels/org/kernel-", fixture$store$query("SELECT url FROM artifacts WHERE kind='discussion'")$url, fixed = TRUE)))
      testthat::expect_false(any(grepl("/api/buckets", requests, fixed = TRUE)))
    }),
    hf_type_only = function() testthat::test_that("coletor Hugging Face visita somente o tipo solicitado", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$config$osi$licenses <- Filter(function(x) x$id == "MIT", fixture$config$osi$licenses)
      mock <- MockHubTransport$new(private$factory)
      http <- private$factory$http(fixture, "huggingface", mock$perform)
      status <- HuggingFaceCollector$new(fixture$config, fixture$store, http)$run("dataset")
      testthat::expect_identical(status, "completed")
      repositories <- fixture$store$query("SELECT repo_type FROM repositories")$repo_type
      testthat::expect_true(length(repositories) > 0L && all(repositories == "dataset"))
      testthat::expect_identical(fixture$store$query("SELECT type FROM runs WHERE run_id=?",
        list(fixture$store$run_id))$type, "dataset")
      testthat::expect_false(any(grepl("/api/(models|spaces|kernels)\\?", mock$requests)))
    }),
    hf_type_resume = function() testthat::test_that("retomada de tipo pula repositórios já persistidos", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$config$osi$licenses <- Filter(function(x) x$id == "MIT", fixture$config$osi$licenses)
      tools <- ProtocolTools$new()
      repo_key <- tools$key("huggingface", "dataset", "org/demo")
      fixture$store$start("huggingface", type = "dataset")
      fixture$store$repository(list(key = repo_key, platform = "huggingface", type = "dataset",
        id = "org/demo", status = "eligible", reason = "eligible", created = "2021-01-01T00:00:00Z",
        private = FALSE, gated = FALSE, disabled = FALSE, available = TRUE, license = "MIT",
        metadata = list(id = "org/demo", createdAt = "2021-01-01T00:00:00Z", private = FALSE,
          gated = FALSE, disabled = FALSE, pipeline_tag = "text-generation", license = "mit"),
        card = list(), ai = list(signals = list())))
      fixture$store$checkpoint("dataset", paste0("repo:", repo_key), "__complete__")
      fixture$store$finish("partial")
      mock <- MockHubTransport$new(private$factory)
      http <- private$factory$http(fixture, "huggingface", mock$perform)
      status <- HuggingFaceCollector$new(fixture$config, fixture$store, http)$run("dataset", resume = TRUE)
      testthat::expect_identical(status, "completed")
      testthat::expect_false(any(grepl("/api/datasets/org/demo$", mock$requests)))
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM repositories WHERE repo_key=?",
        list(repo_key))$n, 1L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM checkpoints WHERE run_id=? AND type='dataset'",
        list(fixture$store$run_id))$n, 2L)
    }),
    hf_type_partial = function() testthat::test_that("tipo interrompido permanece parcial", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$config$osi$licenses <- Filter(function(x) x$id == "MIT", fixture$config$osi$licenses)
      http <- private$factory$http(fixture, "huggingface", function(url, headers, timeout)
        private$factory$response(list(error = "temporarily unavailable"), status = 503L))
      status <- HuggingFaceCollector$new(fixture$config, fixture$store, http)$run("dataset")
      testthat::expect_identical(status, "partial")
      run <- fixture$store$query("SELECT status,type FROM runs WHERE run_id=?", list(fixture$store$run_id))
      testthat::expect_identical(run$status, "partial")
      testthat::expect_identical(run$type, "dataset")
    }),
    storage = function() testthat::test_that("bancos oficiais são preservados até promoção explícita", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      github <- DatabaseManager$new(fixture$config, platform = "github")
      huggingface <- DatabaseManager$new(fixture$config, platform = "huggingface")
      testthat::expect_false(identical(github$target, huggingface$target))
      testthat::expect_identical(github$target, fixture$config$database_path("github"))
      testthat::expect_identical(huggingface$target, fixture$config$database_path("huggingface"))
      testthat::expect_true(all(startsWith(basename(c(github$staging, huggingface$staging)), "staging-")))
      testthat::expect_false(grepl("\\.sqlite$", github$target))
      testthat::expect_false(grepl("\\.sqlite$", huggingface$target))
      github_lock <- RunLock$new(fixture$config$root, platforms = "github")
      huggingface_lock <- RunLock$new(fixture$config$root, platforms = "huggingface")
      testthat::expect_true(dir.exists(fixture$config$path(".run-lock/github")))
      testthat::expect_true(dir.exists(fixture$config$path(".run-lock/huggingface")))
      testthat::expect_error(RunLock$new(fixture$config$root, platforms = "github"), "Outra execução")
      github_lock$release()
      testthat::expect_false(dir.exists(fixture$config$path(".run-lock/github")))
      testthat::expect_true(dir.exists(fixture$config$path(".run-lock/huggingface")))
      huggingface_lock$release()
      testthat::expect_false(dir.exists(fixture$config$path(".run-lock/huggingface")))
      target <- fixture$config$database_path("github")
      dir.create(target, recursive = TRUE)
      writeLines("old", file.path(target, "old.marker"))
      manager <- DatabaseManager$new(fixture$config, platform = "github")
      writeLines("new", file.path(manager$staging, "new.marker"))
      testthat::expect_identical(readLines(file.path(target, "old.marker")), "old")
      manager$promote()
      testthat::expect_identical(readLines(file.path(target, "new.marker")), "new")
      testthat::expect_false(file.exists(file.path(target, "old.marker")))
      testthat::expect_length(list.files(dirname(target), pattern = "^\\.github\\.previous-"), 0L)
      pilot <- DatabaseManager$new(fixture$config, pilot = TRUE)
      testthat::expect_false(identical(pilot$target, target))
      lock <- RunLock$new(fixture$config$root)
      testthat::expect_true(file.exists(fixture$config$path(".run-lock/github/pid")))
      testthat::expect_error(RunLock$new(fixture$config$root), "Outra execução")
      lock$release()
      unlink(target, recursive = TRUE)
    }),
    huggingface_type_paths = function() testthat::test_that("cada tipo Hugging Face tem um banco próprio", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      types <- c("model", "dataset", "space", "kernel")
      paths <- vapply(types, function(type) fixture$config$database_path("huggingface", type = type), "")
      testthat::expect_length(unique(paths), 4L)
      managers <- lapply(types, function(type) DatabaseManager$new(fixture$config,
        platform = "huggingface", type = type))
      testthat::expect_identical(vapply(managers, `[[`, "", "target"), unname(paths))
      testthat::expect_true(all(dir.exists(dirname(paths))))
      testthat::expect_length(unique(vapply(managers, `[[`, "", "staging")), 4L)
      testthat::expect_true(all(startsWith(basename(vapply(managers, `[[`, "", "staging")), "staging-")))
      testthat::expect_error(fixture$config$database_path("huggingface", type = "invalid"), "tipo")
      testthat::expect_error(fixture$config$database_path("github", type = "model"), "tipo")
      testthat::expect_identical(fixture$config$database_path("github"),
        fixture$config$path(fixture$config$settings$paths$github_database))
      testthat::expect_identical(fixture$config$database_path("huggingface"),
        fixture$config$path(fixture$config$settings$paths$huggingface_database))
      testthat::expect_identical(fixture$config$database_path(pilot = TRUE),
        fixture$config$path(fixture$config$settings$paths$pilot_database))
    }),
    typed_runs = function() testthat::test_that("execuções Hugging Face registram o tipo e preservam o contrato GitHub", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      store <- fixture$store
      store$start("huggingface", type = "dataset")
      testthat::expect_identical(store$query("SELECT type FROM runs WHERE run_id=?", list(store$run_id))$type,
        "dataset")
      store$checkpoint("dataset", "license:MIT", "__complete__")
      testthat::expect_true(store$has_table("checkpoints"))
      store$finish()
      testthat::expect_error(store$start("huggingface", type = "invalid"), "tipo")
      testthat::expect_error(store$start("github", type = "model"), "tipo")
      store$start("github")
      testthat::expect_true(is.na(store$query("SELECT type FROM runs WHERE run_id=?", list(store$run_id))$type))
      store$response("https://example.test/github", private$factory$response(), 1L)
      github_path <- store$query("SELECT path FROM responses WHERE run_id=?", list(store$run_id))$path
      testthat::expect_true(startsWith(github_path, "inputs/raw/github/"))
      store$start("huggingface", type = "dataset", resume = FALSE)
      store$response("https://example.test/huggingface", private$factory$response(), 1L)
      huggingface_path <- store$query("SELECT path FROM responses WHERE run_id=?", list(store$run_id))$path
      testthat::expect_true(startsWith(huggingface_path, "inputs/raw/huggingface/dataset/"))
      store$close()
    }),
    pilot_retention = function() testthat::test_that("piloto substitui apenas seus Parquet e mantém arquivos opacos", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      config <- fixture$config
      catalog <- CollectionCatalog$new(config)
      official <- c("inputs/data/github/retained/marker.txt",
        "inputs/data/huggingface/retained/marker.txt",
        "inputs/final/coding-reviewed.csv")
      for (path in official) {
        dir.create(dirname(config$path(path)), recursive = TRUE, showWarnings = FALSE)
        writeLines(path, config$path(path))
      }
      official_hashes <- vapply(official, function(path)
        digest::digest(file = config$path(path), algo = "sha256", serialize = FALSE), "")
      safety_file <- config$path("inputs/data/pilot/opaque.data")
      dir.create(dirname(safety_file), recursive = TRUE, showWarnings = FALSE)
      writeBin(charToRaw("opaque legacy file kept for safety"), safety_file)
      safety_hash <- digest::digest(file = safety_file, algo = "sha256", serialize = FALSE)
      pilot_raw <- config$path(file.path(config$settings$paths$raw, "pilot"))
      summary <- config$path(config$settings$paths$pilot_summary)
      site_summary <- config$path("site/pilot-summary.json")
      first <- catalog$begin("pilot", "pilot")
      testthat::expect_false(file.exists(file.path(first$staging_path, basename(safety_file))))
      writeLines("first", file.path(first$staging_path, "old.marker"))
      catalog$mark_attempt("pilot", first$id, "completed")
      first_latest <- catalog$activate("pilot", first$id)
      testthat::expect_true(file.exists(safety_file))
      testthat::expect_identical(digest::digest(file = safety_file, algo = "sha256", serialize = FALSE), safety_hash)
      dir.create(pilot_raw, recursive = TRUE, showWarnings = FALSE)
      dir.create(dirname(summary), recursive = TRUE, showWarnings = FALSE)
      dir.create(dirname(site_summary), recursive = TRUE, showWarnings = FALSE)
      writeLines("old response", file.path(pilot_raw, "old.body"))
      writeLines("old summary", summary)
      writeLines("old site summary", site_summary)

      failed <- catalog$begin("pilot", "pilot")
      testthat::expect_true(dir.exists(config$path(first_latest$path)))
      testthat::expect_false(file.exists(file.path(config$path(first_latest$path), "latest.marker")))
      testthat::expect_true(file.exists(safety_file))
      testthat::expect_false(file.exists(file.path(failed$staging_path, basename(safety_file))))
      testthat::expect_true(dir.exists(pilot_raw))
      testthat::expect_length(setdiff(list.files(pilot_raw, all.files = TRUE, no.. = TRUE), ".gitkeep"), 0L)
      testthat::expect_false(file.exists(summary))
      testthat::expect_false(file.exists(site_summary))
      writeLines("failed", file.path(failed$staging_path, "failure.marker"))
      catalog$mark_attempt("pilot", failed$id, "failed")
      latest <- catalog$begin("pilot", "pilot")
      testthat::expect_false(dir.exists(failed$staging_path))
      writeLines("latest", file.path(latest$staging_path, "latest.marker"))
      catalog$mark_attempt("pilot", latest$id, "completed")
      current <- catalog$activate("pilot", latest$id)
      testthat::expect_identical(catalog$latest("pilot")$path, current$path)
      testthat::expect_null(catalog$previous("pilot"))
      testthat::expect_identical(current$path, "inputs/data/pilot")
      testthat::expect_identical(readLines(file.path(config$path(current$path), "latest.marker")), "latest")
      testthat::expect_identical(digest::digest(file = safety_file, algo = "sha256", serialize = FALSE), safety_hash)
      testthat::expect_identical(vapply(official, function(path)
        digest::digest(file = config$path(path), algo = "sha256", serialize = FALSE), ""), official_hashes)

      outside <- tempfile("privacy-outside-")
      dir.create(file.path(outside, "pilot"), recursive = TRUE)
      on.exit(unlink(outside, recursive = TRUE), add = TRUE)
      protected <- file.path(outside, "pilot", "keep.marker")
      writeLines("protected", protected)
      config$settings$paths$pilot_database <- file.path(outside, "pilot", "latest")
      testthat::expect_error(DatabaseManager$new(config, pilot = TRUE,
        target_path = config$settings$paths$pilot_database), "fora do projeto")
      link <- config$path("links/pilot")
      dir.create(dirname(link))
      testthat::expect_true(file.symlink(file.path(outside, "pilot"), link))
      testthat::expect_error(DatabaseManager$new(config, pilot = TRUE,
        target_path = file.path(link, "latest")), "fora do projeto")
      testthat::expect_identical(readLines(protected), "protected")
      testthat::expect_identical(readLines(file.path(config$path(current$path), "latest.marker")), "latest")
    }),
    pilot_limits = function() testthat::test_that("tetos do piloto limitam operações e preservam critérios", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$config$osi$licenses <- Filter(function(x) x$id == "MIT", fixture$config$osi$licenses)
      limits <- fixture$config$settings$pilot
      limits$github_issues <- 1L; limits$github_comments <- 1L
      limits$hf_discovered_per_type <- 2L; limits$hf_eligible_per_type <- 1L; limits$hf_discussions_per_repo <- 2L
      fixture$config$settings$pilot <- limits
      mock <- MockHubTransport$new(private$factory)
      transport <- function(url, headers, timeout) {
        normalized <- gsub("org/r[1234]", "org/demo", url)
        response <- mock$perform(normalized, headers, timeout)
        if (grepl("/search/issues?", url, fixed = TRUE)) {
          data <- jsonlite::fromJSON(rawToChar(response$body), simplifyVector = FALSE)
          for (index in seq_along(data$items)) {
            data$items[[index]]$user$type <- "User"
            data$items[[index]]$pull_request <- NULL
            data$items[[index]]$created_at <- "2022-01-01T00:00:00Z"
            data$items[[index]]$repository_url <- paste0("https://api.github.com/repos/org/r", index)
          }
          return(private$factory$response(data))
        }
        if (grepl("?filter=", url, fixed = TRUE)) return(private$factory$response(lapply(1:3, function(index) list(id = paste0("org/r", index)))))
        if (grepl("/discussions?p=", url, fixed = TRUE)) {
          data <- jsonlite::fromJSON(rawToChar(response$body), simplifyVector = FALSE)
          data$discussions[[3L]]$createdAt <- "2022-01-01T00:00:00Z"
          return(private$factory$response(data))
        }
        response
      }
      gh <- private$factory$http(fixture, "github", transport)
      testthat::expect_identical(GitHubCollector$new(fixture$config, fixture$store, gh, TRUE)$run(), "completed")
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM repositories WHERE platform='github'")$n, 4L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='issue'")$n, 1L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='comment'")$n, 1L)
      hf <- private$factory$http(fixture, "huggingface", transport)
      testthat::expect_identical(HuggingFaceCollector$new(fixture$config, fixture$store, hf, TRUE)$run(), "completed")
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM repositories WHERE platform='huggingface'")$n, 7L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM artifacts WHERE kind='discussion'")$n, 4L)
      testthat::expect_false(any(grepl("/discussions/3", mock$requests, fixed = TRUE)))
      testthat::expect_true(all(fixture$store$query("SELECT pilot FROM runs")$pilot == 1L))
      testthat::expect_true("pilot_comment_limit" %in% fixture$store$query("SELECT code FROM problems WHERE resolved=1")$code)
    }),
    site_source = function() testthat::test_that("fonte do site trava na primeira coleta integral e nunca volta ao piloto", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      root <- fixture$config$root
      dir.create(fixture$config$path("site"), recursive = TRUE)
      marker <- fixture$config$path("site/collection-source.json")
      pilot_path <- fixture$config$path("site/pilot-summary.json")
      writeLines(ProtocolTools$new()$json(list(schema_version = 1L, source = "pilot",
        policy = "permanent_official_after_verified_full_collection",
        official_locked = FALSE, history = list())), marker)
      pilot <- list(schema_version = 1L, source = "pilot", scope = "limited_pilot_not_scientific_population",
        collected = list(started = "2026-10-01T00:00:00Z", finished = "2026-10-01T01:00:00Z"),
        protocol = list(version = "1.2.0", cutoff = "2026-09-22", config_hash = "pilot-config"),
        run_ids = list(github = "pilot-gh", huggingface = "pilot-hf"),
        limits = as.list(fixture$config$settings$pilot),
        spaces_included = FALSE,
        coverage = list(catalogued = 10L, eligible = 4L, legal_discussions = 2L, repositories_with_evidence = 2L,
          github = list(catalogued = 2L, eligible = 1L, legal_discussions = 1L, repositories_with_evidence = 1L), huggingface = list(
            catalogued = 8L, eligible = 3L, legal_discussions = 1L, repositories_with_evidence = 1L,
            models = list(catalogued = 3L, eligible = 2L, legal_discussions = 1L),
            datasets = list(catalogued = 5L, eligible = 2L, legal_discussions = 1L),
            spaces = list(catalogued = 0L, eligible = 0L, legal_discussions = 0L))),
        counts = list(catalogued = 10L, eligible = 4L, legal_discussions = 2L))
      source <- SiteDataSource$new(fixture$config)
      testthat::expect_true(source$update_pilot(pilot))
      testthat::expect_identical(source$select()$source, "pilot")
      dir.create(fixture$config$path("inputs"), recursive = TRUE)
      file.copy(private$config$path("README.md"), fixture$config$root)
      file.copy(private$config$path("site/index-template.md"), fixture$config$path("site"), overwrite = TRUE)
      site_state <- SiteWriter$new(fixture$config)$prepare()
      testthat::expect_identical(site_state$repositories_with_evidence, "2")
      testthat::expect_match(site_state$provenance, 'data-value-github_results_limit="1000"')
      testthat::expect_false(grepl("github_limit", site_state$provenance, fixed = TRUE))
      rendered_source <- paste(readLines(fixture$config$path("index.qmd"), warn = FALSE), collapse = "\n")
      testthat::expect_match(rendered_source, "Repositórios com menções a leis")
      testthat::expect_match(rendered_source, "Privacy by design: aligning GDPR")
      testthat::expect_false(grepl("Discussões únicas com evidência legal", rendered_source, fixed = TRUE))
      summary_text <- paste(readLines(fixture$config$path("site/summary.json"), warn = FALSE), collapse = "\n")
      testthat::expect_false(grepl("legal_discussions|models|datasets", summary_text, perl = TRUE))

      official <- private$factory$complete_catalog(fixture)
      db_paths <- official$paths
      github_run_id <- official$github_run_id
      source$lock_official(db_paths, complete_run = TRUE, huggingface_generation = official$generation)
      selected <- source$select()
      testthat::expect_identical(selected$source, "official")
      testthat::expect_identical(names(selected$record$snapshots), c("github", "huggingface"))
      testthat::expect_identical(selected$record$run_ids$github, github_run_id)
      testthat::expect_true(all(dir.exists(unlist(selected$paths))))

      catalog <- CollectionCatalog$new(fixture$config)
      failed_attempt <- catalog$begin("github", "full")
      catalog$mark_attempt("github", failed_attempt$id, "failed")
      testthat::expect_error(source$lock_official(db_paths, complete_run = TRUE,
        huggingface_generation = official$generation), "última tentativa")
      testthat::expect_error(source$select(), "última tentativa")
      before <- readBin(pilot_path, "raw", n = file.info(pilot_path)$size)
      pilot$collected$finished <- "2026-10-20T00:00:00Z"
      testthat::expect_false(source$update_pilot(pilot))
      testthat::expect_error(source$select(), "última tentativa")
      testthat::expect_identical(readBin(pilot_path, "raw", n = file.info(pilot_path)$size), before)
      state_bytes <- readBin(marker, "raw", n = file.info(marker)$size)
      state <- ProtocolTools$new()$decode(rawToChar(state_bytes))
      state$schema_version <- 1L; state$source <- "pilot"; state$official_locked <- FALSE
      writeLines(ProtocolTools$new()$json(state), marker)
      testthat::expect_error(source$select(), "retorno ao piloto")
      writeBin(state_bytes, marker)

      replacement <- private$factory$complete_catalog(fixture)
      source$lock_official(replacement$paths, complete_run = TRUE,
        huggingface_generation = replacement$generation)
      selected <- source$select()
      testthat::expect_true(all(unlink(unlist(selected$paths, use.names = FALSE), recursive = TRUE) == 0L))
      testthat::expect_error(source$select(), "não retornará ao piloto")
      marker_data <- ProtocolTools$new()$decode(paste(readLines(marker), collapse = "\n"))
      testthat::expect_true(isTRUE(marker_data$official_locked))
      testthat::expect_identical(marker_data$official$run_ids$github, replacement$github_run_id)
    }),
    unavailability = function() testthat::test_that("Discussions desativadas ficam separadas de falhas HTTP", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("huggingface")
      disabled <- private$factory$http(fixture, "huggingface", function(url, headers, timeout)
        private$factory$response(list(error = "Discussions are disabled for this repo"), 403L))
      client <- HuggingFaceClient$new(disabled, fixture$config, fixture$store)
      testthat::expect_length(client$discussions(list(type = "model", id = "org/demo")), 0L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM unavailable")$n, 1L)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM problems WHERE resolved=0")$n, 0L)
      testthat::expect_identical(fixture$store$finish(), "completed")
      malformed <- private$factory$http(fixture, "huggingface", function(url, headers, timeout)
        private$factory$response(text = "not json", headers = list(`content-type` = "application/json")))
      testthat::expect_null(malformed$get("https://huggingface.co/api/test"))
      testthat::expect_true("invalid_json" %in% fixture$store$query("SELECT code FROM problems")$code)
    }),
    github_failures = function() testthat::test_that("falhas da API não são confundidas com repositórios indisponíveis", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("github")
      forbidden <- private$factory$http(fixture, "github", function(url, headers, timeout)
        private$factory$response(status = 403L))
      client <- GitHubClient$new(forbidden, fixture$config, fixture$store)
      testthat::expect_null(client$repository("org/forbidden"))
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM unavailable")$n, 0L)
      testthat::expect_true("http_failure" %in% fixture$store$query("SELECT code FROM problems")$code)

      null_body <- private$factory$http(fixture, "github", function(url, headers, timeout)
        list(status = 200L, headers = list(`content-type` = "application/json"), body = charToRaw("null")))
      testthat::expect_null(GitHubClient$new(null_body, fixture$config, fixture$store)$repository("org/null"))
      testthat::expect_true("invalid_response" %in% fixture$store$query("SELECT code FROM problems")$code)

      missing <- private$factory$http(fixture, "github", function(url, headers, timeout)
        private$factory$response(status = 404L))
      gone <- GitHubClient$new(missing, fixture$config, fixture$store)$repository("org/gone")
      testthat::expect_identical(gone$available, FALSE)
      testthat::expect_equal(fixture$store$query("SELECT COUNT(*) n FROM unavailable")$n, 1L)
    }),
    sampling = function() testthat::test_that("Cochran, estratos e sorteio são reprodutíveis", {
      sampler <- StratifiedSampler$new(private$config)
      testthat::expect_equal(sampler$size(0), 0L)
      testthat::expect_equal(sampler$size(100), 88L)
      testthat::expect_equal(sampler$size(10000), 623L)
      population <- data.frame(unit_key = sprintf("u%04d", 1:1000), repo_key = "repo",
        platform = "github", repo_type = "repository", law = "GDPR", url = "url", created = "2022-01-01")
      population <- rbind(population, transform(population[1:10, ], law = "CCPA"))
      set.seed(123); old <- .Random.seed
      first <- sampler$draw(population)
      testthat::expect_identical(.Random.seed, old)
      second <- sampler$draw(population[nrow(population):1, ])
      testthat::expect_equal(first, second)
      testthat::expect_equal(first$strata$seed, c(20260921, 20260922))
      testthat::expect_equal(anyDuplicated(first$sample[c("unit_key", "law")]), 0L)
    }),
    agreement = function() testthat::test_that("concordância entre avaliadores trata respostas ausentes", {
      rows <- data.frame(unit_key = rep(c("a", "b", "c", "d"), 2), reviewer = rep(c("r1", "r2"), each = 4),
        codebook_version = private$config$taxonomy$version, relevance = c("0", "0", "1", "1", "0", "1", "1", "1"), categories = "")
      calculator <- KappaCalculator$new()
      testthat::expect_equal(calculator$compute(rows, c("r1", "r2"))$kappa, 0.5)
      testthat::expect_error(calculator$compute(rows, c("r1", "r1")), "distintos")
      rows$relevance[1:4] <- ""
      testthat::expect_true(is.na(calculator$compute(rows, c("r1", "r2"))$kappa))
      rows$relevance <- "1"
      testthat::expect_identical(calculator$compute(rows, c("r1", "r2"))$reason, "expected_agreement_one")
      rows$relevance[1] <- NA
      testthat::expect_equal(calculator$compute(rows, c("r1", "r2"))$pairs, 3L)
    }),
    analysis = function() testthat::test_that("análise usa coleta completa preservada e rejeita evidências alteradas", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      official <- private$factory$complete_catalog(fixture)
      stores <- PlatformStores$new(lapply(official$paths, function(path)
        AuditStore$new(path, fixture$config)))
      on.exit(stores$close(), add = TRUE)
      github <- stores$for_platform("github")
      github$run_id <- official$github_run_id
      gate <- AnalysisGate$new(fixture$config, stores, official$generation)
      testthat::expect_silent(gate$verify())
      github$problem("search_empty_second", "GDPR", "Intervalo sem itens verificáveis")
      github$problem("http_failure", "https://api.github.com", "HTTP 503", resolved = TRUE)
      result <- private$factory$response()
      github$response("https://example/github", result, 1L)
      response_record <- github$query("SELECT path FROM responses WHERE run_id=?", list(official$github_run_id))
      testthat::expect_silent(gate$verify())
      testthat::expect_equal(github$query("SELECT COUNT(*) n FROM problems WHERE resolved=0")$n, 1L)
      exporter <- AnalysisExporter$new(fixture$config, stores)
      exported <- exporter$run(NULL, NULL, official$generation)
      testthat::expect_true(file.exists(file.path(exported$path, "coding.csv")))
      testthat::expect_equal(nrow(exported$sample), 0L)
      reviewed <- fixture$config$path("inputs/final/coding-reviewed.csv")
      dir.create(dirname(reviewed), recursive = TRUE, showWarnings = FALSE)
      writeLines("reviewed", reviewed)
      exporter$run(NULL, NULL, official$generation)
      testthat::expect_identical(readLines(reviewed), "reviewed")
      previous <- list.dirs(fixture$config$path("inputs/final/archive"), recursive = FALSE, full.names = TRUE)
      testthat::expect_length(previous, 1L)
      testthat::expect_true(file.exists(file.path(previous, "coding.csv")))

      journal <- CollectionJournal$new(fixture$config)
      catalog <- CollectionCatalog$new(fixture$config)
      failed_attempt <- catalog$begin("github", "full")
      catalog$mark_attempt("github", failed_attempt$id, "failed")
      journal$record("github", "new-failed", "failed", fixture$config)
      testthat::expect_false(catalog$latest_attempt_complete("github"))
      testthat::expect_true(catalog$latest_collection_complete("github"))
      testthat::expect_silent(gate$verify())
      journal$record("github", official$github_run_id, "completed", fixture$config)
      raw_path <- fixture$config$path(response_record$path[[1L]])
      writeLines("tampered", raw_path)
      testthat::expect_error(gate$verify(), "alterada")
    }),
    pipeline = function() testthat::test_that("coleta, amostra e planilhas funcionam juntas com dados simulados", {
      fixture <- private$application_fixture(c("MIT", "Apache-2.0"))
      on.exit(unlink(fixture$root, recursive = TRUE), add = TRUE)
      capture.output(fixture$app$run("--github"))
      capture.output(fixture$app$run("--huggingface"))
      result <- NULL
      invisible(capture.output(result <- fixture$app$run("--analyze")))
      coding <- utils::read.csv(file.path(result$path, "coding.csv"), colClasses = "character")
      testthat::expect_equal(nrow(coding), 10L)
      testthat::expect_equal(nrow(result$sample), 18L)
      github <- AuditStore$new(fixture$config$database_path("github"), fixture$config, readonly = TRUE)
      on.exit(github$close(), add = TRUE)
      testthat::expect_equal(github$query("SELECT COUNT(*) n FROM problems WHERE code='search_empty_second' AND resolved=0")$n, 0L)
      testthat::expect_equal(length(unique(coding$unit_key)), 5L)
      testthat::expect_equal(anyDuplicated(coding[c("unit_key", "reviewer", "codebook_version")]), 0L)
      testthat::expect_true(all(coding$relevance == ""))
      testthat::expect_true(all(coding$categories == ""))
      testthat::expect_true(is.na(result$kappa$kappa))
      testthat::expect_silent(CodingValidator$new(fixture$config, unique(coding$unit_key))$validate(coding))
    }),
    application = function() testthat::test_that("CLI preserva a outra plataforma, suporta ambas as ordens e falhas", {
      root <- tempfile("privacy-app-"); dir.create(root)
      on.exit(unlink(root, recursive = TRUE), add = TRUE)
      file.copy(private$config$path("config"), root, recursive = TRUE)
      dir.create(file.path(root, "site"))
      file.copy(private$config$path("site/collection-source.json"), file.path(root, "site"))
      osi <- private$config$osi
      osi$licenses <- Filter(function(x) x$id %in% c("MIT", "Apache-2.0"), osi$licenses)
      writeLines(ProtocolTools$new()$json(osi), file.path(root, "config/osi-licenses.json"))
      mock <- MockHubTransport$new(private$factory)
      failure <- FALSE; inject_gap <- FALSE; gap_recorded <- FALSE
      factory <- function(platform, config, store) {
        now <- 0
        transport <- if (failure && platform == "github") function(url, headers, timeout) private$factory$response(status = 503L) else
          if (inject_gap && platform == "github") function(url, headers, timeout) {
            if (!gap_recorded && grepl("/search/issues?", url, fixed = TRUE)) {
              store$problem("search_empty_second", "GDPR", "Intervalo sem itens verificáveis")
              gap_recorded <<- TRUE
            }
            mock$perform(url, headers, timeout)
          } else mock$perform
        HttpClient$new(platform, config, store, transport, function() now, function(seconds) now <<- now + seconds)
      }
      app <- ProjectApplication$new(root, private$environment, factory)
      options <- app$.__enclos_env__$private$options
      testthat::expect_identical(options(character())$mode, "help")
      testthat::expect_identical(options("--github")$mode, "github")
      testthat::expect_identical(options("--run")$mode, "run")
      for (option in c("--mode", "--config", "--coding", "--consensus", "--test", "--check", "--site")) {
        testthat::expect_error(options(option), paste0("Opção inválida: ", option))
      }
      for (option in c("--mode", "--config", "--coding", "--consensus")) {
        testthat::expect_error(options(c(option, "value")), paste0("Opção inválida: ", option))
      }
      testthat::expect_error(app$run(c("--github", "--huggingface")), "apenas uma")
      testthat::expect_error(app$run(c("--pilot", "--github")), "apenas uma")
      testthat::expect_error(app$run("--no-site"), "Opção inválida")
      testthat::expect_error(app$run("--analyze"), "coleta completa")
      app$run("--huggingface")
      testthat::expect_false(file.exists(file.path(root, "outputs/metadata/site-failure.txt")))
      app$run("--github")
      config <- ProjectConfig$new(root)
      generation <- HuggingFaceCollectionManifest$new(config)$read()
      snapshot <- HuggingFaceSnapshotBuilder$new(config)$build(generation)
      paths <- list(github = config$database_path("github"), huggingface = snapshot$path)
      gh_store <- AuditStore$new(paths$github, config)
      hf_store <- AuditStore$new(paths$huggingface, config)
      testthat::expect_equal(sum(hf_store$counts()$legal_discussions$n), 4L)
      stores <- PlatformStores$new(list(github = gh_store, huggingface = hf_store))
      testthat::expect_equal(sum(stores$counts()$legal_discussions$n), 5L)
      stores$close()
      app$run("--analyze")
      testthat::expect_true(file.exists(file.path(root, "outputs/metadata/site-failure.txt")))
      coding_input <- file.path(root, "inputs/final/coding-reviewed.csv")
      consensus_input <- file.path(root, "inputs/final/consensus-reviewed.csv")
      file.copy(file.path(config$path(config$settings$paths$analysis), "coding.csv"), coding_input)
      file.copy(file.path(config$path(config$settings$paths$analysis), "consensus.csv"), consensus_input)
      coding_hash <- digest::digest(file = coding_input, algo = "sha256", serialize = FALSE)
      consensus_hash <- digest::digest(file = consensus_input, algo = "sha256", serialize = FALSE)
      app$run("--analyze")
      analysis_path <- config$path(config$settings$paths$analysis)
      testthat::expect_identical(digest::digest(file = file.path(analysis_path, "independent-input.csv"), algo = "sha256", serialize = FALSE), coding_hash)
      testthat::expect_identical(digest::digest(file = file.path(analysis_path, "consensus-input.csv"), algo = "sha256", serialize = FALSE), consensus_hash)
      path <- paths$github
      hash <- private$parquet_directory_hash(path)
      failure <- TRUE
      failed_output <- tryCatch(capture.output(app$run("--github")), error = function(error) conditionMessage(error))
      testthat::expect_match(paste(failed_output, collapse = "\n"), "Coleta GitHub incompleta:.*banco oficial anterior preservado")
      testthat::expect_identical(private$parquet_directory_hash(path), hash)
      analysis_output <- capture.output(app$run("--analyze"))
      testthat::expect_true(any(grepl("CSVs e amostra preparados em:", analysis_output, fixed = TRUE)))
      testthat::expect_false(dir.exists(file.path(root, ".run-lock/github")))
      testthat::expect_false(dir.exists(file.path(root, ".run-lock/huggingface")))
      unlink(c(coding_input, consensus_input))
      failure <- FALSE
      app$run("--github")
      app$run("--huggingface")
      inject_gap <- TRUE
      run_output <- capture.output(app$run("--run"))
      inject_gap <- FALSE
      path <- config$database_path("github")
      testthat::expect_true(gap_recorded)
      testthat::expect_match(paste(run_output, collapse = "\n"), "Recuperação final do GitHub")
      gap_store <- AuditStore$new(path, config)
      gap_run <- gap_store$query("SELECT run_id,status FROM runs WHERE platform='github' AND pilot=0 ORDER BY rowid DESC LIMIT 1")
      testthat::expect_identical(gap_run$status, "completed")
      testthat::expect_equal(gap_store$query("SELECT COUNT(*) n FROM problems WHERE run_id=? AND code='search_empty_second' AND resolved=0", list(gap_run$run_id))$n, 0L)
      gap_store$close()
      testthat::expect_true(file.exists(config$path("inputs/final/collection/coding.csv")))
      testthat::expect_equal(nrow(utils::read.csv(config$path("inputs/final/collection/sample.csv"))), 18L)
      hash <- private$parquet_directory_hash(path)
      failure <- TRUE
      failed_output <- tryCatch(capture.output(app$run("--run")), error = function(error) conditionMessage(error))
      testthat::expect_match(paste(failed_output, collapse = "\n"), "Coleta GitHub incompleta:.*banco oficial anterior preservado")
      testthat::expect_identical(private$parquet_directory_hash(path), hash)
      testthat::expect_gt(nrow(utils::read.csv(config$path("inputs/final/collection/sample.csv"))), 0L)
      testthat::expect_false(dir.exists(file.path(root, ".run-lock/github")))
      testthat::expect_false(dir.exists(file.path(root, ".run-lock/huggingface")))
      hash <- private$parquet_directory_hash(path)
      failure <- FALSE
      unlink(file.path(root, "outputs/metadata/site-failure.txt"))
      output <- capture.output(app$run("--pilot"))
      testthat::expect_match(paste(output, collapse = "\n"), "\\[1/2\\] Coleta GitHub")
      testthat::expect_match(paste(output, collapse = "\n"), "Busca 1/7: GDPR")
      testthat::expect_false(file.exists(file.path(root, "outputs/metadata/site-failure.txt")))
      pilot_latest <- CollectionCatalog$new(config)$latest("pilot")
      testthat::expect_true(dir.exists(CollectionCatalog$new(config)$resolve_path(pilot_latest$path)))
      pilot_summary_path <- config$path(config$settings$paths$pilot_summary)
      testthat::expect_true(file.exists(pilot_summary_path))
      pilot_runs <- jsonlite::fromJSON(pilot_summary_path)$runs
      testthat::expect_equal(sum(pilot_runs$platform == "github"), 1L)
      testthat::expect_equal(sum(pilot_runs$platform == "huggingface"), 4L)
      testthat::expect_setequal(pilot_runs$type[pilot_runs$platform == "huggingface"],
        c("model", "dataset", "space", "kernel"))
      testthat::expect_true(file.exists(config$path("inputs/final/github/latest-collection.json")))
      testthat::expect_true(file.exists(config$path("inputs/final/huggingface/latest-collection.json")))
      testthat::expect_identical(list.dirs(file.path(root, "outputs"), recursive = FALSE, full.names = FALSE), c("metadata", "reports", "tables"))
      testthat::expect_identical(private$parquet_directory_hash(path), hash)
    }),
    huggingface_orchestration = function() {
      testthat::test_that("coleta completa HF executa os quatro tipos em sequência", {
        fixture <- private$application_fixture(); on.exit(unlink(fixture$root, recursive = TRUE), add = TRUE)
        app <- fixture$app
        capture.output(app$run("--huggingface"))
        manifest <- HuggingFaceCollectionManifest$new(fixture$config)$read()
        testthat::expect_setequal(names(manifest$types), c("model", "dataset", "space", "kernel"))
        requests <- fixture$requests()
        listings <- requests[grepl("https://huggingface.co/api/(models|datasets|spaces|kernels)\\?", requests)]
        observed <- unique(sub(".*https://huggingface.co/api/([^?/]+).*", "\\1", listings))
        testthat::expect_identical(observed, c("models", "datasets", "spaces", "kernels"))
        for (type in names(manifest$types)) {
          store <- AuditStore$new(fixture$config$path(manifest$types[[type]]$path), fixture$config, readonly = TRUE)
          testthat::expect_identical(store$query("SELECT type FROM runs ORDER BY rowid DESC LIMIT 1")$type, type)
          testthat::expect_identical(store$query("SELECT status FROM runs ORDER BY rowid DESC LIMIT 1")$status, "completed")
          store$close()
        }
      })
      testthat::test_that("falha da nova geração preserva a geração ativa", {
        fixture <- private$application_fixture(); on.exit(unlink(fixture$root, recursive = TRUE), add = TRUE)
        capture.output(fixture$app$run("--huggingface"))
        manifest_path <- fixture$config$path(file.path(fixture$config$settings$paths$huggingface_final,
          "collection-manifest.json"))
        original_hash <- digest::digest(file = manifest_path, algo = "sha256", serialize = FALSE)
        fixture$set_failure("kernel")
        testthat::expect_error(capture.output(fixture$app$run("--huggingface")))
        testthat::expect_identical(digest::digest(file = manifest_path, algo = "sha256", serialize = FALSE), original_hash)
        testthat::expect_identical(HuggingFaceCollectionManifest$new(fixture$config)$read()$generation,
          jsonlite::fromJSON(manifest_path, simplifyVector = FALSE)$generation)
        failed_id <- CollectionCatalog$new(fixture$config)$read()$platforms$huggingface$attempt$id
        fixture$clear_requests()
        fixture$set_failure(NULL)
        capture.output(fixture$app$run("--huggingface"))
        latest <- CollectionCatalog$new(fixture$config)$latest("huggingface")
        testthat::expect_identical(latest$id, failed_id)
        testthat::expect_true(CollectionCatalog$new(fixture$config)$latest_attempt_complete("huggingface"))
        listings <- fixture$requests()[grepl("https://huggingface.co/api/(models|datasets|spaces|kernels)\\?",
          fixture$requests())]
        observed <- unique(sub(".*https://huggingface.co/api/([^?/]+).*", "\\1", listings))
        testthat::expect_identical(observed, "kernels")
      })
      testthat::test_that("comando específico só substitui seu tipo", {
        fixture <- private$application_fixture(); on.exit(unlink(fixture$root, recursive = TRUE), add = TRUE)
        capture.output(fixture$app$run("--huggingface"))
        before <- HuggingFaceCollectionManifest$new(fixture$config)$read()
        fixture$clear_requests()
        capture.output(fixture$app$run("--huggingface-dataset"))
        after <- HuggingFaceCollectionManifest$new(fixture$config)$read()
        testthat::expect_identical(after$types$model$path, before$types$model$path)
        testthat::expect_identical(after$types$space$path, before$types$space$path)
        testthat::expect_identical(after$types$kernel$path, before$types$kernel$path)
        testthat::expect_false(identical(after$types$dataset$run_id, before$types$dataset$run_id))
        requests <- fixture$requests()
        listing <- requests[grepl("https://huggingface.co/api/(models|datasets|spaces|kernels)\\?", requests)]
        testthat::expect_true(length(listing) > 0L)
        testthat::expect_true(all(grepl("/api/datasets\\?", listing)))
      })
    },
    analysis_requires_typed_huggingface = function() testthat::test_that(
      "análise exige GitHub e os quatro tipos HF compatíveis", {
        fixture <- private$application_fixture(); on.exit(unlink(fixture$root, recursive = TRUE), add = TRUE)
        capture.output(fixture$app$run("--github"))
        capture.output(fixture$app$run("--huggingface"))
        analysis_path <- fixture$config$path(fixture$config$settings$paths$analysis)
        dir.create(analysis_path, recursive = TRUE)
        sentinel <- file.path(analysis_path, "sentinel.txt")
        writeLines("preservar", sentinel)
        original_hash <- digest::digest(file = sentinel, algo = "sha256", serialize = FALSE)
        manifest_path <- fixture$config$path(file.path(fixture$config$settings$paths$huggingface_final,
          "collection-manifest.json"))
        original_manifest <- readLines(manifest_path, warn = FALSE)
        manifest <- jsonlite::fromJSON(manifest_path, simplifyVector = FALSE)
        manifest$types$kernel <- NULL
        writeLines(ProtocolTools$new()$json(manifest), manifest_path)
        testthat::expect_error(capture.output(fixture$app$run("--analyze")), "kernel")
        testthat::expect_identical(digest::digest(file = sentinel, algo = "sha256", serialize = FALSE), original_hash)
        writeLines(original_manifest, manifest_path)
        manifest <- jsonlite::fromJSON(manifest_path, simplifyVector = FALSE)
        manifest$types$kernel$status <- "failed"
        writeLines(ProtocolTools$new()$json(manifest), manifest_path)
        testthat::expect_error(capture.output(fixture$app$run("--analyze")), "kernel")
        testthat::expect_identical(digest::digest(file = sentinel, algo = "sha256", serialize = FALSE), original_hash)
        writeLines(original_manifest, manifest_path)
        model <- AuditStore$new(fixture$config$path(manifest$types$model$path), fixture$config, readonly = TRUE)
        raw_path <- fixture$config$path(model$query("SELECT path FROM responses LIMIT 1")$path[[1L]])
        model$close()
        writeBin(charToRaw("corrompido"), raw_path)
        testthat::expect_error(capture.output(fixture$app$run("--analyze")), "Evidência bruta alterada")
        testthat::expect_identical(digest::digest(file = sentinel, algo = "sha256", serialize = FALSE), original_hash)
        unlink(fixture$config$database_path("github"), recursive = TRUE)
        testthat::expect_error(capture.output(fixture$app$run("--analyze")), "github|GitHub")
        testthat::expect_identical(digest::digest(file = sentinel, algo = "sha256", serialize = FALSE), original_hash)
      }),
    application_fixture = function(license_ids = "MIT") {
      root <- tempfile("privacy-hf-generation-"); dir.create(root)
      file.copy(private$config$path("config"), root, recursive = TRUE)
      config <- ProjectConfig$new(root)
      osi <- config$osi
      osi$licenses <- Filter(function(item) item$id %in% license_ids, osi$licenses)
      writeLines(ProtocolTools$new()$json(osi), config$path("config/osi-licenses.json"))
      config <- ProjectConfig$new(root)
      requests <- character(); failure <- NULL
      mock <- MockHubTransport$new(private$factory)
      factory <- function(platform, current_config, store) {
        now <- 0
        transport <- function(url, headers, timeout) {
          requests <<- c(requests, url)
          if (!is.null(failure) && grepl(paste0("/api/", failure, "\\?"), url)) {
            return(private$factory$response(status = 503L))
          }
          mock$perform(url, headers, timeout)
        }
        HttpClient$new(platform, current_config, store, transport,
          function() now, function(seconds) now <<- now + seconds)
      }
      list(root = root, config = config,
        app = ProjectApplication$new(root, private$environment, factory),
        requests = function() requests,
        clear_requests = function() requests <<- character(),
        set_failure = function(type) failure <<- if (is.null(type)) NULL else c(model = "models",
          dataset = "datasets", space = "spaces", kernel = "kernels")[[type]])
    },
    progress = function() {
      private$progress_times()
      private$progress_terminal()
      private$progress_dashboard()
      private$progress_waits()
      private$progress_application()
    },
    progress_times = function() testthat::test_that("resumos respeitam cinco minutos e total continua entre buscas e etapas", {
      now <- 100; output <- character(); reads <- 0L
      progress <- ConsoleProgress$new(clock = function() now, terminal = FALSE,
        write = function(text) output <<- c(output, text))
      progress$begin("Execução completa", 4L, started = 0)
      progress$stage("Coleta GitHub", function() { reads <<- reads + 1L; "avaliados: 12" })
      progress$scope("Busca 1/7: GDPR", "GDPR")
      progress$activity("Coletando comentários")
      baseline <- length(output)
      now <- 399
      testthat::expect_true(progress$tick())
      testthat::expect_length(output, baseline)
      now <- 400; progress$tick()
      testthat::expect_match(tail(output, 1L), "Busca: 00:05:00.*Total: 00:06:40")
      testthat::expect_match(tail(output, 1L), "avaliados: 12")
      testthat::expect_equal(reads, 1L)
      now <- 700; progress$tick()
      testthat::expect_match(tail(output, 1L), "Busca: 00:10:00.*Total: 00:11:40")
      now <- 750; progress$scope("Busca 2/7: CCPA", "CCPA")
      now <- 1000; progress$tick()
      testthat::expect_match(tail(output, 1L), "Busca: 00:04:10.*Total: 00:16:40")
      testthat::expect_equal(reads, 3L)
      progress$stage("Coleta Hugging Face")
      now <- 1300; progress$tick()
      testthat::expect_match(tail(output, 1L), "Etapa: 00:05:00.*Total: 00:21:40")
      now <- 172800; progress$finish("Execução concluída")
      testthat::expect_match(tail(output, 1L), "Total: 2d 00:00:00")
      testthat::expect_false(any(grepl("[\r\033]", output)))
    }),
    progress_terminal = function() testthat::test_that("animação reutiliza a linha e é limpa ao encerrar", {
      now <- 0; output <- character()
      progress <- ConsoleProgress$new(clock = function() now, terminal = TRUE,
        write = function(text) output <<- c(output, text))
      progress$begin("Piloto limitado", 2L)
      progress$stage("Coleta GitHub")
      progress$scope("Busca 1/7: GDPR", "GDPR")
      progress$activity("Coletando comentários")
      now <- 0.3; progress$tick()
      now <- 0.6; progress$tick()
      frames <- output[grepl("\033[1G", output, fixed = TRUE) & grepl("Total:", output, fixed = TRUE)]
      testthat::expect_true(length(unique(frames)) >= 2L)
      testthat::expect_true(all(startsWith(frames, "\033[1G\033[2K")))
      progress$scope("Busca 2/7: General Data Protection Regulation", "General Data Protection Regulation")
      progress$activity("Coletando comentários")
      now <- 0.9; progress$tick()
      frame <- tail(output[grepl("\033[1G", output, fixed = TRUE) & grepl("Total:", output, fixed = TRUE)], 1L)
      testthat::expect_match(frame, "Coletando")
      progress$finish("Piloto concluído")
      testthat::expect_match(tail(output, 1L), "Piloto concluído.*Total:")
      baseline <- length(output)
      now <- 600; progress$tick()
      testthat::expect_length(output, baseline)
    }),
    progress_dashboard = function() testthat::test_that("painel ao vivo suprime resumos periódicos e mostra tempo total abaixo", {
      now <- 0; output <- character()
      progress <- ConsoleProgress$new(clock = function() now, terminal = FALSE,
        write = function(text) output <<- c(output, text))
      progress$begin("Coleta", 1L)
      rows <- data.frame(id = c("GDPR", "CCPA"), label = c("GDPR", "CCPA"),
        status = c("Aguardando", "Aguardando"), detail = c("", ""), metrics = c("", ""))
      progress$set_dashboard("GitHub | por lei", rows)
      progress$update_dashboard_metric("github", "Projetos elegíveis GitHub", 1234567)
      progress$update_dashboard("GDPR", status = "Coletando", detail = "Busca 1/2: GDPR",
        metrics = "resultados: 12", render = TRUE)
      progress$update_dashboard("GDPR", status = "Concluída", detail = "Busca finalizada",
        metrics = "resultados: 18", render = TRUE)
      text <- paste(output, collapse = "")
      testthat::expect_true(progress$has_dashboard_row("CCPA"))
      testthat::expect_match(text, "GitHub \\| por lei")
      testthat::expect_match(text, "Projetos elegíveis GitHub: 1\\.234\\.567")
      testthat::expect_match(text, "GDPR.*Concluída.*resultados: 18")
      testthat::expect_match(text, "CCPA.*Aguardando")
      testthat::expect_false(any(grepl("\r", output, fixed = TRUE) |
        grepl("\033", output, fixed = TRUE)))
      terminal_output <- character(); now <- 0
      terminal <- ConsoleProgress$new(clock = function() now, terminal = TRUE,
        write = function(text) terminal_output <<- c(terminal_output, text))
      terminal$begin("Coleta", 1L)
      terminal$activity("Buscando")
      terminal$set_dashboard("GitHub | por lei", rows)
      now <- 0.3; terminal$tick()
      terminal$update_dashboard("GDPR", status = "Concluída", metrics = "resultados: 18")
      now <- 300; terminal$tick()
      terminal_text <- paste(terminal_output, collapse = "")
      testthat::expect_true(grepl("\033[1G\033[2K", terminal_text, fixed = TRUE))
      testthat::expect_true(grepl("\033[", terminal_text, fixed = TRUE) &&
        grepl("\033[J", terminal_text, fixed = TRUE))
      testthat::expect_match(terminal_text, "GDPR.*Concluída.*resultados: 18")
      testthat::expect_match(terminal_text, "Tempo Total da Coleta: 00:05:00")
      testthat::expect_match(terminal_text, "Buscando.*\\n     Tempo Total da Coleta: 00:05:00")
      testthat::expect_false(grepl("Progresso \\|", terminal_text))
      pilot_rows <- data.frame(id = c("github", "huggingface"),
        label = c("GitHub", "Hugging Face"), status = "Aguardando", detail = "", metrics = "")
      terminal$set_dashboard("Piloto | por hub", pilot_rows)
      terminal$update_dashboard_metric("github", "Projetos elegíveis GitHub", 123)
      terminal$update_dashboard_metric("huggingface", "Projetos elegíveis HF", 456)
      now <- 600; terminal$tick()
      pilot_text <- paste(terminal_output, collapse = "")
      testthat::expect_match(pilot_text, "Piloto \\| por hub")
      testthat::expect_match(pilot_text, "Projetos elegíveis GitHub: 123")
      testthat::expect_match(pilot_text, "Projetos elegíveis HF: 456")
      testthat::expect_match(pilot_text, "Tempo Total da Coleta: 00:10:00")
      testthat::expect_false(grepl("Progresso \\|", pilot_text))
    }),
    progress_collection_tables = function() testthat::test_that("coletores atualizam os painéis por lei, tipo e hub", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$config$osi$licenses <- Filter(function(x) x$id == "MIT", fixture$config$osi$licenses)
      now <- 0; output <- character()
      progress <- ConsoleProgress$new(clock = function() now, terminal = FALSE,
        write = function(text) output <<- c(output, text))
      progress$begin("Coleta completa", 4L)
      mock <- MockHubTransport$new(private$factory)
      github <- private$factory$http(fixture, "github", mock$perform); github$progress <- progress
      testthat::expect_identical(GitHubCollector$new(fixture$config, fixture$store, github)$run(), "completed")
      github_counts <- fixture$store$counts()$eligible
      testthat::expect_equal(progress$dashboard_metric_total("github"),
        sum(github_counts$n[github_counts$platform == "github"]))
      hf <- private$factory$http(fixture, "huggingface", mock$perform); hf$progress <- progress
      testthat::expect_identical(HuggingFaceCollector$new(fixture$config, fixture$store, hf)$run("dataset"), "completed")
      hf_counts <- fixture$store$counts()$eligible
      testthat::expect_equal(progress$dashboard_metric_total("hf_total"),
        sum(hf_counts$n[hf_counts$platform == "huggingface"]))
      text <- paste(output, collapse = "")
      testthat::expect_match(text, "GitHub \\| por lei")
      testthat::expect_match(text, "Projetos elegíveis GitHub: [0-9.]+")
      testthat::expect_match(text, "GDPR.*Concluída.*resultados:")
      testthat::expect_match(text, "Hugging Face \\| por tipo")
      testthat::expect_match(text, "Projetos elegíveis HF: [0-9.]+")
      testthat::expect_match(text, "Datasets.*Concluída.*descobertos")
      pilot_rows <- data.frame(id = c("github", "huggingface"),
        label = c("GitHub", "Hugging Face"), status = "Aguardando", detail = "", metrics = "")
      progress$set_dashboard("Piloto | por hub", pilot_rows)
      github <- private$factory$http(fixture, "github", mock$perform); github$progress <- progress
      testthat::expect_identical(GitHubCollector$new(fixture$config, fixture$store, github, TRUE)$run(), "completed")
      hf <- private$factory$http(fixture, "huggingface", mock$perform); hf$progress <- progress
      testthat::expect_identical(HuggingFaceCollector$new(fixture$config, fixture$store, hf, TRUE)$run(), "completed")
      text <- paste(output, collapse = "")
      testthat::expect_match(text, "Piloto \\| por hub")
      testthat::expect_match(text, "GitHub.*Concluído.*repositórios")
      testthat::expect_match(text, "Hugging Face.*Concluído.*tipos concluídos")
    }),
    progress_waits = function() testthat::test_that("avisos e animação preservam tentativas, cotas e tempo de espera", {
      fixture <- private$factory$create(); on.exit(fixture$cleanup(), add = TRUE)
      fixture$store$start("github")
      now <- 0; calls <- 0L; output <- character()
      progress <- ConsoleProgress$new(clock = function() now, terminal = FALSE,
        write = function(text) output <<- c(output, text))
      progress$begin("Execução completa", 4L)
      progress$stage("Coleta GitHub")
      progress$scope("Busca 1/7: GDPR", "GDPR")
      http <- HttpClient$new("github", fixture$config, fixture$store,
        function(url, headers, timeout) {
          calls <<- calls + 1L
          status <- c(503L, 429L, 200L)[[calls]]
          private$factory$response(list(ok = TRUE), status, list(`retry-after` = "605"))
        }, function() now, function(seconds) now <<- now + seconds, progress = progress)
      testthat::expect_true(http$get("https://api.github.com/test")$data$ok)
      testthat::expect_equal(now, 608)
      testthat::expect_equal(fixture$store$query("SELECT status FROM responses ORDER BY rowid")$status, c(503L, 429L, 200L))
      text <- paste(output, collapse = "")
      testthat::expect_match(text, "HTTP 503.*2/5")
      testthat::expect_match(text, "Aguardando renovação.*00:10:06")
      testthat::expect_match(text, "coleta retomada")
      testthat::expect_equal(sum(grepl("^Progresso", output)), 2L)
      testthat::expect_match(tail(output[grepl("^Progresso", output)], 1L), "Busca: 00:10:02.*Total: 00:10:02")
      testthat::expect_false(any(grepl("[\r\033]", output)))
    }),
    progress_application = function() testthat::test_that("execução completa mostra quatro etapas, total desde a entrada e site sem ruído", {
      root <- tempfile("privacy-progress-app-"); dir.create(root)
      on.exit(unlink(root, recursive = TRUE), add = TRUE)
      file.copy(private$config$path("config"), root, recursive = TRUE)
      osi <- private$config$osi
      osi$licenses <- Filter(function(x) x$id == "MIT", osi$licenses)
      writeLines(ProtocolTools$new()$json(osi), file.path(root, "config/osi-licenses.json"))
      dir.create(file.path(root, "site"))
      file.copy(private$config$path("site/collection-source.json"), file.path(root, "site"))
      writeLines("Coleta: {{REPOSITORIES_WITH_EVIDENCE}}", file.path(root, "site/index-template.md"))
      file.copy(private$config$path("README.md"), root)
      dir.create(file.path(root, "bin"))
      quarto <- file.path(root, "bin/quarto")
      writeLines(c("#!/bin/sh", 'mkdir -p "$2/_site"',
        'printf "<html>fixture</html>\\n" > "$2/_site/index.html"',
        'printf "Mensagem interna do render\\n"'), quarto)
      Sys.chmod(quarto, "0755")
      old_path <- Sys.getenv("PATH")
      on.exit(Sys.setenv(PATH = old_path), add = TRUE)
      Sys.setenv(PATH = paste(file.path(root, "bin"), old_path, sep = .Platform$path.sep))
      now <- 0; output <- character()
      progress <- ConsoleProgress$new(clock = function() now, terminal = FALSE,
        write = function(text) output <<- c(output, text))
      mock <- MockHubTransport$new(private$factory)
      factory <- function(platform, config, store) {
        HttpClient$new(platform, config, store, function(url, headers, timeout) {
          now <<- now + 1
          mock$perform(url, headers, timeout)
        }, function() now, function(seconds) now <<- now + seconds)
      }
      app <- ProjectApplication$new(root, private$environment, factory, progress, started = -120)
      app$run("--run")
      text <- paste(output, collapse = "")
      testthat::expect_match(text, "\\[1/7\\] Coleta GitHub")
      testthat::expect_match(text, "\\[2/7\\] Coleta Hugging Face: model")
      testthat::expect_match(text, "\\[5/7\\] Coleta Hugging Face: kernel")
      testthat::expect_match(text, "\\[6/7\\] Preparação dos CSVs e amostra")
      testthat::expect_match(text, "\\[7/7\\] Geração do site")
      testthat::expect_match(tail(output, 1L), "Execução concluída.*Total: 00:02:")
      testthat::expect_match(text, "Site gerado:")
      testthat::expect_match(text, "GitHub \\| por lei")
      testthat::expect_match(text, "Hugging Face \\| por tipo")
      for (label in c("Modelos", "Datasets", "Spaces", "Kernels")) {
        testthat::expect_match(text, paste0(label, ".*Concluída"))
      }
      testthat::expect_false(grepl("Mensagem interna", text))
      testthat::expect_false(grepl("geração do site falhou", text))
      testthat::expect_false(any(grepl("[\r\033]", output)))
      site_failure <- file.path(root, "outputs/metadata/site-failure.txt")
      testthat::expect_false(file.exists(site_failure), info = if (file.exists(site_failure))
        paste(readLines(site_failure, warn = FALSE), collapse = "\n") else "")
      testthat::expect_true(file.exists(file.path(root, "_site/index.html")))
      testthat::expect_equal(nrow(utils::read.csv(file.path(root, "inputs/final/collection/sample.csv"))), 18L)
      testthat::expect_false(dir.exists(file.path(root, ".run-lock/github")))
      testthat::expect_false(dir.exists(file.path(root, ".run-lock/huggingface")))
      pilot_output <- character()
      pilot_progress <- ConsoleProgress$new(clock = function() now, terminal = FALSE,
        write = function(text) pilot_output <<- c(pilot_output, text))
      pilot_app <- ProjectApplication$new(root, private$environment, factory, pilot_progress, started = -120)
      pilot_app$run("--pilot")
      pilot_text <- paste(pilot_output, collapse = "")
      testthat::expect_match(pilot_text, "Piloto \\| por hub")
      testthat::expect_match(pilot_text, "GitHub.*Concluído.*repositórios")
      testthat::expect_match(pilot_text, "Hugging Face.*Concluído.*repositórios")
    }),
    structure = function() testthat::test_that("uma classe por arquivo, objetos bloqueados e complexidade limitada", {
      files <- list.files(private$config$path("src"), "\\.R$", recursive = TRUE, full.names = TRUE)
      for (file in files) {
        expression <- parse(file)
        testthat::expect_equal(length(expression), 1L, info = file)
        testthat::expect_true(grepl("R6::R6Class", paste(readLines(file), collapse = "\n"), fixed = TRUE), info = file)
      }
      bootstrap <- new.env(parent = private$environment)
      sys.source(private$config$path("src/bootstrap.R"), bootstrap)
      classes <- c(as.list(private$environment), as.list(bootstrap))
      for (name in names(classes)) {
        class <- classes[[name]]
        if (!inherits(class, "R6ClassGenerator") || name %in% c("ProtocolContractTests", "RQ3ContractTests", "MockHubTransport", "FixtureFactory")) next
        testthat::expect_true(class$lock_objects, info = name)
        testthat::expect_true(class$is_locked(), info = name)
        constructor <- class$public_methods$initialize
        if (!is.null(constructor)) testthat::expect_true(length(formals(constructor)) <= 8L, info = name)
        for (group in c("public_methods", "private_methods")) {
          for (method in names(class[[group]])) {
            testthat::expect_true(cyclocomp::cyclocomp(class[[group]][[method]]) <= 15L, info = paste(name, method))
          }
        }
      }
      tools <- ProtocolTools$new()
      testthat::expect_error(tools$surprise <- 1)
    })
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
