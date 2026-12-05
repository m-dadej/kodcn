# atlashandlu.pl: plan projektu

*Część całości opisanej w [../PLAN.md](../PLAN.md). Dane z [../dane/](../dane/PLAN.md).*

---

## 1. Cel i rola

- **Co budujemy:** portal z danymi o handlu międzynarodowym Polski, czyli coś jak OEC, tylko skupione na Polsce, a dzięki temu bardziej szczegółowe (CN8, dane miesięczne), po polsku i w złotówkach.
- **Rola w całości:** główne źródło przychodu (Pro, Instytucja, raporty). Ruch przychodzi głównie z kodcn.pl, LinkedIn, podsumowań miesięcznych i rozmów, a mniej z Google.
- **Start:** luty–marzec 2027.
- **Bez reklam**, żeby nie psuć wizerunku w rozmowach z bankami i instytucjami.

## 2. Wyróżniki (dlaczego ktoś wybierze nas, a nie OEC, GUS albo trade.gov.pl)

| Konkurent | Co daje | Czego nie daje, a my damy |
|---|---|---|
| OEC | Wizualizacje wszystkich krajów; Pro za 299 $ miesięcznie | Polska to jeden z ponad 200 krajów, wszystko po angielsku, płatne funkcje za drogie dla polskich firm |
| GUS, Eurostat Comext | Surowe dane i tabele | Wygoda, analityka, alerty, polski kontekst |
| trade.gov.pl (Export Intelligence) | Darmowe raporty branżowe w PDF, ok. raz w roku | Poziom pojedynczych kodów, interaktywność, dane miesięczne |

**Czego nie da się łatwo skopiować** (główna przewaga):
1. **Archiwum kolejnych wersji danych**, zbierane w `dane/` od grudnia 2026.
2. **Spójne szeregi CN** mimo corocznych zmian nomenklatury, w tym **HS 2028 od 1 stycznia 2028**.
3. **Ceny jednostkowe (EUR/kg)** po oczyszczeniu z błędnych wpisów.
4. **Ręcznie dopisane synonimy kodów CN** (wspólne z kodcn.pl).
5. W dłuższym terminie **własna ekspertyza** (analizy, raporty).

## 3. Odbiorcy

| Grupa | Rola | Czy zapłaci |
|---|---|---|
| Analitycy i ekonomiści (banki, ubezpieczyciele, firmy doradcze, think-tanki) | **Główni płacący** | Tak, bo płacą za zaoszczędzony czas |
| Działy eksportu średnich firm | Płacący | Czasem |
| Stowarzyszenia branżowe, media | Raporty, licencje, linki | Raporty na zamówienie |
| Studenci, naukowcy | Ruch, cytowania | Ze zniżką |

## 4. Produkt: plany

| Za darmo | Pro (49–99 zł miesięcznie) | Instytucja (299–499 zł miesięcznie albo licencja roczna) |
|---|---|---|
| Strony produktów i krajów | Dane miesięczne CN8 zaraz po publikacji | Wszystko z Pro |
| Dane roczne, wykresy, główne liczby | Kreator zestawień (kody × kraje × okresy) | API |
| „Najciekawsze zmiany miesiąca” | Pobieranie do Excela i CSV | Masowe pobieranie i archiwum wersji |
| | Alerty (nowe dane, duże zmiany) | Kilka kont |
| | Ceny jednostkowe, dynamika, sezonowość | |

- **Zniżka 50% dla studentów i naukowców**, jak w OEC.
- **Raporty branżowe na zamówienie** (1–3 tys. zł za raport) od samego początku, jako najszybsze źródło przychodu.
- Wyszukiwarka i konwerter kodów CN są w kodcn.pl.

## 5. Struktura adresów

Oparta na kodzie, nigdy niezmieniana:

