// Dane strony: wczytanie plików z src/dane (kopiowanych przez `npm run dane`) i indeksy używane przy budowaniu.
// Moduł wczytuje się raz na całe budowanie, więc wszystkie strony korzystają z tych samych obiektów.

import fs from 'node:fs';
import path from 'node:path';
import { KONFIG } from '../config';

const KATALOG = path.resolve(process.cwd(), 'src/dane');
const czytaj = <T,>(plik: string): T => JSON.parse(fs.readFileSync(path.join(KATALOG, plik), 'utf8'));

// ---------- typy plików ----------
interface NomJSON {
  wersja: string; rok: number; migawka: string; zrodla: Record<string, string>;
  sekcje: { nr: string; nazwa: string; krotka: string; dzialy: string[] }[];
  dzialy: { k: string; nazwa: string; krotka: string | null; sekcja: string }[];
  pozycje: { k: string; nazwa: string; zr: string }[];
  podpozycje: { k: string; nazwa: string; zr: string }[];
  kody: { k: string; opis: string; zr: 'gus' | 'rozp'; od: string; ju: string | null; nowy: boolean; poprzednie: string[] | null; od_zmiany: number | null; clo: string; clo_uw: string[] }[];
  wygasle: { k: string; opis: string; od: string; do: string; na: string[]; ju: string | null }[];
  cbam: { sektor: string; zalacznik: { kod: string; zakres: 'objęty' | 'ex' | 'wyłączony'; gazy: string | null; uwaga: string | null }[]; kody: string[]; ex: string[]; wygasle: string[] }[];
  eudr: { towary: { towar: string; wiersze: EudrWierszJSON[] }[] };
  synonimy: Record<string, string[]>;
  jednostki: { skrot: string; nazwa: string }[];
}
interface EudrWierszJSON { kod: string; ex: boolean; od: string; zakres: string; wylaczenia: string[]; kody: string[]; wygasle: string[] }
export interface Strumien { w: number; kg: number | null; wp: number | null; top: [string, number][] }
export interface Handel { e?: Strumien; i?: Strumien }
interface HandelJSON { rok: number; kurs_eur_pln: number; zrodlo: string; aktualizacja_comext: string; pobrano: string; kody: Record<string, Handel> }
type Przejscie = [z: string, rokDo: number, na: string, rokOd: number];

const nom = czytaj<NomJSON>('nomenklatura.json');
const slugi = czytaj<Record<string, string>>('slugi.json');
const handelJSON = czytaj<HandelJSON>('handel.json');
const przejscia = czytaj<Przejscie[]>('przejscia.json');

export const META = {
  wersja: nom.wersja,
  rok: nom.rok,
  migawka: nom.migawka,
  zrodla: nom.zrodla,
  handelRok: handelJSON.rok,
  kurs: handelJSON.kurs_eur_pln,
  comext: handelJSON.aktualizacja_comext,
  handelPobrano: handelJSON.pobrano,
};

/** Adres strony kodu, pozycji albo działu. Slugi pochodzą z rejestru i nigdy się nie zmieniają. */
export function url(k: string): string {
  const s = slugi[k];
  if (!s) throw new Error(`Brak adresu dla ${k}. Uruchom npm run dane.`);
  return `/${k}-${s}/`;
}
export const slug = (k: string) => slugi[k];

// ---------- obiekty ----------
export interface Sekcja { nr: string; nazwa: string; krotka: string; dzialy: Dzial[] }
export interface Dzial { k: string; nazwa: string; krotka: string; sekcja: Sekcja; url: string | null; pozycje: Pozycja[]; liczbaKodow: number }
export interface Pozycja { k: string; nazwa: string; zr: string; url: string; dzial: Dzial; podpozycje: Podpozycja[]; kody: Kod[]; wygasle: Wygasly[] }
export interface Podpozycja { k: string; nazwa: string; zr: string; pozycja: Pozycja; kody: Kod[]; wygasle: Wygasly[] }
interface WspolneKodu { k: string; opis: string; ju: string | null; od: string; url: string; handel?: Handel; pozycja: Pozycja; podpozycja: Podpozycja; synonimy: string[]; cbam?: CbamKodu; eudr?: EudrWiersz }
/** Objęcie kodu mechanizmem CBAM (załącznik I do rozporządzenia (UE) 2023/956). */
/** Wiersz załącznika I do rozporządzenia (UE) 2023/1115 (EUDR), do którego należy kod. */
export interface EudrWiersz { towar: string; kod: string; ex: boolean; od: string; zakres: string; wylaczenia: string[]; kody: Kod[]; wygasle: Wygasly[] }
export interface CbamKodu { sektor: string; gazy: string; ex: string | null }
export interface Kod extends WspolneKodu {
  typ: 'kod'; zr: 'gus' | 'rozp'; nowy: boolean; poprzednie: string[]; odZmiany: number | null;
  /** Stawka konwencyjna z części drugiej CN 2027 (surowy zapis) i przypisy do niej. */
  clo: string; cloUwagi: string[];
}
export interface Wygasly extends WspolneKodu { typ: 'wygasly'; do: string; na: string[] }

