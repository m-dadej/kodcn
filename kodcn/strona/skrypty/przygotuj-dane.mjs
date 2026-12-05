// Przygotowuje dane dla strony: kopiuje wyniki z dane/wyjscie/kodcn, pliki do pobrania i fonty,
// a potem uzupełnia rejestr adresów src/dane/slugi.json.
//
// Rejestr adresów: raz nadany adres (slug) nigdy się nie zmienia, nawet gdy zmieni się opis kodu.
// Nowe kody dostają slug z ręcznej listy dane/reczne/slugi_kodcn.csv albo automatycznie z opisu.
// Rejestr trzeba trzymać w repozytorium.
//
// Uruchomienie: npm run dane   (z katalogu kodcn/strona)

import fs from 'node:fs';
import path from 'node:path';

const STRONA = path.resolve(import.meta.dirname, '..');
const DANE = path.resolve(STRONA, '../../dane');
const ZRODLO = path.join(DANE, 'wyjscie/kodcn');
const CEL = path.join(STRONA, 'src/dane');

fs.mkdirSync(CEL, { recursive: true });
for (const plik of ['nomenklatura.json', 'przejscia.json', 'handel.json']) {
  fs.copyFileSync(path.join(ZRODLO, plik), path.join(CEL, plik));
  console.log('skopiowano', plik);
}

const pliki = path.join(STRONA, 'public/pliki');
fs.mkdirSync(pliki, { recursive: true });
for (const plik of fs.readdirSync(path.join(ZRODLO, 'pliki'))) {
  fs.copyFileSync(path.join(ZRODLO, 'pliki', plik), path.join(pliki, plik));
  console.log('skopiowano pliki/' + plik);
}

// Fonty: tylko podzbiory łaciński i łaciński rozszerzony (polskie znaki).
const fonty = path.join(STRONA, 'public/fonty');
fs.mkdirSync(fonty, { recursive: true });
const nm = path.join(STRONA, 'node_modules');
for (const [z, na] of [
  ['@fontsource-variable/inter/files/inter-latin-wght-normal.woff2', 'inter-latin.woff2'],
  ['@fontsource-variable/inter/files/inter-latin-ext-wght-normal.woff2', 'inter-latin-ext.woff2'],
  ['@fontsource/libre-caslon-text/files/libre-caslon-text-latin-400-normal.woff2', 'caslon-latin.woff2'],
  ['@fontsource/libre-caslon-text/files/libre-caslon-text-latin-ext-400-normal.woff2', 'caslon-latin-ext.woff2'],
]) fs.copyFileSync(path.join(nm, z), path.join(fonty, na));
console.log('skopiowano fonty');

// ---------- rejestr adresów ----------
const STOP = new Set(('i w we z ze na do o od po u lub albo oraz nawet a ani dla przez przy jako tym tego ich jego jej ' +
  'sie nie niz ktorych ktore ktory ktora ktorego gdzie indziej niesklasyfikowane niesklasyfikowany wyl itp np ' +
  'rodzaju stosowanych stosowane uzywanych uzywane mm cm g kg ml m').split(' '));

export function slugify(tekst, maxSlow = 5, maxDl = 50) {
  let t = tekst, przed;
  // Nawiasy po spacji to dopowiedzenia, np. „(z wył. …)”; nawias przyklejony do słowa jest częścią nazwy, np. „Poli(tereftalan etylenu)”.
  do { przed = t; t = t.replace(/(^|\s)\([^()]*\)/g, ' '); } while (t !== przed);
  t = t.toLowerCase().replace(/ł/g, 'l').normalize('NFD').replace(/[̀-ͯ]/g, '');
  const slowa = t.split(/[^a-z0-9]+/).filter(s => s && !STOP.has(s) && !/^\d+$/.test(s));
  const wynik = [];
  for (const s of slowa) {
    if (wynik.includes(s)) continue;
    if (wynik.length >= maxSlow || (wynik.join('-') + '-' + s).length > maxDl) break;
    wynik.push(s);
  }
  return wynik.join('-') || 'kod';
}

const nom = JSON.parse(fs.readFileSync(path.join(CEL, 'nomenklatura.json'), 'utf8'));
const plikRejestru = path.join(CEL, 'slugi.json');
const rejestr = fs.existsSync(plikRejestru) ? JSON.parse(fs.readFileSync(plikRejestru, 'utf8')) : {};
const reczne = Object.fromEntries(
  fs.readFileSync(path.join(DANE, 'reczne/slugi_kodcn.csv'), 'utf8').trim().split(/\r?\n/).slice(1)
    .map(w => w.split(';')).map(([k, s]) => [k.trim(), s.trim()]));

const kodyZTrescia = new Set([...nom.kody, ...nom.wygasle].map(k => k.k.slice(0, 2)));
const kandydaci = [
  ...nom.dzialy.filter(d => kodyZTrescia.has(d.k)).map(d => [d.k, d.krotka || d.nazwa, 4]),
  ...nom.pozycje.map(p => [p.k, p.nazwa, 4]),
  ...nom.kody.map(k => [k.k, k.opis, 5]),
  ...nom.wygasle.map(k => [k.k, k.opis, 5]),
];
let nowe = 0;
for (const [k, tekst, maxSlow] of kandydaci) {
  if (rejestr[k]) continue;
  const s = reczne[k] || slugify(tekst, maxSlow);
  if (!/^[a-z0-9]+(-[a-z0-9]+)*$/.test(s)) throw new Error(`zły slug dla ${k}: ${s}`);
  rejestr[k] = s;
  nowe++;
}
const posortowany = Object.fromEntries(Object.entries(rejestr).sort(([a], [b]) => a.localeCompare(b)));
fs.writeFileSync(plikRejestru, JSON.stringify(posortowany, null, 0).replace(/,"/g, ',\n"') + '\n');
console.log(`rejestr adresów: ${Object.keys(rejestr).length} wpisów, nowych ${nowe}`);
