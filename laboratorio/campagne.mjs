// Le campagne della Regia: le tue bozze raccolte per campagna, spostate, aggiunte, tolte. Prima la logica, senza pagina
// (la usano anche online/scene.mjs e le prove); in fondo la finestra «Campagne». Una voce è { file, titolo, chiave,
// campagna, capitolo, numero }: nessuna funzione cambia le voci che riceve, ne ritorna di nuove.

const parola = x => typeof x === 'string' ? x.trim().slice(0, 60) : '';
/** dove sta una missione, sempre scritto per intero: campagna '' e numero 0 = partita singola */
export const posto = d => ({ campagna: parola(d?.campagna), capitolo: parola(d?.capitolo), numero: Number.isInteger(+d?.numero) && +d.numero > 0 ? Math.min(999, +d.numero) : 0 });
/** il documento con dentro quel posto: ciò che è vuoto non si scrive */
export function conPosto(doc, dove) {
  const d = { ...doc };
  for (const [k, x] of Object.entries(posto(dove))) if (x) d[k] = x; else delete d[k];
  return d;
}
const per = (a, b) => a.localeCompare(b, 'it', { numeric: true });
/** campagna (le partite singole in fondo), capitolo, numero, chiave: l'ordine della finestra e di missioni.txt */
export const confronta = (a, b) => !a.campagna - !b.campagna || per(a.campagna, b.campagna) || per(a.capitolo, b.capitolo)
  || a.numero - b.numero || per(a.chiave || a.file || '', b.chiave || b.file || '');

export function raggruppa(voci) {
  const campagne = [], singole = [];
  for (const v of [...voci].sort(confronta)) {
    if (!v.campagna) singole.push(v);
    else if (campagne.at(-1)?.nome === v.campagna) campagne.at(-1).voci.push(v);
    else campagne.push({ nome: v.campagna, voci: [v] });
  }
  return { campagne, singole };
}
const membri = (voci, nome) => voci.filter(v => v.campagna === nome).sort(confronta);
const numera = lista => lista.map((v, i) => ({ ...v, numero: i + 1 }));
const cambia = (voci, nuove) => { const m = new Map(nuove.map(v => [v.file, v])); return voci.map(v => m.get(v.file) || v); };

/** su (-1) o giù (+1): i posti restano dove sono, con il loro capitolo, e le missioni si scambiano */
export function sposta(voci, file, verso) {
  const v = voci.find(x => x.file === file);
  if (!v?.campagna) return voci;
  const lista = membri(voci, v.campagna), i = lista.indexOf(v), j = i + verso;
  if (j < 0 || j >= lista.length) return voci;
  const capitoli = lista.map(x => x.capitolo);
  [lista[i], lista[j]] = [lista[j], lista[i]];
  return cambia(voci, numera(lista.map((x, k) => ({ ...x, capitolo: capitoli[k] }))));
}
/** fuori dalla campagna: resta una partita singola, le altre si stringono */
export function togli(voci, file) {
  const v = voci.find(x => x.file === file);
  if (!v?.campagna) return voci;
  return cambia(voci, [...numera(membri(voci, v.campagna).filter(x => x !== v)), { ...v, campagna: '', capitolo: '', numero: 0 }]);
}
/** una partita singola in fondo a una campagna */
export function aggiungi(voci, file, campagna) {
  const v = voci.find(x => x.file === file);
  if (!v || v.campagna || !campagna) return voci;
  const lista = membri(voci, campagna);
  return cambia(voci, numera([...lista, { ...v, campagna, capitolo: lista.at(-1)?.capitolo || '' }]));
}
/** dove va una missione nuova di quella campagna: in fondo */
export function postoNuovo(voci, campagna) {
  const lista = membri(voci, campagna);
  return { campagna, capitolo: lista.at(-1)?.capitolo || '', numero: Math.max(0, ...lista.map(v => v.numero)) + 1 };
}
export const rinomina = (voci, da, a) => voci.map(v => v.campagna === da ? { ...v, campagna: a } : v);

const stesso = (a, b) => a.campagna === b.campagna && a.capitolo === b.capitolo && a.numero === b.numero;
/** le voci che ora stanno in un posto diverso */
export function cambiate(prima, dopo) {
  const p = new Map(prima.map(v => [v.file, posto(v)]));
  return dopo.filter(v => !stesso(posto(v), p.get(v.file)));
}
/** il file «ordine»: le missioni pubblicate (`online`: chiave → posto in rete) che ora stanno altrove, o null */
export function fileOrdine(voci, online) {
  const ordine = Object.fromEntries(voci.filter(v => online.has(v.chiave) && !stesso(posto(v), online.get(v.chiave))).map(v => [v.chiave, posto(v)]));
  return Object.keys(ordine).length ? { ordine } : null;
}