export const sekcje: Sekcja[] = [];
export const dzialy = new Map<string, Dzial>();
export const pozycje = new Map<string, Pozycja>();
export const podpozycje = new Map<string, Podpozycja>();
export const kody = new Map<string, Kod>();
export const wygasle = new Map<string, Wygasly>();
export const jednostki = new Map(nom.jednostki.map(j => [j.skrot, j.nazwa]));

for (const s of nom.sekcje) {
  const sekcja: Sekcja = { nr: s.nr, nazwa: s.nazwa, krotka: s.krotka, dzialy: [] };
  sekcje.push(sekcja);
}
const sekcjaPoNr = new Map(sekcje.map(s => [s.nr, s]));
for (const d of nom.dzialy) {
  const sekcja = sekcjaPoNr.get(d.sekcja)!;
  const dzial: Dzial = { k: d.k, nazwa: d.nazwa, krotka: d.krotka ?? d.nazwa, sekcja, url: null, pozycje: [], liczbaKodow: 0 };
  dzialy.set(d.k, dzial);
  sekcja.dzialy.push(dzial);
}
for (const p of nom.pozycje) {
  const dzial = dzialy.get(p.k.slice(0, 2))!;
  const pozycja: Pozycja = { k: p.k, nazwa: p.nazwa, zr: p.zr, url: url(p.k), dzial, podpozycje: [], kody: [], wygasle: [] };
  pozycje.set(p.k, pozycja);
  dzial.pozycje.push(pozycja);
}
for (const p of nom.podpozycje) {
  const pozycja = pozycje.get(p.k.slice(0, 4))!;
  const pp: Podpozycja = { k: p.k, nazwa: p.nazwa, zr: p.zr, pozycja, kody: [], wygasle: [] };
  podpozycje.set(p.k, pp);
  pozycja.podpozycje.push(pp);
}
// Wygasające kody mogą należeć do podpozycji HS6, której w CN 2027 już nie ma.
function podpozycjaDla(k6: string, opis: string): Podpozycja {
  let pp = podpozycje.get(k6);
  if (!pp) {
    const pozycja = pozycje.get(k6.slice(0, 4))!;
    pp = { k: k6, nazwa: opis, zr: 'wygasla', pozycja, kody: [], wygasle: [] };
    podpozycje.set(k6, pp);
    pozycja.podpozycje.push(pp);
    pozycja.podpozycje.sort((a, b) => a.k.localeCompare(b.k));
  }
  return pp;
}

for (const k of nom.kody) {
  const podpozycja = podpozycje.get(k.k.slice(0, 6))!;
  const kod: Kod = {
    typ: 'kod', k: k.k, opis: k.opis, zr: k.zr, od: k.od, ju: k.ju, nowy: k.nowy, poprzednie: k.poprzednie ?? [], odZmiany: k.od_zmiany, clo: k.clo, cloUwagi: k.clo_uw ?? [],
    url: url(k.k), handel: handelJSON.kody[k.k], pozycja: podpozycja.pozycja, podpozycja, synonimy: nom.synonimy[k.k] ?? [],
  };
  kody.set(k.k, kod);
  podpozycja.kody.push(kod);
  podpozycja.pozycja.kody.push(kod);
  podpozycja.pozycja.dzial.liczbaKodow++;
}
for (const w of nom.wygasle) {
  const podpozycja = podpozycjaDla(w.k.slice(0, 6), w.opis);
  const wyg: Wygasly = {
    typ: 'wygasly', k: w.k, opis: w.opis, od: w.od, do: w.do, na: w.na, ju: w.ju,
    url: url(w.k), handel: handelJSON.kody[w.k], pozycja: podpozycja.pozycja, podpozycja, synonimy: [],
  };
  wygasle.set(w.k, wyg);
  podpozycja.wygasle.push(wyg);
  podpozycja.pozycja.wygasle.push(wyg);
}
for (const d of dzialy.values()) if (d.liczbaKodow > 0) d.url = url(d.k);

