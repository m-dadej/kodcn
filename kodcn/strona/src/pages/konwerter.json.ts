// Dane konwertera: dawne kody → kody CN 2027 (przez wszystkie kolejne zmiany) oraz nowe kody 2027 → kody 2026.
import { META, daneKonwertera } from '../lib/dane';

export function GET() {
  const { naprzod, wstecz } = daneKonwertera();
  return new Response(JSON.stringify({ v: META.migawka, rok: META.rok, naprzod, wstecz }), { headers: { 'Content-Type': 'application/json; charset=utf-8' } });
}
