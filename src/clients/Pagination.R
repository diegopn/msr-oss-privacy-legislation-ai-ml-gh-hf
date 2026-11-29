Pagination <- R6::R6Class("Pagination",
  public = list(
    initialize = function(http, store) {
      private$http <- http
      private$store <- store
    },
    collect = function(url, bucket = "api", limit = Inf, optional = FALSE) {
      output <- list()
      result <- self$walk(url, function(item) { output[[length(output) + 1L]] <<- item },
                          bucket, limit, optional)
      if (is.null(result)) return(NULL)
      output
    },
    walk = function(url, consumer, bucket = "api", limit = Inf, optional = FALSE,
                    checkpoint = NULL, resume_cursor = NULL) {
      received <- 0L
      visited <- character()
      if (!is.null(resume_cursor)) url <- resume_cursor
      while (!is.null(url) && received < limit) {
        step <- private$step(url, bucket, optional, visited)
        if (step$stop) return(invisible(received))
        visited <- c(visited, url)
        page <- private$consume_page(step$response, url, consumer, bucket, limit, received, checkpoint)
        received <- received + page$received
        if (page$stop) return(invisible(received))
        url <- page$next_url
      }
      if (received >= limit) private$checkpoint(checkpoint, list(event = "stopped"))
      invisible(received)
    },
    next_url = function(link) {
      if (is.null(link) || !nzchar(link)) return(NULL)
      parts <- strsplit(link, ",", fixed = TRUE)[[1L]]
      next_link <- parts[grepl('rel="next"', parts, fixed = TRUE)]
      if (!length(next_link)) return(NULL)
      if (length(next_link) != 1L || !grepl("<https://[^>]+>", next_link)) {
        private$store$problem("invalid_cursor", link, "Cabeçalho Link inválido")
        return(NULL)
      }
      sub(".*<([^>]+)>.*", "\\1", next_link)
    }
  ), private = list(
    http = NULL, store = NULL,
    consume_page = function(response, url, consumer, bucket, limit, prior, checkpoint) {
      private$checkpoint(checkpoint, list(event = "page_start", cursor = url))
      count <- 0L
      for (item in response$data) {
        if (prior + count >= limit) {
          private$checkpoint(checkpoint, list(event = "stopped"))
          return(list(received = count, next_url = NULL, stop = TRUE))
        }
        continue <- consumer(item)
        count <- count + 1L
        private$checkpoint(checkpoint, list(event = "item", cursor = url, item = item))
        if (identical(continue, FALSE) || prior + count >= limit) {
          private$checkpoint(checkpoint, list(event = "stopped"))
          return(list(received = count, next_url = NULL, stop = TRUE))
        }
      }
      problems <- private$store$problem_count()
      next_page <- self$next_url(response$headers$link)
      if (private$store$problem_count() > problems) return(list(received = count, next_url = NULL, stop = TRUE))
      if (is.null(next_page)) {
        private$checkpoint(checkpoint, list(event = "complete"))
      } else {
        private$checkpoint(checkpoint, list(event = "page_complete", cursor = next_page))
      }
      list(received = count, next_url = next_page, stop = FALSE)
    },
    checkpoint = function(callback, event) {
      if (is.function(callback)) callback(event)
      invisible(NULL)
    },
    step = function(url, bucket, optional, visited) {
      if (!private$validate_cursor(url, visited)) return(list(stop = TRUE))
      response <- private$http$get(url, bucket, optional)
      if (is.null(response) || !private$validate_page(response, url)) return(list(stop = TRUE))
      list(stop = FALSE, response = response)
    },
    validate_cursor = function(url, visited) {
      if (url %in% visited) {
        private$store$problem("repeated_cursor", url, "Cursor repetido")
        return(FALSE)
      }
      TRUE
    },
    validate_page = function(response, url) {
      if (is.null(response$data) || !is.list(response$data) ||
          !all(vapply(response$data, is.list, logical(1))) || !startsWith(trimws(response$text), "[")) {
        private$store$problem("invalid_page", url, "Listagem JSON ausente")
        return(FALSE)
      }
      TRUE
    }
  ),
  lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
