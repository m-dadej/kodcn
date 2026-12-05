// Indeks map witryny: osobna mapa dla każdego typu stron (PLAN.md, punkt 8).
import { KONFIG } from '../config';

const MAPY = ['strony', 'dzialy', 'pozycje', 'kody'] as const;

export function GET() {
  const xml = `<?xml version="1.0" encoding="UTF-8"?>
<sitemapindex xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">
${MAPY.map(m => `<sitemap><loc>${KONFIG.domena}/sitemap-${m}.xml</loc></sitemap>`).join('\n')}
</sitemapindex>
`;
  return new Response(xml, { headers: { 'Content-Type': 'application/xml; charset=utf-8' } });
}