```
atlashandlu.pl/produkty/94-meble/                           dział
atlashandlu.pl/produkty/9403-meble-pozostale/               pozycja (HS4)
atlashandlu.pl/produkty/94036010-meble-drewniane-jadalnia/  kod CN8 (tylko powyżej progu)
atlashandlu.pl/kraje/niemcy/                                handel Polska–Niemcy
atlashandlu.pl/produkty/9403-meble-pozostale/niemcy/        produkt × kraj (tylko powyżej progu)
atlashandlu.pl/dane/2026-10/                                miesięczne podsumowanie
atlashandlu.pl/analizy/...                                  artykuły
```

`/produkty/` zamiast `/kody-cn/`, bo te strony odpowiadają na pytania o handel („eksport mebli do Niemiec”), a nie o sam kod. Pytania o kod obsługuje kodcn.pl.

## 6. Szablon strony produktu

1. Odpowiedź w pierwszym zdaniu: ile Polska eksportuje i importuje, dokąd i skąd.
2. 2–3 zdania z liczbami generowane z danych.
3. Wykres i tabela HTML.
4. Główne kraje, udziały w rynku, cena za kg, Polska na tle UE.
5. Link do kodcn.pl po opis kodu, cło i synonimy, zamiast powtarzać je tutaj.
6. Linki do podobnych produktów i krajów.
7. Źródło, okres danych, data aktualizacji.

## 7. SEO

**Popyt:** frazy o handlu („eksport mebli” i warianty) mają poniżej 100 wyszukiwań miesięcznie każda. Google jest tu dodatkiem, a nie głównym źródłem ruchu.

**Zasady:**
- **Indeksować tylko strony z wystarczającą ilością danych.** Resztę oznaczyć `noindex`.
- **Strony produkt × kraj tylko powyżej progu,** np. 1 mln EUR obrotu rocznie.
- **Publikować falami** i sprawdzać indeksowanie w Search Console.
- **Znaczniki schema.org:** `Dataset`, `BreadcrumbList`, `Article`.
- **Osobne mapy witryny dla każdego typu stron,** `lastmod` tylko przy realnej zmianie danych.
- **Google Search Console i Bing Webmaster Tools od pierwszego dnia.**

**Linki z zewnątrz:**
- miesięczne podsumowanie dla dziennikarzy i na LinkedIn,
- przycisk „osadź wykres” z linkiem zwrotnym,
- dane roczne w CSV,
- linki z każdej strony kodu w kodcn.pl.

## 8. Technologia

- Astro, strona statyczna na Cloudflare Pages. Cała treść i tabele w zwykłym HTML, interaktywne wykresy doładowywane później.
- Dane z plików przygotowanych w `dane/`.
- Pro: lekki backend (konta, płatności, alerty e-mail, API).

## 9. Przychody

| Źródło | Realnie miesięcznie |
|---|---|
| Pro | 10–20 kont × 49–99 zł |
| Instytucja | 2–3 licencje × 299–499 zł |
| Raporty | 1–2 na kwartał × 1–3 tys. zł |

Pierwsze pieniądze najszybciej dadzą raporty.

## 10. Harmonogram

### Grudzień 2026
- [ ] Kupić domenę atlashandlu.pl (opcjonalnie atlashandlu.eu).

### Faza 1: luty–marzec 2027 (start)
- [ ] Strony krajów i produktów HS4, dane roczne.
- [ ] Search Console, Bing Webmaster Tools, mapy witryny.
- [ ] Pierwsze miesięczne podsumowanie i profil na LinkedIn.
- [ ] Lista oczekujących na Pro (zapis e-mail na stronie).

### Faza 2: marzec–kwiecień 2027 (sprawdzenie popytu)
- [ ] 10 rozmów z potencjalnymi płacącymi (analitycy, działy eksportu, stowarzyszenia).
- [ ] Pierwsza oferta raportu na zamówienie.

### Faza 3: maj–lipiec 2027 (Pro)
- [ ] Dane miesięczne CN8, kreator zestawień, pobieranie do Excela.
- [ ] Alerty e-mail.
- [ ] Konta i płatności.

