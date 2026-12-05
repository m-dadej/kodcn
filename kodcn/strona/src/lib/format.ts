// Formatowanie liczb, kodów i tekstów. Używane przy budowaniu stron i w skryptach przeglądarki.

export const NBSP = ' ';

/** 94036010 → „9403 60 10”, 940360 → „9403 60”. */
export function fmtKod(c: string): string {
  if (c.length === 8) return `${c.slice(0, 4)} ${c.slice(4, 6)} ${c.slice(6)}`;
  if (c.length === 6) return `${c.slice(0, 4)} ${c.slice(4)}`;
  if (c.length === 10) return `${c.slice(0, 4)} ${c.slice(4, 6)} ${c.slice(6, 8)} ${c.slice(8)}`;
  return c;
}

/** Odmiana: odm(3, ['kod', 'kody', 'kodów']) → „kody”. */
export function odm(n: number, [jeden, kilka, wiele]: [string, string, string]): string {
  if (n === 1) return jeden;
  const d = n % 10, s = n % 100;
  return d >= 2 && d <= 4 && (s < 12 || s > 14) ? kilka : wiele;
}

const nf = (min: number, max: number) => new Intl.NumberFormat('pl-PL', { minimumFractionDigits: min, maximumFractionDigits: max });
const NF0 = nf(0, 0), NF1 = nf(1, 1), NF2 = nf(2, 2), NF3 = nf(3, 3);

export const liczba = (x: number) => NF0.format(x);
export const liczba1 = (x: number) => NF1.format(x);

/** Kwota w złotych w skrócie: „6,4 mld zł”, „107 mln zł”, „850 tys. zł”. */
export function zl(pln: number): string {
  if (pln >= 999.5e6) return `${NF1.format(pln / 1e9)}${NBSP}mld${NBSP}zł`;
  if (pln >= 99.95e6) return `${NF0.format(pln / 1e6)}${NBSP}mln${NBSP}zł`;
  if (pln >= 1e6) return `${NF1.format(pln / 1e6)}${NBSP}mln${NBSP}zł`;
  if (pln >= 999.5e3) return `${NF1.format(pln / 1e6)}${NBSP}mln${NBSP}zł`;
  if (pln >= 1e3) return `${NF0.format(pln / 1e3)}${NBSP}tys.${NBSP}zł`;
  return `${NF0.format(pln)}${NBSP}zł`;
}

/** Udział: „41 %”, „<1 %”. */
export function udzial(x: number): string {
  const p = x * 100;
  return p > 0 && p < 1 ? `<1${NBSP}%` : `${NF0.format(p)}${NBSP}%`;
}

/** Zmiana rok do roku ze znakiem: „+4 %”, „−6 %”. */
export function zmianaRR(teraz: number, wczesniej: number): { tekst: string; klasa: 'up' | 'dn' | '' } {
  const p = Math.round((teraz / wczesniej - 1) * 100);
  if (!isFinite(p)) return { tekst: '', klasa: '' };
  if (p > 999) return { tekst: `ponad 10${NBSP}razy więcej niż rok wcześniej`, klasa: 'up' };
  const tekst = `${p > 0 ? '+' : p < 0 ? '−' : ''}${NF0.format(Math.abs(p))}${NBSP}% r/r`;
  return { tekst, klasa: p > 0 ? 'up' : p < 0 ? 'dn' : '' };
}

/** Cena za kilogram: „15,80 zł/kg”. */
export function zlKg(pln: number, kg: number): string {
  const v = pln / kg;
  const f = v >= 100 ? NF0 : v >= 0.1 ? NF2 : NF3;
  return `${f.format(v)}${NBSP}zł/kg`;
}

/** Masa: „648 tys. t”, „5,2 t”, „30 kg”. */
export function masa(kg: number): string {
  const t = kg / 1000;
  if (t >= 1e6) return `${NF1.format(t / 1e6)}${NBSP}mln${NBSP}t`;
  if (t >= 1e3) return `${NF0.format(t / 1e3)}${NBSP}tys.${NBSP}t`;
  if (t >= 10) return `${NF0.format(t)}${NBSP}t`;
  if (t >= 1) return `${NF1.format(t)}${NBSP}t`;
  return `${NF0.format(kg)}${NBSP}kg`;
}

/** Tekst z nomenklatury do wyświetlenia: znaki ≥ ≤ i wielka litera na początku (ale „o-Ksylen” zostaje). */
export function tekst(s: string): string {
  let t = s.replace(/>=|=>/g, '≥').replace(/<=|=</g, '≤').replace(/(^|\s)ginw\./g, '$1gdzie indziej niewymienione');
  if (/^[a-ząćęłńóśźż][^-]/.test(t)) t = t[0].toUpperCase() + t.slice(1);
  return t;
}

/** Dzieli opis na część główną i dopowiedzenia „(z wył. …)”, „(z wyjątkiem …)”, „(inne niż …)” (z zagnieżdżonymi nawiasami). */
function rozdziel(s: string): { glowny: string; wyl: string[] } {
  let out = '', i = 0;
  const wyl: string[] = [];
  while (i < s.length) {
    if (/^\s?\((z wył\.|z wyjątkiem|inne niż)/.test(s.slice(i, i + 16))) {
      let j = s.indexOf('(', i), glebokosc = 0;
      const od = j;
      for (; j < s.length; j++) {
        if (s[j] === '(') glebokosc++;
        else if (s[j] === ')' && --glebokosc === 0) break;
      }
      wyl.push(s.slice(od, j + 1));
      i = j + 1;
      continue;
    }
    out += s[i++];
  }
  return { glowny: out.replace(/\s+,/g, ',').replace(/\s{2,}/g, ' ').trim(), wyl };
}

/** Usuwa dopowiedzenia „(z wył. …)” i podobne. */
export const bezWylaczen = (s: string) => rozdziel(s).glowny;

/** Opis do tabel: część główna i osobno wyłączenia (skrócone), żeby pokazać je szarym drukiem. */
export function podziel(s: string, maxWyl = 170): { glowny: string; wyl: string } {
  const r = rozdziel(tekst(s));
  let wyl = r.wyl.join(' ');
  if (wyl.length > maxWyl) wyl = wyl.slice(0, wyl.lastIndexOf(' ', maxWyl)).replace(/[,;:\s]+$/, '') + '…)';
  return { glowny: r.glowny, wyl };
}

/** Krótka wersja opisu do list: bez wyłączeń, ucięta na granicy słowa. */
export function krotki(s: string, max = 120): string {
  const t = tekst(bezWylaczen(s));
  if (t.length <= max) return t;
  const ciecie = t.lastIndexOf(' ', max - 1);
  return t.slice(0, ciecie > 40 ? ciecie : max - 1).replace(/[,;:\s]+$/, '') + '…';
}

/** Miesiąc i rok po polsku z daty ISO: „5 grudnia 2026”. */
export function data(iso: string): string {
  return new Date(iso + 'T12:00:00Z').toLocaleDateString('pl-PL', { day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC' });
}
