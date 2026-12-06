# Comiesięczna aktualizacja danych Comext: pobiera pliki zbiorcze Eurostatu (cała UE, CN8, miesięczne i roczne)
# i zamienia na Parquet tylko te okresy, których treść się zmieniła. Surowe pliki 7z są kasowane od razu po
# konwersji, a zmieniony okres nadpisuje poprzedni (bez archiwum wersji, żeby zmieścić się w darmowym R2).
#
# Eurostat co miesiąc generuje wszystkie pliki od nowa, dlatego o zmianie decyduje suma MD5 rozpakowanej treści,
# zapisana w przetworzone/SPIS_comext.csv (w GitHub Actions pobierana wcześniej z magazynu).
#
# Wyjście:  przetworzone/comext_pl/okres=RRRRMM/dane.parquet
#             handel Polski: kod CN8 × partner × typ (I wewnątrz UE, E poza UE) × przepływ (1 import, 2 eksport)
#             × procedura statystyczna; wartość w EUR i PLN, masa netto, ilość w jednostce uzupełniającej
#           przetworzone/comext_ue/okres=RRRRMM/dane.parquet
#             każdy kraj UE: kod × typ × przepływ, suma po partnerach, w tym obroty z Polską (udziały w rynkach UE)
#           przetworzone/slowniki/cn_powiazania/okres=RRRRMM/dane.parquet
#             kod CN8 → SITC, CPA 2.1, CPA 2.2, BEC, BEC5, sekcja
#           przetworzone/SPIS_comext.csv   stan każdego pliku: data i rozmiar u źródła, MD5 treści, data pobrania
# Okres RRRR52 to dane roczne. Kolumna wersja w Parquet to data pobrania danych.
#
# Uruchomienie: Rscript dane/skrypty/03_comext.R
# Kod wyjścia 1, gdy coś wymaga przeglądu (zmiana formatu, błąd pobierania): GitHub Actions wyśle wtedy e-mail.

args <- commandArgs(trailingOnly = FALSE)
DANE <- dirname(dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)]))))
source(file.path(DANE, "skrypty", "wspolne.R"))
suppressMessages({ library(xml2); library(DBI); library(duckdb) })

KATALOG <- "https://ec.europa.eu/eurostat/api/dissemination/files/?sort=1&dir=comext%2FCOMEXT_DATA%2FPRODUCTS"
PLIK_URL <- "https://ec.europa.eu/eurostat/api/dissemination/files/?file="
NAGLOWEK <- "REPORTER,PARTNER,TRADE_TYPE,PRODUCT_NC,PRODUCT_SITC,PRODUCT_CPA21,PRODUCT_CPA22,PRODUCT_BEC,PRODUCT_BEC5,PRODUCT_SECTION,FLOW,STAT_PROCEDURE,SUPPL_UNIT,PERIOD,VALUE_EUR,VALUE_NAC,QUANTITY_KG,QUANTITY_SUPPL_UNIT"
KOLUMNY <- "{'REPORTER':'VARCHAR','PARTNER':'VARCHAR','TRADE_TYPE':'VARCHAR','PRODUCT_NC':'VARCHAR',
  'PRODUCT_SITC':'VARCHAR','PRODUCT_CPA21':'VARCHAR','PRODUCT_CPA22':'VARCHAR','PRODUCT_BEC':'VARCHAR',
  'PRODUCT_BEC5':'VARCHAR','PRODUCT_SECTION':'VARCHAR','FLOW':'TINYINT','STAT_PROCEDURE':'TINYINT',
  'SUPPL_UNIT':'VARCHAR','PERIOD':'INTEGER','VALUE_EUR':'DOUBLE','VALUE_NAC':'DOUBLE','QUANTITY_KG':'DOUBLE',
  'QUANTITY_SUPPL_UNIT':'DOUBLE'}"
SPIS <- file.path(PRZETWORZONE, "SPIS_comext.csv")

