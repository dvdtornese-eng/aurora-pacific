// I piani dei giocatori finti (copioni/<id>.mjs) in JSON, perché il motore vero possa giocare la stessa partita della prova a secco:
//   node godot/strumenti/campagna/piani.mjs > /tmp/piani.json     poi gioca_vero.tscn -- --piani=/tmp/piani.json --copione=medio
// Insieme al piano c'è ciò che la prova a secco prevede: esito, durata, inneschi scattati. È il metro del confronto.
import { elencoMissioni, leggi } from './missione.mjs';
import { gioca, giocatoriDi } from './prova-a-secco.mjs';

const fuori = {};
for (const id of elencoMissioni()) {
  const C = (await import(`./copioni/${id}.mjs`)).default, m = leggi(`missioni/${id}.json`), testi = leggi(`testi/${id}.json`);
  fuori[id] = Object.fromEntries(giocatoriDi(id).map(chi => {
    const G = C.giocatori[chi], p = gioca(m, testi, chi);
    return [chi, { ogni: G.ogni ?? 0, piano: (G.piano ?? C.piano).map(x => ({ ...x, ...(x.storto && { storto: x.storto(G) }) })),
      previsto: { esito: p.esito, durata: Math.round(p.durata), stelle: p.stelle, scattano: m.inneschi.map(i => i.id).filter(i => !p.mai.includes(i)) } }];
  }));
}
console.log(JSON.stringify(fuori));
