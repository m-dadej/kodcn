# kodcn.pl: plan projektu

*Część całości opisanej w [../PLAN.md](../PLAN.md). Dane z [../dane/](../dane/PLAN.md).*

---

## 1. Cel i rola

- **Co budujemy:** najwygodniejszą polską stronę o kodach CN, czyli wyszukiwarkę, stronę dla każdego kodu i konwerter kodów 2026 → 2027.
- **Rola w całości:** główne źródło ruchu z Google, przychód z reklam i od sponsora oraz droga do atlashandlu.pl.
- **Start:** styczeń 2027, razem z CN 2027. To zwykła coroczna zmiana: 35 nowych kodów, 17 wygasa.
- **Najważniejszy moment:** 1 stycznia 2028 wchodzi HS 2028, nowa wersja Systemu Zharmonizowanego, i zmieni się dużo więcej kodów. Do tego czasu strona powinna być zaindeksowana i mieć pozycję w Google.

## 2. Odbiorcy

| Grupa | Czego szuka | Czy zapłaci |
|---|---|---|
| Księgowi, biura rachunkowe | Kod do VAT, faktury, Intrastatu | Raczej nie |
| Importerzy, eksporterzy, sklepy internetowe | Kod do zgłoszenia celnego i wysyłki poza UE | Raczej nie |
| Agencje celne, spedycja, programy do Intrastatu | Dotarcie do powyższych | Jako sponsor albo reklamodawca |
| Studenci, uczniowie | Wyjaśnienia | Nie |

## 3. Popyt i konkurencja

**Popyt (Ahrefs, Polska):** „kod cn” ma ponad 1000 wyszukiwań miesięcznie i 653 warianty, w tym konkretne kody.

**Konkurencja** (polskie wyniki Bing, grudzień 2026; do potwierdzenia w Ahrefs):

| Kto | Co oferuje | Siła |
|---|---|---|
| etax.pl | „Wyszukiwarka kodów CN i TARIC 2026”, spis działów | Bezpośredni konkurent, 1. miejsce w Bing na „kod cn”, znany portal podatkowy |
| klasyfikacje.gofin.pl | Pełna Nomenklatura Scalona | Wydawnictwo dla księgowych, bardzo silna domena |
| ISZTAR4 (mf.gov.pl) | Oficjalna przeglądarka taryfy celnej | Oficjalne źródło, niewygodne |
| pkwiu-cn.pl, kodycelne.pl | Przeglądarki kodów CN i PKWiU | Mniejsze strony, bezpośredni konkurenci |
| celna24.pl | Strony kodów po polsku, angielsku i niemiecku | Schludna, ale długi ogólnikowy tekst, reklamy, brak danych handlowych |
| tariffnumber.com | Strony kodów, menu po polsku, dane TARIC po angielsku | Silna przy konkretnych kodach, reklamy |
| taxology.co, prosteclo.pl, blogi programów księgowych (Comarch, inFakt, Fakturownia) | Poradniki „co to jest kod CN” | Artykuły, nie bazy kodów |
| Access2Markets (KE), wyszukiwarka WIS (KIS) | Oficjalne narzędzia | Oficjalne źródła |

**Wnioski:**
- Główną frazę „kod cn” trudno będzie zdobyć: zajmują ją etax, gofin i ISZTAR.
- Frazy z konkretnymi kodami są do wygrania, bo konkurują tam mniejsze strony o przeciętnej treści.
- **Żaden konkurent nie pokazuje danych handlowych przy kodzie.**

**Wzór z zagranicy:** Flexport, który używa stron kodów HS jako źródła klientów dla logistyki.

Frazy do sprawdzenia w Planerze słów kluczowych są w `../badania/` (grupa E).

## 4. Czym wygrać

1. **Dane handlowe przy każdym kodzie:** eksport i import Polski, 3 główne kraje, cena za kg i link do atlasu. Nikt inny tego nie ma.
2. **Zmiany kodów jako pierwszy:** konwerter 2026 → 2027 teraz, a przede wszystkim 2027 → 2028 przy HS 2028, oraz strony wygasłych kodów z informacją, na jakie kody przeszły. Ludzie dalej będą szukać starych kodów z faktur i umów.
3. **Synonimy i potoczne nazwy** dopisywane ręcznie (np. „stół do jadalni”, „komoda”), żeby wyszukiwarka znajdowała kod po zwykłych słowach.
4. **Szybkość i wygoda:** zwykły HTML, czytelny układ, bez ściany tekstu.
5. Później **przepisy przypisane do kodów** (cła, sankcje, CBAM).

## 5. Zawartość

- Wyszukiwarka kodów: po kodzie, nazwie i synonimach.
- Strony działów (HS2), pozycji (HS4) i kodów CN8.
- Konwerter kodów CN 2026 → 2027 i z powrotem.
- Odpowiedzi na typowe pytania („kod cn a pkwiu”, „kod cn na fakturze”, „kod cn, hs i taric”).
- Lista kodów CN 2027 z polskimi opisami do pobrania (Excel, CSV), jako narzędzie, do którego inni chętnie linkują.

