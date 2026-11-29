ParquetStorage <- R6::R6Class("ParquetStorage",
  public = list(
    initialize = function(config = NULL, test_limit_bytes = NULL, write_function = NULL) {
      private$config <- config
      private$writer_options <- private$load_settings(config)
      private$configure_limit(test_limit_bytes)
      private$configure_writer(write_function)
      private$validate_compression(check_codec = FALSE)
    },
    settings = function() private$writer_options,
    normalize_partition = function(value) {
      if (length(value) != 1L) stop("Uma partição deve ter exatamente um valor.", call. = FALSE)
      private$encode_partition(value)
    },
    license_slug = function(value) private$slug_license(value),
    write_parts = function(data, table_path, partition_cols = character(), sequence_col = NULL,
                           mode = c("replace", "append")) {
      mode <- match.arg(mode)
      private$validate_input(data, partition_cols, sequence_col)
      partition_cols <- unique(as.character(partition_cols))
      private$validate_compression(check_codec = is.null(private$write_function))
      table_path <- private$normalize_table_path(table_path)
      context <- private$prepare_write(table_path, mode)
      on.exit(private$cleanup_write(context), add = TRUE)
      rows <- private$compact_data(as.data.frame(data, stringsAsFactors = FALSE), partition_cols)
      rows <- private$sort_for_compression(rows, sequence_col)
      groups <- if (nrow(rows)) private$partition_groups(rows, partition_cols) else list()
      for (group in groups) private$write_group(group, partition_cols, sequence_col, context)
      if (mode == "replace") private$promote_replacement(context)
      result <- private$write_manifest(context)
      context$success <- TRUE
      result
    },
    open_table = function(table_path) {
      table_path <- path.expand(as.character(table_path)[[1L]])
      if (!dir.exists(table_path)) stop("Diretório Parquet inexistente: ", table_path, call. = FALSE)
      files <- list.files(table_path, pattern = "^part-[0-9]+\\.parquet$", recursive = TRUE,
        full.names = TRUE, all.files = FALSE)
      if (!length(files)) stop("A tabela Parquet não contém partes registradas: ", table_path, call. = FALSE)
      arrow::open_dataset(table_path, format = "parquet",
        factory_options = list(exclude_invalid_files = TRUE))
    }
  ),
  private = list(
    config = NULL, writer_options = NULL, effective_limit = NULL, effective_target = NULL, write_function = NULL,
    load_settings = function(config) {
      hard_limit <- 98 * 1024^2
      defaults <- list(compression = "zstd", compression_level = 19L, use_dictionary = TRUE,
        write_statistics = FALSE, chunk_size = 1000000L, target_size_bytes = 95 * 1024^2,
        hard_limit_bytes = hard_limit)
      settings <- tryCatch(config$settings$parquet, error = function(error) NULL)
      if (is.list(settings)) defaults[names(settings)] <- settings
      defaults$hard_limit_bytes <- hard_limit
      defaults$compression_level <- as.integer(defaults$compression_level)
      defaults$chunk_size <- as.integer(defaults$chunk_size)
      defaults$target_size_bytes <- min(as.numeric(defaults$target_size_bytes), hard_limit - 1)
      defaults$file_limit_bytes <- hard_limit
      defaults
    },
    configure_limit = function(test_limit_bytes) {
      private$effective_limit <- private$writer_options$hard_limit_bytes
      private$effective_target <- private$writer_options$target_size_bytes
      if (is.null(test_limit_bytes)) return(invisible(TRUE))
      private$validate_test_limit(test_limit_bytes)
      private$effective_limit <- as.numeric(test_limit_bytes)
      private$effective_target <- min(private$effective_target, max(1, private$effective_limit - 1))
      invisible(TRUE)
    },
    validate_test_limit = function(limit) {
      valid <- length(limit) == 1L && is.numeric(limit) && is.finite(limit) &&
        limit >= 1 && limit <= private$writer_options$hard_limit_bytes
      if (!valid) stop("O limite de teste deve ser positivo e não pode exceder 98 MiB.", call. = FALSE)
      invisible(TRUE)
    },
    configure_writer = function(writer) {
      if (!is.null(writer) && !is.function(writer)) stop("write_function precisa ser uma função.", call. = FALSE)
      private$write_function <- writer
      invisible(TRUE)
    },
    validate_input = function(data, partition_cols, sequence_col) {
      if (!is.data.frame(data)) stop("data precisa ser data.frame ou tibble.", call. = FALSE)
      if (anyDuplicated(names(data))) stop("Nomes de colunas duplicados não são aceitos.", call. = FALSE)
      missing <- setdiff(unique(as.character(partition_cols)), names(data))
      if (length(missing)) stop("Colunas de partição ausentes: ", paste(missing, collapse = ", "), call. = FALSE)
      if (!is.null(sequence_col) && (!length(sequence_col) || !sequence_col %in% names(data))) {
        stop("sequence_col precisa identificar uma coluna existente.", call. = FALSE)
      }
      if (!length(setdiff(names(data), partition_cols)) && nrow(data)) {
        stop("A tabela precisa ter ao menos uma coluna física além das partições.", call. = FALSE)
      }
      invisible(TRUE)
    },
    normalize_table_path = function(path) {
      path <- path.expand(as.character(path)[[1L]])
      if (file.exists(path) && !dir.exists(path)) stop("O caminho da tabela existe e não é diretório: ", path, call. = FALSE)
      dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
      path
    },
    prepare_write = function(path, mode) {
      output <- if (mode == "replace") tempfile(paste0(".", basename(path), ".tmp-"), dirname(path)) else path
      if (mode == "append") dir.create(output, recursive = TRUE, showWarnings = FALSE)
      if (mode == "replace" && !dir.create(output, recursive = TRUE, showWarnings = FALSE)) {
        stop("Não foi possível criar staging da tabela Parquet.", call. = FALSE)
      }
      context <- new.env(parent = emptyenv())
      context$table_path <- path
      context$output_root <- output
      context$manifest_root <- output
      context$backup_root <- NULL
      context$mode <- mode
      context$created_files <- character()
      context$parts <- list()
      context$success <- FALSE
      context
    },
    cleanup_write = function(context) {
      if (!isTRUE(context$success) && length(context$created_files)) unlink(context$created_files, force = TRUE)
      if (context$mode == "replace" && dir.exists(context$output_root)) {
        unlink(context$output_root, recursive = TRUE, force = TRUE)
      }
      invisible(TRUE)
    },
    write_group = function(group, partition_cols, sequence_col, context) {
      directory <- if (length(group$segments)) do.call(file.path,
        c(list(context$output_root), as.list(group$segments))) else context$output_root
      dir.create(directory, recursive = TRUE, showWarnings = FALSE)
      prior <- list.files(directory, pattern = "^part-[0-9]+\\.parquet$", full.names = FALSE)
      numbers <- suppressWarnings(as.integer(sub("^part-([0-9]+)\\.parquet$", "\\1", prior)))
      next_index <- if (context$mode == "append" && length(numbers)) max(numbers, na.rm = TRUE) + 1L else 1L
      counter <- new.env(parent = emptyenv())
      counter$index <- next_index
      private$write_recursive(group$data, group, directory,
        partition_cols, sequence_col, counter, context)
      invisible(TRUE)
    },
    write_recursive = function(batch, group, directory, partition_cols, sequence_col, counter, context) {
      index <- counter$index
      counter$index <- index + 1L
      temporary <- file.path(directory, sprintf(".part-%06d.tmp.parquet", index))
      final <- file.path(directory, sprintf("part-%06d.parquet", index))
      payload <- batch
      private$write_temporary(payload, temporary)
      size <- private$temporary_size(temporary, context$table_path)
      if (private$must_split(size, nrow(batch))) {
        unlink(temporary, force = TRUE)
        private$split_batch(batch, group, directory, partition_cols, sequence_col, counter, context, size)
        return(invisible(NULL))
      }
      if (!file.rename(temporary, final)) {
        unlink(temporary, force = TRUE)
        stop("Falha ao promover parte Parquet temporária.", call. = FALSE)
      }
      context$created_files <- c(context$created_files, final)
      context$parts[[length(context$parts) + 1L]] <- list(file = final, partition = group$label,
        rows = nrow(batch), bytes = size, sha256 = private$hash_file(final))
      invisible(NULL)
    },
    write_temporary = function(data, path) {
      tryCatch(private$write_parquet(data, path), error = function(error) {
        unlink(path, force = TRUE)
        stop(error)
      })
      invisible(TRUE)
    },
    temporary_size = function(path, table_path) {
      if (!file.exists(path)) stop("O escritor não produziu o arquivo Parquet temporário esperado: ", table_path, call. = FALSE)
      as.numeric(file.info(path)$size)
    },
    must_split = function(size, rows) size >= private$effective_limit ||
      (size > private$effective_target && rows > 1L),
    split_batch = function(batch, group, directory, partition_cols, sequence_col, counter, context, size) {
      if (nrow(batch) == 1L) private$oversize_error(batch, group, context$table_path, sequence_col, size)
      middle <- floor(nrow(batch) / 2L)
      private$write_recursive(batch[seq_len(middle), , drop = FALSE], group, directory,
        partition_cols, sequence_col, counter, context)
      private$write_recursive(batch[seq.int(middle + 1L, nrow(batch)), , drop = FALSE], group,
        directory, partition_cols, sequence_col, counter, context)
      invisible(NULL)
    },
    oversize_error = function(batch, group, table_path, sequence_col, size) {
      key <- if (!is.null(sequence_col)) as.character(batch[[sequence_col]][[1L]]) else "linha 1"
      limit_name <- if (private$effective_limit == private$writer_options$hard_limit_bytes) "98 MiB" else "limite de teste"
      message <- if (size >= private$effective_limit) paste0("A single row não cabe no limite estrito de ", limit_name) else
        paste0("A parte excede o limite e não pode ser subdividida: ", limit_name)
      stop(message, ": tabela=", table_path, "; partição=", group$label, "; chave=", key, call. = FALSE)
    },
    promote_replacement = function(context) {
      path <- context$table_path
      backup <- if (dir.exists(path)) tempfile(paste0(".", basename(path), ".old-"), dirname(path)) else NULL
      if (!is.null(backup) && !file.rename(path, backup)) stop("Não foi possível retirar a tabela Parquet anterior do caminho ativo.", call. = FALSE)
      if (!file.rename(context$output_root, path)) {
        if (!is.null(backup)) file.rename(backup, path)
        stop("Não foi possível ativar a nova versão da tabela Parquet.", call. = FALSE)
      }
      context$manifest_root <- context$output_root
      context$output_root <- ""
      context$backup_root <- backup
      if (!is.null(backup)) private$remove_backup_or_restore(backup, path)
      context$created_files <- character()
      invisible(TRUE)
    },
    remove_backup_or_restore = function(backup, active) {
      removed <- unlink(backup, recursive = TRUE, force = TRUE)
      if (removed != 0L && dir.exists(backup)) {
        unlink(active, recursive = TRUE, force = TRUE)
        restored <- file.rename(backup, active)
        if (!restored) stop("Falha ao limpar a versão anterior e ao restaurar a tabela.", call. = FALSE)
        stop("Falha ao remover as partes antigas; a versão anterior foi restaurada.", call. = FALSE)
      }
      invisible(TRUE)
    },
    write_manifest = function(context) {
      parts <- context$parts
      if (context$mode == "replace" && length(parts)) {
        parts <- lapply(parts, function(part) {
          part$file <- file.path(context$table_path, substring(part$file, nchar(context$manifest_root) + 2L))
          part
        })
      }
      table <- if (length(parts)) do.call(rbind, lapply(parts, function(part) {
        data.frame(file = part$file, partition = part$partition, rows = as.integer(part$rows),
          bytes = as.numeric(part$bytes), sha256 = part$sha256, stringsAsFactors = FALSE)
      })) else data.frame(file = character(), partition = character(), rows = integer(),
        bytes = numeric(), sha256 = character(), stringsAsFactors = FALSE)
      list(files = table$file, partitions = unique(table$partition), rows = sum(table$rows), parts = table)
    },
    validate_compression = function(check_codec = FALSE) {
      settings <- private$writer_options
      valid <- (identical(settings$compression, "zstd") && identical(settings$compression_level, 19L)) ||
        (identical(settings$compression, "brotli") && identical(settings$compression_level, 11L))
      if (!valid) stop("Use zstd nível 19 ou brotli nível 11.", call. = FALSE)
      if (!isTRUE(settings$use_dictionary) || !identical(settings$write_statistics, FALSE)) {
        stop("A escrita exige dictionary encoding e write_statistics=FALSE.", call. = FALSE)
      }
      if (settings$chunk_size < 100000L) stop("chunk_size precisa ser pelo menos 100000 linhas.", call. = FALSE)
      if (isTRUE(check_codec)) {
        if (!requireNamespace("arrow", quietly = TRUE)) stop("Instale o pacote R arrow.", call. = FALSE)
        available <- tryCatch(arrow::codec_is_available(settings$compression), error = function(error) FALSE)
        if (!isTRUE(available)) {
          stop("O codec ", settings$compression, " não está disponível nesta instalação do Arrow. ",
            "Instale uma versão com suporte a esse codec ou escolha o outro codec configurado.", call. = FALSE)
        }
      }
      invisible(TRUE)
    },
    compact_data = function(data, partition_cols = character()) {
      if (!nrow(data)) return(data)
      for (name in names(data)) {
        if (name %in% partition_cols && name != "license" && is.factor(data[[name]])) {
          data[[name]] <- as.character(data[[name]])
        }
        if (name %in% partition_cols && name != "license") next
        data[[name]] <- private$compact_column(data[[name]], nrow(data))
      }
      data
    },
    compact_column = function(value, rows) {
      if (is.character(value)) return(private$compact_character(value, rows))
      if (is.numeric(value)) return(private$compact_numeric(value))
      value
    },
    compact_character = function(value, rows) {
      distinct <- length(unique(value[!is.na(value)]))
      if (distinct <= 50000L && distinct <= 0.25 * rows) factor(value) else value
    },
    compact_numeric = function(value) {
      numeric_values <- suppressWarnings(as.numeric(value[!is.na(value)]))
      fits <- length(numeric_values) && all(is.finite(numeric_values)) &&
        all(numeric_values == trunc(numeric_values)) &&
        all(numeric_values >= -2147483648 & numeric_values <= 2147483647)
      if (fits) as.integer(value) else value
    },
    sort_for_compression = function(data, sequence_col) {
      if (nrow(data) < 2L || !ncol(data)) return(data)
      cardinality <- vapply(names(data), function(name) {
        value <- data[[name]]
        length(unique(value[!is.na(value)]))
      }, integer(1))
      columns <- names(data)[order(cardinality, names(data), method = "radix")]
      if (!is.null(sequence_col)) columns <- c(setdiff(columns, sequence_col), sequence_col)
      ordering <- do.call(order, c(unname(data[columns]), list(na.last = TRUE, method = "radix")))
      data[ordering, , drop = FALSE]
    },
    partition_groups = function(data, partition_cols) {
      if (!nrow(data)) return(list(list(data = data, segments = character(), label = "__empty__")))
      if (!length(partition_cols)) return(list(list(data = data, segments = character(), label = "__unpartitioned__")))
      normalized <- lapply(partition_cols, function(name) {
        value <- as.character(data[[name]])
        normalize <- if (name == "license") private$slug_license else private$encode_partition
        vapply(value, normalize, "")
      })
      names(normalized) <- partition_cols
      keys <- do.call(paste, c(normalized, list(sep = "\034")))
      indices <- split(seq_len(nrow(data)), factor(keys, levels = unique(keys)))
      lapply(indices, function(index) {
        values <- lapply(partition_cols, function(name) as.character(data[[name]][index[[1L]]]))
        names(values) <- partition_cols
        segments <- mapply(function(name, value) {
          if (name == "license") private$slug_license(value) else
            paste0(name, "=", private$encode_partition(value))
        }, partition_cols, values, USE.NAMES = FALSE)
        list(data = data[index, , drop = FALSE], segments = segments,
          label = paste(segments, collapse = "/"))
      })
    },
    write_parquet = function(data, path) {
      if (!is.null(private$write_function)) return(private$write_function(data, path, private$writer_options))
      arrow::write_parquet(data, path, chunk_size = private$writer_options$chunk_size,
        compression = private$writer_options$compression,
        compression_level = private$writer_options$compression_level,
        use_dictionary = private$writer_options$use_dictionary,
        write_statistics = private$writer_options$write_statistics)
    },
    hash_file = function(path) digest::digest(file = path, algo = "sha256", serialize = FALSE),
    slug_license = function(value) {
      if (length(value) != 1L) stop("Uma licença deve ter exatamente um valor.", call. = FALSE)
      if (is.na(value) || !nzchar(trimws(as.character(value)))) return("unknown")
      normalized <- gsub("[^a-z0-9]+", "", tolower(trimws(enc2utf8(as.character(value)))))
      if (normalized %in% c("", "unknown", "none", "null", "na", "nana")) return("unknown")
      aliases <- c(
        gpl20 = "gpl2", gpl20only = "gpl2", gpl20orlater = "gpl2",
        gpl30 = "gpl3", gpl30only = "gpl3", gpl30orlater = "gpl3",
        apache20 = "apache", mit = "mit", bsd2clause = "bsd2", bsd3clause = "bsd3",
        lgpl20 = "lgpl2", lgpl30 = "lgpl3", agpl30 = "agpl3", mpl20 = "mpl2",
        eupl12 = "eupl12", afl30 = "afl3", unlicense = "unlicense", cc01 = "cc0"
      )
      if (normalized %in% names(aliases)) return(unname(aliases[[normalized]]))
      normalized
    },
    encode_partition = function(value) {
      if (length(value) != 1L) stop("Uma partição deve ter exatamente um valor.", call. = FALSE)
      if (is.na(value) || !nzchar(as.character(value))) return("__unknown__")
      original <- enc2utf8(as.character(value))
      if (identical(original, "__unknown__")) return("%5F%5Funknown%5F%5F")
      encoded <- utils::URLencode(original, reserved = TRUE, repeated = TRUE)
      if (encoded %in% c(".", "..")) encoded <- gsub("\\.", "%2E", encoded)
      if (grepl("\\.$", encoded)) encoded <- sub("\\.$", "%2E", encoded)
      encoded
    }
  ), lock_objects = TRUE, lock_class = TRUE, cloneable = FALSE)
