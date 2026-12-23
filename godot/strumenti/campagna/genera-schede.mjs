// Dai dati (godot/dati/campagna/ e docs/godot/g1/campagna/dati/) scrive le schede leggibili (schede/opNN.md), una pagina per ogni
// missione giocabile (giocabili/<id>.md) e le tabelle di GDD-CAMPAGNA.md e FORMATO-MISSIONI.md tra i segni <!-- tabella:NOME --> e <!-- fine:NOME -->. Non si correggono a mano: si corregge il dato e si rilancia.
// Uso: node godot/strumenti/campagna/genera-schede.mjs
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { DATI, DOCUMENTI, elencoMissioni, invisibili, leggi, mezziDi } from './missione.mjs';
import { gioca, giocatoriDi } from './prova-a-secco.mjs';

const qui = p => new URL(p, DOCUMENTI);
const { operazioni, teatri } = leggi('campagna.json');
const vecchie = leggi('dati/vecchie-missioni.json', DOCUMENTI);
const mezzi = leggi('dati/mezzi-storici.json', DOCUMENTI);
const { trailer } = leggi('filmati.json');
const progetto = leggi('dati/progettazione.json', DOCUMENTI);

const TIPO = { combattimento: 'Combattimento aereo', intercettazione: 'Intercettazione', scorta: 'Scorta', difesa_flotta: 'Difesa della flotta', attacco_navi: 'Attacco a navi',
  attacco_terra: 'Attacco a terra', ricognizione: 'Ricognizione', pattugliamento: 'Pattugliamento', bombardamento: 'Bombardamento', siluri: 'Siluri', difesa_base: 'Difesa di una base', portaerei: 'Da portaerei' };
const AEREO = { p40: 'P-40', f4f: 'F4F Wildcat', sbd: 'SBD Dauntless', b25: 'B-25 Mitchell', tbf: 'TBF Avenger', pby: 'PBY Catalina', p38: 'P-38 Lightning', f5: 'F-5 (P-38 da foto)', f4u: 'F4U Corsair',
  f6f: 'F6F Hellcat', pb4y: 'PB4Y Liberator', p47d: 'P-47D Thunderbolt', p47: 'P-47D Thunderbolt', p51: 'P-51D Mustang', a6m: 'A6M Zero', g3m: 'G3M Nell', g4m: 'G4M Betty' };
const RUOLO = { principale: 'principale', finale: '**finale**', secondaria: 'secondaria', giapponese: 'lato giapponese' };
const giorno = d => { const [a, m, g] = d.split('-'); return `${+g}/${+m}/${a}`; };
const cella = t => String(t ?? '').replace(/\|/g, '/').replace(/\n/g, ' ');
const riga = c => `| ${c.map(cella).join(' | ')} |`;
const tabella = (testa, righe) => [riga(testa), `|${testa.map(() => '---').join('|')}|`, ...righe.map(riga)].join('\n');
const missioni = operazioni.flatMap(o => o.missioni);
const tipi = m => TIPO[m.tipo] + (m.tipo2 ? ` + ${TIPO[m.tipo2].toLowerCase()}` : '');

