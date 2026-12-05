// Wyszukiwarka kodów w przeglądarce. Indeks /szukaj.json wczytuje się dopiero przy pierwszym użyciu.
import { fmtKod, bezWylaczen, tekst, odm } from '../lib/format';

interface Indeks {
  v: string;
  d: Record<string, string>;
  p: [k: string, slug: string, nazwa: string][];
  k: [k: string, slug: string, opis: string, syn: string, nowy: 0 | 1, pop: number][];
  w: [k: string, slug: string, opis: string, na: string[]][];
}
export interface Wpis {
  typ: 'd' | 'p' | 'k' | 'w';
  k: string;
  url: string;
  opis: string;
  syn: string[];
  nowy: boolean;
  na: string[];
  pop: number;
  slowa: string[];
  synSlowa: string[][];
  synN: string[];
}

const norm = (s: string) => s.toLowerCase().replace(/ł/g, 'l').normalize('NFD').replace(/[̀-ͯ]/g, '');
const stem = (t: string) => (t.length >= 7 ? t.slice(0, -2) : t.length >= 5 ? t.slice(0, -1) : t);
const slowa = (s: string) => s.split(/[^a-z0-9]+/).filter(Boolean);
const cyfry = (s: string) => s.replace(/[\s.\-]/g, '');
const esc = (v: string) => v.replace(/[&<>"']/g, ch => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch]!));

let obietnica: Promise<{ wpisy: Wpis[]; dzialy: Record<string, string>; po: Map<string, Wpis> }> | null = null;

export function wczytaj() {
  obietnica ??= fetch('/szukaj.json').then(r => {
    if (!r.ok) throw new Error('Nie udało się wczytać indeksu');
    return r.json();
  }).then((x: Indeks) => {
    const wpisy: Wpis[] = [];
    const dodaj = (typ: Wpis['typ'], k: string, slug: string, opis: string, syn: string[], nowy: boolean, na: string[], pop: number) => {
      const synN = syn.map(norm);
      wpisy.push({ typ, k, url: `/${k}-${slug}/`, opis: tekst(opis), syn, nowy, na, pop, slowa: slowa(norm(bezWylaczen(opis))), synSlowa: synN.map(slowa), synN });
    };
    for (const [k, slug, nazwa] of x.p) dodaj('p', k, slug, nazwa, [], false, [], 0);
    for (const [k, slug, opis, syn, nowy, pop] of x.k) dodaj('k', k, slug, opis, syn ? syn.split('|') : [], nowy === 1, [], pop);
    for (const [k, slug, opis, na] of x.w) dodaj('w', k, slug, opis, [], false, na, 0);
    return { wpisy, dzialy: x.d, po: new Map(wpisy.map(w => [w.k, w])) };
  });
  obietnica.catch(() => { obietnica = null; });
  return obietnica;
}

export interface Wynik { w: Wpis; trafienie: string | null; wynik: number }

export function szukaj(wpisy: Wpis[], q: string, limit = 30): { lista: Wynik[]; razem: number } {
  q = q.trim();
  if (!q) return { lista: [], razem: 0 };
  const dq = cyfry(q);
  if (/^\d{2,10}$/.test(dq)) {
    const p = dq.slice(0, 8);
    const rang = (w: Wpis) => (w.typ === 'p' ? 0 : w.typ === 'k' ? 1 : 2);
    const lista = wpisy.filter(w => w.k.startsWith(p) || (w.typ === 'p' && p.startsWith(w.k)))
      .sort((a, b) => rang(a) - rang(b) || a.k.localeCompare(b.k))
      .map(w => ({ w, trafienie: null, wynik: 0 }));
    return { lista: lista.slice(0, limit), razem: lista.length };
  }
  const nq = norm(q);
  const pelne = slowa(nq).filter(t => t.length >= 2);
  const tokeny = pelne.map(stem);
  if (!tokeny.length) return { lista: [], razem: 0 };
  const pasuje = (ws: string[], t: string) => ws.some(w => w.startsWith(t));
  const out: Wynik[] = [];
  for (const w of wpisy) {
    const wSyn = w.synSlowa.flat();
    if (!tokeny.every(t => pasuje(w.slowa, t) || pasuje(wSyn, t))) continue;
    let wynik = 0, trafienie: string | null = null;
    w.synN.forEach((s, i) => {
      const n = tokeny.filter(t => pasuje(w.synSlowa[i], t)).length;
      const cale = pelne.filter(t => w.synSlowa[i].includes(t)).length;
      // całe zapytanie = synonim albo jego początek do granicy słowa („ser” nie podbija „serum”)
      const sc = (s === nq ? 10 : s.startsWith(nq + ' ') ? 6 : s.startsWith(nq) ? 2 : 0) + n * 1.5 + cale;
      if (sc > wynik) { wynik = sc; trafienie = w.syn[i]; }
    });
    if (tokeny.every(t => pasuje(w.slowa, t))) {
      wynik += 1;
      if (w.slowa[0]?.startsWith(tokeny[0])) wynik += 1.5;
      // całe słowo, nie tylko początek: „wino” przed „winogrona”
      wynik += pelne.filter(t => w.slowa.includes(t)).length * 1.5;
      wynik += Math.max(0, 1 - w.slowa.length / 30);
    }
    if (w.typ === 'p') wynik += 0.8;
    if (w.typ === 'w') wynik -= 1.5;
    wynik += w.pop * 0.12;
    out.push({ w, trafienie, wynik });
  }
  out.sort((a, b) => b.wynik - a.wynik || a.w.k.localeCompare(b.w.k));
  return { lista: out.slice(0, limit), razem: out.length };
}

export function podswietl(text: string, q: string): string {
  if (/^\d/.test(cyfry(q))) return esc(text);
  const tokeny = slowa(norm(q)).filter(t => t.length >= 2).map(stem);
  const n = norm(text);
  const zakresy: [number, number][] = [];
  for (const t of tokeny) {
    const re = new RegExp('(^|[^a-z0-9])(' + t + ')', 'g');
    let m;
    while ((m = re.exec(n))) zakresy.push([m.index + m[1].length, m.index + m[1].length + t.length]);
  }
  if (!zakresy.length) return esc(text);
  zakresy.sort((a, b) => a[0] - b[0]);
  let html = '', poz = 0;
  for (const [a, b] of zakresy) {
    if (a < poz) continue;
    html += esc(text.slice(poz, a)) + '<mark>' + esc(text.slice(a, b)) + '</mark>';
    poz = b;
  }
  return html + esc(text.slice(poz));
}

const skrot = (s: string, max = 170) => (s.length <= max ? s : s.slice(0, s.lastIndexOf(' ', max)) + '…');

export function wierszeHTML(lista: Wynik[], q: string, dzialy: Record<string, string>): string {
  if (!q.trim()) return '';
  if (!lista.length) return `<li class="empty">Nic nie znaleziono dla „${esc(q)}”. Spróbuj krótszego słowa albo pierwszych cyfr kodu, np. 9403.</li>`;
  return lista.map(({ w, trafienie }) => {
    const dz = `Dział ${w.k.slice(0, 2)}: ${dzialy[w.k.slice(0, 2)] ?? ''}`;
    const meta = trafienie ? `pasuje: ${podswietl(trafienie, q)}` : w.typ === 'p' ? `Pozycja, 4 cyfry · ${esc(dz)}` : esc(dz);
    const znak = w.typ === 'w' ? `<span class="b gone">do 2026 → ${w.na.map(fmtKod).join(', ')}</span>`
      : w.nowy ? '<span class="b new">nowy 2027</span>'
      : w.typ === 'p' ? '<span class="b hs">pozycja</span>' : '';
    return `<li><a href="${w.url}"><span class="code">${fmtKod(w.k)}</span><span class="t"><span class="d">${podswietl(skrot(w.opis), q)}</span><span class="m">${meta}</span></span>${znak}</a></li>`;
  }).join('');
}

/** Podłącza pole wyszukiwania do listy wyników (strzałki, Enter, Escape). */
export function podlacz(input: HTMLInputElement, lista: HTMLElement, opcje: { limit: number; poWyniku?: (razem: number, q: string) => void }) {
  let zaznaczony = -1;
  let ostatnie = '';
  const uruchom = async () => {
    const q = input.value;
    ostatnie = q;
    if (!q.trim()) { lista.innerHTML = ''; opcje.poWyniku?.(0, q); return; }
    let dane;
    try {
      if (!obietnica) lista.innerHTML = '<li class="empty">Wczytuję listę kodów…</li>';
      dane = await wczytaj();
    } catch {
      lista.innerHTML = '<li class="empty">Nie udało się wczytać listy kodów. Odśwież stronę.</li>';
      return;
    }
    if (q !== ostatnie) return;
    const { lista: wyniki, razem } = szukaj(dane.wpisy, q, opcje.limit);
    lista.innerHTML = wierszeHTML(wyniki, q, dane.dzialy) + (razem > wyniki.length ? `<li class="more">Pokazano ${wyniki.length} z ${razem} ${odm(razem, ['wyniku', 'wyników', 'wyników'])}. Doprecyzuj zapytanie.</li>` : '');
    zaznaczony = -1;
    opcje.poWyniku?.(razem, q);
  };
  input.addEventListener('input', uruchom);
  input.addEventListener('focus', () => { wczytaj().catch(() => {}); }, { once: true });
  input.addEventListener('keydown', e => {
    const linki = [...lista.querySelectorAll('a')];
    if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
      if (!linki.length) return;
      e.preventDefault();
      zaznaczony = (zaznaczony + (e.key === 'ArrowDown' ? 1 : -1) + linki.length) % linki.length;
      linki.forEach((a, i) => a.classList.toggle('on', i === zaznaczony));
      linki[zaznaczony].scrollIntoView({ block: 'nearest' });
    } else if (e.key === 'Enter') {
      const a = linki[zaznaczony >= 0 ? zaznaczony : 0];
      if (a) { e.preventDefault(); location.href = a.href; }
    }
  });
  return uruchom;
}

/** Wyszukiwarka w nagłówku podstron: lista rozwijana pod polem. */
export function podlaczNaglowek() {
  const input = document.getElementById('hq') as HTMLInputElement | null;
  const drop = document.getElementById('hdrop');
  const lista = document.getElementById('hres');
  if (!input || !drop || !lista) return;
  const pokaz = (tak: boolean) => { drop.hidden = !tak; input.setAttribute('aria-expanded', String(tak)); };
  podlacz(input, lista, { limit: 12, poWyniku: (_, q) => pokaz(!!q.trim()) });
  input.addEventListener('keydown', e => { if (e.key === 'Escape') { input.value = ''; pokaz(false); } });
  input.addEventListener('focus', () => { if (input.value.trim()) pokaz(true); });
  document.addEventListener('click', e => { if (!(e.target as Element).closest('.hs')) pokaz(false); });
}
