# Ceny jednostkowe (EUR za kg netto) po oczyszczeniu z błędnych wpisów.
#
# Metoda: rekordem jest kod CN8 × kraj partnera × przepływ × miesiąc. Dla każdego kodu, przepływu i roku liczymy
# medianę logarytmu ceny ze wszystkich rekordów i odchylenie bezwzględne od mediany (MAD). Rekord jest odrzucany,
# gdy jednocześnie:
#   - odbiega od mediany kodu o więcej niż 3,5 skalowanego MAD (odporny wynik z, Iglewicz i Hoaglin),
#   - cena jest co najmniej 5 razy wyższa albo niższa od mediany kodu (różnice jakości między krajami to norma,
#     a typowy błąd wpisu, np. masa w gramach zamiast kilogramów, zmienia cenę dziesięcio- lub tysiąckrotnie),
#   - cena jest też co najmniej 5 razy wyższa albo niższa od mediany tego samego kraju w tym roku (gdy kraj ma
#     w roku co najmniej 3 miesiące). Błąd wpisu jest jednorazowy, a droższy asortyment z jednego kraju powtarza
#     się co miesiąc: np. podzespoły komputerowe z Korei (8473 30 20) po 20–40 tys. EUR/kg przy medianie kodu
#     ok. 500 EUR/kg to prawdziwy handel, a nie błąd.
# Odrzucamy tylko w grupach z co najmniej 8 rekordami. Rekordy poniżej 1000 EUR albo 1 kg nie wchodzą do cen.
# Kody bez masy (np. energia elektryczna) i kody poufne nie mają cen.
#
# Wejście:  przetworzone/szeregi/miesieczne_pl.parquet (05_szeregi.R)
# Wyjście:  przetworzone/szeregi/ceny_miesieczne.parquet      okres × kod × przepływ
#           przetworzone/szeregi/ceny_roczne.parquet          rok × kod × przepływ
#           przetworzone/szeregi/ceny_roczne_kraje.parquet    rok × kod × przepływ × partner
#           przetworzone/szeregi/ceny_odrzucone.parquet       odrzucone rekordy (do przeglądu)
#
# Uruchomienie: Rscript dane/skrypty/06_ceny_jednostkowe.R

args <- commandArgs(trailingOnly = FALSE)
DANE <- dirname(dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)]))))
source(file.path(DANE, "skrypty", "wspolne.R"))

Z_MAX <- 3.5
KROTNOSC <- 5
MIN_REKORDOW <- 8
MIN_EUR <- 1000
MIN_KG <- 1

SZEREGI <- file.path(PRZETWORZONE, "szeregi")
con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
on.exit(DBI::dbDisconnect(con, shutdown = TRUE))
ex <- function(sql) invisible(DBI::dbExecute(con, sql))
q <- function(sql) as.data.table(DBI::dbGetQuery(con, sql))
zapisz <- function(sql, nazwa) {
  plik <- file.path(SZEREGI, nazwa)
  ex(sprintf("COPY (%s) TO '%s.tmp' (FORMAT parquet, COMPRESSION zstd)", sql, plik))
  file.rename(paste0(plik, ".tmp"), plik)
  message("zapisano ", nazwa, ": ", format(q(sprintf("SELECT count(*) AS n FROM read_parquet('%s')", plik))$n, big.mark = " "), " wierszy")
}

