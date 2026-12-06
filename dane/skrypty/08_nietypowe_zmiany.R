# Nietypowe zmiany w handlu Polski w ostatnim kompletnym miesiącu (zasila „najciekawsze zmiany miesiąca”
# i alerty w atlasie).
#
# Metoda: dla każdego szeregu liczymy zmianę rok do roku d = ln((w_t + c) / (w_{t-12} + c)), gdzie c tłumi
# skoki przy małej bazie. Zmianę w badanym miesiącu porównujemy ze zmianami z 48 poprzednich miesięcy:
# z = (d - mediana) / (1,4826 · MAD). Zostają zmiany z |z| >= 3 i co najmniej 1 mln EUR różnicy (rodzaj
# „nietypowa”) oraz nowe i zanikające przepływy co najmniej tej wielkości (rodzaj „nowy”, „zanik”).
# Poziomy:
#   kod      rodzina CN8 (spójne szeregi od 2017, więc zmiany nomenklatury nie udają zmian handlu) × przepływ
#   hs4_kraj pozycja HS4 × kraj partnera × przepływ
#   kraj     kraj partnera × przepływ (wszystkie towary)
#
# Wejście:  przetworzone/szeregi/miesieczne_pl.parquet, okresy.csv (05), miesieczne_pl_rodziny_2017.parquet,
#           rodziny_cn_2017.parquet (07), reczne/kraje.csv
# Wyjście:  wyjscie/atlas/nietypowe/RRRRMM.csv
#
# Uruchomienie: Rscript dane/skrypty/08_nietypowe_zmiany.R [RRRRMM]   (domyślnie ostatni kompletny miesiąc)

args <- commandArgs(trailingOnly = FALSE)
DANE <- dirname(dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)]))))
source(file.path(DANE, "skrypty", "wspolne.R"))

SZEREGI <- file.path(PRZETWORZONE, "szeregi")
HISTORIA <- 48L
MIN_HISTORIA <- 24L   # miesięcy z handlem potrzebnych do oceny, czy zmiana jest nietypowa
MAD_MIN <- 0.1        # dolna granica rozrzutu: zmiany o kilka procent nigdy nie są „nietypowe”
Z_MIN <- 3
ZMIANA_MIN <- 1e6
PROGI <- c(kod = 1e6, hs4_kraj = 1e6, kraj = 5e6)   # minimalna wartość miesięczna (teraz albo rok wcześniej)

okresy <- fread(file.path(SZEREGI, "okresy.csv"))
M <- as.integer(commandArgs(trailingOnly = TRUE)[1])
if (is.na(M)) M <- max(okresy[kompletny == TRUE, okres])
indeks <- function(okres) (okres %/% 100L) * 12L + okres %% 100L - 1L
z_indeksu <- function(i) as.integer((i %/% 12L) * 100L + i %% 12L + 1L)
iM <- indeks(M)
od <- z_indeksu(iM - HISTORIA - 12L)
message("Miesiąc: ", M, ", historia od ", od)

con <- DBI::dbConnect(duckdb::duckdb(shared_home = FALSE))
on.exit(DBI::dbDisconnect(con, shutdown = TRUE))
q <- function(sql) as.data.table(DBI::dbGetQuery(con, sql))
mies <- file.path(SZEREGI, "miesieczne_pl.parquet")