**Czego tu nie ma:** wykresów, szeregów czasowych i analiz. To zakres atlashandlu.pl, a powtarzanie tych treści sprawiłoby, że obie strony konkurowałyby ze sobą w Google.

## 6. Szablon strony kodu CN

1. Odpowiedź w pierwszym zdaniu (co to za kod).
2. Potoczne nazwy i synonimy.
3. Pozycja w drzewie, stawka cła, jednostka uzupełniająca, link do ISZTAR.
4. Zmiany kodu: od kiedy obowiązuje, z jakiego kodu powstał, na jaki przechodzi w 2027.
5. **Ramka z danymi:** eksport i import Polski w ostatnim roku, 3 główne kraje, cena za kg, link „pełne dane w Atlasie Handlu”.
6. Typowe pytania.
7. Linki do podobnych kodów.
8. Źródło, wersja nomenklatury, data aktualizacji oraz zastrzeżenie, że to informacja, a nie wiążąca klasyfikacja (link do WIS i ISZTAR).

## 7. Struktura adresów

Oparta na kodzie, nigdy niezmieniana:

```
kodcn.pl/94-meble/                           dział
kodcn.pl/9403-meble-pozostale/               pozycja (HS4)
kodcn.pl/94036010-meble-drewniane-jadalnia/  kod CN8  ← główne wejście z Google
kodcn.pl/konwerter-2026-2027/                konwerter
kodcn.pl/pytania/kod-cn-a-pkwiu/             typowe pytania
```

Strony wygasłych kodów zostają pod tym samym adresem, z informacją, na jakie kody przeszły.

## 8. SEO

**Zasady:**
- **Publikować falami:** najpierw 1–2 tys. stron (HS4 i najczęściej wyszukiwane CN8), potem kolejne po sprawdzeniu indeksowania w Search Console.
- **Każda indeksowana strona ma coś więcej niż opis z nomenklatury:** synonimy, zmiany kodu albo dane. Pozostałe dostają `noindex`, dopóki ich nie uzupełnimy.
- **Znaczniki schema.org:** `BreadcrumbList`, `DefinedTerm`.
- **Osobne mapy witryny dla każdego typu stron,** `lastmod` tylko przy realnej zmianie.
- **Google Search Console i Bing Webmaster Tools od pierwszego dnia.**

**Linki z zewnątrz:**
- konwerter 2027 i lista kodów do pobrania,
- artykuł o zmianach CN 2027, a jesienią 2027 o HS 2028, dla portali księgowych i branżowych.

## 9. Technologia

- Astro, strona statyczna na Cloudflare Pages.
- Dane z plików przygotowanych w `dane/`, bez własnej bazy.
- Wyszukiwarka po stronie przeglądarki (indeks w pliku JSON).
- Kod strony: `strona/` (Astro 7). Budowanie, aktualizacja danych i wdrożenie są opisane w [strona/README.md](strona/README.md).

## 10. Przychody

| Źródło | Realnie miesięcznie |
|---|---|
| Reklamy (2–8 tys. wizyt) | 100–300 zł |
| Sponsor (agencja celna, spedycja, program do Intrastatu) | Do ustalenia, decyzja w drugiej połowie 2027 |

Pośrednio: ruch przekazany do atlashandlu.pl.

## 11. Harmonogram

### Grudzień 2026
- [x] Kupić domenę kodcn.pl (OVH, 5 grudnia 2026; opcjonalnie kodycn.pl i kody-cn.pl jako zabezpieczenie).
- [ ] Sprawdzić konkurencję w Ahrefs: trudność frazy „kod cn”, ruch etax.pl, klasyfikacje.gofin.pl, kodycelne.pl, pkwiu-cn.pl i celna24.pl oraz ich najpopularniejsze strony.
- [x] Szablon strony kodu i wyszukiwarki (strona zbudowana 5 grudnia 2026, czeka na wdrożenie).

