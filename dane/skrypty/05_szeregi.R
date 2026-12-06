# Aktualne szeregi handlu Polski z archiwum Parquet: dla każdego okresu bierze najnowszą wersję danych.
# Dane roczne pochodzą z rocznych plików Eurostatu (okres RRRR52), miesięczne z miesięcznych. Skrypt sprawdza,
# czy rok jest równy sumie miesięcy (w grudniu 2026 był dokładnie równy w latach 2002–2025).
#
# Wejście:  przetworzone/comext_pl, przetworzone/comext_ue (03_comext.R), reczne/kraje.csv
# Wyjście:  przetworzone/szeregi/roczne_pl.parquet       rok × kod CN8 × partner × przepływ
#           przetworzone/szeregi/miesieczne_pl.parquet   okres × kod CN8 × partner × przepływ
#           przetworzone/szeregi/ue_roczne.parquet       rok × kraj UE × kod CN8 × przepływ (z obrotami z Polską)
#           przetworzone/szeregi/okresy.csv              kompletność każdego miesiąca (osobno handel w UE i poza UE)
#           przetworzone/szeregi/kontrola_roczne_miesieczne.csv   plik roczny a suma miesięcy
#           wyjscie/atlas/kraje_roczne.csv, hs4_roczne.csv, pl_na_tle_ue_hs4.csv, meta.json
#
# Przepływ: 1 import, 2 eksport. Kody poufne (np. 27XXXXXX) zostają w danych, wiersze TOTAL nie.
#
# Uruchomienie: Rscript dane/skrypty/05_szeregi.R

args <- commandArgs(trailingOnly = FALSE)
DANE <- dirname(dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)]))))
source(file.path(DANE, "skrypty", "wspolne.R"))

con <- polacz_duckdb()
SZEREGI <- file.path(PRZETWORZONE, "szeregi")
ATLAS <- file.path(WYJSCIE, "atlas")
dir.create(SZEREGI, recursive = TRUE, showWarnings = FALSE)
dir.create(ATLAS, recursive = TRUE, showWarnings = FALSE)
q <- function(sql) as.data.table(DBI::dbGetQuery(con, sql))
zapisz_parquet <- function(sql, nazwa) {
  plik <- file.path(SZEREGI, nazwa)
  DBI::dbExecute(con, sprintf("COPY (%s) TO '%s.tmp' (FORMAT parquet, COMPRESSION zstd)", sql, plik))
  file.rename(paste0(plik, ".tmp"), plik)
  n <- q(sprintf("SELECT count(*) AS n FROM read_parquet('%s')", plik))$n
  message("zapisano ", nazwa, ": ", format(n, big.mark = " "), " wierszy, ", round(file.size(plik) / 2^20, 1), " MB")
}

# ---------- roczne i miesięczne, ostatnie wersje ----------
SUMY <- "sum(wartosc_eur) AS wartosc_eur, sum(wartosc_pln) AS wartosc_pln, sum(masa_kg) AS masa_kg,
         sum(ilosc_ju) AS ilosc_ju, max(jednostka) AS jednostka, max(wersja) AS wersja"