### Faza 4: druga połowa 2027
- [ ] Plan Instytucja (API, masowe pobieranie).
- [ ] Ceny jednostkowe i spójne szeregi CN (z `dane/`).
- [ ] Udziały w rynkach spoza UE i konkurenci na nich (BACI po potwierdzeniu licencji z CEPII albo dane US Census i HMRC).
- [ ] Alerty i podsumowania oparte na wykrywaniu nietypowych zmian.

### Później (w dłuższym horyzoncie)
- Prognozy i bieżące szacunki (gdy archiwum wersji urośnie).
- „Gdzie jeszcze eksportować” (model grawitacyjny i rekomendacje).
- Produkty pokrewne (product space), przy okazji jako linkowanie wewnętrzne.
- Rozbieżności z danymi partnerów.
- Ścieżka CN → PKD → firmy z KRS.
- Wersja angielska. Zostać przy nazwie „Atlas Handlu”: pod nazwą „Trade Atlas” prawdopodobnie działa już zagraniczny serwis z danymi handlowymi (do sprawdzenia).
- Wariant dla inwestorów: dane handlowe jako wczesny sygnał wyników spółek z GPW.

## 11. Mierniki i punkty decyzyjne

| Kiedy | Sprawdzić | Sygnał ostrzegawczy |
|---|---|---|
| 3 miesiące od startu | Zaindeksowane strony, ruch z kodcn.pl | Prawie nikt nie przechodzi z kodcn.pl |
| 6 miesięcy | Zapisy na listę Pro, wyniki rozmów | Nikt nie chce płacić |
| 12 miesięcy | Przychód miesięczny | Poniżej 300 zł łącznie z kodcn.pl: przestawić się na raporty i B2B albo na wariant dla inwestorów |

## 12. Ryzyka

| Ryzyko | Jak ograniczyć |
|---|---|
| Mała skłonność do płacenia | Celować w analityków i instytucje, rozmowy przed budową Pro |
| Mało ruchu z Google | Ruch z kodcn.pl, LinkedIn, podsumowania miesięczne, rozmowy |
| Kara Google za masowe strony | Próg danych, `noindex`, publikacja falami, unikalna treść na każdej stronie |
| Podsumowania AI w Google zabierają kliknięcia | Świeże dane miesięczne, konkretne liczby z datą, narzędzia zamiast samych tekstów |

## 13. Wnioski z badań (grudzień 2026)

- **Konkurencja:** nie znaleziono prywatnego polskojęzycznego narzędzia tego typu. Najbliższe są OEC (Free, Pro za 299 $, Premium za 1999 $; ok. 625–810 tys. wizyt miesięcznie według Semrush) oraz darmowe raporty PDF z trade.gov.pl.
- **Popyt w Google (Ahrefs, Polska):**
  - „eksport mebli” i warianty: wszystkie poniżej 100 wyszukiwań miesięcznie,
  - „import z chin”: intencja zakupowa, a nie statystyczna,
  - „poland exports” (USA): poniżej 100.
- **Wzory z zagranicy:** OEC (podział płatnych funkcji), North Data (Premium od 49 €, mały zespół).
- Frazy do sprawdzenia w Planerze słów kluczowych są w folderze `../badania/` (grupy A–D i F).

## Źródła

- OEC, plany: https://oec.world/en/plans
- Semrush, ruch oec.world: https://tr.semrush.com/website/oec.world/overview
- Export Intelligence (MRiT): https://www.gov.pl/web/popcwsparcie/export-intelligence
- North Data: https://northdata.com/_agb
- Google, zasady antyspamowe: https://developers.google.com/search/blog/2024/03/core-update-spam-policies
- Ahrefs, wpływ podsumowań AI na kliknięcia: https://ahrefs.com/blog/ai-overviews-reduce-clicks-update/
