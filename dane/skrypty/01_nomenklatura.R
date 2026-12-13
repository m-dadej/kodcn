# Buduje nomenklaturę CN 2027 z polskimi opisami dla kodcn.pl.
# Wejście:  surowe/*/eurostat (CN_2027, nowe i zamknięte kody, przejścia, jednostki), surowe/*/gus (opisy PL),
#           surowe/*/ue (polski tekst rozporządzenia CN 2027: stawki celne konwencyjne z przypisami),
#           reczne/ (opisy nowych kodów z polskiego tekstu rozporządzenia CN 2027, krótkie nazwy działów i sekcji).
#
# Opisy nowych kodów (reczne/opisy_cn2027_rozporzadzenie.csv): GUS nie opublikował jeszcze wersji opisowej CN 2027,
# więc są złożone ręcznie w układzie GUS (opis samodzielny, „z wył.” zamiast „Pozostałe”) z polskiego tekstu
# rozporządzenia wykonawczego Komisji (UE) 2026/2163 (surowe/*/ue/, pobiera 00) i opisów GUS 2026 kodów poprzednich.
# Gdy GUS opublikuje opisową wersję CN 2027, jego tekst ma pierwszeństwo: wystarczy pobrać plik w 00 i zmienić nazwę pliku w gus_plik poniżej.
# Wyjście:  wyjscie/kodcn/nomenklatura.json, wyjscie/kodcn/przejscia.json,
#           wyjscie/kodcn/pliki/kody-cn-2027.csv i .xlsx (lista do pobrania).
#
# Uruchomienie: Rscript dane/skrypty/01_nomenklatura.R

args <- commandArgs(trailingOnly = FALSE)
DANE <- dirname(dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)]))))
source(file.path(DANE, "skrypty", "wspolne.R"))
suppressMessages({ library(readxl); library(writexl); library(xml2) })

ROK <- 2027L
KONIEC <- "31/12/2500"
POCZATEK_ROKU <- sprintf("01/01/%d", ROK)

# Jednostki uzupełniające: kod Comext -> skrót z CN i pełna nazwa.
JEDNOSTKI <- rbindlist(list(
  list("PST", "p/st", "liczba sztuk"),
  list("M2", "m²", "metr kwadratowy"),
  list("M3", "m³", "metr sześcienny"),
  list("L", "l", "litr"),
  list("PA", "pa", "liczba par"),
  list("L_ALC_100PCT", "l alc. 100 %", "litr czystego (100 %) alkoholu"),
  list("G", "g", "gram"),
  list("KG_90PCT_SDT", "kg 90 % sdt", "kilogram substancji w 90 % suchej"),
  list("KG_N", "kg N", "kilogram azotu"),
  list("M", "m", "metr"),
  list("1000_PST", "1 000 p/st", "tysiąc sztuk"),
  list("100_PST", "100 p/st", "sto sztuk"),
  list("GI_FS", "gi F/S", "gram izotopów rozszczepialnych"),
  list("KG_P2O5", "kg P₂O₅", "kilogram pentatlenku difosforu"),
  list("KG_NET_EDA", "kg/net eda", "kilogram masy netto po odsączeniu"),
  list("KG_K2O", "kg K₂O", "kilogram tlenku potasu"),
  list("CK", "c/k", "karat (1 karat metryczny = 0,2 g)"),
  list("KG_U", "kg U", "kilogram uranu"),
  list("CTL", "ct/l", "ładowność w tonach metrycznych"),
  list("CEEL", "ce/el", "liczba ogniw"),
  list("TJ", "TJ", "teradżul (wartość opałowa brutto)"),
  list("KG_NAOH", "kg NaOH", "kilogram wodorotlenku sodu"),
  list("KG_MET_AM", "kg met.am.", "kilogram metyloamin"),
  list("KG_KOH", "kg KOH", "kilogram wodorotlenku potasu"),
  list("KG_H2O2", "kg H₂O₂", "kilogram nadtlenku wodoru"),
  list("1000_M3", "1 000 m³", "tysiąc metrów sześciennych"),
  list("1000_KWH", "1 000 kWh", "tysiąc kilowatogodzin")
))
setnames(JEDNOSTKI, c("kod", "skrot", "nazwa"))