for (const o of operazioni) {
  const fonte = new Map(o.fonti.map(f => [f.id, f]));
  const cita = ids => ids.map(i => `[${i}](${fonte.get(i).url})`).join(' ');
  const r = [`# Operazione ${o.operazione}: ${o.nome}`, '', `*${o.periodo}. ${o.teatro}. Atto ${o.atto}.*`, '', o.contesto_it, '',
    '> Scheda generata da `godot/dati/campagna/campagna.json`: non correggerla a mano.', '', '## Filmato d\'apertura', '',
    tabella(['Secondi', 'Si vede', 'Camera', 'Suono'], o.filmato_apertura.inquadrature.map(q => [q.s, q.si_vede, q.camera, q.audio])), '',
    'Radio: ' + o.filmato_apertura.radio_it.map(x => `«${x}»`).join(' '), '', `**Vero:** ${o.filmato_apertura.vero}  `, `**Inventato:** ${o.filmato_apertura.inventato}`, ''];
  for (const m of o.missioni) {
    r.push(`## ${m.id} · ${m.titolo_it}`, '', `*${m.titolo_en}*`, '',
      `**${giorno(m.data)}, ${m.ora}.** ${m.luogo}. Missione ${RUOLO[m.ruolo].replace(/\*/g, '')}, ${tipi(m)}. **${AEREO[m.aereo]}**, ${m.reparto}. Durata ${m.durata_min} minuti. Carico: ${m.carico}. Meteo: ${m.meteo}. `
      + (m.si_apre_dopo ? `Si apre dopo ${m.si_apre_dopo}.` : 'Aperta dall\'inizio.'), '',
      `**Che cosa si fa solo qui.** ${m.gesto_unico}`, '', `**Briefing.** «${m.briefing_it}»`, '', `**Obiettivo (prima stella).** ${m.obiettivo}.`.replace('..', '.'), '',
      `**Prove in più.** ★ ${m.stelle[0]} · ★ ${m.stelle[1]}`, '', '**Svolgimento**', '', ...m.svolgimento.map(s => `- ${s}`), '',
      '**Obiettivi dinamici (solo per radio)**', '', ...m.obiettivi_dinamici.map(d => `- Se ${d.se}: ${d.allora}.`.replace('..', '.')), '',
      `**Storia: ${m.storicita}.** Documentato:`, '', ...m.documentato.map(d => `- ${d.fatto} ${cita(d.fonti)}`), '', 'Inventato per il gioco:', '', ...m.inventato.map(i => `- ${i}`), '',
      `**Debriefing.** «${m.debriefing_it}»`, '', `**In scena.** Nemici: ${m.nemici.join('; ')}. Alleati: ${m.alleati.join('; ') || 'nessuno'}.`, '',
      `**Si riusa:** ${m.riusa.join('; ')}. **Da fare:** ${m.nuovo.join('; ') || 'niente'}.`, '');
  }
  if (o.epilogo) r.push(`## Epilogo · ${o.epilogo.titolo_it}`, '', `**${giorno(o.epilogo.data)}.** ${o.epilogo.obiettivo}. Non si spara.`, '', ...o.epilogo.documentato.map(d => `- ${d.fatto} ${cita(d.fonti)}`), '', `**Testo di chiusura.** «${o.epilogo.testo_it}»`, '');
  if (o.discordanze.length) r.push('## Dove le fonti non concordano', '', ...o.discordanze.map(d => `- ${d}`), '');
  if (o.da_verificare.length) r.push('## [DA VERIFICARE]', '', ...o.da_verificare.map(d => `- ${d}`), '');
  r.push('## Fonti', '', ...o.fonti.map(f => `- **${f.id}** ${f.titolo}. ${f.ente}. <${f.url}>`), '');
  writeFileSync(qui(`schede/op${String(o.operazione).padStart(2, '0')}.md`), r.join('\n'));
}