TMP <- file.path(tempdir(), "comext")
dir.create(TMP, recursive = TRUE, showWarnings = FALSE)
uwagi <- character()
uwaga <- function(...) { m <- paste0(...); message("UWAGA: ", m); uwagi <<- c(uwagi, m) }

# ---------- lista plików u źródła ----------
h <- read_html(KATALOG)
w <- xml_find_all(h, "//table[@id='filetable']//tr[td/a[contains(@href,'file=')]]")
href <- xml_attr(xml_find_first(w, "./td[1]/a"), "href")
lista <- unique(data.table(
  plik = basename(vapply(sub(".*[?&]file=", "", href), URLdecode, "")),
  rozmiar_zrodla = trimws(xml_text(xml_find_first(w, "./td[2]"))),
  data_zrodla = trimws(gsub(" ", " ", xml_text(xml_find_first(w, "./td[4]"))))  # twarda spacja przed datą
), by = "plik")
# Tylko pliki z danymi dla wszystkich partnerów (full_partxixu to podział Wielkiej Brytanii, niepotrzebny).
lista <- lista[grepl("^full_v2_[0-9]{6}\\.7z$", plik)]
message("Plików z danymi: ", nrow(lista))
if (nrow(lista) < 300) stop("Lista plików Comext ma tylko ", nrow(lista), " plików z danymi: zmienił się format strony?")
lista[, url := paste0(PLIK_URL, vapply(paste0("comext/COMEXT_DATA/PRODUCTS/", plik), URLencode, "", reserved = TRUE))]
lista[, okres := sub(".*_([0-9]{6})\\.7z$", "\\1", plik)]

spis <- if (file.exists(SPIS)) fread(SPIS, colClasses = "character", na.strings = "") else
  data.table(plik = character(), data_zrodla = character(), rozmiar_zrodla = character(), md5_tresci = character(), wersja = character())
zapisz_spis <- function() {
  dir.create(PRZETWORZONE, recursive = TRUE, showWarnings = FALSE)
  fwrite(spis[order(plik)], SPIS)
}