# ---------- Eurostat: kody 2027, zmiany, przejścia, jednostki ----------
cn27 <- czytaj_comext(najnowszy("eurostat", sprintf("CN_%d.txt", ROK)))
setnames(cn27, c("k", "od", "do", "en"))
cn27 <- cn27[do == KONIEC & grepl("^[0-9]+$", k) & substr(k, 1, 2) != "99"]  # 99: kody specjalne Comext, nie nomenklatura

nowe <- czytaj_comext(najnowszy("eurostat", sprintf("CN_New_%d.txt", ROK)))$V1
zamk <- czytaj_comext(najnowszy("eurostat", sprintf("CN_Close_%d.txt", ROK)))
setnames(zamk, c("k", "od", "do", "en"))

ps <- czytaj_comext(najnowszy("eurostat", "CN8-PRED-SUCC.txt"))
setnames(ps, c("z", "z_od", "z_do", "typ", "na", "na_od", "na_do"))

jedn <- czytaj_comext(najnowszy("eurostat", "CN8-SUPPL_UNIT.txt"))
setnames(jedn, c("k", "ju", "od", "do"))
jedn <- jedn[do == KONIEC]
nieznane <- setdiff(unique(jedn$ju), JEDNOSTKI$kod)
if (length(nieznane)) stop("Nieznane jednostki uzupełniające: ", paste(nieznane, collapse = ", "))

# ---------- GUS: polskie opisy samodzielne ----------
gus_plik <- najnowszy("gus", "opisowa_wersja_cn2026.xls")
gus <- as.data.table(suppressMessages(read_excel(gus_plik, col_names = c("kod", "opis"), skip = 1, col_types = "text")))
gus[, opis := trimws(gsub("\\s+", " ", opis))]
# Drobne usterki zapisu w pliku GUS: spacje przy nawiasach i przed przecinkiem, podwójne przecinki
# oraz literówki wypisane w reczne/poprawki_opisow.csv.
gus[, opis := gsub("\\( +", "(", gsub(" +\\)", ")", gsub(",{2,}", ",", gsub(" +,", ",", opis))))]
poprawki <- czytaj_csv(file.path(RECZNE, "poprawki_opisow.csv"))
for (i in seq_len(nrow(poprawki))) gus[, opis := gsub(poprawki$z[i], poprawki$na[i], opis, fixed = TRUE)]
gus[, k := gsub(" ", "", kod)]

sekcje <- list(); dzialy <- list(); biezaca <- NA_character_
for (i in seq_len(nrow(gus))) {
  kod <- gus$kod[i]
  if (startsWith(kod, "SEKCJA")) {
    biezaca <- trimws(sub("SEKCJA", "", kod))
    sekcje[[biezaca]] <- zdanie(gus$opis[i])
  } else if (startsWith(kod, "DZIA")) {
    n <- sprintf("%02d", as.integer(gsub("\\D", "", kod)))
    dzialy[[n]] <- list(nazwa = zdanie(gus$opis[i]), sekcja = biezaca)
  }
}
pl <- gus[grepl("^[0-9]+$", k), .(k, opis)]

# ---------- kody CN8 2027 z polskim opisem ----------
k8 <- cn27[nchar(k) == 8, .(k, od, en)]
k8[, opis := pl$opis[match(k, pl$k)]]
k8[, zr := fifelse(is.na(opis), NA_character_, "gus")]
rozp <- czytaj_csv(file.path(RECZNE, "opisy_cn2027_rozporzadzenie.csv"))
m <- match(k8$k, rozp$kod)
idx <- which(is.na(k8$opis) & !is.na(m))
set(k8, idx, "opis", rozp$opis[m[idx]])
set(k8, idx, "zr", "rozp")
if (any(is.na(k8$opis))) {
  message("UWAGA: ", sum(is.na(k8$opis)), " kodów bez polskiego opisu, używam angielskiego: ",
          paste(head(k8[is.na(opis), k], 20), collapse = " "))
  k8[is.na(opis), `:=`(opis = en, zr = "en")]
}
k8[, ju := JEDNOSTKI$skrot[match(jedn$ju[match(k, jedn$k)], JEDNOSTKI$kod)]]
k8[, od := as.character(data_eu(od))]
k8[, nowy := k %in% nowe]

# Poprzednicy kodu (z tabeli przejść), np. przy kodach powstałych z podziału.
pop <- ps[na_do == KONIEC & z != na, .(z = list(I(sort(unique(z)))), rok = as.integer(substr(na_od, 7, 10))[1]), by = .(k = na)]
k8[pop, `:=`(poprzednie = i.z, od_zmiany = i.rok), on = "k"]