poziomy <- list(
  kod = q(sprintf("SELECT okres, rodzina AS klucz, '' AS partner, przeplyw, sum(wartosc_eur) AS w
                   FROM read_parquet('%s/miesieczne_pl_rodziny_2017.parquet') WHERE okres BETWEEN %d AND %d GROUP BY ALL", SZEREGI, od, M)),
  hs4_kraj = q(sprintf("SELECT okres, substr(kod, 1, 4) AS klucz, partner, przeplyw, sum(wartosc_eur) AS w
                        FROM read_parquet('%s') WHERE okres BETWEEN %d AND %d AND regexp_full_match(kod, '[0-9]{8}') GROUP BY ALL", mies, od, M)),
  kraj = q(sprintf("SELECT okres, '' AS klucz, partner, przeplyw, sum(wartosc_eur) AS w
                    FROM read_parquet('%s') WHERE okres BETWEEN %d AND %d GROUP BY ALL", mies, od, M))
)

zmiany <- function(d, prog) {
  d[, i := indeks(okres)]
  # Tylko szeregi istotne w badanym miesiącu albo rok wcześniej.
  istotne <- d[i %in% c(iM, iM - 12L), .(m = max(w)), by = .(klucz, partner, przeplyw)][m >= prog]
  d <- d[istotne[, .(klucz, partner, przeplyw)], on = .(klucz, partner, przeplyw)]
  siatka <- unique(d[, .(klucz, partner, przeplyw)])[, .(i = (iM - HISTORIA - 12L):iM), by = .(klucz, partner, przeplyw)]
  d <- d[, .(klucz, partner, przeplyw, i, w)][siatka, on = .(klucz, partner, przeplyw, i)]
  d[is.na(w), w := 0]
  setorder(d, klucz, partner, przeplyw, i)
  c0 <- 0.1 * prog
  d[, w12 := shift(w, 12L), by = .(klucz, partner, przeplyw)]
  d[, dz := log((w + c0) / (w12 + c0))]
  # Historia: tylko miesiące, w których był handel teraz albo rok wcześniej (szeregi z przerwami miałyby inaczej
  # medianę i MAD równe zeru, a każda zmiana wyglądałaby na nietypową).
  wynik <- d[!is.na(dz), {
    teraz <- which(i == iM)
    hist <- dz[i < iM & (w > 0 | w12 > 0)]
    if (length(hist) >= MIN_HISTORIA) {
      med <- median(hist); mad <- max(1.4826 * median(abs(hist - med)), MAD_MIN)
      z <- (dz[teraz] - med) / mad
    } else { med <- NA_real_; z <- NA_real_ }
    list(wartosc_eur = w[teraz], rok_wczesniej_eur = w12[teraz], z = z, typowa_zmiana_proc = 100 * (exp(med) - 1))
  }, by = .(klucz, partner, przeplyw)]
  wynik[, zmiana_eur := wartosc_eur - rok_wczesniej_eur]
  wynik[, rodzaj := fcase(rok_wczesniej_eur == 0, "nowy",
                          wartosc_eur == 0, "zanik",
                          !is.na(z) & abs(z) >= Z_MIN, "nietypowa",
                          default = NA_character_)]
  wynik[!is.na(rodzaj) & abs(zmiana_eur) >= ZMIANA_MIN]
}

kraje <- czytaj_csv(file.path(RECZNE, "kraje.csv"))
rodziny <- as.data.table(arrow::read_parquet(file.path(SZEREGI, "rodziny_cn_2017.parquet")))[, .(kody_obecne = kody_obecne[1]), by = rodzina]

wynik <- rbindlist(lapply(names(poziomy), function(p) {
  w <- zmiany(poziomy[[p]], PROGI[[p]])
  if (nrow(w)) w[, poziom := p]
  w
}), use.names = TRUE)
wynik <- wynik[!partner %in% kraje[kraj == "nie", kod]]
wynik[, `:=`(
  przeplyw = fifelse(przeplyw == 2, "eksport", "import"),
  nazwa_partnera = kraje$nazwa[match(partner, kraje$kod)],
  kody_cn = fifelse(poziom == "kod", rodziny$kody_obecne[match(klucz, rodziny$rodzina)], NA_character_),
  zmiana_proc = fifelse(rok_wczesniej_eur > 0, round(100 * zmiana_eur / rok_wczesniej_eur, 1), NA_real_),
  z = round(z, 1), typowa_zmiana_proc = round(typowa_zmiana_proc, 1),
  wartosc_eur = round(wartosc_eur), rok_wczesniej_eur = round(rok_wczesniej_eur), zmiana_eur = round(zmiana_eur)
)]
wynik[poziom == "kod" & (is.na(kody_cn) | kody_cn == ""), kody_cn := klucz]
wynik[, sila := fifelse(is.na(z), 0, abs(z))]
setorder(wynik, poziom, rodzaj, -sila, -zmiana_eur)
wynik <- wynik[, .(okres = M, poziom, rodzaj, klucz, kody_cn, partner, nazwa_partnera, przeplyw, wartosc_eur,
                   rok_wczesniej_eur, zmiana_eur, zmiana_proc, typowa_zmiana_proc, z)]

dir.create(file.path(WYJSCIE, "atlas", "nietypowe"), recursive = TRUE, showWarnings = FALSE)
plik <- file.path(WYJSCIE, "atlas", "nietypowe", paste0(M, ".csv"))
fwrite(wynik, plik, sep = ";", bom = TRUE)
message("zapisano ", plik)
print(dcast(wynik[, .N, by = .(poziom, rodzaj)], poziom ~ rodzaj, value.var = "N", fill = 0))
