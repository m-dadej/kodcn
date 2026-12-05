# Dane: archiwum i przetwarzanie

*Część całości opisanej w [../PLAN.md](../PLAN.md). Wspólne źródło danych dla [kodcn.pl](../kodcn/PLAN.md) i [atlashandlu.pl](../atlashandlu/PLAN.md).*

---

## 1. Cel

- Co miesiąc pobierać i archiwizować dane o handlu, nomenklatury CN i tabele korelacji.
- Przetwarzać je do plików, z których korzystają obie strony. Strony nie zależą od siebie nawzajem, tylko od plików stąd.
- Budować **archiwum kolejnych wersji danych**, czyli przewagę, której nie da się łatwo skopiować. Comext i GUS rewidują dane, więc comiesięczne kopie zbierane od dziś dają z czasem bazę, której nikt nie odtworzy wstecz.

## 2. Źródła i licencje

| Źródło | Do czego | Kto korzysta | Licencja i co zrobić |
|---|---|---|---|
| **Eurostat Comext** | Rdzeń: CN8, dane miesięczne, wartości i ilości | Obie strony | Użycie komercyjne dozwolone z podaniem źródła i oznaczeniem zmian |
| **GUS** | Dane krajowe, PLN, kontrola | Atlas | Dane publiczne, podawać źródło |
| **CEPII BACI** | HS6 dla całego świata (udziały, konkurenci) | Atlas | Licencja Etalab 2.0 pozwala na użycie komercyjne. **Napisać do CEPII**, bo strona dostępu wspomina o wymogu subskrypcji Comtrade |
| US Census, HMRC (Wielka Brytania) | Rynki spoza UE, dane miesięczne: alternatywa dla BACI dla najważniejszych rynków | Atlas (później) | US Census: domena publiczna. HMRC: Open Government Licence |
| **UN Comtrade** | Raczej nie | Nikt | Redystrybucja komercyjna tylko za zgodą UNSD. Unikać albo napisać do comtrade@un.org |
| Nomenklatura CN, tabele korelacji | Opisy kodów, drzewo, jednostki, spójne szeregi, HS 2028 | Obie strony, przede wszystkim kodcn.pl | Publiczne (UE) |
| TARIC, listy sankcyjne, CBAM | Cła i przepisy przy kodach (później) | kodcn.pl | Publiczne (UE) |

## 3. Archiwizacja (start od razu)

- Co miesiąc pobierać **pełne pliki Comext** (najlepiej dla całej UE, żeby porównywać Polskę z Czechami i Niemcami) oraz publikacje GUS.
- Surowe pliki zapisywać **bez nadpisywania**, z datą pobrania i sumą kontrolną.
- Przetworzone dane w formacie Parquet z kolumną `wersja` (data pobrania). Odpytywanie przez DuckDB.
- Magazyn: Cloudflare R2 albo Backblaze B2, z wersjonowaniem.
- Archiwizować też nomenklatury i tabele korelacji z każdego roku.

## 4. Co dostają strony

| Zbiór | Zawartość | kodcn.pl | atlashandlu.pl |
|---|---|---|---|
| Nomenklatura | Kody CN8 z każdego roku, opisy po polsku (i angielsku), drzewo, jednostki uzupełniające | tak | tak |
| Korelacje | Przejścia kodów rok do roku, w tym 2026 → 2027 | tak (konwerter, strony wygasłych kodów) | tak (spójne szeregi) |
| Agregaty roczne dla kodu | Eksport, import, 3 główne kraje, cena za kg | tak (ramka z danymi) | tak |
| Pełne szeregi | Dane roczne i miesięczne, kody × kraje, wartości i ilości, kolumna `wersja` | nie | tak |
| Dane UE i świata | Polska na tle UE, udziały w rynku (Comext, BACI) | nie | tak |

Format: Parquet do analiz, JSON albo CSV do budowania stron.

## 5. Technologia

```
pobieranie (co miesiąc, GitHub Actions)
  → surowe pliki (R2/B2, bez nadpisywania)
  → przetwarzanie (R albo Python: arrow + duckdb) → Parquet
  → pliki dla stron (JSON/CSV)
  → budowanie kodcn.pl i atlashandlu.pl
```

- Pipeline można pisać w R, który już znasz (pakiety `arrow`, `duckdb`).
- Osobne repozytorium.

## 6. Pułapki

- **Poufność statystyczna:** część kodów CN8 jest utajniona, gdy dominuje jedna firma.
- **Rewizje:** pierwsze odczyty się zmieniają. Pokazywać datę danych i datę aktualizacji.
- **Zmiany nomenklatury:** co roku część kodów znika albo się dzieli. CN 2027 to zwykła coroczna zmiana (35 nowych kodów, 17 wygasa), a duża zmiana obowiązuje od 1 stycznia 2028 (HS 2028).

## 7. Harmonogram

### Faza 0: grudzień 2026
- [ ] Comiesięczne pobieranie Comext (najlepiej cała UE) i publikacji GUS.
- [ ] Magazyn R2 albo B2 z wersjonowaniem.
- [x] Nomenklatura CN 2026 i 2027 oraz tabela korelacji 2026 → 2027 (potrzebne do konwertera w kodcn.pl na styczeń). Skrypty `00_pobierz_nomenklature.R` i `01_nomenklatura.R`.

### Styczeń 2027
- [x] Agregaty roczne dla każdego kodu CN8 (ramka z danymi w kodcn.pl). Skrypt `02_handel_roczny.R`, dane za 2025.
- [ ] Polskie opisy CN 2027 z GUS, gdy ukaże się opisowa wersja (na razie robocze tłumaczenia 35 nowych kodów).

### Luty–marzec 2027
- [ ] Pełne szeregi roczne, dane według krajów (start atlasu).

### Maj–lipiec 2027
- [ ] Dane miesięczne CN8 (Pro w atlasie).

### Druga połowa 2027
- [ ] Spójne szeregi CN mimo zmian nomenklatury.
- [ ] Ceny jednostkowe (EUR/kg) po oczyszczeniu z błędnych wpisów.
- [ ] Wykrywanie nietypowych zmian (zasila alerty i podsumowania w atlasie).
- [ ] Dane spoza UE: napisać do CEPII w sprawie licencji BACI albo użyć danych krajowych (US Census, HMRC).

### Październik–listopad 2027 (HS 2028)
- [ ] Nomenklatura CN 2028 i tabela przejść 2027 → 2028 (konwerter i strony wygasłych kodów w kodcn.pl na styczeń 2028, spójne szeregi w atlasie).

## 8. Ryzyka

| Ryzyko | Jak ograniczyć |
|---|---|
| Licencje danych | Comext jako rdzeń, Comtrade tylko za zgodą, wyjaśnić BACI z CEPII |
| Poufne i rewidowane dane | Oznaczać braki, pokazywać daty danych i aktualizacji |
| Comiesięczne pobieranie przestaje działać (zmiana formatu albo adresu u źródła) | Powiadomienie o błędzie, sumy kontrolne, ręczny przegląd po każdej publikacji |

## Źródła

- Eurostat, polityka licencyjna: https://ec.europa.eu/eurostat/statistics-explained/index.php/Copyright/licence_policy
- CEPII BACI: https://cepii.fr/CEPII/en/bdd_modele/presentation.asp?id=37
- UN Comtrade, licencja: https://comtrade.un.org/licenseagreement.html
