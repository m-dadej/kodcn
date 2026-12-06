# Spójne szeregi CN8 mimo corocznych zmian nomenklatury.
#
# Metoda (Pierce i Schott 2012; Van Beveren, Bernard i Vandenbussche 2012 dla CN8): kody CN8 z okresami
# obowiązywania są węzłami grafu, a przejścia z tabeli Eurostatu CN8-PRED-SUCC krawędziami. Każda spójna
# składowa grafu w wybranym oknie lat to „rodzina” kodów: suma handlu rodziny jest porównywalna w całym oknie.
# Kod, który w oknie się nie zmienił, jest rodziną jednoelementową o identyfikatorze równym kodowi.
# Rodziny kilku kodów mają identyfikator R + najmniejszy kod rodziny (np. R84713000).
#
# Im dłuższe okno, tym większe rodziny (zmiany HS łączą wiele kodów), dlatego liczymy dwa okna:
#   od 2002 (pełne archiwum Comext) i od 2017 (ostatnie rewizje HS 2017 i HS 2022, potem CN 2027 i HS 2028).
#
# Wejście:  surowe/*/eurostat/CN.txt i CN8-PRED-SUCC.txt (00_pobierz_nomenklature.R),
#           przetworzone/szeregi/roczne_pl.parquet i miesieczne_pl.parquet (05_szeregi.R)
# Wyjście:  przetworzone/szeregi/rodziny_cn_OD.parquet          kod × okres obowiązywania → rodzina
#           przetworzone/szeregi/roczne_pl_rodziny_OD.parquet   rok × rodzina × partner × przepływ
#           przetworzone/szeregi/miesieczne_pl_rodziny_OD.parquet  okres × rodzina × przepływ (wszyscy partnerzy)
#           wyjscie/atlas/rodziny_cn_OD.csv
#
# Uruchomienie: Rscript dane/skrypty/07_spojne_szeregi.R

args <- commandArgs(trailingOnly = FALSE)
DANE <- dirname(dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)]))))
source(file.path(DANE, "skrypty", "wspolne.R"))

OKNA <- c(2002L, 2017L)
SZEREGI <- file.path(PRZETWORZONE, "szeregi")

cn <- czytaj_comext(najnowszy("eurostat", "CN.txt"))
setnames(cn, c("k", "od", "do", "en"))
cn <- cn[nchar(k) == 8 & grepl("^[0-9]+$", k), .(k, od = data_eu(od), do = data_eu(do), en)]
ps <- czytaj_comext(najnowszy("eurostat", "CN8-PRED-SUCC.txt"))
setnames(ps, c("z", "z_od", "z_do", "typ", "na", "na_od", "na_do"))
ps <- ps[, .(z, z_od = data_eu(z_od), na, na_od = data_eu(na_od))]

# Union-find na wektorze rodziców.
skladowe <- function(n, a, b) {
  rodzic <- seq_len(n)
  korzen <- function(x) { while (rodzic[x] != x) { rodzic[x] <<- rodzic[rodzic[x]]; x <- rodzic[x] }; x }
  for (i in seq_along(a)) {
    ra <- korzen(a[i]); rb <- korzen(b[i])
    if (ra != rb) rodzic[max(ra, rb)] <- min(ra, rb)
  }
  vapply(seq_len(n), korzen, 0L)
}

con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
on.exit(DBI::dbDisconnect(con, shutdown = TRUE))
ex <- function(sql) invisible(DBI::dbExecute(con, sql))

