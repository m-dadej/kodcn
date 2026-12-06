# Roczne agregaty handlu Polski dla każdego kodu CN8 (ramka z danymi w kodcn.pl).
# Źródło: Eurostat Comext, zbiór DS-045409 (API SDMX), reporter PL. Kurs: NBP, tabela A, średnia roczna EUR.
# Wejście:  surowe/*/eurostat/CN.txt (lista kodów obowiązujących w danym roku)
# Wyjście:  surowe/RRRR-MM-DD/comext/*.csv.gz (surowe odpowiedzi API, bez nadpisywania)
#           wyjscie/kodcn/handel.json
#
# Uruchomienie: Rscript dane/skrypty/02_handel_roczny.R [rok]   (domyślnie: poprzedni rok kalendarzowy)

args <- commandArgs(trailingOnly = FALSE)
DANE <- dirname(dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)]))))
source(file.path(DANE, "skrypty", "wspolne.R"))

ROK <- as.integer(commandArgs(trailingOnly = TRUE)[1])
if (is.na(ROK)) ROK <- as.integer(format(Sys.Date(), "%Y")) - 1L
API <- "https://ec.europa.eu/eurostat/api/comext/dissemination/sdmx/2.1/data/DS-045409"
PARTIA <- 150L
# Kody partnerów, które nie są krajami: obszary, zapasy statków, dane poufne, kraje nieokreślone.
NIE_KRAJE <- c("QP", "QQ", "QR", "QS", "QU", "QV", "QW", "QX", "QY", "QZ")

katalog <- file.path(SUROWE, DZIS, "comext")
dir.create(katalog, recursive = TRUE, showWarnings = FALSE)

pobierz <- function(url, plik) {
  if (file.exists(plik)) return(fread(plik, colClasses = list(character = c("partner", "product")), na.strings = ""))
  for (proba in 1:3) {
    tmp <- tempfile(fileext = ".csv")
    ok <- tryCatch({ download.file(url, tmp, mode = "wb", quiet = TRUE); TRUE }, error = function(e) FALSE)
    if (ok && file.size(tmp) > 0) {
      d <- fread(tmp, colClasses = list(character = c("partner", "product")), na.strings = "")
      if ("OBS_VALUE" %in% names(d)) {
        fwrite(d, plik, compress = "gzip")
        return(d)
      }
    }
    message("  próba ", proba, " nieudana, czekam...")
    Sys.sleep(5 * proba)
  }
  stop("Nie udało się pobrać: ", url)
}

# ---------- kody CN8 obowiązujące w roku ROK ----------
cn <- czytaj_comext(najnowszy("eurostat", "CN.txt"))
setnames(cn, c("k", "od", "do", "en"))
cn <- cn[nchar(k) == 8 & grepl("^[0-9]{8}$", k) & substr(k, 1, 2) != "99"]
cn <- cn[data_eu(od) <= as.IDate(sprintf("%d-12-31", ROK)) & data_eu(do) >= as.IDate(sprintf("%d-01-01", ROK))]
kody <- sort(unique(cn$k))
message("Kodów CN8 w ", ROK, ": ", length(kody))

# ---------- świat ogółem: wartość i masa, rok bieżący i poprzedni ----------
swiat <- pobierz(
  sprintf("%s/A.PL.WORLD..1+2.VALUE_IN_EUROS+QUANTITY_IN_100KG?startPeriod=%d&endPeriod=%d&format=SDMX-CSV", API, ROK - 1L, ROK),
  file.path(katalog, sprintf("PL_WORLD_%d_%d.csv.gz", ROK - 1L, ROK)))
swiat <- swiat[nchar(product) == 8]
aktualizacja <- swiat$`LAST UPDATE`[1]

# ---------- kraje: wartość w roku ROK, partiami kodów ----------
partie <- split(kody, ceiling(seq_along(kody) / PARTIA))
kraje <- rbindlist(lapply(seq_along(partie), function(i) {
  url <- sprintf("%s/A.PL..%s.1+2.VALUE_IN_EUROS?startPeriod=%d&endPeriod=%d&format=SDMX-CSV",
                 API, paste(partie[[i]], collapse = "+"), ROK, ROK)
  plik <- file.path(katalog, sprintf("PL_kraje_%d_%03d.csv.gz", ROK, i))
  if (!file.exists(plik)) message("partia ", i, "/", length(partie))
  pobierz(url, plik)[, .(partner, product, flow, OBS_VALUE)]
}))
kraje <- kraje[nchar(partner) == 2 & !partner %in% NIE_KRAJE & OBS_VALUE > 0]

# ---------- kurs NBP: średnia z kursów dziennych EUR w roku ROK ----------
kwartaly <- list(c("01-01", "03-31"), c("04-01", "06-30"), c("07-01", "09-30"), c("10-01", "12-31"))
kursy <- unlist(lapply(kwartaly, function(q) {
  u <- sprintf("https://api.nbp.pl/api/exchangerates/rates/a/eur/%d-%s/%d-%s/?format=json", ROK, q[1], ROK, q[2])
  fromJSON(u)$rates$mid
}))
kurs <- round(mean(kursy), 4)
message("Średni kurs EUR/PLN ", ROK, ": ", kurs, " (", length(kursy), " notowań)")

# ---------- agregaty dla kodu ----------
w <- dcast(swiat, product + flow ~ indicators + TIME_PERIOD, value.var = "OBS_VALUE")
kol <- function(ind, rok) { n <- paste0(ind, "_", rok); if (n %in% names(w)) w[[n]] else rep(NA_real_, nrow(w)) }
w[, `:=`(wart = kol("VALUE_IN_EUROS", ROK), kg = kol("QUANTITY_IN_100KG", ROK) * 100, wart_pop = kol("VALUE_IN_EUROS", ROK - 1L))]
# Wartość z poprzedniego roku tylko dla kodów, które wtedy już obowiązywały w tym samym brzmieniu.
cn_pop <- cn[data_eu(od) <= as.IDate(sprintf("%d-01-01", ROK - 1L)), k]
w[!product %in% cn_pop, wart_pop := NA_real_]

setorder(kraje, product, flow, -OBS_VALUE)
top <- kraje[, head(.SD, 3), by = .(product, flow)]
top <- top[, .(top = list(lapply(seq_len(.N), function(i) list(partner[i], round(OBS_VALUE[i]))))), by = .(product, flow)]
w[top, top := i.top, on = .(product, flow)]

liczba <- function(x) if (is.na(x)) NULL else round(x)
strumien <- function(r) {
  if (!nrow(r) || is.na(r$wart) || r$wart <= 0) return(NULL)
  list(w = liczba(r$wart), kg = liczba(r$kg), wp = liczba(r$wart_pop), top = if (is.null(r$top[[1]])) list() else r$top[[1]])
}
wynik_kody <- lapply(split(w, w$product), function(d) {
  x <- list(e = strumien(d[flow == 2]), i = strumien(d[flow == 1]))
  x[!vapply(x, is.null, logical(1))]
})
wynik_kody <- wynik_kody[lengths(wynik_kody) > 0]

zapisz_json(list(
  rok = ROK,
  kurs_eur_pln = kurs,
  zrodlo = "Eurostat Comext, DS-045409 (handel Polski, wartość w EUR, masa netto)",
  aktualizacja_comext = aktualizacja,
  pobrano = DZIS,
  kody = wynik_kody
), file.path(WYJSCIE, "kodcn", "handel.json"))
message("Kodów z danymi: ", length(wynik_kody))