# ---------- stawki celne konwencyjne (część druga rozporządzenia CN, tekst polski) ----------
# Tabela stawek ma 4 kolumny: kod, opis, stawka konwencyjna, jednostka uzupełniająca. Ten sam kod występuje też
# w częściach pierwszej i trzeciej (inne tabele), dlatego bierzemy pierwszy wiersz z 4 komórkami. Wiersze tabel
# zagnieżdżonych w opisie (np. 2825 90 11) pomijamy: liczą się tylko wiersze, które nie leżą w innym wierszu.
# Przypisy w kolumnie stawki (np. stawki sezonowe dla ryb, „Autonomiczna stawka celna: …”) zapisujemy razem ze stawką:
# odsyłacz <a href="#ntrNN-…"> wskazuje przypis <p class="oj-note"><a id="ntrNN-…">. Gdy przypis jest wyliczeniem
# (np. stawki sezonowe), akapit z numerem bywa pusty, a punkty („— Od dnia …: 15”) są w kolejnych małych tabelach:
# dołączamy je jako osobne wiersze tekstu, aż do następnego akapitu.
stawki_cla <- function(plik) {
  czysty <- function(x) trimws(gsub("[[:space:] ]+", " ", x))
  doc <- read_html(plik, encoding = "UTF-8")
  noty <- xml_find_all(doc, "//p[@class='oj-note'][a[starts-with(@id, 'ntr') and @id != 'ntr-']]")
  tresc <- vapply(noty, function(n) {
    t <- czysty(sub("^[[:space:] ]*\\([[:space:] ]*[0-9]*[[:space:] ]*\\)", "", xml_text(n)))
    s <- xml_find_first(n, "following-sibling::*[1]")
    while (!inherits(s, "xml_missing") && xml_name(s) == "table") {
      punkt <- czysty(xml_text(xml_find_first(s, ".//td[last()]")))
      if (nzchar(punkt)) t <- c(t, paste("—", punkt))
      s <- xml_find_first(s, "following-sibling::*[1]")
    }
    paste(t[nzchar(t)], collapse = "\n")
  }, "")
  przypisy <- setNames(tresc, xml_attr(xml_find_first(noty, "./a"), "id"))
  w <- xml_find_all(doc, "//tr[not(ancestor::tr)][count(td) = 4]")
  kod <- gsub("[^0-9]", "", xml_text(xml_find_first(w, "./td[1]")))
  i <- which(nchar(kod) == 8)
  i <- i[!duplicated(kod[i])]
  kom <- xml_find_all(w[i], "./td[3]")
  odsylacze <- lapply(kom, function(k) sub("^#", "", xml_attr(xml_find_all(k, ".//a[@href]"), "href")))
  data.table(
    k = kod[i],
    clo = czysty(gsub("\\([[:space:]\u00a0]*[0-9]+[[:space:]\u00a0]*\\)", "", xml_text(kom))),
    clo_uw = lapply(odsylacze, function(o) { t <- unname(przypisy[o]); I(unique(t[!is.na(t) & nzchar(t)])) })
  )
}
stawki <- stawki_cla(najnowszy("ue", "cn2027_rozporzadzenie_2026_2163_pl.xhtml"))
k8[stawki, `:=`(clo = i.clo, clo_uw = i.clo_uw), on = "k"]
bez_stawki <- k8[is.na(clo) | (!nzchar(clo) & lengths(clo_uw) == 0), k]
if (length(bez_stawki)) stop("Kody bez stawki celnej w rozporządzeniu: ", paste(head(bez_stawki, 20), collapse = " "))
message("Stawki celne: ", nrow(stawki), " kodów w tabeli, ", k8[, sum(!is.na(clo))], " kodów CN 2027 ze stawką, ",
        k8[, sum(lengths(clo_uw) > 0)], " z uwagami (przypisami)")

