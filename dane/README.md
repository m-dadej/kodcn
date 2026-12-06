# dane/: pobieranie i przetwarzanie

Wspólne źródło danych dla kodcn.pl i atlashandlu.pl. Cel i harmonogram: [PLAN.md](PLAN.md).

## Skrypty

Uruchamiane z katalogu głównego repozytorium, np. `Rscript dane/skrypty/03_comext.R`. R 4.5 z pakietami
`data.table`, `jsonlite`, `xml2`, `curl`, `archive`, `DBI`, `duckdb`, `arrow`, `readxl`, `writexl`.

| Skrypt | Kiedy | Co robi |
|---|---|---|
| `00_pobierz_nomenklature.R` | raz w roku (koniec października) | Nomenklatura CN, tabele przejść, jednostki, słowniki krajów i CPA (Eurostat), polskie opisy (GUS) |
| `01_nomenklatura.R` | po `00` | Nomenklatura CN 2027 z polskimi opisami dla kodcn.pl |
| `02_handel_roczny.R` | raz w roku | Roczne agregaty dla każdego kodu (ramka z danymi w kodcn.pl), z API Comext |
| `03_comext.R` | **co miesiąc** (GitHub Actions) | Pliki zbiorcze Comext dla całej UE do Parquet, tylko okresy, których treść się zmieniła |
| `05_szeregi.R` | po publikacji | Szeregi roczne i miesięczne, kompletność miesięcy, Polska na tle UE, pliki dla atlasu |
| `06_ceny_jednostkowe.R` | po `05` | Ceny EUR/kg po odrzuceniu błędnych wpisów |
| `07_spojne_szeregi.R` | po `05` | Rodziny kodów CN (spójne szeregi mimo zmian nomenklatury) |
| `08_nietypowe_zmiany.R` | po `07` | Nietypowe zmiany w ostatnim kompletnym miesiącu |
| `magazyn.sh` | przed i po `03` | Synchronizacja Parquet z magazynem R2 (rclone) |

Comiesięczny przegląd po publikacji Comext (ok. 15. dnia miesiąca, GitHub Actions rusza 20.):

```bash
bash dane/skrypty/magazyn.sh pobierz            # dane Parquet z R2 (po przebiegu Actions albo na nowym komputerze)
Rscript dane/skrypty/03_comext.R                # tylko lokalnie, gdy Actions nie działa
Rscript dane/skrypty/05_szeregi.R
Rscript dane/skrypty/06_ceny_jednostkowe.R
Rscript dane/skrypty/07_spojne_szeregi.R
Rscript dane/skrypty/08_nietypowe_zmiany.R
```

## Układ katalogów

Katalogi `surowe/`, `przetworzone/` i `wyjscie/` nie są w gicie: dane Comext w Parquet są w magazynie R2,
a resztę odtwarzają skrypty.

```
reczne/                       ręcznie utrzymywane: opisy nowych kodów (z rozporządzenia CN), synonimy, slugi, kraje.csv (polskie nazwy krajów)
surowe/RRRR-MM-DD/            pliki pobrane danego dnia przez 00 i 02
  eurostat/, gus/             nomenklatura i słowniki (00)
  comext/                     odpowiedzi API Comext (02)
przetworzone/
  SPIS_comext.csv             stan każdego pliku Comext: data i rozmiar u źródła, MD5 treści, data pobrania
  comext_pl/okres=RRRRMM/dane.parquet         handel Polski: kod × partner × typ × przepływ × procedura
  comext_ue/okres=RRRRMM/dane.parquet         każdy kraj UE: kod × typ × przepływ, w tym obroty z Polską
  slowniki/cn_powiazania/okres=RRRRMM/        kod CN8 → SITC, CPA 2.1, CPA 2.2, BEC, BEC5
  szeregi/                    pochodne zbiory z 05–08
wyjscie/
  kodcn/                      pliki dla kodcn.pl (npm run dane w kodcn/strona)
  atlas/                      pliki dla atlashandlu.pl
```

