// Prova a secco di una missione: niente volo vero, solo rotte, tempi e inneschi con giocatori finti di bravura diversa.
// Dice se la storia sta in piedi (tutto scatta, la radio non si accavalla, si vince e si perde quando si deve). NON dice se è divertente
// né se i duelli durano così: quello lo dice il gioco. Uso: node godot/strumenti/campagna/prova-a-secco.mjs [id] [--racconta]
import { pathToFileURL } from 'node:url';
import { leggi, vera } from './missione.mjs';

const DT = 0.1;                         // il motore valuta gli inneschi ogni 6 passi da 1/60
const CADUTA_BOMBA = q => Math.sqrt(2 * q / 9.81);
const PICCHIATA = 118;                  // m/s, scelta di gioco come nel Coordinatore
export const durataBattuta = t => 0.6 + t.trim().split(/\s+/).length / 2.7;   // secondi: parlato radio svelto

/** I giocatori finti: ogni quanti secondi abbattono un bombardiere, se aiutano il gregario, quando vengono abbattuti. */
export const GIOCATORI = {
  fermo: { ogni: Infinity, aiuta: false, danno: 0 },
  scarso: { ogni: 75, aiuta: false, danno: 0.6 },
  medio: { ogni: 32, aiuta: true, danno: 0.45 },
  bravo: { ogni: 16, aiuta: true, danno: 0.2 },
  asso: { ogni: 8, aiuta: true, danno: 0.1 },
  abbattuto: { ogni: 60, aiuta: false, danno: 0.5, muore: 125 },
};

