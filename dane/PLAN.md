# Dane: pobieranie i przetwarzanie

*Część całości opisanej w [../PLAN.md](../PLAN.md). Wspólne źródło danych dla [kodcn.pl](../kodcn/PLAN.md) i [atlashandlu.pl](../atlashandlu/PLAN.md).*

---

## 1. Cel

- Co miesiąc pobierać aktualne dane o handlu, a raz w roku nomenklatury CN i tabele korelacji.
- Przetwarzać je do plików, z których korzystają obie strony. Strony nie zależą od siebie nawzajem, tylko od plików stąd.
- Utrzymanie za darmo: dane w darmowym limicie Cloudflare R2 (10 GB), obliczenia w GitHub Actions. **Nie budujemy archiwum kolejnych wersji danych** (decyzja z 6.12.2026): nikt by za nie nie zapłacił, a z surowymi plikami zajmowałoby ok. 16 GB i rosło co miesiąc.

## 2. Źródła i licencje

| Źródło | Do czego | Kto korzysta | Licencja i co zrobić |
|---|---|---|---|
| **Eurostat Comext** | Rdzeń: CN8, dane miesięczne, wartości i ilości | Obie strony | Użycie komercyjne dozwolone z podaniem źródła i oznaczeniem zmian |
| **GUS** | Dane krajowe, PLN, kontrola | Atlas (w razie potrzeby) | Dane publiczne, podawać źródło. Na razie nie pobieramy: Comext ma też wartości w PLN |
| **CEPII BACI** | HS6 dla całego świata (udziały, konkurenci) | Atlas | Licencja Etalab 2.0 pozwala na użycie komercyjne. **Napisać do CEPII**, bo strona dostępu wspomina o wymogu subskrypcji Comtrade |
| US Census, HMRC (Wielka Brytania) | Rynki spoza UE, dane miesięczne: alternatywa dla BACI dla najważniejszych rynków | Atlas (później) | US Census: domena publiczna. HMRC: Open Government Licence |
| **UN Comtrade** | Raczej nie | Nikt | Redystrybucja komercyjna tylko za zgodą UNSD. Unikać albo napisać do comtrade@un.org |
| Nomenklatura CN, tabele korelacji | Opisy kodów, drzewo, jednostki, spójne szeregi, HS 2028 | Obie strony, przede wszystkim kodcn.pl | Publiczne (UE) |
| TARIC, listy sankcyjne, CBAM | Cła i przepisy przy kodach (później) | kodcn.pl | Publiczne (UE) |

## 3. Comiesięczna aktualizacja

- Co miesiąc pobierać **pełne pliki Comext dla całej UE** (żeby porównywać Polskę z Czechami i Niemcami).
- Trzymać tylko aktualne dane w Parquet (ok. 2,8 GB) z kolumną `wersja` (data pobrania danego okresu). Surowe pliki 7z kasować po konwersji. Odpytywanie przez DuckDB.
- Magazyn: Cloudflare R2 w darmowym limicie.

**Jak to działa (od 6 grudnia 2026):** Eurostat co miesiąc generuje wszystkie pliki zbiorcze od nowa. Skrypt `03_comext.R` pobiera tylko pliki, których data lub rozmiar u źródła się zmieniły, porównuje sumę MD5 rozpakowanej treści ze spisem `SPIS_comext.csv` i przelicza tylko okresy, których treść się zmieniła (rewizje). Przeliczony okres nadpisuje poprzedni. Szczegóły i instrukcja magazynu: [README.md](README.md).

## 4. Co dostają strony

| Zbiór | Zawartość | kodcn.pl | atlashandlu.pl |
|---|---|---|---|
| Nomenklatura | Kody CN8 z każdego roku, opisy po polsku (i angielsku), drzewo, jednostki uzupełniające | tak | tak |
| Korelacje | Przejścia kodów rok do roku, w tym 2026 → 2027 | tak (konwerter, strony wygasłych kodów) | tak (spójne szeregi) |
| Agregaty roczne dla kodu | Eksport, import, 3 główne kraje, cena za kg | tak (ramka z danymi) | tak |
| Pełne szeregi | Dane roczne i miesięczne, kody × kraje, wartości i ilości, data pobrania | nie | tak |
| Dane UE i świata | Polska na tle UE, udziały w rynku (Comext, BACI) | nie | tak |

Format: Parquet do analiz, JSON albo CSV do budowania stron.

Gdzie to jest (grudzień 2026):

| Zbiór | Pliki |
|---|---|
| Nomenklatura, korelacje, agregaty dla kodcn.pl | `wyjscie/kodcn/` (skrypty 01, 02) |
| Pełne szeregi, roczne i miesięczne, z wartościami w EUR i PLN | `przetworzone/szeregi/roczne_pl.parquet`, `miesieczne_pl.parquet` (05) |
| Polska na tle UE | `przetworzone/szeregi/ue_roczne.parquet`, `wyjscie/atlas/pl_na_tle_ue_hs4.csv` (05) |
| Kraje i pozycje HS4 dla atlasu | `wyjscie/atlas/kraje_roczne.csv`, `hs4_roczne.csv`, `meta.json` (05) |
| Ceny jednostkowe | `przetworzone/szeregi/ceny_*.parquet` (06) |
| Spójne szeregi CN | `przetworzone/szeregi/rodziny_cn_*.parquet`, `*_rodziny_*.parquet`, `wyjscie/atlas/rodziny_cn_*.csv` (07) |
| Nietypowe zmiany | `wyjscie/atlas/nietypowe/RRRRMM.csv` (08) |