# ---------- CBAM (graniczny podatek węglowy): załącznik I do rozporządzenia (UE) 2023/956 ----------
# reczne/cbam_zalacznik_i.csv: kody z załącznika (2, 4, 6 lub 8 cyfr) i wyjątki („72 – Żeliwo i stal z wyjątkiem: …”).
# Kod CN 2027 jest objęty, gdy zaczyna się od kodu „objęty” albo „ex” i nie zaczyna się od kodu „wyłączony”.
# „ex” znaczy, że CBAM obejmuje tylko część towarów z kodu (opis w kolumnie uwaga).
# Kontrola: każdy kod z pliku musi występować w tekście załącznika I (wersja skonsolidowana, pobiera 00).
cbam_zal <- czytaj_csv(file.path(RECZNE, "cbam_zalacznik_i.csv"))
cbam_plik <- najnowszy("ue", "cbam_2023_956_skonsolidowany_20251020_pl.xhtml")
cbam_tekst <- local({
  t <- xml_text(read_html(cbam_plik))
  t <- gsub("[[:space:]\u00a0]+", " ", t)
  substr(t, regexpr("ZAŁĄCZNIK I Wykaz", t, fixed = TRUE), regexpr("ZAŁĄCZNIK II", t, fixed = TRUE))
})
cbam_zapis <- function(k) {
  if (nchar(k) <= 4) return(k)
  if (nchar(k) == 5) return(paste(substr(k, 1, 4), substr(k, 5, 5)))
  trimws(paste(substr(k, 1, 4), substr(k, 5, 6), substr(k, 7, 8)))
}
brak_w_zal <- cbam_zal$kod[!vapply(cbam_zal$kod, function(k) grepl(paste0(cbam_zapis(k), " –"), cbam_tekst, fixed = TRUE), logical(1))]
if (length(brak_w_zal)) stop("Kody z cbam_zalacznik_i.csv nieobecne w załączniku I: ", paste(brak_w_zal, collapse = " "))
cbam_dla <- function(k) {
  wyl <- cbam_zal[zakres == "wyłączony"]
  if (any(startsWith(k, wyl$kod))) return(NULL)
  w <- cbam_zal[zakres != "wyłączony" & startsWith(k, kod)]
  if (!nrow(w)) return(NULL)
  w[which.max(nchar(kod))]
}
k8[, c("cbam", "cbam_ex") := {
  r <- lapply(k, cbam_dla)
  list(vapply(r, function(x) if (is.null(x)) NA_character_ else x$sektor, ""),
       vapply(r, function(x) !is.null(x) && x$zakres == "ex", TRUE))
}]
# Każdy kod „objęty” z załącznika musi mieć choć jeden kod CN 2027 (inaczej zmienił się zapis w nowej CN).
puste <- cbam_zal[zakres != "wyłączony" & !vapply(kod, function(x) any(startsWith(k8$k, x) & !is.na(k8$cbam)), TRUE), kod]
if (length(puste)) stop("Kody CBAM bez żadnego kodu CN ", ROK, ": ", paste(puste, collapse = " "))
message("CBAM: ", k8[, sum(!is.na(cbam))], " kodów CN ", ROK, " (", paste(names(table(k8$cbam)), table(k8$cbam), collapse = ", "),
        "), w tym ", k8[, sum(cbam_ex)], " objętych częściowo (ex)")

# ---------- pozycje (HS4) i podpozycje (HS6) ----------
nazwy_wyzej <- function(poziom, dzieci) {
  t <- cn27[nchar(k) == poziom, .(k, en)]
  t[, nazwa := pl$opis[match(k, pl$k)]]
  t[, zr := fifelse(is.na(nazwa), NA_character_, "gus")]
  # Gdy GUS nie podaje pozycji (ma jeden element podrzędny), bierzemy nazwę tego elementu.
  d <- dzieci[, .(n = .N, nazwa1 = nazwa[1]), by = .(p = substr(k, 1, poziom))]
  t[d, `:=`(n = i.n, nazwa1 = i.nazwa1), on = .(k = p)]
  t[is.na(nazwa) & n == 1, `:=`(nazwa = nazwa1, zr = "jedyny")]
  # Podpozycja podzielona dopiero w nowym roku: nazwa dawnego kodu CN8 (np. 0201 30 00 dla 0201 30).
  if (poziom == 6) t[is.na(nazwa), `:=`(nazwa = pl$opis[match(paste0(k, "00"), pl$k)], zr = "dawny_cn8")]
  # Podpozycja jedyna w pozycji (np. 0702 00): nazwa pozycji.
  if (poziom == 6) t[is.na(nazwa), `:=`(nazwa = pl$opis[match(substr(k, 1, 4), pl$k)], zr = "pozycja")]
  t[is.na(nazwa), `:=`(nazwa = rozp$opis[match(k, rozp$kod)], zr = "rozp")]
  if (any(is.na(t$nazwa))) {
    message("UWAGA: poziom ", poziom, ": ", sum(is.na(t$nazwa)), " bez polskiej nazwy, używam angielskiej: ",
            paste(head(t[is.na(nazwa), k], 20), collapse = " "))
    t[is.na(nazwa), `:=`(nazwa = en, zr = "en")]
  }
  t[, .(k, nazwa, zr)]
}
k6 <- nazwy_wyzej(6, k8[, .(k, nazwa = opis)])
k4 <- nazwy_wyzej(4, k6[, .(k, nazwa)])