export function gioca(m, testi, chi, lingua = 'en') {
  const G = GIOCATORI[chi], polo = (p, r, d) => [p[0] + Math.sin(r * Math.PI / 180) * d, p[1], p[2] - Math.cos(r * Math.PI / 180) * d];
  const dist = (a, b) => Math.hypot(a[0] - b[0], a.at(-1) - b.at(-1));
  const def = new Map(m.gruppi.map(g => [g.id, g])), gruppi = new Map(), caduti = new Map(), scattati = new Map(), stati = new Map(), storia = [], radio = [];
  const bersagli = new Map(m.bersagli.map(b => [b.id, { ...b, colpi: 0 }])), bombe = [];
  let t = 0, esito, fine, fase = '', salute = 1, vivo = true, pos = m.giocatore.pos, prossimo = Infinity, ripresa;
  const nota = x => storia.push({ t: +t.toFixed(1), ...x });
  for (const g of m.gruppi) {
    const base = g.pos ?? (g.accanto.a === 'giocatore' ? m.giocatore.pos : def.get(g.accanto.a).pos);
    gruppi.set(g.id, { ...g, p: base, vivi: g.quanti, sganciati: 0, sezioni: (g.compito.bersagli ?? []).map(() => g.compito.aerei_per_bersaglio), t_sgancio: (g.compito.bersagli ?? []).map(() => undefined), discesa: [], protetto: 0, via: false });
  }
  const luogo = n => n === 'giocatore' ? (vivo ? pos : null) : gruppi.has(n) ? (gruppi.get(n).vivi > 0 ? gruppi.get(n).p : null) : m.punti[n] ?? bersagli.get(n).pos;
  const s = {
    get t() { return t; }, get esito() { return esito; }, get fase() { return fase; },
    scattato: i => scattati.get(i), obiettivo: i => stati.get(i), in_piedi: b => bersagli.get(b).colpi < bersagli.get(b).bombe_per_cadere,
    vivi: g => g === 'giocatore' ? +vivo : gruppi.get(g).vivi, salute: g => g === 'giocatore' ? (vivo ? salute : 0) : +(gruppi.get(g).vivi > 0),
    attivi: g => g === 'giocatore' ? +vivo : gruppi.get(g).via ? 0 : gruppi.get(g).sezioni.length ? gruppi.get(g).sezioni.reduce((a, n, i) => a + (gruppi.get(g).t_sgancio[i] === undefined ? n : 0), 0) : gruppi.get(g).vivi,
    ordigni: g => bombe.filter(b => b.di === g && !b.fatto).length,
    caduti: (g, da) => (caduti.get(g) ?? []).filter(x => !da || x === da).length,
    distanza: (a, b) => { const [p, q] = [luogo(a), luogo(b)]; return p && q ? dist(p, q) : NaN; },
  };
  const cade = (id, da) => {                 // cade un aereo della sezione più piena che non ha ancora sganciato
    const g = gruppi.get(id); if (g.vivi <= 0) return;
    if (g.sezioni.length) { const i = g.sezioni.map((n, k) => [g.t_sgancio[k] === undefined ? n : -1, k]).sort((a, b) => a[0] - b[0]).find(x => x[0] > 0)?.[1]; if (i === undefined) return; g.sezioni[i]--; }
    g.vivi--; caduti.set(id, [...(caduti.get(id) ?? []), da]); nota({ che: 'cade', chi: id, da });
  };
  const azione = a => {
    if (a.tipo === 'radio') { if (a.da && s.vivi(a.da) <= 0) return; radio.push({ t, chiave: a.battuta, urgente: !!a.urgente, dura: durataBattuta(testi.testi[a.battuta][lingua]) }); nota({ che: 'radio', chi: a.battuta }); }
    else if (a.tipo === 'fase') { fase = a.id; nota({ che: 'fase', chi: a.id }); }
    else if (a.tipo === 'ripresa') { ripresa = t; nota({ che: 'ripresa', chi: '' }); }
    else if (a.tipo === 'compito') { const g = gruppi.get(a.gruppo); g.adesso = a.compito; if (a.compito.tipo === 'rientra') g.via = true; }
    else if (a.tipo === 'proteggi') gruppi.get(a.gruppo).protetto = t + a.secondi;
    else if (a.tipo === 'abbatti') cade(a.gruppo, 'copione');
  };
  while (t < 900) {
    // si muovono: chi bombarda va dritto sul bersaglio; il giocatore verso i bombardieri ancora attivi, poi con loro
    for (const g of gruppi.values()) if (g.compito.bersagli) {
      const meta = bersagli.get(g.compito.bersagli[1] ?? g.compito.bersagli[0]).pos, d = dist(g.p, meta);
      if (d > 5) g.p = [g.p[0] + (meta[0] - g.p[0]) / d * g.velocita * DT, g.p[1], g.p[2] + (meta.at(-1) - g.p[2]) / d * g.velocita * DT];
      g.compito.bersagli.forEach((b, i) => {
        if (g.t_sgancio[i] !== undefined || g.sezioni[i] <= 0) return;
        const dritto = g.compito.tipo === 'bombarda', viaggio = dritto ? CADUTA_BOMBA(g.p[1]) : 4;
        if (d < (dritto ? g.velocita * viaggio : 500)) g.discesa[i] ??= t;
        if (t < g.discesa[i] + (dritto ? 0 : (g.p[1] - g.compito.sgancio_quota_m) / PICCHIATA) || g.discesa[i] === undefined) return;
        g.t_sgancio[i] = t;
        for (let k = 0; k < g.sezioni[i]; k++) bombe.push({ t: t + viaggio + k * (g.compito.intervallo_s ?? 0), b, di: g.id });
      });
    }
    for (const b of bombe.filter(x => x.t <= t && !x.fatto)) { b.fatto = true; const x = bersagli.get(b.b), prima = s.in_piedi(b.b); x.colpi++; if (prima && !s.in_piedi(b.b)) nota({ che: 'bersaglio perso', chi: b.b }); }
    if (vivo) {
      const preda = ['kate', 'val', ...gruppi.keys()].map(k => gruppi.get(k)).find(g => g && g.parte !== m.giocatore.parte && g.compito.bersagli && s.attivi(g.id) > 0);
      if (preda) { const d = dist(pos, preda.p), v = Math.min(d / DT, chi === 'fermo' ? m.giocatore.velocita : 120); if (d > 300) pos = chi === 'fermo' && t > 60 ? pos : [pos[0] + (preda.p[0] - pos[0]) / d * v * DT, preda.p[1], pos[2] + (preda.p[2] - pos[2]) / d * v * DT]; if (d < 900 && prossimo === Infinity) prossimo = t + (G.ogni === Infinity ? Infinity : 8);
        if (t >= prossimo && d < 900) { cade(preda.id, 'giocatore'); prossimo = t + G.ogni; } }
      const aiuto = scattati.get('caccia_al_tre');
      if (G.aiuta && aiuto !== undefined && t - aiuto > 22 && s.obiettivo('salva_tre') === 'aperto' && s.vivi('zero_b') > 0) cade('zero_b', 'giocatore');
      if (scattati.has('zero_salgono') && !esito) salute = Math.max(0.05, salute - G.danno / 160 * DT);
      if (G.muore && t >= G.muore) { vivo = false; nota({ che: 'cade', chi: 'giocatore', da: 'zero_a' }); }
    }
    // i compagni e la contraerea tolgono uno a testa: poco, e solo per non fingere che non ci siano
    if (scattati.has('giu') && t - scattati.get('giu') > 18 && !caduti.get('kate')?.includes('rosso1')) cade('kate', 'rosso1');
    // poi la missione, nell'ordine del formato: inneschi, obiettivi, esito
    for (const i of m.inneschi) if (!scattati.has(i.id) && vera(i.se, s)) { scattati.set(i.id, t); i.allora.forEach(azione); }
    for (const o of m.obiettivi) {
      if (!stati.has(o.id) && (!o.quando || vera(o.quando, s))) { stati.set(o.id, 'aperto'); nota({ che: 'obiettivo nuovo', chi: o.id }); }
      if (stati.get(o.id) === 'aperto' && !(esito && o.genere === 'principale')) for (const [k, r] of [['fallisce', 'fallito'], ['riesce', 'riuscito']]) if (stati.get(o.id) === 'aperto' && vera(o[k], s)) { stati.set(o.id, r); nota({ che: `obiettivo ${r}`, chi: o.id }); }
    }
    if (!esito) for (const k of ['sconfitta', 'vittoria']) if (!esito && vera(m.esito[k].se, s)) { esito = k; fine = t + m.esito[k].attesa_s; nota({ che: 'esito', chi: k }); }
    if (fine !== undefined && t >= fine) break;
    t += DT;
  }
  // la radio parla una voce alla volta: urgenti davanti, chi aspetta più di 8 secondi si butta
  const dette = []; let libera = 0; const coda = [...radio];
  while (coda.length) {
    const pronte = coda.filter(r => r.t <= Math.max(libera, coda[0].t)), r = pronte.find(x => x.urgente) ?? pronte[0];
    coda.splice(coda.indexOf(r), 1);
    const via = Math.max(libera, r.t);
    if (via - r.t > 8) { dette.push({ ...r, persa: true }); continue; }
    dette.push({ ...r, via }); libera = via + r.dura + 0.4;
  }
  return { chi, durata: t, esito, ripresa, storia, radio: dette, stelle: m.stelle.map(x => esito === 'vittoria' && vera(x.se, s)), obiettivi: Object.fromEntries(stati),
    mai: m.inneschi.filter(i => !scattati.has(i.id)).map(i => i.id), in_piedi: [...bersagli.keys()].filter(s.in_piedi).length, abbattuti: s.caduti('kate', 'giocatore') + s.caduti('val', 'giocatore') };
}

