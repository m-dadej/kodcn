// Mapy witryny według typu stron. Trafiają tu tylko strony indeksowane w bieżącej fali (bez noindex).
// lastmod pomijamy, dopóki nie śledzimy realnych zmian treści poszczególnych stron.
import { KONFIG } from '../config';
import { dzialy, pozycje, kody, wygasle, czyIndeksowac } from '../lib/dane';
import { STRONY_STALE } from '../lib/strony';

export function getStaticPaths() {
  return ['strony', 'dzialy', 'pozycje', 'kody'].map(typ => ({ params: { typ } }));
}

export function GET({ params }: { params: { typ: string } }) {
  let adresy: string[] = [];
  if (params.typ === 'strony') adresy = STRONY_STALE;
  if (params.typ === 'dzialy') adresy = [...dzialy.values()].flatMap(d => (d.url ? [d.url] : []));
  if (params.typ === 'pozycje') adresy = [...pozycje.values()].map(p => p.url);
  if (params.typ === 'kody') adresy = [...kody.values(), ...wygasle.values()].filter(k => czyIndeksowac(k.k)).map(k => k.url);
  const xml = `<?xml version="1.0" encoding="UTF-8"?>
<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${adresy.map(u => `<url><loc>${KONFIG.domena}${u}</loc></url>`).join('\n')}
</urlset>
`;
  return new Response(xml, { headers: { 'Content-Type': 'application/xml; charset=utf-8' } });
}