const TABELLE = {
  missioni: () => operazioni.map(o => `**${o.operazione}. ${o.nome}** (${o.periodo})\n\n` + tabella(['Missione', 'Data', 'Tipo', 'Aereo', 'Che cosa si fa solo qui'],
    o.missioni.map(m => [`${m.id.split('-')[1]} · ${m.titolo_it}${m.ruolo === 'finale' ? ' (finale)' : ''}`, giorno(m.data), tipi(m), AEREO[m.aereo], m.gesto_unico]))).join('\n\n'),
  tipi: () => tabella(['Tipo di missione', 'Oggi', 'Nuova campagna', 'Anche come secondo tipo'], Object.entries(TIPO).map(([k, n]) => {
    const oggi = { combattimento: '9, più 34 miste', intercettazione: 8, scorta: 11, difesa_flotta: 8, attacco_navi: 14, attacco_terra: 15, portaerei: 1 }[k] ?? 0;
    return [n, oggi, missioni.filter(m => m.tipo === k).length, missioni.filter(m => m.tipo2 === k).length]; })),
  vecchie: () => tabella(['Missione nuova', 'Nasce da'], missioni.map(m => [m, vecchie.find(v => v.nuova === m.id)]).filter(([, v]) => v).map(([m, v]) => [`${m.id} ${m.titolo_it}`, `${v.id} ${v.nome}`])),
  turni: () => vecchie.filter(v => v.destino !== 'missione').map(v => `${v.nome}${v.asso ? ` (${v.asso})` : ''}`).join(', ') + '.',
  modelli: () => tabella(['Modello', 'Missioni', 'Si pilota in', 'Serve dall\'atto', 'Nota'], [...mezzi.modelli_richiesti].sort((a, b) => a.serve_dall_atto - b.serve_dall_atto || b.quante - a.quante).map(x => [x.modello, x.quante, x.pilotato_in || '', x.serve_dall_atto === 4 ? 'alla fine' : x.serve_dall_atto, x.nota])),
  teatri: () => tabella(['Ambiente', 'Missioni', 'Dall\'operazione', 'Quali'], Object.entries(teatri).map(([k, n]) => { const l = missioni.filter(m => m.teatro_kit === k); return [n, l.length, l[0].id.match(/\d+/)[0], l.length > 14 ? 'le restanti' : l.map(m => m.id).join(', ')]; }).sort((a, b) => b[1] - a[1])),
  meccaniche: () => tabella(['Meccanica', 'Missioni', 'Costo', 'Come farla spendendo poco'], [...progetto.meccaniche].filter(m => !/Wildcat|Ki-43|Modelli usati/.test(m.nome)).sort((a, b) => b.missioni.length - a.missioni.length).map(m => [m.nome, m.missioni.length, m.costo, m.alternativa_economica])),
  trailer: () => tabella(['Secondi', 'Tipo', 'Si vede', 'Camera', 'Suono', 'Telefono in piedi'], trailer.inquadrature.map(q => [`${q.da.toFixed(1)}-${q.a.toFixed(1)}`, q.tipo, q.si_vede + (q.se_manca ? ` ${q.se_manca}` : ''), q.camera, q.suono, q.in_piedi])),
  curva: () => tabella(['Operazione', 'Difficoltà (1-10)', 'Che cosa si impara'], progetto.curva.map(c => [`${c.operazione}. ${operazioni[c.operazione - 1].nome}`, c.difficolta, c.si_impara])),
  anacronismi: () => tabella(['Oggi nel gioco', 'Perché è sbagliato', 'Rimedio'], mezzi.anacronismi_oggi.map(a => [a.cosa, a.perche, a.rimedio])),
};

// il vocabolario del formato
const formato = leggi('formato.json');
const tipoCampo = t => Array.isArray(t) ? t.join(' o ') : t;
const vocabolario = (genere, titolo, campo) => () => tabella(['Tipo', 'Campi', titolo, 'Serve da'], Object.entries(formato[genere]).map(([k, v]) =>
  [`\`${k}\``, Object.entries(v.campi).map(([c, t]) => `\`${c}\` ${tipoCampo(t)}`).join(', ') || 'nessuno', v[campo], v.dal.replace('atto', 'atto ')]));
const DEL_FORMATO = {
  condizioni: vocabolario('condizioni', 'È vera se', 'vera_se'), azioni: vocabolario('azioni', 'Che cosa fa', 'fa'), compiti: vocabolario('compiti', 'Quando finisce', 'finisce'),
  giocabili: () => tabella(['Missione', 'Aereo', 'Durata', 'Pagina'], elencoMissioni().map(id => { const m = missioni.find(x => x.id === id); return [`${id} «${m.titolo_it}»`, AEREO[m.aereo], `${m.durata_min} minuti`, `[${id}.md](giocabili/${id}.md)`]; })),
};