/** Ciò che deve reggere in ogni missione, con tutti i giocatori finti. */
export function verifica(m, testi, scheda) {
  const guai = [], no = t => guai.push(`${m.id}, prova a secco: ${t}`), partite = Object.keys(GIOCATORI).map(chi => gioca(m, testi, chi));
  const [minimo, massimo] = m.durata_prevista_s, per = chi => partite.find(p => p.chi === chi);
  if (per('fermo').esito !== 'sconfitta') no('chi non fa niente deve perdere');
  if (per('abbattuto').esito !== 'sconfitta') no('chi viene abbattuto deve perdere');
  for (const c of ['medio', 'bravo']) if (per(c).esito !== 'vittoria') no(`il giocatore ${c} deve vincere, invece: ${per(c).esito}`);
  if (!per('bravo').stelle.every(Boolean)) no('il giocatore bravo deve prendere tre stelle');
  const scattano = new Set(partite.flatMap(p => m.inneschi.map(i => i.id).filter(i => !p.mai.includes(i))));
  for (const i of m.inneschi) if (!scattano.has(i.id)) no(`l'innesco «${i.id}» non scatta mai`);
  for (const p of partite) {
    if (!p.esito) no(`${p.chi}: non finisce mai`);
    if (p.chi !== 'abbattuto' && ((p.durata < minimo && p.chi !== 'asso') || p.durata > massimo)) no(`${p.chi}: dura ${p.durata.toFixed(0)} s, previsti ${minimo}-${massimo}`);
    const dette = p.radio.filter(r => !r.persa).sort((a, b) => a.via - b.via);
    dette.forEach((r, i) => { const vuoto = r.via - (i ? dette[i - 1].via + dette[i - 1].dura : 0); if (vuoto > 45) no(`${p.chi}: ${vuoto.toFixed(0)} s di silenzio prima di ${r.chiave}`); });
    for (const r of p.radio) if (r.persa && r.urgente) no(`${p.chi}: persa la battuta urgente ${r.chiave}`);
  }
  const [mm, ss] = scheda.punto_di_ripresa.split(':').map(Number), scarto = Math.abs(per('medio').ripresa - (mm * 60 + ss));
  if (!(scarto <= 20)) no(`il punto di ripresa arriva a ${per('medio').ripresa?.toFixed(0)} s, la scheda dice ${scheda.punto_di_ripresa}`);
  return { guai, partite };
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  const id = process.argv.slice(2).find(a => !a.startsWith('--')) ?? 'op3-m1';
  const m = leggi(`missioni/${id}.json`), testi = leggi(`testi/${id}.json`), scheda = leggi('campagna.json').operazioni.flatMap(o => o.missioni).find(x => x.id === id);
  const { guai, partite } = verifica(m, testi, scheda);
  for (const p of partite) {
    console.log(`${p.chi.padEnd(10)} ${(p.esito ?? 'mai').padEnd(10)} ${p.durata.toFixed(0)} s · ripresa ${p.ripresa?.toFixed(0) ?? 'no'} · in piedi ${p.in_piedi}/${m.bersagli.length} · bombardieri ${p.abbattuti} · stelle ${p.stelle.filter(Boolean).length} · ${JSON.stringify(p.obiettivi)}`);
    if (process.argv.includes('--racconta') && ['medio', 'fermo'].includes(p.chi)) {
      for (const x of p.storia) console.log(`   ${String(x.t).padStart(6)}  ${x.che} ${x.chi}${x.da ? ` (${x.da})` : ''}`);
      console.log('   radio:', p.radio.map(r => `${r.chiave.split('.').at(-1)}@${r.persa ? 'persa' : r.via.toFixed(0)}`).join(' '));
    }
  }
  if (guai.length) { console.error(`- ${guai.join('\n- ')}`); process.exit(1); }
}
