# Wspólne ścieżki i funkcje dla skryptów w dane/skrypty.
# Każdy skrypt ustala DANE (katalog dane/) i wczytuje ten plik.

suppressMessages({
  library(data.table)
  library(jsonlite)
})

SUROWE  <- file.path(DANE, "surowe")
PRZETWORZONE <- file.path(DANE, "przetworzone")
WYJSCIE <- file.path(DANE, "wyjscie")
RECZNE  <- file.path(DANE, "reczne")
DZIS    <- format(Sys.Date(), "%Y-%m-%d")

# Najnowsza migawka surowych danych, która zawiera dany plik.
najnowszy <- function(podkatalog, plik) {
  katalogi <- sort(list.dirs(SUROWE, recursive = FALSE), decreasing = TRUE)
  for (k in katalogi) {
    p <- file.path(k, podkatalog, plik)
    if (file.exists(p)) return(p)
  }
  stop("Brak pliku ", podkatalog, "/", plik, " w ", SUROWE)
}

data_eu <- function(x) as.IDate(x, format = "%d/%m/%Y")

zapisz_json <- function(x, plik) {
  dir.create(dirname(plik), recursive = TRUE, showWarnings = FALSE)
  writeLines(toJSON(x, auto_unbox = TRUE, null = "null", na = "null", digits = NA), plik, useBytes = TRUE)
  message("zapisano ", plik, " (", round(file.size(plik) / 1024), " KB)")
}

# na.strings = "": kod kraju "NA" to Namibia, a nie brak danych.
czytaj_csv <- function(plik) fread(plik, sep = ";", encoding = "UTF-8", colClasses = "character", na.strings = "")

# Pliki Comext: tabulator, bez nagłówka, cudzysłowy w opisach są zwykłymi znakami.
czytaj_comext <- function(plik) fread(plik, sep = "\t", header = FALSE, quote = "", colClasses = "character", encoding = "UTF-8", na.strings = "")

zdanie <- function(x) {  # "ZWIERZĘTA ŻYWE" -> "Zwierzęta żywe"
  x <- tolower(x)
  paste0(toupper(substr(x, 1, 1)), substring(x, 2))
}

pobierz_plik <- function(url, plik, proby = 4) {
  for (proba in seq_len(proby)) {
    ok <- tryCatch({
      curl::curl_download(url, plik, quiet = TRUE, handle = curl::new_handle(connecttimeout = 60, low_speed_time = 120, low_speed_limit = 1000))
      TRUE
    }, error = function(e) { message("  błąd: ", conditionMessage(e)); FALSE })
    if (ok && file.exists(plik) && file.size(plik) > 0) return(invisible(plik))
    Sys.sleep(10 * proba)
  }
  stop("Nie udało się pobrać: ", url)
}

# ---------- DuckDB nad danymi Parquet ----------
# Widoki pl, ue, powiazania (z 03_comext.R). Okres RRRR52 to dane roczne, wersja to data pobrania danych.
polacz_duckdb <- function() {
  con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
  zbiory <- c(pl = "comext_pl", ue = "comext_ue", powiazania = "slowniki/cn_powiazania")
  for (n in names(zbiory)) {
    wzor <- file.path(PRZETWORZONE, zbiory[[n]], "*", "*.parquet")
    if (!length(Sys.glob(wzor))) next
    DBI::dbExecute(con, sprintf("CREATE VIEW %s AS SELECT * FROM read_parquet('%s', hive_partitioning = true,
      hive_types = {'okres': INTEGER})", n, wzor))
  }
  con
}

# Rozpakowuje archiwum 7z z jednym plikiem do katalogu tymczasowego i zwraca ścieżkę tego pliku.
rozpakuj_7z <- function(plik_7z, katalog = tempfile("rozpak")) {
  dir.create(katalog, recursive = TRUE, showWarnings = FALSE)
  archive::archive_extract(plik_7z, dir = katalog)
  w <- list.files(katalog, full.names = TRUE, recursive = TRUE)
  if (length(w) != 1) stop("Oczekiwano jednego pliku w ", plik_7z, ", jest ", length(w))
  w
}
