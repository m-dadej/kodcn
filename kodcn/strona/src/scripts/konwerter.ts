// Konwerter kodów CN 2026 ↔ 2027 w przeglądarce. Korzysta z /szukaj.json (opisy) i /konwerter.json (przejścia).
import { wczytaj as wczytajIndeks, type Wpis } from './szukaj';
import { fmtKod, odm } from '../lib/format';

interface Przejscia { v: string; rok: number; naprzod: Record<string, [number, string[]]>; wstecz: Record<string, string[]> }
type Typ = 'same' | 'chg' | 'split' | 'merge' | 'gone' | 'new' | 'old' | 'err';
interface Wynik { wejscie: string; kod: string; typ: Typ; na: string[]; uwaga: string }

const TYPY: Record<Typ, string> = {
  same: 'bez zmian', chg: 'nowy numer', split: 'podział', merge: 'połączenie',
  gone: 'wygasł wcześniej', new: 'nowy kod 2027', old: 'kod z 2026', err: 'nie ma takiego kodu',
};
const esc = (v: string) => v.replace(/[&<>"']/g, ch => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch]!));
const $ = <T extends Element = HTMLElement>(s: string) => document.querySelector(s) as T;

export async function uruchomKonwerter() {
  const pole = $<HTMLTextAreaElement>('#cin');
  const podsumowanie = $('#sum'), tabela = $('#cout'), komunikat = $('#cok');
  podsumowanie.innerHTML = '<span class="mute">Wczytuję tabelę przejść…</span>';
  let indeks: Awaited<ReturnType<typeof wczytajIndeks>>, P: Przejscia;
  try {
    [indeks, P] = await Promise.all([wczytajIndeks(), fetch('/konwerter.json').then(r => r.json())]);
  } catch {
    podsumowanie.innerHTML = '<span class="mute">Nie udało się wczytać danych. Odśwież stronę.</span>';
    return;
  }
  const po = indeks.po as Map<string, Wpis>;
  const kod27 = (c: string) => { const w = po.get(c); return w && w.typ === 'k' ? w : undefined; };
  const wyg = (c: string) => { const w = po.get(c); return w && w.typ === 'w' ? w : undefined; };
  // ile kodów 2026 przechodzi na dany kod 2027 (do rozpoznania połączeń)
  const zIlu = (na: string) => P.wstecz[na]?.length ?? 0;

  function naprzod(c: string): Omit<Wynik, 'wejscie' | 'kod'> {
    const w = wyg(c);
    if (w) {
      const typ: Typ = w.na.length > 1 ? 'split' : zIlu(w.na[0]) > 1 ? 'merge' : 'chg';
      const uwaga = typ === 'split' ? 'Wybierz nowy kod według opisu towaru.' : typ === 'merge' ? `Łączy się z ${P.wstecz[w.na[0]].filter(x => x !== c).map(fmtKod).join(', ')}.` : 'Ten sam zakres towarów, nowy numer.';
      return { typ, na: w.na, uwaga: `Obowiązuje do 31.12.2026. ${uwaga}` };
    }
    const k = kod27(c);
    if (k) return k.nowy
      ? { typ: 'new', na: [c], uwaga: `To nowy kod, obowiązuje od 2027. W 2026: ${(P.wstecz[c] ?? []).map(fmtKod).join(', ')}.` }
      : { typ: 'same', na: [c], uwaga: '' };
    const h = P.naprzod[c];
    if (h) return h[1].length
      ? { typ: 'gone', na: h[1], uwaga: `Kod wygasł z końcem ${h[0]}. ${h[1].length > 1 ? 'Wybierz kod według opisu towaru.' : ''}` }
      : { typ: 'gone', na: [], uwaga: `Kod wygasł z końcem ${h[0]} bez następcy w CN 2027.` };
    return { typ: 'err', na: [], uwaga: 'Sprawdź cyfry albo wyszukaj towar po nazwie.' };
  }

  function wstecz(c: string): Omit<Wynik, 'wejscie' | 'kod'> {
    const k = kod27(c);
    if (k && k.nowy) {
      const z = P.wstecz[c] ?? [];
      const typ: Typ = z.length > 1 ? 'merge' : z.length && (wyg(z[0])?.na.length ?? 0) > 1 ? 'split' : 'chg';
      const uwaga = typ === 'merge' ? 'Powstał z kilku kodów 2026.' : typ === 'split' ? `Wydzielony z ${fmtKod(z[0])}, który podzielono na ${wyg(z[0])!.na.length} kody.` : 'Ten sam zakres towarów, wcześniej inny numer.';
      return { typ, na: z, uwaga };
    }
    if (k) return { typ: 'same', na: [c], uwaga: '' };
    if (wyg(c)) return { typ: 'old', na: [c], uwaga: 'To kod z 2026, który wygasa. Przełącz kierunek na 2026 → 2027.' };
    if (P.naprzod[c]) return { typ: 'gone', na: [], uwaga: `Kod wygasł już z końcem ${P.naprzod[c][0]}.` };
    return { typ: 'err', na: [], uwaga: 'Nie ma takiego kodu w CN 2027.' };
  }

  let ostatnie: Wynik[] = [];
  const kierunek = () => $<HTMLInputElement>('input[name=dir]:checked').value as 'fwd' | 'bwd';

  function przelicz() {
    const kier = kierunek();
    const wiersze = pole.value.split(/[\n,;]+/).map(s => s.trim()).filter(Boolean);
    ostatnie = wiersze.map(wejscie => {
      const cyfry = wejscie.replace(/[\s.\-]/g, '');
      if (!/^\d+$/.test(cyfry) || (cyfry.length !== 8 && cyfry.length !== 10)) return { wejscie, kod: '', typ: 'err', na: [], uwaga: 'Kod CN ma 8 cyfr (TARIC: 10).' };
      const kod = cyfry.slice(0, 8);
      const w = kier === 'fwd' ? naprzod(kod) : wstecz(kod);
      return { wejscie, kod, ...w, uwaga: (cyfry.length === 10 ? 'Kod TARIC: sprawdzono pierwsze 8 cyfr. ' : '') + w.uwaga };
    });
    const [a, b] = kier === 'fwd' ? ['2026', '2027'] : ['2027', '2026'];
    $('#cha').textContent = `Kod ${a}`;
    $('#chb').textContent = `Kod ${b}`;
    const ile: Partial<Record<Typ, number>> = {};
    ostatnie.forEach(r => (ile[r.typ] = (ile[r.typ] ?? 0) + 1));
    const n = ostatnie.length;
    podsumowanie.innerHTML = n
      ? `<span class="tot">${n}</span><span>${odm(n, ['kod', 'kody', 'kodów'])}:</span>` + (Object.keys(TYPY) as Typ[]).filter(t => ile[t]).map(t => `<span class="b ${t === 'new' || t === 'old' ? 'chg' : t}">${ile[t]} × ${TYPY[t]}</span>`).join('')
      : '<span class="mute">Wklej kody w polu obok, po jednym w wierszu.</span>';
    const link = (c: string) => { const w = po.get(c); return w ? `<a class="code" href="${w.url}">${fmtKod(c)}</a>` : `<span class="code">${fmtKod(c)}</span>`; };
    const opis = (c: string, z: string[]) => { const w = po.get(c); return w ? `<span class="od">${z.length > 1 ? `<b>${fmtKod(c)}:</b> ` : ''}${esc(w.opis.length > 160 ? w.opis.slice(0, w.opis.lastIndexOf(' ', 160)) + '…' : w.opis)}</span>` : ''; };
    tabela.innerHTML = ostatnie.map(r => `<tr>
      <td data-l="Kod ${a}"><div>${r.kod ? link(r.kod) : esc(r.wejscie)}</div></td>
      <td data-l="Kod ${b}"><div>${r.na.length ? r.na.map(link).join('') : '<span class="mute">brak</span>'}</div></td>
      <td data-l="Zmiana"><div><span class="b ${r.typ === 'new' || r.typ === 'old' ? 'chg' : r.typ}">${TYPY[r.typ]}</span></div></td>
      <td data-l="Opis"><div>${r.typ === 'same' ? '' : r.na.map(c => opis(c, r.na)).join('')}${r.uwaga ? `<span class="od"><em>${esc(r.uwaga)}</em></span>` : ''}</div></td></tr>`).join('');
    komunikat.textContent = '';
  }

  pole.addEventListener('input', przelicz);
  document.querySelectorAll<HTMLInputElement>('input[name=dir]').forEach(r => r.addEventListener('change', () => {
    if (r.checked) pole.value = r.value === 'bwd' ? '8507 60 10\n8507 60 90\n7602 00 20\n9403 60 10' : pole.defaultValue;
    przelicz();
  }));
  $('#cex').addEventListener('click', () => { $<HTMLInputElement>('#d1').checked = true; pole.value = pole.defaultValue; przelicz(); });
  $('#cclr').addEventListener('click', () => { pole.value = ''; przelicz(); pole.focus(); });
  $('#ccopy').addEventListener('click', async () => {
    const kier = kierunek();
    const naglowek = kier === 'fwd' ? 'kod_2026;kod_2027;zmiana;uwagi' : 'kod_2027;kod_2026;zmiana;uwagi';
    const wiersze = ostatnie.map(r => [r.kod || r.wejscie, r.na.join(' | '), TYPY[r.typ], r.uwaga.trim()].map(v => `"${String(v).replace(/"/g, '""')}"`).join(';'));
    try {
      await navigator.clipboard.writeText([naglowek, ...wiersze].join('\n'));
      komunikat.textContent = 'Skopiowano. Wklej do Excela.';
    } catch {
      komunikat.textContent = 'Przeglądarka nie pozwoliła skopiować. Zaznacz tabelę ręcznie.';
    }
  });
  przelicz();
}
