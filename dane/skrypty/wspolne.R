# Wspólne ścieżki i funkcje dla skryptów w dane/skrypty.
# Każdy skrypt ustala DANE (katalog dane/) i wczytuje ten plik.

suppressMessages({
  library(data.table)
  library(jsonlite)
})

SUROWE  <- file.path(DANE, "surowe")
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

czytaj_csv <- function(plik) fread(plik, sep = ";", encoding = "UTF-8", colClasses = "character")

# Pliki Comext: tabulator, bez nagłówka, cudzysłowy w opisach są zwykłymi znakami.
czytaj_comext <- function(plik) fread(plik, sep = "\t", header = FALSE, quote = "", colClasses = "character", encoding = "UTF-8")

zdanie <- function(x) {  # "ZWIERZĘTA ŻYWE" -> "Zwierzęta żywe"
  x <- tolower(x)
  paste0(toupper(substr(x, 1, 1)), substring(x, 2))
}