## 5. Technologia

```
pobieranie (co miesiąc, GitHub Actions)
  → przetwarzanie (R: duckdb) → Parquet (R2, tylko aktualne dane)
  → pliki dla stron (JSON/CSV)
  → budowanie kodcn.pl i atlashandlu.pl
```

- Pipeline można pisać w R, który już znasz (pakiety `arrow`, `duckdb`).
- Osobne repozytorium.

## 6. Pułapki

- **Poufność statystyczna:** część kodów CN8 jest utajniona, gdy dominuje jedna firma.
- **Rewizje:** pierwsze odczyty się zmieniają. Pokazywać datę danych i datę aktualizacji.
- **Zmiany nomenklatury:** co roku część kodów znika albo się dzieli. CN 2027 to zwykła coroczna zmiana (35 nowych kodów, 17 wygasa), a duża zmiana obowiązuje od 1 stycznia 2028 (HS 2028).
- **Niepełne najnowsze miesiące:** handel poza UE (zgłoszenia celne) jest gotowy wcześniej niż handel wewnątrz UE (Intrastat). W publikacji z 13.11.2026 wrzesień 2026 miał dla Polski tylko handel poza UE. Kompletność każdego miesiąca jest w `przetworzone/szeregi/okresy.csv`.
- **Kod kraju `NA` to Namibia:** przy wczytywaniu danych nie traktować go jako braku danych.

## 7. Harmonogram

### Faza 0: grudzień 2026
- [x] Comiesięczne pobieranie Comext (cała UE). Skrypt `03_comext.R`, w GitHub Actions 20. dnia miesiąca (`.github/workflows/dane-co-miesiac.yml`). Pierwsze pobranie 5.12.2026: wszystkie pliki zbiorcze Comext od 2002 r. (321 okresów, 2,8 GB w Parquet).
- [x] Magazyn R2 w darmowym limicie: koszyk `handel-dane` (2,7 GiB, 964 pliki), sekrety w GitHub, pierwszy przebieg GitHub Actions 6.12.2026 zakończony powodzeniem.
- [x] Nomenklatura CN 2026 i 2027 oraz tabela korelacji 2026 → 2027 (potrzebne do konwertera w kodcn.pl na styczeń). Skrypty `00_pobierz_nomenklature.R` i `01_nomenklatura.R`.

### Styczeń 2027
- [x] Agregaty roczne dla każdego kodu CN8 (ramka z danymi w kodcn.pl). Skrypt `02_handel_roczny.R`, dane za 2025.
- [x] Polskie opisy 35 nowych kodów CN 2027 z urzędowego tekstu rozporządzenia (UE) 2026/2163 (6.12.2026, `reczne/opisy_cn2027_rozporzadzenie.csv`), bo GUS nie opublikował jeszcze wersji opisowej.
- [ ] Gdy GUS opublikuje opisową wersję CN 2027: pobrać ją w `00`, przełączyć `01` i porównać z naszymi opisami.

### Luty–marzec 2027
- [x] Pełne szeregi roczne, dane według krajów (start atlasu). Skrypt `05_szeregi.R`, zrobione w grudniu 2026 z danych Comext. Pliki dla stron atlasu trzeba będzie dopasować, gdy powstanie jego szablon.

### Maj–lipiec 2027
- [x] Dane miesięczne CN8 (Pro w atlasie). `przetworzone/szeregi/miesieczne_pl.parquet` z `05_szeregi.R`.

### Druga połowa 2027
- [x] Spójne szeregi CN mimo zmian nomenklatury. Skrypt `07_spojne_szeregi.R` (rodziny kodów z tabeli przejść, okna od 2002 i od 2017).
- [x] Ceny jednostkowe (EUR/kg) po oczyszczeniu z błędnych wpisów. Skrypt `06_ceny_jednostkowe.R`.
- [x] Wykrywanie nietypowych zmian (zasila alerty i podsumowania w atlasie). Skrypt `08_nietypowe_zmiany.R`.
- [ ] Dane spoza UE: napisać do CEPII w sprawie licencji BACI albo użyć danych krajowych (US Census, HMRC). List gotowy do wysłania: [listy/2026-12-cepii-baci.md](listy/2026-12-cepii-baci.md).

### Październik–listopad 2027 (HS 2028)
- [ ] Nomenklatura CN 2028 i tabela przejść 2027 → 2028 (konwerter i strony wygasłych kodów w kodcn.pl na styczeń 2028, spójne szeregi w atlasie).

## 8. Ryzyka

| Ryzyko | Jak ograniczyć |
|---|---|
| Licencje danych | Comext jako rdzeń, Comtrade tylko za zgodą, wyjaśnić BACI z CEPII |
| Poufne i rewidowane dane | Oznaczać braki, pokazywać daty danych i aktualizacji |
| Comiesięczne pobieranie przestaje działać (zmiana formatu albo adresu u źródła) | Powiadomienie o błędzie, sprawdzenie nagłówka i okresu, ręczny przegląd po każdej publikacji |
| Przekroczenie darmowego limitu R2 | Tylko Parquet bez historii wersji (2,8 GB, przyrost ok. 10 MB miesięcznie), szeregi liczone lokalnie |

## Źródła

- Eurostat, polityka licencyjna: https://ec.europa.eu/eurostat/statistics-explained/index.php/Copyright/licence_policy
- CEPII BACI: https://cepii.fr/CEPII/en/bdd_modele/presentation.asp?id=37
- UN Comtrade, licencja: https://comtrade.un.org/licenseagreement.html
