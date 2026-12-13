# Pobiera nomenklaturę CN, jednostki i tabele przejść (Eurostat Comext) oraz polskie opisy (GUS)
# do dane/surowe/RRRR-MM-DD/. Istniejących plików nie nadpisuje. Zapisuje sumy kontrolne MD5.
#
# Uruchomienie: Rscript dane/skrypty/00_pobierz_nomenklature.R
# Co roku po publikacji nowej CN (koniec października) sprawdź nazwy plików GUS poniżej.

args <- commandArgs(trailingOnly = FALSE)
DANE <- dirname(dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)]))))
source(file.path(DANE, "skrypty", "wspolne.R"))

COMEXT <- "https://ec.europa.eu/eurostat/api/dissemination/files?file=comext%2FCOMEXT_METADATA%2FCLASSIFICATIONS_AND_RELATIONS"
GUS <- "https://stat.gov.pl/download/gfx/portalinformacyjny/pl/defaultstronaopisowa"

pliki <- list(
  list("eurostat", "CN.txt",                 paste0(COMEXT, "%2FCLASSIFICATIONS%2FENGLISH%2FCN.txt")),
  list("eurostat", "CN_2027.txt",            paste0(COMEXT, "%2FCLASSIFICATIONS%2FENGLISH%2FCN_2027.txt")),
  list("eurostat", "CN_New_2027.txt",        paste0(COMEXT, "%2FCLASSIFICATIONS%2FENGLISH%2FCN_New_2027.txt")),
  list("eurostat", "CN_Close_2027.txt",      paste0(COMEXT, "%2FCLASSIFICATIONS%2FENGLISH%2FCN_Close_2027.txt")),
  list("eurostat", "CN_SECTIONS.txt",        paste0(COMEXT, "%2FCLASSIFICATIONS%2FENGLISH%2FCN_SECTIONS.txt")),
  list("eurostat", "CN8-PRED-SUCC.txt",      paste0(COMEXT, "%2FRELATIONS%2FCN8-PRED-SUCC.txt")),
  list("eurostat", "CN8-SUPPL_UNIT.txt",     paste0(COMEXT, "%2FRELATIONS%2FCN8-SUPPL_UNIT.txt")),
  list("eurostat", "CN8-SU.txt",             paste0(COMEXT, "%2FRELATIONS%2FCN8-SU.txt")),
  list("eurostat", "CN_SECTIONS-CHAPTERS.txt", paste0(COMEXT, "%2FRELATIONS%2FCN_SECTIONS-CHAPTERS.txt")),
  # Słowniki: kraje partnerzy (ISO, z okresami ważności), CPA 2.2 (droga CN → PKD), SITC, BEC.
  list("eurostat", "PARTNERS_ISO.txt",       paste0(COMEXT, "%2FCLASSIFICATIONS%2FENGLISH%2FPARTNERS_ISO.txt")),
  list("eurostat", "CPA_22.txt",             paste0(COMEXT, "%2FCLASSIFICATIONS%2FENGLISH%2FCPA_22.txt")),
  list("eurostat", "SITC_REV4.txt",          paste0(COMEXT, "%2FCLASSIFICATIONS%2FENGLISH%2FSITC_REV4.txt")),
  list("eurostat", "BEC_REV5.txt",           paste0(COMEXT, "%2FCLASSIFICATIONS%2FENGLISH%2FBEC_REV5.txt")),
  # GUS: polskie opisy samodzielne CN 2026 i klucz przejścia 2025/2026. Wersji 2027 jeszcze nie ma (5.12.2026).
  list("gus", "opisowa_wersja_cn2026.xls", paste0(GUS, "/5857/1/1/zal._1_opisowa_wersja_cn2026.xls")),
  list("gus", "cn2025_cn2026_klucz.xls",   paste0(GUS, "/5858/1/1/zal._2_cn2025tocn2026-klucze_przejscia.xls")),
  # UE: polski tekst CN 2027 (rozporządzenie wykonawcze Komisji (UE) 2026/2163, XHTML z Dziennika Urzędowego, ok. 20 MB)
  # z repozytorium Urzędu Publikacji (eur-lex.europa.eu odrzuca pobieranie automatyczne). Źródło opisów nowych kodów,
  # dopóki GUS nie opublikuje wersji opisowej. Co rok inny adres: CELEX 3RRRRRnnnn, np. publications.europa.eu/resource/celex/32026R2163
  # z nagłówkami Accept: application/xhtml+xml i Accept-Language: pol przekierowuje na plik poniżej.
  list("ue", "cn2027_rozporzadzenie_2026_2163_pl.xhtml",
       "http://publications.europa.eu/resource/cellar/f70de77f-d403-11f1-9458-01aa75ed71a1.0019.03/DOC_1"),
  # UE: CBAM, rozporządzenie (UE) 2023/956 w wersji skonsolidowanej (tekst polski), załącznik I to lista kodów CN.
  # Ręczny wypis kodów: reczne/cbam_zalacznik_i.csv (01 sprawdza go z tym plikiem). Po zmianie rozporządzenia nowa
  # wersja skonsolidowana ma CELEX 02023R0956-RRRRMMDD, np. publications.europa.eu/resource/celex/02023R0956-20251020.
  list("ue", "cbam_2023_956_skonsolidowany_20251020_pl.xhtml",
       "http://publications.europa.eu/resource/cellar/a61c0d38-bf6a-11f0-a612-01aa75ed71a1.0020.02/DOC_1"),
  # UE: EUDR (wylesianie), rozporządzenie (UE) 2023/1115 w wersji skonsolidowanej z 18.09.2026 (po rozporządzeniu delegowanym
  # (UE) 2026/2102), załącznik I to lista kodów CN. Ręczny wypis: reczne/eudr_zalacznik_i.csv. CELEX 02023R1115-RRRRMMDD.
  list("ue", "eudr_2023_1115_skonsolidowany_20260918_pl.xhtml",
       "http://publications.europa.eu/resource/cellar/06593f57-bc25-11f1-81de-01aa75ed71a1.0019.02/DOC_1")
)

cel <- file.path(SUROWE, DZIS)
for (p in pliki) {
  plik <- file.path(cel, p[[1]], p[[2]])
  if (file.exists(plik)) { message("jest już: ", plik); next }
  dir.create(dirname(plik), recursive = TRUE, showWarnings = FALSE)
  download.file(p[[3]], plik, mode = "wb", quiet = TRUE)
  message("pobrano: ", plik, " (", round(file.size(plik) / 1024), " KB)")
}

# Sumy tylko dla plików tego skryptu (w tej samej migawce mogą być pliki z 02 i 03).
wszystkie <- list.files(file.path(cel, c("eurostat", "gus", "ue")), recursive = TRUE, full.names = TRUE)
sumy <- data.table(plik = sub(paste0(cel, "/"), "", wszystkie, fixed = TRUE), md5 = unname(tools::md5sum(wszystkie)))
fwrite(sumy, file.path(cel, "SUMY_MD5.csv"))