# ---------- kody wygasające z końcem 2026 ----------
wyg <- zamk[, .(k, od = as.character(data_eu(od)), do = as.character(data_eu(do)), en)]
wyg[, opis := pl$opis[match(k, pl$k)]]
nast <- ps[na_od == POCZATEK_ROKU, .(na = list(I(sort(unique(na))))), by = .(k = z)]
wyg[nast, na := i.na, on = "k"]
wyg[, ju := JEDNOSTKI$skrot[match(jedn$ju[match(k, jedn$k)], JEDNOSTKI$kod)]]
if (any(is.na(wyg$opis))) stop("Kod wygasający bez polskiego opisu: ", paste(wyg[is.na(opis), k], collapse = " "))

# CBAM dla kodów wygasających: obowiązuje już w 2026 r., więc oznaczamy też je.
wyg[, cbam := vapply(k, function(x) { r <- cbam_dla(x); if (is.null(r)) NA_character_ else r$sektor }, "")]

# ---------- EUDR (wylesianie): załącznik I do rozporządzenia (UE) 2023/1115 ----------
# reczne/eudr_zalacznik_i.csv: wiersze załącznika I w wersji skonsolidowanej z 18.09.2026 (po rozporządzeniu delegowanym
# (UE) 2026/2102). Kolumny: kod z załącznika (2–8 cyfr); prefiksy, gdy przypis zawęża kod (bydło żywe: tylko 0102 21 i 0102 29);
# ex („tak”, gdy wiersz obejmuje tylko część towarów z kodu, np. wyroby z palmy olejowej); towar (jeden z 7); od (data
# stosowania: 30.12.2026, a dla towarów dodanych w 2026 r. 30.12.2027); zakres (opis z załącznika, skrócony);
# wylaczenia (skróty, pełny tekst niżej). Kod CN 2027 przypisujemy do najdłuższego pasującego wiersza.
# Kontrola: każdy kod z pliku musi występować w tekście załącznika I (pobiera 00) i obejmować co najmniej jeden kod CN 2027.
EUDR_WYLACZENIA <- c(
  O = "odpadów w rozumieniu dyrektywy 2008/98/WE",
  U = "produktów używanych i z drugiej ręki",
  R = "makulatury i odpadów oraz produktów z nich wytworzonych",
  P1 = "opakowań jednorazowych służących wyłącznie do ochrony lub transportu innego produktu",
  PW = "opakowań wielokrotnego użytku służących do ochrony lub transportu innego produktu, od chwili użycia ich w tym celu",
  L = "produktów wykorzystywanych do wytwarzania produktów leczniczych (dla ludzi i weterynaryjnych)",
  K = "korespondencji oraz materiałów marketingowych i informacyjnych dołączonych do innego produktu"
)
eudr_zal <- czytaj_csv(file.path(RECZNE, "eudr_zalacznik_i.csv"))
eudr_zal[, wiersz := .I]
eudr_tekst <- local({
  t <- xml_text(read_html(najnowszy("ue", "eudr_2023_1115_skonsolidowany_20260918_pl.xhtml")))
  t <- gsub("[[:space:]\u00a0]+", " ", t)
  substr(t, regexpr("ZAŁĄCZNIK I Odnośne", t, fixed = TRUE), regexpr("ZAŁĄCZNIK II", t, fixed = TRUE))
})
brak_w_zal <- eudr_zal$kod[!vapply(eudr_zal$kod, function(k) grepl(paste0("(^| )", cbam_zapis(k), "( [A-ZĄĆĘŁŃÓŚŹŻ]| ?,| i )"), eudr_tekst), logical(1))]
if (length(brak_w_zal)) stop("Kody z eudr_zalacznik_i.csv nieobecne w załączniku I: ", paste(brak_w_zal, collapse = " "))
zle_wyl <- setdiff(unlist(strsplit(na.omit(eudr_zal$wylaczenia), " ")), names(EUDR_WYLACZENIA))
if (length(zle_wyl)) stop("Nieznane skróty wyłączeń EUDR: ", paste(zle_wyl, collapse = " "))
eudr_prefiksy <- eudr_zal[, .(p = if (is.na(prefiksy)) kod else strsplit(prefiksy, " ")[[1]]), by = wiersz]
eudr_dla <- function(k) {
  w <- eudr_prefiksy[startsWith(k, p)]
  if (!nrow(w)) NA_integer_ else w[which.max(nchar(p)), wiersz]
}
k8[, eudr := vapply(k, eudr_dla, 1L)]
wyg[, eudr := vapply(k, eudr_dla, 1L)]
puste <- eudr_zal[!wiersz %in% k8$eudr, kod]
if (length(puste)) stop("Wiersze EUDR bez żadnego kodu CN ", ROK, ": ", paste(puste, collapse = " "))
message("EUDR: ", k8[, sum(!is.na(eudr))], " kodów CN ", ROK, " (",
        paste(names(table(eudr_zal$towar[k8$eudr])), table(eudr_zal$towar[k8$eudr]), collapse = ", "), "), w tym od 30.12.2027: ",
        k8[, sum(eudr_zal$od[eudr] == "2027-12-30", na.rm = TRUE)])

