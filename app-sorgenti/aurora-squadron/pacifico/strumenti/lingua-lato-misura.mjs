// Quali testi del lato giapponese non hanno traduzione in una lingua (rientrato il 18/12, regole 116). Uso: node strumenti/lingua-lato-misura.mjs it
// Stampa un JSON con le frasi mancanti: nome, testo, luogo, obiettivi e stelle di tutte le missioni giapponesi, i capitoli, le frasi della radio imperiale.
// I nomi di chiamata tutti in maiuscolo (SAKURA TWO, ENTERPRISE LEAD…) sono nomi propri e non si traducono. La lingua si sceglie con `?lingua=` come nel browser.
import path from 'node:path';
const lingua = process.argv[2] || 'it';
globalThis.localStorage ??= { getItem: () => null, setItem() {}, removeItem() {} };
globalThis.location = { search: '?lingua=' + lingua };
const PAC = path.resolve(import.meta.dirname, '..');
const url = f => new URL('file://' + path.join(PAC, f)).href;
const L = await import(url('src/lingua.js'));
const { MISSIONI, CAPITOLI, testoObiettivo, testoStella } = await import(url('src/sim/missioni.js'));
const { applicaLato } = await import(url('src/missioni-lato.js'));
const { FRASI_GIAP } = await import(url('src/radio-giap.js'));
const { veste } = await import(url('src/lato.js'));
const { GRADI, LIVREE, MEDAGLIE, motivazioneDi } = await import(url('src/onori.js'));
applicaLato(true);
const guarda = s => { if (s && /[A-Za-z]{3}/.test(s)) L.t(s); };
for (const m of MISSIONI) {
  guarda(m.nome); guarda(m.testo); guarda(m.zona.luogo);
  for (const o of m.obiettivi) guarda(veste(testoObiettivo(o, m)));
  for (const st of m.stelle) guarda(veste(testoStella(st)));
  if (m.asso) { guarda(m.asso.sfida); guarda(m.asso.perso); guarda(m.asso.frase); }
}
for (const c of CAPITOLI) { guarda(c.nome); guarda(c.testo); }
for (const l of Object.values(FRASI_GIAP)) for (const [chi, cosa] of l) { guarda(veste(chi)); guarda(veste(cosa)); }
// gradi, livree e medaglie della Marina imperiale (regole 116): nomi, testi e motivazioni di una carriera di prova
const cp = { pilota: { nome: 'Prova', nominativo: '' }, vittorie: 12, navi: 4, voli: 30, appontaggi: 7, portaerei: 2, terra: 6, missioni: {}, medaglie: {} };
for (const g of GRADI) guarda(g.nome);
for (const l of LIVREE) { guarda(l.nome); guarda(l.testo); }
for (const m of MEDAGLIE) { guarda(m.nome); try { guarda(motivazioneDi(m, cp, 'LIEUTENANT').replace(/PROVA|THE PILOT/g, 'X')); } catch { /* una motivazione che vuole altri campi */ } }
console.log(JSON.stringify(L.mancanti().filter(s => /[a-z]/.test(s))));