ex(sprintf("CREATE TEMP TABLE r AS SELECT *, ln(w / kg) AS lc FROM (
  SELECT okres, okres // 100 AS rok, kod, partner, przeplyw, sum(wartosc_eur) AS w, sum(masa_kg) AS kg
  FROM read_parquet('%s/miesieczne_pl.parquet')
  WHERE regexp_full_match(kod, '[0-9]{8}') AND NOT starts_with(kod, '99')
  GROUP BY ALL HAVING sum(wartosc_eur) >= %d AND sum(masa_kg) >= %d)", SZEREGI, MIN_EUR, MIN_KG))

ex(sprintf("CREATE TEMP TABLE grupy AS
  WITH m AS (SELECT kod, przeplyw, rok, median(lc) AS med, count(*) AS n FROM r GROUP BY ALL)
  SELECT m.*, median(abs(r.lc - m.med)) AS mad
  FROM m JOIN r USING (kod, przeplyw, rok) GROUP BY m.kod, m.przeplyw, m.rok, m.med, m.n"))
ex("CREATE TEMP TABLE kraje AS SELECT kod, przeplyw, partner, rok, median(lc) AS med_kraju, count(*) AS n_kraju
    FROM r GROUP BY ALL")
ex(sprintf("CREATE TEMP TABLE oc AS
  SELECT r.*, g.med, g.mad, g.n,
         (r.lc - g.med) / greatest(1.4826 * g.mad, 1e-6) AS z,
         g.n >= %1$d AND abs(r.lc - g.med) > ln(%2$f) AND abs(r.lc - g.med) > %3$f * 1.4826 * g.mad
           AND (k.n_kraju < 3 OR abs(r.lc - k.med_kraju) > ln(%2$f)) AS odrzucony
  FROM r JOIN grupy g USING (kod, przeplyw, rok) JOIN kraje k USING (kod, przeplyw, partner, rok)", MIN_REKORDOW, KROTNOSC, Z_MAX))

zapisz("SELECT okres::INTEGER AS okres, kod, przeplyw,
          sum(w) FILTER (WHERE NOT odrzucony) / sum(kg) FILTER (WHERE NOT odrzucony) AS cena_eur_kg,
          sum(w) / sum(kg) AS cena_surowa_eur_kg,
          sum(w) FILTER (WHERE NOT odrzucony) AS wartosc_eur, sum(kg) FILTER (WHERE NOT odrzucony) AS masa_kg,
          count(*)::INTEGER AS rekordy, (count(*) FILTER (WHERE odrzucony))::INTEGER AS odrzucone,
          coalesce(sum(w) FILTER (WHERE odrzucony), 0) / sum(w) AS udzial_odrzuconej_wartosci
        FROM oc GROUP BY ALL ORDER BY ALL", "ceny_miesieczne.parquet")
zapisz("SELECT rok::SMALLINT AS rok, kod, przeplyw,
          sum(w) FILTER (WHERE NOT odrzucony) / sum(kg) FILTER (WHERE NOT odrzucony) AS cena_eur_kg,
          sum(w) / sum(kg) AS cena_surowa_eur_kg,
          sum(w) FILTER (WHERE NOT odrzucony) AS wartosc_eur, sum(kg) FILTER (WHERE NOT odrzucony) AS masa_kg,
          count(*)::INTEGER AS rekordy, (count(*) FILTER (WHERE odrzucony))::INTEGER AS odrzucone
        FROM oc GROUP BY ALL ORDER BY ALL", "ceny_roczne.parquet")
zapisz("SELECT rok::SMALLINT AS rok, kod, przeplyw, partner,
          sum(w) FILTER (WHERE NOT odrzucony) / sum(kg) FILTER (WHERE NOT odrzucony) AS cena_eur_kg,
          sum(w) FILTER (WHERE NOT odrzucony) AS wartosc_eur, sum(kg) FILTER (WHERE NOT odrzucony) AS masa_kg,
          (count(*) FILTER (WHERE odrzucony))::INTEGER AS odrzucone_miesiace
        FROM oc GROUP BY ALL HAVING sum(kg) FILTER (WHERE NOT odrzucony) > 0 ORDER BY ALL", "ceny_roczne_kraje.parquet")
zapisz("SELECT okres::INTEGER AS okres, kod, przeplyw, partner, w AS wartosc_eur, kg AS masa_kg, w / kg AS cena_eur_kg,
          exp(med) AS mediana_eur_kg, round(z, 1) AS z
        FROM oc WHERE odrzucony ORDER BY abs(z) DESC", "ceny_odrzucone.parquet")

s <- q("SELECT count(*) AS rekordy, count(*) FILTER (WHERE odrzucony) AS odrzucone,
          sum(w) FILTER (WHERE odrzucony) / sum(w) AS udzial_wartosci FROM oc")
message(sprintf("Rekordów: %s, odrzuconych: %s (%.2f%%), ich udział w wartości: %.3f%%", format(s$rekordy, big.mark = " "),
                format(s$odrzucone, big.mark = " "), 100 * s$odrzucone / s$rekordy, 100 * s$udzial_wartosci))