for (OD in OKNA) {
  start <- as.IDate(sprintf("%d-01-01", OD))
  # Węzły: kody obowiązujące w oknie (od roku OD do dziś, łącznie z kodami przyszłego roku).
  w <- cn[do >= start]
  w[, id := .I]
  kraw <- ps[na_od > start]
  kraw[w, a := i.id, on = .(z = k, z_od = od)]
  kraw[w, b := i.id, on = .(na = k, na_od = od)]
  kraw <- kraw[!is.na(a) & !is.na(b)]
  w[, s := skladowe(nrow(w), kraw$a, kraw$b)]
  w[, rozmiar := uniqueN(k), by = s]
  w[, rodzina := if (rozmiar[1] == 1) k[1] else paste0("R", min(k)), by = s]
  stopifnot(uniqueN(w[, .(rodzina, s)]) == uniqueN(w$s))
  w[, obecne := paste(sort(unique(k[do == as.IDate("2500-12-31")])), collapse = " "), by = s]  # kody najnowszej CN

  roz <- w[, .(rozmiar = rozmiar[1]), by = rodzina]
  message(sprintf("Okno od %d: %s kodów, %s rodzin (%s jednoelementowych); największa rodzina: %d kodów; kody w rodzinach > 20 kodów: %.1f%%",
                  OD, format(nrow(w), big.mark = " "), format(nrow(roz), big.mark = " "), format(sum(roz$rozmiar == 1), big.mark = " "),
                  max(roz$rozmiar), 100 * sum(w$rozmiar > 20) / nrow(w)))

  mapa <- w[, .(kod = k, wazny_od = od, wazny_do = do, rodzina, rozmiar, kody_obecne = obecne)]
  plik_mapy <- file.path(SZEREGI, sprintf("rodziny_cn_%d.parquet", OD))
  arrow::write_parquet(mapa, plik_mapy, compression = "zstd")
  dir.create(file.path(WYJSCIE, "atlas"), recursive = TRUE, showWarnings = FALSE)
  fwrite(mapa[order(rodzina, kod, wazny_od)], file.path(WYJSCIE, "atlas", sprintf("rodziny_cn_%d.csv", OD)), sep = ";", bom = TRUE)

  # Przypisanie danych do rodzin: kod obowiązujący w danym okresie (roczne: 1 lipca, miesięczne: 1. dzień miesiąca).
  # Kody spoza nomenklatury (poufne 27XXXXXX, specjalne 99) zostają osobnymi rodzinami.
  if (!file.exists(file.path(SZEREGI, "roczne_pl.parquet"))) { message("brak szeregów z 05_szeregi.R, pomijam dane"); next }
  ex(sprintf("CREATE OR REPLACE TEMP TABLE mapa AS SELECT kod, wazny_od, wazny_do, rodzina FROM read_parquet('%s')", plik_mapy))
  for (rodzaj in c("roczne", "miesieczne")) {
    data_sql <- if (rodzaj == "roczne") "make_date(d.rok, 7, 1)" else "make_date(d.okres // 100, d.okres % 100, 1)"
    okres_sql <- if (rodzaj == "roczne") "d.rok" else "d.okres"
    partner_sql <- if (rodzaj == "roczne") "d.partner," else ""
    min_sql <- if (rodzaj == "roczne") sprintf("d.rok >= %d", OD) else sprintf("d.okres >= %d01", OD)
    cel <- file.path(SZEREGI, sprintf("%s_pl_rodziny_%d.parquet", rodzaj, OD))
    ex(sprintf("COPY (
      SELECT %s, coalesce(m.rodzina, d.kod) AS rodzina, %s d.przeplyw,
             sum(d.wartosc_eur) AS wartosc_eur, sum(d.wartosc_pln) AS wartosc_pln, sum(d.masa_kg) AS masa_kg
      FROM read_parquet('%s/%s_pl.parquet') d
      LEFT JOIN mapa m ON m.kod = d.kod AND %s BETWEEN m.wazny_od AND m.wazny_do
      WHERE %s GROUP BY ALL ORDER BY ALL) TO '%s.tmp' (FORMAT parquet, COMPRESSION zstd)",
      okres_sql, partner_sql, SZEREGI, rodzaj, data_sql, min_sql, cel))
    file.rename(paste0(cel, ".tmp"), cel)
    message("zapisano ", basename(cel))
  }
}
