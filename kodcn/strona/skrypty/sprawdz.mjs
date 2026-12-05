// Kontrola po zbudowaniu (npm run build && npm run sprawdz):
// liczba stron, tytuły, adresy kanoniczne, h1, wewnętrzne linki, noindex i zgodność map witryny.
import fs from 'node:fs';
import path from 'node:path';

const DIST = path.resolve(import.meta.dirname, '../dist');
const wszystkie = [];
const chodz = d => { for (const e of fs.readdirSync(d, { withFileTypes: true })) e.isDirectory() ? chodz(path.join(d, e.name)) : wszystkie.push(path.join(d, e.name)); };
chodz(DIST);
const adres = f => '/' + path.relative(DIST, f).split(path.sep).join('/').replace(/index\.html$/, '');
const html = wszystkie.filter(f => f.endsWith('.html'));
const istnieje = new Set(wszystkie.map(adres));

const bledy = [];
let noindex = 0, linki = 0;
const zNoindex = new Set();
for (const f of html) {
  const a = adres(f);
  const s = fs.readFileSync(f, 'utf8');
  if (!/<title>[^<]{10,}<\/title>/.test(s)) bledy.push(`${a}: brak tytułu`);
  if (a !== '/404.html' && !s.includes(`<link rel="canonical" href="https://kodcn.pl${a}">`)) bledy.push(`${a}: zły adres kanoniczny`);
  if ((s.match(/<h1[ >]/g) ?? []).length !== 1) bledy.push(`${a}: liczba h1 ≠ 1`);
  if (s.includes('name="robots" content="noindex')) { noindex++; zNoindex.add(a); }
  for (const m of s.matchAll(/href="(\/[^"#?]*)/g)) {
    linki++;
    const u = m[1];
    if (!istnieje.has(u) && !istnieje.has(u + 'index.html')) bledy.push(`${a}: martwy link ${u}`);
  }
  if (/undefined|NaN|\[object Object\]/.test(s.replace(/<script[\s\S]*?<\/script>/g, ''))) bledy.push(`${a}: undefined/NaN w treści`);
}

const wMapach = new Set();
for (const f of wszystkie.filter(f => /sitemap-(?!index).*\.xml$/.test(f)))
  for (const m of fs.readFileSync(f, 'utf8').matchAll(/<loc>https:\/\/kodcn\.pl([^<]+)<\/loc>/g)) wMapach.add(m[1]);
for (const u of wMapach) {
  if (!istnieje.has(u)) bledy.push(`mapa witryny: nie ma strony ${u}`);
  if (zNoindex.has(u)) bledy.push(`mapa witryny: strona z noindex ${u}`);
}

console.log(`plików: ${wszystkie.length}, stron HTML: ${html.length}, linków wewnętrznych: ${linki}`);
console.log(`noindex: ${noindex}, w mapach witryny: ${wMapach.size}`);
if (wszystkie.length > 20000) bledy.push(`plików ${wszystkie.length}: Cloudflare Pages przyjmie najwyżej 20 000`);
if (bledy.length) {
  console.log(`BŁĘDY (${bledy.length}):`);
  for (const b of [...new Set(bledy)].slice(0, 40)) console.log('  ' + b);
  process.exit(1);
}
console.log('OK');