// ---------- EUDR ----------
/** Towary EUDR z wierszami załącznika I i kodami CN, w kolejności załącznika. */
export const eudr = nom.eudr.towary.map(t => ({
  towar: t.towar,
  wiersze: t.wiersze.map(w => {
    const wiersz: EudrWiersz = { towar: t.towar, kod: w.kod, ex: w.ex, od: w.od, zakres: w.zakres, wylaczenia: w.wylaczenia,
      kody: w.kody.map(k => kody.get(k)!), wygasle: w.wygasle.map(k => wygasle.get(k)!) };
    for (const k of [...wiersz.kody, ...wiersz.wygasle]) k.eudr = wiersz;
    return wiersz;
  }),
}));

// ---------- CBAM ----------
/** Sektory CBAM z wierszami załącznika I i kodami CN, w kolejności załącznika. */
export const cbam = nom.cbam.map(s => ({
  sektor: s.sektor,
  zalacznik: s.zalacznik,
  kody: s.kody.map(k => kody.get(k)!),
  wygasle: s.wygasle.map(k => wygasle.get(k)!),
}));
for (const s of nom.cbam) {
  // Najdłuższy pasujący wiersz załącznika (bez wyłączeń) daje gazy i uwagę „ex”.
  const wiersz = (k: string) => s.zalacznik.filter(z => z.zakres !== 'wyłączony' && k.startsWith(z.kod)).sort((a, b) => b.kod.length - a.kod.length)[0];
  for (const k of [...s.kody, ...s.wygasle]) {
    const w = wiersz(k);
    const obj = kody.get(k) ?? wygasle.get(k)!;
    obj.cbam = { sektor: s.sektor, gazy: w?.gazy ?? '', ex: s.ex.includes(k) ? w?.uwaga ?? '' : null };
  }
}

/** Kod CN 2027 albo kod wygasający z końcem 2026. */
export const dowolnyKod = (k: string): Kod | Wygasly | undefined => kody.get(k) ?? wygasle.get(k);

// ---------- handel ----------
export const sumaHandlu = (h?: Handel) => (h?.e?.w ?? 0) + (h?.i?.w ?? 0);

export function sumaDla(lista: (Kod | Wygasly)[]): { e: number; i: number } {
  let e = 0, i = 0;
  for (const k of lista) { e += k.handel?.e?.w ?? 0; i += k.handel?.i?.w ?? 0; }
  return { e, i };
}

const KRAJE: Record<string, string> = {
  XS: 'Serbia', XK: 'Kosowo', XC: 'Ceuta', XL: 'Melilla', EL: 'Grecja', UK: 'Wielka Brytania',
  HK: 'Hongkong', MO: 'Makau', US: 'USA', AE: 'Zjedn. Emiraty Arabskie', KR: 'Korea Południowa', KP: 'Korea Północna',
  CD: 'Dem. Rep. Konga', CF: 'Rep. Środkowoafrykańska', VA: 'Watykan', PS: 'Palestyna',
};
const DN = new Intl.DisplayNames(['pl'], { type: 'region' });
export function kraj(c: string): string {
  if (KRAJE[c]) return KRAJE[c];
  try { const n = DN.of(c); return n && n !== c ? n : c; } catch { return c; }
}

// ---------- fala publikacji: które strony kodów indeksujemy ----------
const topHandel = [...kody.values()].sort((a, b) => sumaHandlu(b.handel) - sumaHandlu(a.handel)).slice(0, KONFIG.fala.kodyTopHandel);
const indeksowane = new Set<string>([
  ...Object.keys(nom.synonimy),
  ...[...kody.values()].filter(k => k.nowy).map(k => k.k),
  ...wygasle.keys(),
  ...topHandel.map(k => k.k),
]);
export const czyIndeksowac = (k: string) => k.length < 8 || indeksowane.has(k);

// ---------- przejścia między wersjami CN ----------
const poZ = new Map<string, Przejscie[]>();
const poNa = new Map<string, Przejscie[]>();
for (const r of przejscia) {
  if (!poZ.has(r[0])) poZ.set(r[0], []);
  poZ.get(r[0])!.push(r);
  if (!poNa.has(r[2])) poNa.set(r[2], []);
  poNa.get(r[2])!.push(r);
}