# ---------- kontrole ----------
stopifnot(all(nowe %in% k8$k), !any(wyg$k %in% k8$k))
dz_kodow <- unique(substr(k8$k, 1, 2))
stopifnot(all(dz_kodow %in% names(dzialy)))
message("CN ", ROK, ": ", nrow(k8), " kodów CN8, ", nrow(k6), " podpozycji HS6, ", nrow(k4), " pozycji HS4, ",
        length(dz_kodow), " działów; nowe ", length(nowe), ", wygasające ", nrow(wyg))
message("Źródła opisów CN8: ", paste(names(table(k8$zr)), table(k8$zr), collapse = ", "))
message("Źródła nazw HS4: ", paste(names(table(k4$zr)), table(k4$zr), collapse = ", "),
        "; HS6: ", paste(names(table(k6$zr)), table(k6$zr), collapse = ", "))

syn <- czytaj_csv(file.path(RECZNE, "synonimy.csv"))
zle <- setdiff(syn$kod, k8$k)
if (length(zle)) message("UWAGA: synonimy dla kodów spoza CN ", ROK, ": ", paste(zle, collapse = " "))

# ---------- zapis ----------
krotkie_dz <- czytaj_csv(file.path(RECZNE, "dzialy_krotkie.csv"))
krotkie_sek <- czytaj_csv(file.path(RECZNE, "sekcje_krotkie.csv"))
migawka <- basename(dirname(dirname(gus_plik)))