Okres `RRRR52` to dane roczne. Eurostat co miesiąc generuje wszystkie pliki od nowa, więc `03` pobiera tylko te,
których data lub rozmiar u źródła się zmieniły, a przelicza tylko te, których suma MD5 rozpakowanej treści jest inna
niż w spisie. Przeliczony okres nadpisuje poprzedni: nie trzymamy archiwum wersji ani surowych plików 7z.
Kolumna `wersja` w Parquet to data pobrania danych danego okresu.

Kolumny w `comext_pl`: `kod` (CN8, `TOTAL` = suma, `27XXXXXX` = dane poufne w dziale), `partner` (ISO 2, Q* to nie
kraje, `NA` to Namibia), `typ` (`I` w UE, `E` poza UE), `przeplyw` (1 import, 2 eksport), `procedura` (1 zwykła,
2 i 3 uszlachetnianie), `jednostka`, `wartosc_eur`, `wartosc_pln` (wartość w walucie krajowej podana przez GUS),
`masa_kg`, `ilosc_ju` (ilość w jednostce uzupełniającej), `wersja`.

## DuckDB

```r
DANE <- "dane"; source("dane/skrypty/wspolne.R")
con <- polacz_duckdb()            # widoki pl, ue, powiazania
DBI::dbGetQuery(con, "SELECT okres, przeplyw, sum(wartosc_pln) / 1e9 AS mld_pln FROM pl
                      WHERE kod = 'TOTAL' AND okres >= 202601 GROUP BY ALL ORDER BY ALL")
```

Najnowsze miesiące bywają niepełne: handel poza UE jest gotowy wcześniej niż handel wewnątrz UE (Intrastat).
`przetworzone/szeregi/okresy.csv` mówi, które miesiące są kompletne.

## Magazyn (Cloudflare R2, darmowy limit)

W R2 są tylko dane Comext w Parquet i spis (ok. 2,8 GB), w darmowym limicie 10 GB. Comiesięczna aktualizacja
nadpisuje kilka–kilkanaście okresów, co mieści się w darmowych operacjach. Szeregi i pliki z `wyjscie/` się nie
wysyła: `05`–`08` liczą je w kilka minut.

Jednorazowo:

1. Panel Cloudflare → R2 → włączyć R2 (Cloudflare wymaga karty, ale do 10 GB nie pobiera opłat).
2. Utworzyć koszyk, np. `handel-dane`, z lokalizacją w Europie.
3. R2 → Manage API tokens → Create API token: uprawnienie *Object Read & Write*, tylko ten koszyk.
   Zanotować Access Key ID, Secret Access Key i endpoint `https://<id konta>.r2.cloudflarestorage.com`.
4. GitHub → repozytorium → Settings → Secrets and variables → Actions: sekrety `MAGAZYN_ENDPOINT`,
   `MAGAZYN_KLUCZ_ID`, `MAGAZYN_KLUCZ`, `MAGAZYN_KOSZYK`.
5. Wysłać lokalne dane (rclone: `winget install Rclone.Rclone`), w Git Bash:
   ```bash
   export MAGAZYN_ENDPOINT=... MAGAZYN_KLUCZ_ID=... MAGAZYN_KLUCZ=... MAGAZYN_KOSZYK=handel-dane
   bash dane/skrypty/magazyn.sh wyslij
   ```
6. GitHub → Actions → „Dane co miesiąc” → Run workflow, żeby sprawdzić działanie.

Pierwszy przebieg w miesiącu (20.) pobiera wszystkie pliki od nowa, bo Eurostat generuje je co miesiąc ponownie (ok. 13 GB).
Krok Comext ma limit 240 minut: po jego przekroczeniu to, co zdążył przeliczyć, i tak trafia do magazynu, a przebiegi
21. i 22. dnia dokańczają pobieranie (gdy nie ma nic do zrobienia, trwają kilka minut). E-mail o błędzie po przekroczeniu
czasu nie wymaga więc reakcji, jeśli przebieg 22. zakończy się powodzeniem.

Gdy magazyn zginie, wystarczy usunąć `przetworzone/SPIS_comext.csv` i uruchomić `03`: pobierze wszystkie 321 plików
od nowa (ok. 13 GB, kilka godzin).

GitHub wyłącza zaplanowane przebiegi w publicznych repozytoriach po 60 dniach bez zmian w repozytorium:
wtedy wystarczy je włączyć w zakładce Actions.