// una pagina per ogni missione giocabile: apertura, chi c'è, racconto della prova a secco, partite
const minuto = t => `${Math.floor(t / 60)}:${String(Math.floor(t % 60)).padStart(2, '0')}`;
const FATTI = { fase: 'comincia la fase', cade: 'cade', 'obiettivo nuovo': 'nuovo obiettivo:', 'obiettivo riuscito': 'obiettivo riuscito:', 'obiettivo fallito': 'obiettivo fallito:', 'bersaglio perso': 'bersaglio perso:', esito: 'esito:', ripresa: 'punto di ripresa' };
const partenza = g => g.pos ? `${g.pos[0]}, ${g.pos[2]}` : g.sul_ponte ? `sul ponte di ${g.sul_ponte.nave}, ${g.sul_ponte.catapulta ? 'sulla catapulta' : 'posto ' + g.sul_ponte.posto}` : `${g.accanto.scarto.map(n => (n > 0 ? '+' : '') + n).join(', ')} da ${g.accanto.a}`;
const mira = c => [c.bersagli ?? c.gruppi ?? c.gruppo ?? c.capo ?? c.centro ?? c.chi ?? ''].flat().join(', ');
const fonti = operazione => new Map(operazione.fonti.map(f => [f.id, f]));

function pagina(id) {
  const m = leggi(`missioni/${id}.json`), { testi } = leggi(`testi/${id}.json`), { inquadrature } = leggi(`filmati/${id}.json`);
  const operazione = operazioni.find(o => o.missioni.some(x => x.id === id)), scheda = operazione.missioni.find(x => x.id === id), fonte = fonti(operazione);
  const partite = giocatoriDi(id).map(chi => gioca(m, { testi }, chi)), medio = partite.find(p => p.chi === 'medio');
  let t = 0;
  const righe = [...medio.storia.filter(x => x.che !== 'radio').map(x => [x.t, `${FATTI[x.che] ?? x.che} ${x.chi}${x.da ? ` (${x.da})` : ''}`.trim(), '']),
    ...medio.radio.filter(r => !r.persa).map(r => [r.via, '', `${testi[r.chiave].voce}: «${testi[r.chiave].it}»`])].sort((a, b) => a[0] - b[0]);
  const r = [`# ${id} · ${scheda.titolo_it}`, '', `*${testi[`${id}.titolo`].en}. ${testi[`${id}.luogo`].it}.*`, '',
    '> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell\'operazione]'
    + `(../schede/op${String(operazione.operazione).padStart(2, '0')}.md).`, '',
    `**${testi[m.obiettivi.find(o => o.genere === 'principale').testo].it}.** ${scheda.gesto_unico}`, '',
    '## Sequenza d\'apertura', '', tabella(['Secondi', 'Soggetto', 'Si vede e si sente'], inquadrature.map(q => [`${t.toFixed(1)}-${(t += q.dura).toFixed(1)}`, q.chi + (q.guarda_chi ? `, guardando ${q.guarda_chi}` : ''), q.nota])), '',
    '## Chi c\'è e dove comincia', '', tabella(['Gruppo', 'Quanti e che cosa', 'Partenza (x, z, oppure avanti, destra, su)', 'Quota', 'Rotta', 'Velocità m/s', 'Compito'], [{ ...m.giocatore, id: 'giocatore', quanti: 1 }, ...m.gruppi].map(g =>
      [g.id, `${g.quanti} ${g.tipo}`, partenza(g), g.pos?.[1] ?? '', g.rotta ?? '', g.velocita ?? '', g.compito ? `${g.compito.tipo} ${mira(g.compito)}`.trim() : 'il giocatore'])), ''];
  if (m.navi) r.push(tabella(['Nave', 'Classe', 'Partenza (x, z)', 'Rotta', 'Nodi'], m.navi.map(n => [n.id, n.classe, `${n.pos[0]}, ${n.pos[2]}`, n.rotta, n.nodi])), '');
  if (m.ripiego_modelli) r.push(`Finché manca il modello giusto: ${Object.entries(m.ripiego_modelli).map(([a, b]) => `\`${a}\` usa \`${b}\``).join(', ')}.`, '');
  r.push('## Come va, secondo per secondo', '', 'Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.', '', tabella(['Tempo', 'Succede', 'Radio'], righe.map(([s, a, b]) => [minuto(s), a, b])), '',
    '## Come finisce, a seconda di chi gioca', '', tabella(['Giocatore finto', 'Esito', 'Durata', 'Abbattuti', ...(partite[0].difese ? ['Bersagli in piedi'] : []), 'Corazza alla fine', 'Stelle'],
      partite.map(p => [p.chi, p.esito, minuto(p.durata), p.abbattuti, ...(p.difese ? [`${p.in_piedi} su ${p.difese}`] : []), `${Math.round(Math.max(0, p.salute) * 100)}%`, p.stelle.filter(Boolean).length])), '',
    '## Che cosa è storico', '', ...m.storici.map(x => `- \`${x.campo}\`: ${x.fatto}. ${x.fonti.map(f => `[${f}](${fonte.get(f).url})`).join(' ')}`), '', '**Inventato per il gioco:**', '', ...scheda.inventato.map(x => `- ${x}`), '');
  return r.join('\n');
}
mkdirSync(qui('giocabili/'), { recursive: true });
for (const id of elencoMissioni()) writeFileSync(qui(`giocabili/${id}.md`), pagina(id));