zapisz_parquet(sprintf("SELECT (okres // 100)::SMALLINT AS rok, kod, partner, przeplyw, %s
  FROM pl WHERE okres %% 100 = 52 AND kod <> 'TOTAL' GROUP BY rok, kod, partner, przeplyw ORDER BY ALL", SUMY), "roczne_pl.parquet")
zapisz_parquet(sprintf("SELECT okres::INTEGER AS okres, typ, kod, partner, przeplyw, %s
  FROM pl WHERE okres %% 100 <> 52 AND kod <> 'TOTAL' GROUP BY okres, typ, kod, partner, przeplyw ORDER BY ALL", SUMY), "miesieczne_pl.parquet")
zapisz_parquet("SELECT (okres // 100)::SMALLINT AS rok, kraj, kod, przeplyw, sum(wartosc_eur) AS wartosc_eur, sum(masa_kg) AS masa_kg,
  sum(wartosc_eur_pl) AS wartosc_eur_pl, sum(masa_kg_pl) AS masa_kg_pl, max(wersja) AS wersja
  FROM ue WHERE okres % 100 = 52 AND kod <> 'TOTAL' GROUP BY rok, kraj, kod, przeplyw ORDER BY ALL", "ue_roczne.parquet")

# ---------- kompletność miesięcy ----------
# Najnowsze miesiące bywają niepełne: handel poza UE (zgłoszenia celne) jest gotowy wcześniej niż handel
# wewnątrz UE (Intrastat). Miesiąc uznajemy za kompletny w danym typie, gdy wartość wynosi co najmniej 70%
# mediany z 12 poprzednich miesięcy.
ok <- q("SELECT okres::INTEGER AS okres, typ, przeplyw, sum(wartosc_eur) AS w, max(wersja) AS wersja
         FROM pl WHERE okres % 100 <> 52 AND kod <> 'TOTAL' GROUP BY ALL")
siatka <- CJ(okres = sort(unique(ok$okres)), typ = c("I", "E"), przeplyw = 1:2)
ok <- ok[siatka, on = .(okres, typ, przeplyw)][order(typ, przeplyw, okres)]
ok[is.na(w), w := 0]
ok[, mediana12 := vapply(seq_len(.N), function(i) if (i < 4) NA_real_ else median(w[max(1, i - 12):(i - 1)]), 0), by = .(typ, przeplyw)]
ok[, kompletny := is.na(mediana12) | w >= 0.7 * mediana12]
okresy <- dcast(ok, okres ~ typ + przeplyw, value.var = c("w", "kompletny"))
okresy[, kompletny := kompletny_I_1 & kompletny_I_2 & kompletny_E_1 & kompletny_E_2]
okresy[, kompletny_poza_ue := kompletny_E_1 & kompletny_E_2]
okresy <- okresy[, .(okres, eksport_eur = round(w_I_2 + w_E_2), import_eur = round(w_I_1 + w_E_1),
                     eksport_poza_ue_eur = round(w_E_2), import_poza_ue_eur = round(w_E_1), kompletny, kompletny_poza_ue)]
fwrite(okresy, file.path(SZEREGI, "okresy.csv"))
ost_kompletny <- max(okresy[kompletny == TRUE, okres])
ost_poza_ue <- max(okresy[kompletny_poza_ue == TRUE, okres])
niepelne <- okresy[okres > ost_kompletny, okres]
message("Ostatni kompletny miesiąc: ", ost_kompletny, "; poza UE: ", ost_poza_ue,
        if (length(niepelne)) paste0("; niepełne: ", paste(niepelne, collapse = ", ")) else "")

# ---------- kontrola: rok z pliku rocznego a suma miesięcy ----------
kontrola <- q("WITH r AS (SELECT okres // 100 AS rok, przeplyw, sum(wartosc_eur) AS roczne FROM pl WHERE okres % 100 = 52 AND kod = 'TOTAL' GROUP BY ALL),
                    m AS (SELECT okres // 100 AS rok, przeplyw, sum(wartosc_eur) AS miesiace, count(DISTINCT okres) AS n FROM pl WHERE okres % 100 <> 52 AND kod = 'TOTAL' GROUP BY ALL)
               SELECT r.rok, r.przeplyw, roczne, miesiace, n FROM r JOIN m USING (rok, przeplyw) WHERE n = 12 ORDER BY ALL")
kontrola[, roznica_proc := round(100 * (roczne / miesiace - 1), 2)]
fwrite(kontrola, file.path(SZEREGI, "kontrola_roczne_miesieczne.csv"))
message("Dane roczne a suma miesięcy: największa różnica ", max(abs(kontrola$roznica_proc)), "% (", nrow(kontrola), " lat × przepływów)")
if (any(abs(kontrola$roznica_proc) > 2)) {
  message("UWAGA: dane roczne różnią się od sumy miesięcy o ponad 2%:")
  print(kontrola[abs(roznica_proc) > 2])
}

# ---------- pliki dla atlasu ----------
kraje <- czytaj_csv(file.path(RECZNE, "kraje.csv"))
nie_kraje <- kraje[kraj == "nie", kod]
kr <- q(sprintf("SELECT rok, partner, przeplyw, sum(wartosc_eur) AS eur, sum(wartosc_pln) AS pln FROM read_parquet('%s/roczne_pl.parquet') GROUP BY ALL", SZEREGI))
kr <- dcast(kr, rok + partner ~ przeplyw, value.var = c("eur", "pln"), fill = 0)
setnames(kr, c("eur_1", "eur_2", "pln_1", "pln_2"), c("import_eur", "eksport_eur", "import_pln", "eksport_pln"))
brak_nazwy <- setdiff(kr$partner, kraje$kod)
if (length(brak_nazwy)) message("UWAGA: partnerzy bez nazwy w reczne/kraje.csv: ", paste(brak_nazwy, collapse = " "))
kr[kraje, `:=`(nazwa = i.nazwa, ue = i.ue), on = .(partner = kod)]
kr <- kr[!partner %in% nie_kraje, .(rok, partner, nazwa, ue, eksport_eur = round(eksport_eur), import_eur = round(import_eur),
                                    eksport_pln = round(eksport_pln), import_pln = round(import_pln))][order(rok, -eksport_eur)]
fwrite(kr, file.path(ATLAS, "kraje_roczne.csv"), sep = ";", bom = TRUE)

hs4 <- q(sprintf("SELECT rok, substr(kod, 1, 4) AS hs4, przeplyw, sum(wartosc_eur) AS eur, sum(wartosc_pln) AS pln, sum(masa_kg) AS kg
                  FROM read_parquet('%s/roczne_pl.parquet') WHERE kod NOT LIKE '%%X%%' GROUP BY ALL", SZEREGI))
hs4 <- dcast(hs4, rok + hs4 ~ przeplyw, value.var = c("eur", "pln", "kg"), fill = 0)
setnames(hs4, c("eur_1", "eur_2", "pln_1", "pln_2", "kg_1", "kg_2"),
         c("import_eur", "eksport_eur", "import_pln", "eksport_pln", "import_kg", "eksport_kg"))
num <- setdiff(names(hs4), c("rok", "hs4"))
hs4[, (num) := lapply(.SD, round), .SDcols = num]
fwrite(hs4[order(rok, hs4)], file.path(ATLAS, "hs4_roczne.csv"), sep = ";", bom = TRUE)

# Polska na tle UE: eksport każdej pozycji HS4, udział Polski w eksporcie krajów UE i miejsce Polski.
ue4 <- q(sprintf("SELECT rok, substr(kod, 1, 4) AS hs4, kraj, sum(wartosc_eur) AS eur FROM read_parquet('%s/ue_roczne.parquet')
                  WHERE przeplyw = 2 AND kod NOT LIKE '%%X%%' GROUP BY ALL", SZEREGI))
ue4[, miejsce := frank(-eur, ties.method = "min"), by = .(rok, hs4)]
tlo <- ue4[, .(eksport_ue_eur = round(sum(eur)), lider = kraj[which.max(eur)], kraje = .N), by = .(rok, hs4)]
tlo[ue4[kraj == "PL"], `:=`(eksport_pl_eur = round(i.eur), miejsce_pl = i.miejsce), on = .(rok, hs4)]
tlo[is.na(eksport_pl_eur), eksport_pl_eur := 0]
tlo[, udzial_pl_proc := round(100 * eksport_pl_eur / eksport_ue_eur, 2)]
fwrite(tlo[order(rok, hs4), .(rok, hs4, eksport_pl_eur, eksport_ue_eur, udzial_pl_proc, miejsce_pl, kraje, lider)],
       file.path(ATLAS, "pl_na_tle_ue_hs4.csv"), sep = ";", bom = TRUE)

# Udziały Polski w rynkach UE: import każdego kraju UE (jego własne dane) i ile z tego pochodzi z Polski.
zapisz_parquet(sprintf("SELECT rok, kraj, substr(kod, 1, 4) AS hs4, sum(wartosc_eur) AS import_eur, sum(wartosc_eur_pl) AS import_z_pl_eur,
    sum(wartosc_eur_pl) / sum(wartosc_eur) AS udzial_pl
  FROM read_parquet('%s/ue_roczne.parquet') WHERE przeplyw = 1 AND kraj <> 'PL' AND kod NOT LIKE '%%X%%'
  GROUP BY ALL HAVING sum(wartosc_eur) > 0 ORDER BY ALL", SZEREGI), "ue_udzialy_pl_hs4.parquet")
ud <- q(sprintf("SELECT * FROM read_parquet('%1$s/ue_udzialy_pl_hs4.parquet') WHERE rok = (SELECT max(rok) FROM read_parquet('%1$s/ue_udzialy_pl_hs4.parquet'))", SZEREGI))
ud[, `:=`(import_eur = round(import_eur), import_z_pl_eur = round(import_z_pl_eur), udzial_pl_proc = round(100 * udzial_pl, 2), udzial_pl = NULL)]
fwrite(ud, file.path(ATLAS, "udzialy_pl_rynki_ue_hs4.csv"), sep = ";", bom = TRUE)

lata <- q("SELECT DISTINCT okres // 100 AS rok FROM pl WHERE okres % 100 = 52 ORDER BY 1")$rok
zapisz_json(list(
  zrodlo = "Eurostat Comext, pliki zbiorcze full_v2 (handel Polski, CN8, wartość w EUR i PLN, masa netto)",
  wersja_danych = as.character(q("SELECT max(wersja) AS w FROM pl")$w),
  lata = c(min(lata), max(lata)),
  ostatni_miesiac_kompletny = ost_kompletny,
  ostatni_miesiac_poza_ue = ost_poza_ue,
  miesiace_niepelne = I(niepelne),
  utworzono = DZIS
), file.path(ATLAS, "meta.json"))