/** Do jakich kodów CN 2027 prowadzi dawny kod (przez wszystkie kolejne zmiany). */
function doKodow2027(z: string, odRoku = 0, glebokosc = 0): Set<string> {
  if (kody.has(z)) return new Set([z]);
  if (glebokosc > 40) return new Set();
  const wiersze = (poZ.get(z) ?? []).filter(r => r[1] >= odRoku);
  if (!wiersze.length) return new Set();
  const ostatni = Math.max(...wiersze.map(r => r[1]));
  const wynik = new Set<string>();
  for (const r of wiersze) if (r[1] === ostatni) for (const c of doKodow2027(r[2], r[3], glebokosc + 1)) wynik.add(c);
  return wynik;
}

/** Dane dla konwertera: dawne kody (spoza CN 2027) → [rok wygaśnięcia, kody 2027]; nowe kody 2027 → kody 2026. */
export function daneKonwertera() {
  const naprzod: Record<string, [number, string[]]> = {};
  for (const [z, wiersze] of poZ) {
    if (kody.has(z)) continue;
    const ostatni = Math.max(...wiersze.map(r => r[1]));
    naprzod[z] = [ostatni, [...doKodow2027(z)].sort()];
  }
  const wstecz: Record<string, string[]> = {};
  for (const r of przejscia) if (r[3] === nom.rok) (wstecz[r[2]] ??= []).push(r[0]);
  for (const k in wstecz) wstecz[k] = [...new Set(wstecz[k])].sort();
  return { naprzod, wstecz };
}

export interface Zdarzenie { rok: number; tekst: string; kody?: string[]; nowe?: boolean }

/** Ile kodów powstało z danego kodu w danym roku (łącznie z nim samym, jeśli został). */
const nastepcy = (z: string, rokOd: number) => new Set((poZ.get(z) ?? []).filter(r => r[3] === rokOd).map(r => r[2]));

/** Jak kod powstał: z połączenia, z podziału czy przez zmianę numeru. */
export function pochodzenie(k: Kod): { tekst: string; kody: string[] } | null {
  if (!k.poprzednie.length || !k.odZmiany) return null;
  const p = k.poprzednie;
  if (p.length > 1) return { tekst: `powstał z połączenia ${p.length} kodów`, kody: p };
  const n = nastepcy(p[0], k.odZmiany);
  if (n.has(p[0])) return { tekst: 'wydzielony z kodu, który obowiązuje nadal w węższym zakresie', kody: p };
  if (n.size > 1) return { tekst: `wydzielony z kodu, który podzielono na ${n.size} kody`, kody: p };
  return { tekst: 'zastąpił kod', kody: p };
}

/** Wszystkie przejścia, w których brały udział kody z danej listy dawnych kodów: do strony zmian 2027. */
export function zmiany2027() {
  const grupy = new Map<string, { z: Wygasly; na: Kod[] }>();
  for (const w of wygasle.values()) grupy.set(w.k, { z: w, na: w.na.map(c => kody.get(c)!).filter(Boolean) });
  return [...grupy.values()].sort((a, b) => a.z.k.localeCompare(b.z.k));
}

/** Typ zmiany dla wygasającego kodu: podział, połączenie albo nowy numer. */
export function typZmiany(w: Wygasly): 'split' | 'merge' | 'chg' {
  if (w.na.length > 1) return 'split';
  const z = (poNa.get(w.na[0]) ?? []).filter(r => r[3] === nom.rok).map(r => r[0]);
  return new Set(z).size > 1 ? 'merge' : 'chg';
}

// ---------- podobne kody ----------
export function podobne(k: Kod | Wygasly, n = 6): Kod[] {
  const wynik: Kod[] = [];
  const dodaj = (lista: Kod[]) => { for (const c of lista) if (c.k !== k.k && !wynik.includes(c) && wynik.length < n) wynik.push(c); };
  dodaj(k.podpozycja.kody);
  // dalej najbliższe kody tej samej pozycji, na przemian przed i po
  const lista = k.pozycja.kody;
  let i = lista.findIndex(c => c.k > k.k);
  if (i < 0) i = lista.length;
  for (let d = 0; wynik.length < n && (i - 1 - d >= 0 || i + d < lista.length); d++) {
    if (i + d < lista.length) dodaj([lista[i + d]]);
    if (i - 1 - d >= 0) dodaj([lista[i - 1 - d]]);
  }
  return wynik.sort((a, b) => a.k.localeCompare(b.k));
}

export const synonimy = nom.synonimy;
export const listaJednostek = nom.jednostki;
