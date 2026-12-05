// Indeks wyszukiwarki: działy, pozycje HS4, kody CN 2027 (z synonimami) i kody wygasające z końcem 2026.
import { META, dzialy, pozycje, kody, wygasle, slug, sumaHandlu } from '../lib/dane';

// Popularność 0–9 według obrotów (eksport + import w EUR, skala logarytmiczna): podbija ważne kody w wynikach.
const popularnosc = (eur: number) => (eur > 0 ? Math.max(0, Math.min(9, Math.round(Math.log10(eur) - 2))) : 0);
// Opis w indeksie skracamy: wyniki i tak pokazują początek, a plik ma się szybko wczytać.
const skroc = (s: string, max = 200) => (s.length <= max ? s : s.slice(0, s.lastIndexOf(' ', max)) + ' …');

export function GET() {
  const dane = {
    v: META.migawka,
    d: Object.fromEntries([...dzialy.values()].map(d => [d.k, d.krotka])),
    p: [...pozycje.values()].map(p => [p.k, slug(p.k), skroc(p.nazwa)]),
    k: [...kody.values()].map(k => [k.k, slug(k.k), skroc(k.opis), k.synonimy.join('|'), k.nowy ? 1 : 0, popularnosc(sumaHandlu(k.handel))]),
    w: [...wygasle.values()].map(w => [w.k, slug(w.k), skroc(w.opis), w.na]),
  };
  return new Response(JSON.stringify(dane), { headers: { 'Content-Type': 'application/json; charset=utf-8' } });
}