// ---- la finestra «Campagne» ----
/** `salva(cambiate, voci)` scrive e ritorna che cosa fare a finestra chiusa; `vai(file)` apre una bozza; `nuova(campagna)` apre «Missione nuova» */
export function finestraCampagne({ crea, voci: prima, online, salva, vai, nuova }) {
  let voci = prima;
  const sporche = () => cambiate(prima, voci).length > 0;
  const tasto = (testo, onclick, altro = {}) => crea('button', { type: 'button', textContent: testo, onclick, ...altro });
  const avviso = crea('p', { className: 'muto avviso' });
  avviso.setAttribute('role', 'status');
  const gruppi = crea('div', {});
  const dialogo = crea('dialog', { id: 'campagne-finestra' });
  dialogo.setAttribute('aria-label', 'Campagne');
  const chiudi = () => { dialogo.close(); dialogo.remove(); };
  const lascia = () => !sporche() || confirm('L’ordine cambiato non è salvato: lo butto via?');
  const poi = fatto => { if (!lascia()) return; chiudi(); fatto(); };

  const riga = (v, inCampagna, i, quante) => {
    const mossa = (segno, nome, f, ferma) => { const b = tasto(segno, () => { voci = f(); disegna(); }, { disabled: ferma }); b.setAttribute('aria-label', nome); return b; };
    const li = crea('li', {},
      crea('div', { className: 'nome' }, crea('span', { textContent: (inCampagna ? `${v.numero || '–'}. ` : '') + v.titolo }),
        crea('small', { textContent: [v.capitolo, online.has(v.chiave) ? 'pubblicata' : 'bozza'].filter(Boolean).join(' · ') })),
      crea('div', { className: 'mosse' },
        ...(inCampagna ? [mossa('↑', 'Sposta su', () => sposta(voci, v.file, -1), i === 0), mossa('↓', 'Sposta giù', () => sposta(voci, v.file, 1), i === quante - 1),
          mossa('✕', 'Togli dalla campagna', () => togli(voci, v.file), false)] : []),
        tasto('Apri', () => poi(() => vai(v.file)))));
    li.dataset.file = v.file;
    return li;
  };
  const cambiaNome = vecchio => {
    const nome = parola(prompt('Nuovo nome della campagna', vecchio));
    if (!nome || nome === vecchio) return;
    if (voci.some(v => v.campagna === nome)) { avviso.textContent = 'C’è già una campagna con questo nome.'; return; }
    voci = rinomina(voci, vecchio, nome);
    disegna();
  };
  const conferma = tasto('Salva l’ordine', async () => {
    conferma.disabled = true;
    try { const dopo = await salva(cambiate(prima, voci), voci); chiudi(); dopo(); }
    catch (e) { avviso.textContent = 'Non salvato: ' + e.message; conferma.disabled = false; }
  }, { className: 'crea salva' });

  function disegna() {
    const { campagne, singole } = raggruppa(voci);
    const sezioni = campagne.map(({ nome, voci: sue }) => {
      const altra = crea('select', { onchange: e => { voci = aggiungi(voci, e.target.value, nome); disegna(); } },
        new Option('+ Aggiungi', ''), ...singole.map(v => new Option(v.titolo, v.file)));
      altra.setAttribute('aria-label', 'Aggiungi una partita singola');
      altra.disabled = !singole.length;
      const s = crea('section', {}, crea('div', { className: 'capo' }, crea('h3', { textContent: nome }), tasto('Rinomina', () => cambiaNome(nome), { className: 'rinomina' })),
        crea('ol', {}, ...sue.map((v, i) => riga(v, true, i, sue.length))),
        crea('div', { className: 'riga' }, tasto('+ Missione nuova', () => poi(() => nuova(nome)), { className: 'aggiunta' }), altra));
      s.dataset.campagna = nome;
      return s;
    });
    if (singole.length) sezioni.push(crea('section', { className: 'singole' }, crea('h3', { textContent: 'Partite singole' }), crea('ol', {}, ...singole.map(v => riga(v)))));
    if (!campagne.length) sezioni.unshift(crea('p', { className: 'muto', textContent: 'Ancora nessuna campagna: scrivi un nome e creala.' }));
    gruppi.replaceChildren(...sezioni);
    const daPubblicare = !!fileOrdine(voci, online);
    conferma.disabled = !sporche() && !daPubblicare;
    avviso.textContent = !sporche() && daPubblicare ? 'Nel gioco l’ordine è diverso: «Salva l’ordine» lo porta anche lì.' : '';
  }

  const nome = crea('input', { name: 'nome', maxLength: 60, placeholder: 'nome campagna' });
  nome.setAttribute('aria-label', 'Nome della campagna nuova');
  const modulo = crea('form', { className: 'riga' }, nome, crea('button', { type: 'submit', className: 'crea', textContent: 'Nuova campagna' }));
  modulo.onsubmit = e => {
    e.preventDefault();
    const n = parola(nome.value);
    if (!n) return nome.focus();
    if (voci.some(v => v.campagna === n)) { avviso.textContent = 'C’è già: usa «+ Missione nuova» nella sua lista.'; return; }
    poi(() => nuova(n));
  };
  dialogo.append(crea('h2', { textContent: 'Campagne' }), modulo, avviso, gruppi,
    crea('div', { className: 'riga piede' }, conferma, tasto('Chiudi', () => poi(() => {}))));
  dialogo.addEventListener('cancel', e => { e.preventDefault(); poi(() => {}); });
  dialogo.addEventListener('close', () => dialogo.remove());
  disegna();
  document.body.append(dialogo);
  dialogo.showModal();
}