### Styczeń 2027 (start)
- [x] Stawki celne konwencyjne na stronach kodów, z przypisami i stawkami autonomicznymi (6 grudnia 2026, z części drugiej CN 2027).
- [x] CBAM: oznaczenie na stronach kodów i strona /kody-cn-cbam/ (12 grudnia 2026, 574 kody CN 2027, załącznik I do rozporządzenia (UE) 2023/956, tekst skonsolidowany z 20.10.2025).
- [x] EUDR: oznaczenie na stronach kodów i strona /kody-cn-eudr/ (13 grudnia 2026, 624 kody CN 2027, w tym 53 od 30.12.2027; załącznik I do rozporządzenia (UE) 2023/1115, tekst skonsolidowany z 18.09.2026). Stosowanie od 30.12.2026, mikro i małe firmy od 30.06.2027.
- [ ] EUDR: sprawdzać nowe wersje skonsolidowane (CELEX 02023R1115-RRRRMMDD), bo Komisja zmienia załącznik I aktami delegowanymi.
- [ ] CBAM od 2028: dodać wyroby pochodne (stal, aluminium), gdy rozszerzenie zostanie opublikowane w Dzienniku Urzędowym UE.
- [x] Konwerter kodów CN 2026 → 2027 (gotowy, czeka na wdrożenie).
- [x] Pierwsza fala: strony HS4 i najczęściej wyszukiwanych kodów CN8, z ramką danych (1912 stron w mapach witryny, pozostałe z `noindex`).
- [x] Wdrożenie na Cloudflare i podpięcie domeny (6 grudnia 2026; Worker ze statycznymi plikami, opis w `strona/README.md`).
- [x] Search Console, Bing Webmaster Tools, zgłoszenie map witryny (6 grudnia 2026).
- [x] Przekierowania http → https i www → kodcn.pl, wyłączenie adresu workers.dev (sprawdzone 6 grudnia 2026).
- [ ] Sprawdzić po tygodniu raport „Strony” w Search Console (czy mapy witryny zostały odczytane).
- [x] Podmienić robocze tłumaczenia 35 nowych kodów na tekst urzędowy (6 grudnia 2026: z polskiego tekstu rozporządzenia (UE) 2026/2163, bo GUS nie opublikował jeszcze wersji opisowej).

### Luty–kwiecień 2027
- [ ] Kolejne fale stron po sprawdzeniu indeksowania.
- [ ] Synonimy dla najczęściej wyszukiwanych kodów.
- [ ] Strony z odpowiedziami na typowe pytania.

### Druga połowa 2027
- [ ] Decyzja: reklamy czy sponsor.

### Październik–grudzień 2027 (przed HS 2028)
- [ ] Nomenklatura CN 2028 i tabela przejść 2027 → 2028. Komisja publikuje CN 2028 do końca października 2027.
- [ ] Konwerter 2027 → 2028 i strony kodów wygasających z końcem 2027.
- [ ] Artykuł o zmianach HS 2028 dla portali księgowych i branżowych.

### Styczeń 2028 (HS 2028)
- [ ] Najważniejszy okres ruchu: wszyscy szukają nowych kodów. Sprawdzić, czy strony wygasających kodów i konwerter są dobrze widoczne w Google.

### Później
- Przepisy przypisane do kodów: sankcje (cła, CBAM i EUDR już są).
- Stawki VAT przy kodach. Ostrożnie: stawka zależy od opisu towaru, nie tylko od kodu, więc wymaga wyraźnych zastrzeżeń.

## 12. Mierniki i punkty decyzyjne

| Kiedy | Sprawdzić | Sygnał ostrzegawczy |
|---|---|---|
| 3 miesiące od startu | Ile stron zaindeksowanych, ile wyświetleń w Search Console | Google indeksuje mniej niż połowę stron |
| 6 miesięcy | Wizyty, kliknięcia do atlasu | Mniej niż 1 tys. wizyt miesięcznie |
| 12 miesięcy | Przychód z reklam albo od sponsora, ruch przekazany do atlasu | Ruch nie rośnie mimo kolejnych fal stron |

## 13. Ryzyka

| Ryzyko | Jak ograniczyć |
|---|---|
| Kara Google za masowe strony | Publikacja falami, unikalna treść na każdej stronie, `noindex` dla stron bez dodatkowej treści |
| Podsumowania AI w Google zabierają kliknięcia | Konkretne liczby z datą, narzędzia (konwerter, wyszukiwarka) zamiast samych tekstów |
| Konkurenci szybko zaktualizują dane do CN 2027 i HS 2028 | Wystartować w styczniu 2027, żeby przed HS 2028 mieć zaindeksowane strony; trwała przewaga to dane i synonimy, nie sama nomenklatura |
| Użytkownik źle sklasyfikuje towar (cło, VAT) | Zastrzeżenie na każdej stronie, link do WIS i ISZTAR, źródło i wersja nomenklatury |

## Źródła

- ISZTAR4, przeglądarka taryfowa: https://ext-isztar4.mf.gov.pl/
- Access2Markets, Nomenklatura Scalona: https://trade.ec.europa.eu/access-to-markets/pl/content/nomenklatura-scalona-0
- KIS, wyszukiwarka WIS: https://www.kis.gov.pl/informacje-podatkowe-i-celne/wiazace-informacje-stawkowe-wyszukiwarka
- celna24.pl, przykładowa strona kodu: https://celna24.pl/customs-tariff/940360
- tariffnumber.com, przykładowa strona kodu: https://www.tariffnumber.com/2026/94036010
- Google, zasady antyspamowe: https://developers.google.com/search/blog/2024/03/core-update-spam-policies
- Ahrefs, wpływ podsumowań AI na kliknięcia: https://ahrefs.com/blog/ai-overviews-reduce-clicks-update/