wynik <- list(
  wersja = sprintf("CN %d", ROK),
  rok = ROK,
  migawka = migawka,
  zrodla = list(
    kody = "Eurostat Comext, CN_2027 i tabela przejść CN8-PRED-SUCC",
    opisy = "GUS, Opisowa wersja Nomenklatury Scalonej 2026",
    rozp = "Rozporządzenie wykonawcze Komisji (UE) 2026/2163, tekst polski (nowe kody 2027), w układzie opisów GUS",
    jednostki = "Eurostat Comext, CN8-SUPPL_UNIT",
    clo = "Rozporządzenie wykonawcze Komisji (UE) 2026/2163, część druga (tabela stawek celnych), stawki konwencyjne",
    cbam = "Rozporządzenie (UE) 2023/956 (CBAM), załącznik I, wersja skonsolidowana z 20.10.2025",
    eudr = "Rozporządzenie (UE) 2023/1115 (EUDR), załącznik I, wersja skonsolidowana z 18.09.2026"
  ),
  sekcje = lapply(names(sekcje), function(s) list(
    nr = s, nazwa = sekcje[[s]], krotka = krotkie_sek$krotka[match(s, krotkie_sek$sekcja)],
    dzialy = I(names(dzialy)[vapply(dzialy, function(d) identical(d$sekcja, s), logical(1))]))),
  dzialy = lapply(names(dzialy), function(n) list(
    k = n, nazwa = dzialy[[n]]$nazwa, krotka = krotkie_dz$krotka[match(n, krotkie_dz$dzial)], sekcja = dzialy[[n]]$sekcja)),
  pozycje = k4,
  podpozycje = k6,
  kody = k8[, .(k, opis, zr, od, ju, nowy, poprzednie, od_zmiany, clo, clo_uw)],
  wygasle = wyg[, .(k, opis, od, do, na, ju)],
  # CBAM osobno, a nie w kodach: kilkaset kodów z 9,8 tys., pole w każdym kodzie byłoby prawie zawsze puste.
  cbam = lapply(unique(cbam_zal[zakres != "wyłączony", sektor]), function(s) list(
    sektor = s,
    zalacznik = cbam_zal[sektor == s, .(kod, zakres, gazy, uwaga)],
    kody = I(k8[cbam == s, k]),
    ex = I(k8[cbam == s & cbam_ex, k]),
    wygasle = I(wyg[cbam == s, k]))),
  eudr = list(
    towary = lapply(unique(eudr_zal$towar), function(t) list(
      towar = t,
      wiersze = lapply(eudr_zal[towar == t, wiersz], function(w) {
        z <- eudr_zal[w]
        list(kod = z$kod, ex = z$ex == "tak", od = z$od, zakres = z$zakres,
             wylaczenia = I(if (is.na(z$wylaczenia)) character() else unname(EUDR_WYLACZENIA[strsplit(z$wylaczenia, " ")[[1]]])),
             kody = I(k8[eudr == w, k]), wygasle = I(wyg[eudr == w, k]))
      })))
  ),
  synonimy = lapply(split(syn, syn$kod), function(r) I(strsplit(r$synonimy, "|", fixed = TRUE)[[1]])),
  jednostki = JEDNOSTKI[, .(skrot, nazwa)]
)
zapisz_json(wynik, file.path(WYJSCIE, "kodcn", "nomenklatura.json"))

# Wszystkie przejścia kodów od 1988: [kod, rok_wygaśnięcia, następca, rok_początku].
prz <- ps[, .(z, do = as.integer(substr(z_do, 7, 10)), na, od = as.integer(substr(na_od, 7, 10)))]
writeLines(toJSON(prz, dataframe = "values"), file.path(WYJSCIE, "kodcn", "przejscia.json"), useBytes = TRUE)

# Lista do pobrania.
fmt <- function(k) paste(substr(k, 1, 4), substr(k, 5, 6), substr(k, 7, 8))
lista <- k8[, .(
  `Kod CN 2027` = fmt(k),
  `Opis` = opis,
  `Jednostka uzupełniająca` = fifelse(is.na(ju), "", ju),
  `Zmiana w 2027` = fifelse(nowy, "nowy kod", "bez zmian"),
  `Kody CN 2026` = vapply(seq_len(.N), function(i) if (nowy[i]) paste(fmt(poprzednie[[i]]), collapse = ", ") else fmt(k[i]), ""),
  `Źródło opisu` = fifelse(zr == "gus", "GUS 2026", fifelse(zr == "rozp", "rozporządzenie (UE) 2026/2163", "angielski (brak polskiego)")),
  `Stawka celna konwencyjna` = clo,
  `Uwagi do stawki` = vapply(clo_uw, function(u) paste(u, collapse = " | "), ""),
  `CBAM` = fifelse(is.na(cbam), "", paste0(cbam, fifelse(cbam_ex, " (częściowo)", ""))),
  `EUDR` = fifelse(is.na(eudr), "", paste0(eudr_zal$towar[eudr], fifelse(eudr_zal$od[eudr] == "2027-12-30", ", od 30.12.2027", ""))),
  `EUDR zakres` = fifelse(is.na(eudr), "", eudr_zal$zakres[eudr])
)]
katalog <- file.path(WYJSCIE, "kodcn", "pliki")
dir.create(katalog, recursive = TRUE, showWarnings = FALSE)
fwrite(lista, file.path(katalog, "kody-cn-2027.csv"), sep = ";", bom = TRUE)
write_xlsx(lista, file.path(katalog, "kody-cn-2027.xlsx"))
message("zapisano listę do pobrania: ", nrow(lista), " kodów")
