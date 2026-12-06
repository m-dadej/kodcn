# Handel zagraniczny Polski: plan całości

*Wersja 3, 5 grudnia 2026. Projekt podzielony na trzy części, każda ma własny plan w swoim folderze. W wersji 3 poprawiono daty zmian nomenklatury: od 1 stycznia 2027 obowiązuje zwykła coroczna CN 2027, a nowa wersja systemu HS (HS 2028) wchodzi 1 stycznia 2028.*

---

## 1. Cel i założenia

- **Co budujemy:** dwie strony o handlu zagranicznym Polski, zasilane wspólnymi danymi:
  - **kodcn.pl** to informacje o kodach CN dla księgowych i importerów, czyli źródło ruchu z Google,
  - **atlashandlu.pl** to analityka handlu (coś jak OEC, tylko skupione na Polsce, CN8, dane miesięczne, po polsku i w złotówkach), czyli źródło płacących klientów.
- **Cel finansowy:** **1000 zł miesięcznie w ciągu 12–18 miesięcy** od startu, łącznie z obu stron. Duże przychody nie są celem.
- **Koszty:** utrzymanie bliskie zera (strony statyczne i tani magazyn danych). Głównym kosztem jest własny czas, w tym comiesięczna aktualizacja danych.
- **Zakres:** dane o handlu Polski. Dane partnerów na poziomie produktów (np. import Niemiec) tylko tam, gdzie tłumaczą pozycję Polski (udziały w rynku, konkurenci).

## 2. Projekty

| Folder | Projekt | Rola | Start | Plan |
|---|---|---|---|---|
| `dane/` | Pobieranie i przetwarzanie danych | Wspólne źródło danych dla obu stron | Teraz (grudzień 2026) | [dane/PLAN.md](dane/PLAN.md) |
| `kodcn/` | kodcn.pl | Ruch z Google, reklamy i sponsor, droga do atlasu | Styczeń 2027 | [kodcn/PLAN.md](kodcn/PLAN.md) |
| `atlashandlu/` | atlashandlu.pl | Płacący klienci: Pro, Instytucja, raporty | Luty–marzec 2027 | [atlashandlu/PLAN.md](atlashandlu/PLAN.md) |
| `badania/` | Wspólne badania | Frazy do Planera słów kluczowych (grupa E dotyczy kodcn.pl, reszta atlasu) | | |

**Dlaczego osobno:**
- Inni odbiorcy, inny model przychodu i inne mierniki sukcesu.
- Opóźnienie jednego projektu nie blokuje drugiego. kodcn.pl powinien ruszyć w styczniu 2027 (CN 2027), żeby przed HS 2028 w styczniu 2028 mieć zaindeksowane strony, a atlas może dojrzewać.
- Ewentualna kara Google za masowe strony kodów dotknie tylko kodcn.pl, a nie marki, za którą płacą klienci.
- kodcn.pl można w przyszłości sprzedać osobno.

**Co zostaje wspólne:**
- **Dane:** jeden zbiór danych i jeden pipeline. Strony czytają gotowe pliki z `dane/` i nie zależą od siebie nawzajem.
- **Ramka z danymi na każdej stronie kodu w kodcn.pl**, z linkiem do atlasu. Tego nie mają konkurenci kodcn.pl, a przy okazji to główna droga ruchu z Google do części płatnej.

Decyzję da się odwrócić: gdyby podział się nie sprawdził, strony można połączyć przekierowaniami 301.

## 3. Jak to się łączy

```
dane/  (co miesiąc: pobieranie → Parquet + JSON, w darmowym R2)
  ├─→ kodcn/        nomenklatura, korelacje 2026 → 2027, roczne agregaty dla każdego kodu
  └─→ atlashandlu/  pełne szeregi, kraje, ceny jednostkowe

kodcn.pl  ── link przy każdym kodzie ──→  atlashandlu.pl
```

**Podział treści**, żeby strony nie konkurowały ze sobą w Google:

| kodcn.pl | atlashandlu.pl |
|---|---|
| Odpowiada na „kod cn 94036010”, „jaki kod cn ma…” | Odpowiada na „eksport mebli do Niemiec”, „import z Chin” |
| Co to za kod, synonimy, drzewo, cło, jednostka, zmiany kodu, typowe pytania | Szeregi czasowe, dane miesięczne, kraje, udziały w rynku, ceny jednostkowe |
| Kilka liczb z danych i link do atlasu | Pełne dane, wykresy, analizy, podsumowania miesięczne |
| Reklamy i sponsor | Bez reklam |

## 4. Nazwy i domeny

- **Wybrane:** kodcn.pl (informacje) i atlashandlu.pl (analityka).
- **Dostępność 5 grudnia 2026** (rejestry NASK i EURid): wolne były kodcn.pl, kodycn.pl, kody-cn.pl, kodcn.com.pl, kodcn.eu, atlashandlu.pl, atlas-handlu.pl, atlashandlu.com.pl i atlashandlu.eu. Domeny kodcn.com i atlashandlu.com prawdopodobnie też (brak serwerów DNS).
- **Ceny .pl:** pierwszy rok ok. 17 zł netto, przedłużenie ok. 59 zł netto rocznie (OVHcloud). Porównywać ceny przedłużenia, a nie promocje na pierwszy rok.
- **Inne rozważane nazwy z wolnymi domenami .pl:** Handlomierz, Celne Dane, Statport, Polatlas, Balassa, Ohlin, Komparatyw, Grawitas, Wino i Sukno (ta ostatnia ewentualnie jako nazwa podsumowania miesięcznego).

