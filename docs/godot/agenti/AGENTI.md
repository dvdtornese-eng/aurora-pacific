# Agenti autonomi: come si creano e si comandano

Stato: **contratto, versione 1** (22/12). Quello che è già nel codice è segnato ✓, il resto è in costruzione. Chi usa gli agenti
(campagna, Battaglia libera, Battaglia aperta) scrive solo quello che c'è qui; se serve altro, lo si aggiunge prima qui.

## Che cos'è
Un agente è una cosa **vera** della partita: aereo, nave, carro, jeep o cannone contraereo. Ha una squadra e un compito, vede chi ha
attorno, sceglie un bersaglio, si muove, spara, si danneggia e muore. Chi gioca può colpirlo e può esserne colpito.
La missione non lo guida passo per passo: gli dà un compito e un punto di controllo.

## Crearli: la chiave `agenti` di una missione o di un volo libero

```json
"agenti": [
  {"id": "loro_flotta", "cosa": "nave", "parte": "giappone", "quanti": 3, "punto": "sopra_loro", "compito": "difendi"},
  {"id": "nostri_caccia", "cosa": "caccia", "parte": "usa", "quanti": 4, "punto": [1200, -800], "compito": "pattuglia", "rinasce_s": 40},
  {"id": "loro_carri", "cosa": "carro", "parte": "giappone", "quanti": 4, "punto": "spiaggia", "da": [300, 900], "compito": "colonna"}
]
```

| campo | obbligatorio | valori |
|---|---|---|
| `id` | sì | nome della squadra, unico (non quello di un gruppo o di una nave della missione) |
| `cosa` | sì | `caccia`, `bombardiere`, `nave`, `carro`, `jeep`, `contraerea`, `sbarco` (mezzi da sbarco: da una nave a una spiaggia, `da` → `punto`, e lì nascono i carri) |
| `parte` | sì | `usa`, `giappone` |
| `quanti` | sì | quanti sono |
| `punto` | sì | punto di controllo: nome in `punti` della missione, oppure `[x, z]` |
| `compito` | sì | `pattuglia` (gira attorno al punto e ingaggia chi entra in `raggio_m`), `attacca` (va al punto e colpisce), `difendi` (resta al punto), `colonna` (solo a terra: va da `da` a `punto`) |
| `raggio_m` | no | quanto largo è il punto; se manca, il solito della sua `cosa` |
| `tipo` | no | modello (`a6m`, `fubuki`…); se manca, quello giusto per parte ed epoca |
| `da` | no | da dove arriva (e da dove rinasce) |
| `rinasce_s` | no | dopo quanti secondi chi muore torna da `da`. Senza, muore e basta: è così che una battaglia va avanti all'infinito |

**Già fatti** (22/12): `carro`, `jeep`, `contraerea`, `caccia`, `bombardiere` (solo `pattuglia`; per gli aerei `tipo` è obbligatorio e
`punto` è un nome in `punti`, la sua quota è quella della pattuglia). **Ancora no**: `colonna`.
**Navi e sbarchi** (23/12, `flotta.gd`, `sbarchi.gd`, `rotte_mare.gd`): una voce `nave` elenca in `navi` gli id delle navi della missione e in `posti` dove stanno
rispetto alla prima, che guida; `compito` `pattuglia` (con `punto`, `raggio_m`) o `sbarca` (con `largo`), `base` dove si ritira chi è ferito, `rinascono` e
`rinasce_s` da dove e quando torna chi affonda. Ingaggiano, silurano, si riparano e girano attorno alle isole da sole; una portaerei tiene la rotta mentre qualcuno
decolla. Una voce `sbarco` ha `da` (la nave), `punto` (la spiaggia), `porta` (le squadre che scendono), `ondate`, `ogni_s`. Esempio completo: `dati/modi/midway.json`.
Altri campi: `sparsi_m` (quanto largo nascono), `efficacia` (contraerea, 0–1), `ingaggia_m`, `esperienza`, `quota_m`. Contraerea con
`"tipo": "flak_76"` = cannone a scoppi invece della mitragliera. A terra un nuovo mezzo aspetta di non essere visto entro 1,2 km,
in aria entro 3 km.

**Campagna:** le missioni sopra uno sbarco che non scrivono `agenti` hanno da sole due colonne di carri che si combattono
(`nucleo/agenti/contorno.gd`): niente contraerea né mitragliere, lontano dai bersagli, l'esito non cambia. Per scegliere tu, scrivi la
chiave `agenti` nella missione; `"agenti": []` la lascia senza. `"senza_arma": true` toglie la mitragliera a una squadra.

## Comandarli durante la partita (innesco della missione)
`{"tipo": "agenti", "chi": "loro_carri", "compito": "attacca", "punto": "ponte"}` cambia compito e punto; con `"quanti": n` cambia
quanti devono essere (chi è di troppo non rinasce).
Nelle condizioni, `{"tipo": "vivi", "gruppo": "<id>", "almeno": n}` e `finiti` valgono anche per le squadre di agenti.

Dal codice: `battaglia.schiera.aggiungi(voce)`, `battaglia.schiera.ordina(id, compito, punto)`, `battaglia.schiera.vivi(id)`.

## Regole che valgono sempre
- **Ogni mezzo attivo si colpisce e si distrugge** (Davide, 23/12 11:44): aerei, navi, carri, jeep, cannoni, mezzi da sbarco, in ogni
  missione e battaglia, coi colpi di chi gioca. Un tipo nuovo entra in `prove/nucleo/prova_tutto_si_distrugge.gd`, che lo mette in
  campo e lo abbatte davvero. Navi: bastano le bombe (quelle che la storia tiene a galla le affonda solo chi gioca). I compagni no:
  il fuoco amico è spento. Fumate e sagome finte sono segnali, non mezzi.
- **Non decidono l'esito**: una missione si vince o si perde solo per le condizioni che li nominano. Gli agenti amici non attaccano i
  bersagli della missione e quelli nemici rientrano nel limite di quanti possono stare addosso al giocatore insieme.
- **Partite senza fine**: chi rinasce è un mezzo nuovo con un id nuovo; il morto esce da ogni elenco per id (mezzi, carichi,
  fattori dei colpi, viste, scie, fuochi, motore della missione). Una partita di 40 minuti non cresce.
- **Si rinasce fuori vista**: mai entro 3 km e nel campo visivo di chi gioca; altrimenti si aspetta. Vale anche per le navi.
- **Chi ha colpito chi** si legge dagli eventi (`ABBATTUTO`, `ESPLOSIONE`, navi colpite): `da` è chi ha sparato, e
  `battaglia.schiera.cosa(id)` dice che cos'è il colpito.
- **Deterministici**: stesso seme e stessi comandi, stessa partita (replay e classifiche).
- **Dettaglio secondo la distanza**: vicino sono completi (volo vero, danni, proiettili veri); lontano sono semplici (si muovono e si
  sparano a probabilità). Il passaggio non sposta niente.
- **Tetto da telefono** (aerei completi, navi, mezzi a terra, cannoni): da misurare; fino ad allora non più di 12, 12, 24 e 10.
- Sono solo nelle voci `agenti`: chi non le scrive ha la partita di prima.

## Dove stanno nel codice
`godot/nucleo/agenti/` (area volo-ia, scritta insieme da «Battaglie» e «Volo»). Il disegno dei mezzi a terra in serie sta in
`godot/effetti/agenti/`. Comparse che si vedono e non si possono colpire non ce ne sono più, per richiesta di Davide
(prova `prove/effetti/prova_niente_finto.gd`): non rimetterne.