# ---------- konwersja jednego pliku ----------
con <- dbConnect(duckdb(shared_home = FALSE))
invisible(dbExecute(con, sprintf("SET temp_directory = '%s'", file.path(TMP, "duckdb"))))
kopiuj <- function(sql, zbior, okres) {
  plik <- file.path(PRZETWORZONE, zbior, paste0("okres=", okres), "dane.parquet")
  dir.create(dirname(plik), recursive = TRUE, showWarnings = FALSE)
  dbExecute(con, sprintf("COPY (%s) TO '%s.tmp' (FORMAT parquet, COMPRESSION zstd)", sql, plik))
  file.rename(paste0(plik, ".tmp"), plik)  # zapis przez plik tymczasowy: przerwany przebieg nie psuje danych
}
konwertuj <- function(dat, okres) {
  # nullstr = '': kod partnera "NA" to Namibia, a nie brak danych.
  dbExecute(con, sprintf("CREATE OR REPLACE TEMP TABLE t AS SELECT * FROM read_csv('%s', header = true, delim = ',',
    quote = '\"', nullstr = '', columns = %s)", dat, KOLUMNY))
  okresy <- dbGetQuery(con, "SELECT DISTINCT PERIOD FROM t")$PERIOD
  if (!identical(as.character(okresy), okres)) stop("okres w danych ", paste(okresy, collapse = ","), " zamiast ", okres)
  w <- sprintf("DATE '%s' AS wersja", DZIS)
  kopiuj(sprintf("SELECT PRODUCT_NC AS kod, PARTNER AS partner, TRADE_TYPE AS typ, FLOW AS przeplyw, STAT_PROCEDURE AS procedura,
            SUPPL_UNIT AS jednostka, VALUE_EUR AS wartosc_eur, VALUE_NAC AS wartosc_pln, QUANTITY_KG AS masa_kg,
            QUANTITY_SUPPL_UNIT AS ilosc_ju, %s
          FROM t WHERE REPORTER = 'PL' ORDER BY kod, partner, przeplyw, procedura", w), "comext_pl", okres)
  kopiuj(sprintf("SELECT REPORTER AS kraj, PRODUCT_NC AS kod, TRADE_TYPE AS typ, FLOW AS przeplyw,
            sum(VALUE_EUR) AS wartosc_eur, sum(QUANTITY_KG) AS masa_kg,
            coalesce(sum(VALUE_EUR) FILTER (WHERE PARTNER = 'PL'), 0) AS wartosc_eur_pl,
            coalesce(sum(QUANTITY_KG) FILTER (WHERE PARTNER = 'PL'), 0) AS masa_kg_pl, %s
          FROM t GROUP BY ALL ORDER BY kraj, kod, typ, przeplyw", w), "comext_ue", okres)
  kopiuj(sprintf("SELECT DISTINCT PRODUCT_NC AS kod, PRODUCT_SITC AS sitc, PRODUCT_CPA21 AS cpa21, PRODUCT_CPA22 AS cpa22,
            PRODUCT_BEC AS bec, PRODUCT_BEC5 AS bec5, PRODUCT_SECTION AS sekcja, %s
          FROM t ORDER BY kod", w), "slowniki/cn_powiazania", okres)
  dbExecute(con, "DROP TABLE t")
}

# ---------- pętla: najpierw najnowsze okresy ----------
setorder(lista, -plik)
liczniki <- c(zmienione = 0L, bez_zmian = 0L, pominiete = 0L)
for (i in seq_len(nrow(lista))) {
  r <- lista[i]
  pop <- spis[plik == r$plik]
  if (nrow(pop) && identical(pop$data_zrodla, r$data_zrodla) && identical(pop$rozmiar_zrodla, r$rozmiar_zrodla)) {
    liczniki["pominiete"] <- liczniki["pominiete"] + 1L
    next
  }
  t0 <- Sys.time()
  tryCatch({
    tmp <- file.path(TMP, r$plik)
    pobierz_plik(r$url, tmp)
    dat <- rozpakuj_7z(tmp, file.path(TMP, "rozpak"))
    unlink(tmp)
    nagl <- readLines(dat, n = 1, warn = FALSE)
    if (!identical(nagl, NAGLOWEK)) stop("zmieniony nagłówek: ", nagl)
    md5 <- unname(tools::md5sum(dat))
    zmiana <- !nrow(pop) || !identical(pop$md5_tresci, md5)
    if (zmiana) konwertuj(dat, r$okres)
    unlink(dirname(dat), recursive = TRUE)
    spis <- rbind(spis[plik != r$plik], data.table(plik = r$plik, data_zrodla = r$data_zrodla, rozmiar_zrodla = r$rozmiar_zrodla,
                  md5_tresci = md5, wersja = if (zmiana) DZIS else pop$wersja))
    zapisz_spis()
    liczniki[if (zmiana) "zmienione" else "bez_zmian"] <- liczniki[if (zmiana) "zmienione" else "bez_zmian"] + 1L
    message(sprintf("[%d/%d] %s: %s (%.0f s)", i, nrow(lista), r$okres,
                    if (!nrow(pop)) "nowy okres" else if (zmiana) "ZMIENIONY, przeliczony" else "bez zmian w treści",
                    as.numeric(difftime(Sys.time(), t0, units = "secs"))))
  }, error = function(e) uwaga(r$plik, ": ", conditionMessage(e)))
}
dbDisconnect(con, shutdown = TRUE)
unlink(TMP, recursive = TRUE)
message("Comext: przeliczone okresy ", liczniki["zmienione"], ", bez zmian w treści ", liczniki["bez_zmian"],
        ", bez zmian u źródła (niepobierane) ", liczniki["pominiete"])

if (length(uwagi)) {
  message("\nDo przeglądu (", length(uwagi), "):\n- ", paste(uwagi, collapse = "\n- "))
  quit(status = 1)
}