## 5. Przychody: droga do 1000 zł miesięcznie

| Źródło | Projekt | Realnie miesięcznie |
|---|---|---|
| Reklamy (2–8 tys. wizyt) | kodcn.pl | 100–300 zł |
| Sponsor (spedycja, agencje celne) | kodcn.pl | Do ustalenia |
| Pro | atlashandlu.pl | 10–20 kont × 49–99 zł |
| Instytucja | atlashandlu.pl | 2–3 licencje × 299–499 zł |
| Raporty | atlashandlu.pl | 1–2 na kwartał × 1–3 tys. zł |

Cel osiąga się **połączeniem** tych źródeł. Pierwsze pieniądze najszybciej dadzą raporty.

## 6. Harmonogram

### Faza 0: grudzień 2026 (1–2 tygodnie)
- [x] Uruchomić comiesięczną aktualizację Comext (`dane/`). Od 6.12.2026 działa: GitHub Actions 20. dnia miesiąca, dane w darmowym koszyku R2 `handel-dane` (2,7 GiB).
- [x] Wybrać nazwy: kodcn.pl i atlashandlu.pl.
- [x] Sprawdzić nazwy w bazach znaków towarowych (Urząd Patentowy RP, EUIPO). 6.12.2026: nikt nie ma zarejestrowanego podobnego znaku.
- [ ] Kupić domeny kodcn.pl i atlashandlu.pl (opcjonalnie kodycn.pl, kody-cn.pl i atlashandlu.eu jako zabezpieczenie).
- [x] Sprawdzić umowę z pracodawcą (zakaz konkurencji, praca dodatkowa). Pracodawca nie ma zastrzeżeń.

### Dalej

| Kiedy | dane/ | kodcn.pl | atlashandlu.pl |
|---|---|---|---|
| Grudzień 2026 | Pipeline danych, nomenklatura i korelacje 2027 | Domena, szablon strony kodu, konkurencja w Ahrefs | Domena |
| Styczeń 2027 | Agregaty roczne dla każdego kodu | **Start:** konwerter 2026 → 2027, pierwsza fala stron kodów | |
| Luty–marzec 2027 | Pełne szeregi roczne, kraje | Kolejne fale stron | **Start:** kraje, HS4, pierwsze podsumowanie miesięczne, lista Pro |
| Marzec–kwiecień 2027 | | Synonimy, typowe pytania | Sprawdzenie popytu: 10 rozmów, oferta raportu |
| Maj–lipiec 2027 | Dane miesięczne CN8 | | Pro |
| Druga połowa 2027 | Spójne szeregi CN, ceny jednostkowe, nietypowe zmiany | Decyzja: reklamy czy sponsor | Instytucja, alerty |
| Październik–grudzień 2027 | Nomenklatura CN 2028 i przejścia 2027 → 2028 (HS 2028) | Konwerter 2027 → 2028, strony wygasających kodów, artykuł o HS 2028 | Spójne szeregi po HS 2028 |
| Styczeń 2028 | | **HS 2028:** najważniejszy okres ruchu | |

Szczegóły są w planach projektów.

## 7. Mierniki i punkty decyzyjne (łącznie)

| Kiedy | Sprawdzić | Sygnał ostrzegawczy |
|---|---|---|
| 3 miesiące od startu | kodcn.pl: ile stron zaindeksowanych, ile wyświetleń w Search Console | Google indeksuje mniej niż połowę stron |
| 6 miesięcy | Wizyty na obu stronach, zapisy na listę Pro, wyniki rozmów | Mniej niż 1 tys. wizyt miesięcznie i nikt nie chce płacić |
| 12 miesięcy | Przychód miesięczny z obu stron | Poniżej 300 zł: przestawić się na raporty i B2B albo na wariant dla inwestorów |

## 8. Wspólne ryzyka

| Ryzyko | Jak ograniczyć |
|---|---|
| Projekt po godzinach, a teraz dwie strony | Wspólne dane, ten sam zestaw narzędzi (Astro, Cloudflare Pages), automatyzacja aktualizacji, mały zakres na start |
| Konflikt z pracodawcą | Sprawdzone w grudniu 2026: pracodawca nie ma zastrzeżeń |
| Licencje danych | Opisane w [dane/PLAN.md](dane/PLAN.md) |

Ryzyka poszczególnych stron są w ich planach.

## 9. Wnioski z badań (grudzień 2026)

- Ruch z Google dla całości to ok. 2–8 tys. wizyt miesięcznie, głównie z fraz o kodach CN. Reklamy nie wystarczą, płacić będą profesjonaliści.
- Popyt i konkurencja przy frazach o kodach CN: [kodcn/PLAN.md](kodcn/PLAN.md).
- Konkurencja analityczna (OEC, trade.gov.pl) i popyt na frazy o handlu: [atlashandlu/PLAN.md](atlashandlu/PLAN.md).
- Frazy do sprawdzenia w Planerze słów kluczowych są w folderze `badania/`.

## Źródła

- OVHcloud, ceny domen .pl: https://www.ovhcloud.com/pl/domains/tld/pl/
