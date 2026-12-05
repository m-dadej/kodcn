// Znaczniki schema.org (JSON-LD).
import { KONFIG } from '../config';

export function okruszkiLD(sciezka: { nazwa: string; url?: string }[]) {
  return {
    '@type': 'BreadcrumbList',
    itemListElement: sciezka.map((s, i) => ({
      '@type': 'ListItem', position: i + 1, name: s.nazwa,
      ...(s.url && i < sciezka.length - 1 ? { item: new URL(s.url, KONFIG.domena).href } : {}),
    })),
  };
}

export const graf = (...elementy: object[]) => ({ '@context': 'https://schema.org', '@graph': elementy });
