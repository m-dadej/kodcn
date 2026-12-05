# kodcn.pl: strona

Statyczna strona w Astro. Dane pochodzą z potoku R w `../../dane/` (patrz `../../dane/PLAN.md`).

## Uruchomienie

```
npm install
npm run dane      # kopiuje dane z dane/wyjscie/kodcn, pliki do pobrania i fonty; uzupełnia rejestr adresów
npm run build     # buduje dist/ (ok. 11 tys. stron, ok. 45 s)
npm run sprawdz   # kontrola: tytuły, adresy kanoniczne, martwe linki, noindex, mapy witryny
npm run preview   # podgląd na http://localhost:4321
```

## Aktualizacja danych

1. W katalogu głównym repozytorium uruchom skrypty R:
   - `Rscript dane/skrypty/00_pobierz_nomenklature.R` (nowa migawka źródeł),
   - `Rscript dane/skrypty/01_nomenklatura.R`,
   - `Rscript dane/skrypty/02_handel_roczny.R 2025` (rok danych o handlu).
2. Tutaj: `npm run dane`, `npm run build`, `npm run sprawdz`.

Gdy GUS opublikuje opisową wersję CN 2027, zmień nazwę pliku w `00_pobierz_nomenklature.R` i `01_nomenklatura.R`; robocze tłumaczenia 35 nowych kodów zastąpi tekst urzędowy.

## Adresy stron

- Dział: `/94-meble/`, pozycja: `/9403-meble-pozostale/`, kod: `/94036010-meble-drewniane-jadalnia/`.
- **Adresy się nie zmieniają.** `src/dane/slugi.json` to rejestr: raz nadany slug zostaje na zawsze, nawet gdy zmieni się opis kodu. Trzymaj ten plik w repozytorium i nie usuwaj z niego wpisów.
- Nowe kody dostają slug z `dane/reczne/slugi_kodcn.csv` (jeśli jest tam wpis) albo automatycznie z opisu.
- Kody wygasające z końcem 2026 mają strony pod tym samym adresem, z informacją, na jakie kody przechodzą.

## Ustawienia (`src/config.ts`)

- `fala.kodyTopHandel`: ile kodów CN8 o największych obrotach indeksować w pierwszej fali. Zawsze indeksowane są: strony stałe, działy, pozycje HS4, kody z synonimami, kody nowe i wygasające. Pozostałe strony kodów mają `noindex` i nie trafiają do mapy witryny. Teraz: 1912 stron w mapach, 9251 z noindex.
- `atlas.wlaczony`: link „Pełne dane w Atlasie Handlu” w ramce z danymi (wyłączony, dopóki atlas nie działa).
- `sponsor`, `reklamy`: miejsca w kolumnie bocznej (wyłączone).

## Treści pisane ręcznie

- Synonimy: `dane/reczne/synonimy.csv`.
- Poprawki literówek w tekstach GUS: `dane/reczne/poprawki_opisow.csv`.
- Typowe pytania przy kodach: `src/lib/pytania-kodow.ts`.
- Strony pytań: `src/pages/pytania/`.

## Wdrożenie na Cloudflare Pages

1. Załóż repozytorium git dla całego katalogu `handel_strona` i wypchnij je na GitHub.
2. W Cloudflare Pages: nowy projekt z repozytorium, katalog główny `kodcn/strona`, polecenie budowania `npm run build`, katalog wyjściowy `dist`, zmienna `NODE_VERSION=22` lub nowsza.
3. Podłącz domenę kodcn.pl (najpierw trzeba ją kupić).
4. Dodaj domenę w Google Search Console i Bing Webmaster Tools, zgłoś `https://kodcn.pl/sitemap-index.xml`.

Limity Cloudflare Pages: do 20 000 plików na wdrożenie (teraz ok. 11 200) i 25 MiB na plik. `public/_headers` ustawia cache dla fontów, skryptów i plików JSON.

## Struktura

```
src/config.ts               ustawienia
src/lib/dane.ts             wczytanie danych i indeksy (działy, pozycje, kody, przejścia, handel)
src/lib/format.ts           formatowanie kodów, kwot, opisów (wspólne z przeglądarką)
src/pages/[strona].astro    działy, pozycje, kody CN8 i kody wygasające
src/pages/szukaj.json.ts    indeks wyszukiwarki (wczytywany przy pierwszym użyciu)
src/pages/konwerter.json.ts tabela przejść dla konwertera
src/scripts/                wyszukiwarka i konwerter w przeglądarce
skrypty/                    przygotowanie danych i kontrola po budowaniu
```