// i modelli che mancano alle missioni scritte, in ordine di quante ne sbloccano
const scritte = elencoMissioni().map(id => leggi(`missioni/${id}.json`));
const mancanti = leggi('dati/modelli-mancanti.json', DOCUMENTI);
const elenco = l => l.map(m => `\`${m.id}\``).join(', ');
const conMezzi = mancanti.modelli.map(x => ({ ...x, ferme: scritte.filter(m => invisibili(m).some(i => x.ids.includes(i))), vestite: scritte.filter(m => x.ids.some(i => mezziDi(m).has(i) && !invisibili(m).includes(i))),
  pilotato: missioni.filter(m => x.ids.includes(m.aereo)).length }));
for (const m of scritte) for (const id of [...invisibili(m), ...Object.keys(m.ripiego_modelli ?? {})]) if (!mancanti.modelli.some(x => x.ids.includes(id))) { console.error(`${m.id}: «${id}» manca in dati/modelli-mancanti.json`); process.exit(1); }
const mappa = m => m.ambiente.mappa, haMappa = m => mappa(m) === 'mare' || existsSync(new URL(`../mappe/${mappa(m)}.json`, DATI));
writeFileSync(qui('MODELLI-CHE-SERVONO.md'), ['# Modelli che servono alle missioni scritte', '',
  '> Pagina generata da `godot/strumenti/campagna/genera-schede.mjs` leggendo le missioni e `dati/modelli-mancanti.json`: non correggerla a mano.', '',
  `**Senza spendere niente.** ${mancanti.senza_spendere}`, '', '## In ordine di quante missioni sbloccano', '',
  tabella(['Modello', 'Missioni che ferma', 'Missioni dove oggi c\'è una riserva', 'Si pilota in (su 80)', 'Originale', 'Nota'], conMezzi.sort((a, b) => b.ferme.length - a.ferme.length || b.vestite.length - a.vestite.length || b.pilotato - a.pilotato)
    .map(x => [x.nome, elenco(x.ferme), elenco(x.vestite), x.pilotato || '', x.originale, x.nota])), '', '## Che cosa ferma ogni missione', '',
  tabella(['Missione', 'Mezzi che non si vedrebbero', 'Mappa'], scritte.map(m => [`\`${m.id}\``, invisibili(m).join(', ') || 'nessuno', haMappa(m) ? mappa(m) : `**${mappa(m)}: manca**`])), ''].join('\n'));

for (const [nomeFile, tabelle] of [['GDD-CAMPAGNA.md', TABELLE], ['FORMATO-MISSIONI.md', DEL_FORMATO]]) {
  const file = qui(nomeFile);
  let testo = readFileSync(file, 'utf8');
  for (const [nome, fai] of Object.entries(tabelle)) {
    const rx = new RegExp(`(<!-- tabella:${nome} -->)[\\s\\S]*?(<!-- fine:${nome} -->)`);
    if (!rx.test(testo)) { console.error(`manca il segno della tabella «${nome}» in ${nomeFile}`); process.exit(1); }
    testo = testo.replace(rx, (_, a, b) => `${a}\n\n${fai()}\n\n${b}`);
  }
  writeFileSync(file, testo);
}
console.log('scritte 10 schede,', elencoMissioni().length, 'pagine di missioni giocabili e', Object.keys(TABELLE).length + Object.keys(DEL_FORMATO).length, 'tabelle');
