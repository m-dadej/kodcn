/* kodcn.pl: wyszukiwarka, lista działów i konwerter (prototyp). Wymaga dane.js. */
{
  const K = window.KODCN;
  const $ = (s, r = document) => r.querySelector(s);
  const esc = v => String(v).replace(/[&<>"']/g, ch => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[ch]));
  const fmt = c => c.length === 8 ? `${c.slice(0, 4)} ${c.slice(4, 6)} ${c.slice(6)}` : c.length === 6 ? `${c.slice(0, 4)} ${c.slice(4)}` : c.length === 10 ? `${c.slice(0, 4)} ${c.slice(4, 6)} ${c.slice(6, 8)} ${c.slice(8)}` : c;
  const norm = s => s.toLowerCase().replace(/ł/g, 'l').normalize('NFD').replace(/[̀-ͯ]/g, '');
  const stem = t => t.length >= 7 ? t.slice(0, -2) : t.length >= 5 ? t.slice(0, -1) : t;
  const digits = s => s.replace(/[\s.\-]/g, '');
  const byCode = Object.fromEntries(K.kody.map(k => [k.c, k]));

  /* ---------- wyszukiwarka ---------- */
  const prepared = K.kody.map(k => ({ k, syn: k.s.map(norm), desc: norm(k.d) }));

  function search(q) {
    q = q.trim();
    if (!q) return [];
    const dq = digits(q);
    if (/^\d{2,10}$/.test(dq)) {
      return K.kody.filter(k => k.c.startsWith(dq.slice(0, 8)))
        .sort((a, b) => (a.w ? 1 : 0) - (b.w ? 1 : 0) || a.c.localeCompare(b.c))
        .slice(0, 30).map(k => ({ k, hit: null }));
    }
    const toks = norm(q).split(/[^a-z0-9]+/).filter(t => t.length >= 2).map(stem);
    if (!toks.length) return [];
    const nq = norm(q);
    const out = [];
    for (const p of prepared) {
      if (p.k.w) continue;
      const words = (p.desc + ' ' + p.syn.join(' ')).split(/[^a-z0-9]+/);
      if (!toks.every(t => words.some(w => w.startsWith(t)))) continue;
      let score = 1, hit = null;
      p.syn.forEach((s, i) => {
        const sw = s.split(/[^a-z0-9]+/);
        const n = toks.filter(t => sw.some(w => w.startsWith(t))).length;
        const sc = (s === nq ? 10 : s.startsWith(nq) ? 6 : 0) + n * 2;
        if (sc > score) { score = sc; hit = p.k.s[i]; }
      });
      if (toks.every(t => p.desc.split(/[^a-z0-9]+/).some(w => w.startsWith(t)))) score += 1;
      out.push({ k: p.k, hit, score: score + (p.k.pop ? 0.5 : 0) });
    }
    return out.sort((a, b) => b.score - a.score).slice(0, 10);
  }

  function hl(text, q) {
    const toks = norm(q).split(/[^a-z0-9]+/).filter(t => t.length >= 2).map(stem);
    const n = norm(text);
    const marks = [];
    for (const t of toks) {
      const re = new RegExp('(^|[^a-z0-9])(' + t + ')', 'g');
      let m;
      while ((m = re.exec(n))) marks.push([m.index + m[1].length, m.index + m[1].length + t.length]);
    }
    if (!marks.length) return esc(text);
    marks.sort((a, b) => a[0] - b[0]);
    let html = '', pos = 0;
    for (const [a, b] of marks) {
      if (a < pos) continue;
      html += esc(text.slice(pos, a)) + '<mark>' + esc(text.slice(a, b)) + '</mark>';
      pos = b;
    }
    return html + esc(text.slice(pos));
  }

  function badge(k) {
    if (k.w) return `<span class="b gone">wygasł ${k.w.rok} → ${fmt(k.w.na)}</span>`;
    if (K.mapa2027[k.c]) return '<span class="b chg">zmiana w 2027</span>';
    return '';
  }

  function renderResults(list, q) {
    if (!q.trim()) return '';
    if (!list.length) return `<li class="empty">Nic nie znaleziono dla „${esc(q)}”. Spróbuj krótszego słowa albo pierwszych cyfr kodu, np. 9403.</li>`;
    return list.map(({ k, hit }) => {
      const dz = K.dzialy[+k.c.slice(0, 2)] || '';
      const meta = hit ? `pasuje: ${hl(hit, q)}` : `Dział ${k.c.slice(0, 2)}: ${esc(dz)}`;
      const inner = `<span class="code">${fmt(k.c)}</span><span class="t"><span class="d">${hl(k.d, q)}</span><span class="m">${meta}</span></span>${badge(k)}`;
      return `<li>${k.p ? `<a href="${k.p}">${inner}</a>` : `<div class="row" title="W prototypie ta strona kodu jeszcze nie istnieje">${inner}</div>`}</li>`;
    }).join('');
  }

  function wire(input, list, onRender) {
    let sel = -1;
    const run = () => {
      const q = input.value;
      const r = search(q);
      list.innerHTML = renderResults(r, q);
      sel = -1;
      if (onRender) onRender(r, q);
    };
    input.addEventListener('input', run);
    input.addEventListener('keydown', e => {
      const links = [...list.querySelectorAll('a')];
      if (e.key === 'ArrowDown' || e.key === 'ArrowUp') {
        if (!links.length) return;
        e.preventDefault();
        sel = (sel + (e.key === 'ArrowDown' ? 1 : -1) + links.length) % links.length;
        links.forEach((a, i) => a.classList.toggle('on', i === sel));
      } else if (e.key === 'Enter') {
        const a = links[sel >= 0 ? sel : 0];
        if (a) location.href = a.getAttribute('href');
      }
    });
    run();
    return run;
  }

  // wyszukiwarka na stronie głównej
  const bigIn = $('#q');
  if (bigIn) {
    const cnt = $('#rcount');
    const run = wire(bigIn, $('#res'), (r, q) => {
      $('#rcard').hidden = !q.trim();
      if (cnt) cnt.textContent = r.length ? `${r.length} ${r.length === 1 ? 'kod' : r.length < 5 ? 'kody' : 'kodów'}` : '';
    });
    document.querySelectorAll('.chips button').forEach(b => b.addEventListener('click', () => {
      bigIn.value = b.textContent; run(); bigIn.focus();
    }));
  }

  // wyszukiwarka w nagłówku podstron
  const hsIn = $('#hq');
  if (hsIn) {
    const drop = $('#hdrop');
    wire(hsIn, $('ul', drop), (r, q) => { drop.hidden = !q.trim(); });
    hsIn.addEventListener('keydown', e => { if (e.key === 'Escape') { hsIn.value = ''; drop.hidden = true; } });
    document.addEventListener('click', e => { if (!e.target.closest('.hs')) drop.hidden = true; });
    hsIn.addEventListener('focus', () => { if (hsIn.value.trim()) drop.hidden = false; });
  }

  /* ---------- działy na stronie głównej ---------- */
  const secs = $('#secs');
  if (secs) {
    secs.innerHTML = K.sekcje.map(([rz, name, a, b]) => {
      const rows = [];
      for (let n = a; n <= b; n++) {
        const nn = String(n).padStart(2, '0');
        if (n === 94) rows.push(`<li class="live"><span class="code">${nn}</span><a href="94-meble.html">${esc(K.dzialy[n])}</a></li>`);
        else rows.push(`<li${n === 77 ? ' class="res77"' : ''}><span class="code">${nn}</span><span>${esc(K.dzialy[n])}</span></li>`);
      }
      return `<div class="sec"><h3><span>${rz}</span>${esc(name)}</h3><ul>${rows.join('')}</ul></div>`;
    }).join('');
  }

  // najczęściej sprawdzane
  const pop = $('#pop');
  if (pop) {
    pop.innerHTML = K.kody.filter(k => k.pop).map(k =>
      `<li><span class="code">${k.p ? `<a href="${k.p}">${fmt(k.c)}</a>` : fmt(k.c)}</span><span>${esc(k.s[0] ? k.s[0][0].toUpperCase() + k.s[0].slice(1) : k.d)}<span class="mute">, ${esc(k.d.toLowerCase())}</span></span></li>`).join('');
  }

  /* ---------- konwerter 2026 <-> 2027 ---------- */
  const cin = $('#cin');
  if (cin) {
    const M = K.mapa2027;
    const rev = {};
    for (const [from, tos] of Object.entries(M)) for (const [to, d] of tos) (rev[to] = rev[to] || { d, from: [] }).from.push(from);
    const TYPES = { same: 'bez zmian', chg: 'nowy numer', split: 'podział', merge: 'połączenie', gone: 'kod wygasł wcześniej', err: 'nie ma takiego kodu' };

    function conv(code, dir) {
      const k = byCode[code];
      if (dir === 'fwd') {
        if (k && k.w) return { t: 'gone', to: [[k.w.na, byCode[k.w.na] ? byCode[k.w.na].d : '']], d: `Kod nie obowiązuje od ${k.w.rok}. W 2026 właściwy jest ${fmt(k.w.na)}.` };
        if (M[code]) {
          const tos = M[code];
          if (tos.length > 1) return { t: 'split', to: tos, d: 'Jeden kod 2026 dzieli się na kilka. Wybierz według opisu towaru.' };
          const shared = rev[tos[0][0]].from.length > 1;
          return { t: shared ? 'merge' : 'chg', to: tos, d: shared ? `Łączy się z ${rev[tos[0][0]].from.filter(f => f !== code).map(fmt).join(', ')}.` : 'Ten sam zakres towarów, nowy numer.' };
        }
        if (k) return { t: 'same', to: [[code, k.d]], d: '' };
        return { t: 'err', to: [], d: 'Sprawdź cyfry albo wyszukaj towar po nazwie.' };
      }
      if (rev[code]) {
        const r = rev[code];
        return { t: r.from.length > 1 ? 'merge' : 'chg', to: r.from.map(f => [f, byCode[f] ? byCode[f].d : '']), d: r.from.length > 1 ? 'Powstał z połączenia kilku kodów 2026.' : 'Ten sam zakres towarów, wcześniej inny numer.' };
      }
      for (const [from, tos] of Object.entries(M)) if (tos.length > 1 && tos.some(t => t[0] === code)) return { t: 'split', to: [[from, byCode[from].d]], d: `Wydzielony z ${fmt(from)}, który podzielono na ${tos.length} kody.` };
      if (k && !k.w && !M[code]) return { t: 'same', to: [[code, k.d]], d: '' };
      return { t: 'err', to: [], d: 'Nie ma takiego kodu w przykładowej nomenklaturze 2027.' };
    }

    let last = [];
    function runConv() {
      const dir = $('input[name=dir]:checked').value;
      const lines = cin.value.split(/[\n,;]+/).map(s => s.trim()).filter(Boolean);
      last = lines.map(raw => {
        const c = digits(raw).slice(0, 8);
        return { raw, c, ...conv(/^\d{8}$/.test(c) ? c : '', dir) };
      });
      const [a, b] = dir === 'fwd' ? ['2026', '2027'] : ['2027', '2026'];
      $('#cha').textContent = `Kod ${a}`;
      $('#chb').textContent = `Kod ${b}`;
      const counts = {};
      last.forEach(r => counts[r.t] = (counts[r.t] || 0) + 1);
      $('#sum').innerHTML = last.length
        ? `<span class="tot">${last.length}</span><span>${last.length === 1 ? 'kod' : last.length < 5 ? 'kody' : 'kodów'}:</span>` + Object.keys(TYPES).filter(t => counts[t]).map(t => `<span class="b ${t}">${counts[t]} × ${TYPES[t]}</span>`).join('')
        : '<span class="mute">Wklej kody w polu obok, po jednym w wierszu.</span>';
      $('#cout').innerHTML = last.map(r => `<tr>
        <td data-l="Kod ${a}"><div><span class="code">${/^\d{8}$/.test(r.c) ? fmt(r.c) : esc(r.raw)}</span></div></td>
        <td data-l="Kod ${b}"><div>${r.to.length ? r.to.map(([c]) => `<span class="code">${fmt(c)}</span>`).join('') : '<span class="mute">brak</span>'}</div></td>
        <td data-l="Zmiana"><div><span class="b ${r.t}">${TYPES[r.t]}</span>${M[r.c] || (dir === 'bwd' && r.t !== 'same' && r.t !== 'err') ? ' <span class="note">przykład</span>' : ''}</div></td>
        <td data-l="Opis"><div>${r.to.map(([, d]) => `<span class="od">${esc(d)}</span>`).join('')}${r.d ? `<span class="od"><em>${esc(r.d)}</em></span>` : ''}</div></td></tr>`).join('');
      $('#cok').textContent = '';
    }

    cin.addEventListener('input', runConv);
    document.querySelectorAll('input[name=dir]').forEach(r => r.addEventListener('change', () => {
      if (r.value === 'bwd' && r.checked) cin.value = '8541 43 10\n3923 20 00\n9403 60 10\n3304 99 50';
      if (r.value === 'fwd' && r.checked) cin.value = $('#cin').defaultValue;
      runConv();
    }));
    $('#cex').addEventListener('click', () => { $('#d1').checked = true; cin.value = cin.defaultValue; runConv(); });
    $('#cclr').addEventListener('click', () => { cin.value = ''; runConv(); cin.focus(); });
    $('#ccopy').addEventListener('click', async () => {
      const dir = $('input[name=dir]:checked').value;
      const head = dir === 'fwd' ? 'kod_2026;kod_2027;zmiana;opis' : 'kod_2027;kod_2026;zmiana;opis';
      const rows = last.map(r => [r.c || r.raw, r.to.map(t => t[0]).join(' | '), TYPES[r.t], r.to.map(t => t[1]).join(' | ')].map(v => `"${String(v).replace(/"/g, '""')}"`).join(';'));
      try { await navigator.clipboard.writeText([head, ...rows].join('\n')); $('#cok').textContent = 'Skopiowano. Wklej do Excela.'; }
      catch (e) { $('#cok').textContent = 'Przeglądarka nie pozwoliła skopiować. Zaznacz tabelę ręcznie.'; }
    });
    runConv();
  }
}
