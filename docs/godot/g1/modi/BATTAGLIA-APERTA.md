# Battaglia aperta (`atollo`)

Midway, 4 giugno 1942, sempre lo stesso schieramento: due flotte lontane che non si vedono, l'atollo in mezzo, ognuno col suo compito. Chi gioca
va dove vuole e smette dalla pausa («Finisci la battaglia»), coi punti salvi. Richieste di Davide del 22 e 23/12 (R01-R07 di `docs/godot/DIRETTIVA-2312.md`).
Nel codice restano i nomi di prima: modo `atollo`, chiave `infinita` della missione.

| Che cosa | Dove |
|---|---|
| Lo scenario: chi c'è, dove sta, che compito ha | `godot/dati/modi/midway.json` (lo legge e lo scrive anche `laboratorio/`) |
| Quale scenario oggi (occasioni con dal/al) | `godot/dati/modi/scenari.json` |
| Da scenario a missione | `godot/modi/atollo.gd` (`ModoAtollo`) |
| Chi parte da ponti e piste: ondate e ronde | `godot/nucleo/missione/ondate.gd` (`Ondate`) |
| La regia: obiettivi, cacciatori, punti, grado | `godot/nucleo/missione/infinita.gd` (`Infinita`) |
| Flotte e sbarchi che agiscono da soli | `godot/nucleo/agenti/` (`Flotta`, `Sbarchi`, `RotteMare`), `docs/godot/agenti/AGENTI.md` |
| Chi esce e chi torna senza farsi vedere | `godot/nucleo/missione/riserve.gd` (`Riserve`) |

**Un'altra occasione**: un file accanto a `midway.json` con `"da": "midway"` e le sole chiavi che cambiano, più una riga in `occasioni`. Nessun codice.

## Il file dello scenario
Posizioni in metri `[x, z]` (x est, z sud), quote in `[x, quota, z]`, rotte in gradi.

| Chiave | Contenuto |
|---|---|
| `ambiente` | come in una missione; `luci: true` = navi e piste pronte ad accendersi, col buio soltanto |
| `area`, `partenza{usa,giappone}`, `punti` | zona di volo, da dove si parte da ogni parte, posti con un nome |
| `flotte[]` | `id, nome, parte, compito` (`pattuglia` con `punto` e `raggio_m`; `sbarca` con `largo`), `inizio, rotta, nodi, base, rinascono[], rinasce_s`, `navi[]` = `id, tipo, classe, posto` (metri avanti e a destra di chi guida), `resiste` (bombe) |
| `edifici[]`, `cannoni[]` | come `bersagli` e `contraerea` di una missione; `gruppo` = `stazioni` o `aeroporto` |
| `cannoni[].respiro` | quanto dura la pausa fra due raffiche di una mitragliera (1 = come in campagna; a Midway 2, perché i pezzi sono tanti) |
| `a_terra[]` | voci `agenti`: carri, jeep, mezzi da sbarco |
| `ondate{parte}` | `prima_s`, `ogni_s`, `in_volo_insieme`, `giro[]`: a turno `id, compito` (`bombarda`, `picchiata`, `silura`, `mitraglia`), `contro` (`navi`, `stazioni`, `aeroporto`), `bersagli[]` in ordine, `da[]` (ponti o piste), `tipo, carico, velocita, quota_m, scorta`, `quanti` = [di partenza, in più a ogni grado, al massimo], `gia_per_strada` = a che punto del viaggio è quando si comincia |
| `ronde[]` | i caccia sopra una flotta o un'isola: `da[], dove, raggio_m, quanti, pausa_s` |
| `cacciatori`, `assi` | chi viene a cercare chi gioca |
| `episodi{parte}` | gli obiettivi: `che` (`affonda`, `distruggi_edifici`, `distruggi_squadra`, `difendi_squadra`), `su[]`, `pista` (`difesa` o `attacco`), `peso, punti, entro_s`, `carico: true` = solo con le bombe. Fermare le ondate loro e scortare le nostre nascono da sole da `ondate` |
| `piste`, `tetto_aerei`, `quota_caccia_m` | di chi è ogni pista, quanti aerei insieme, fin dove salgono i caccia |

## Regole
- Le ondate partono solo da ponti e piste veri e chi cade si rimpiazza con un decollo. Una portaerei affondata non manda nessuno finché non ne arriva
  un'altra. Fanno eccezione chi è già per strada all'inizio, la ronda che era lì prima che chi gioca arrivasse e i cacciatori, che compaiono fuori vista dalla
  parte del loro ponte più vicino, e solo se è a galla.
- Niente battaglia dipinta sullo sfondo, qui e in tutto il gioco (`prova_niente_finto.gd`): ciò che si vede si può colpire.
- Le flotte restano ad almeno 9 km una dall'altra, il doppio di quanto tirano le navi del gioco. Le distanze sono molto più corte di quelle vere, che erano di centinaia di chilometri [scelta di gioco].
- Nessun momento vuoto: mai più di 6 secondi senza un nemico entro 2,5 km.
- Chi non è vicino a nessuno si calcola più di rado (gruppi oltre 5 km, navi oltre 4,5): 3-4 ms a passo con 28 navi e 26 aerei su questo computer; su un
  iPhone vero [DA VERIFICARE].
- Lo sbarco giapponese a Midway era previsto e non avvenne: qui c'è perché si possa fermare [scelta di gioco]. Fonti della composizione: `fonti` nel file.
- Stelle: 3, 8 e 15 obiettivi riusciti. Nella fase di prova (`FaseProva.SENZA_DANNI`) chi gioca non cade: la finisce lui.

## Provare
- `prove/modi/prova_atollo.gd` (schieramento, compiti, ondate, distanze, nomi, guida, memoria), `prova_atollo_vuoti.gd`, `prove/nucleo/prova_rotte_mare.gd`,
  `prova_notte_pioggia.gd` (luci mai di giorno), `node laboratorio/lab.mjs controlla`.
- `prove/modi/lunga.tscn -- --minuti=5 --seme=7 [--aereo --carico --episodi --ondate --fermo --danni]`: partita lunga, una riga al minuto.
- Foto da un punto scelto: `prove/foto/vedi.tscn … --missione=atollo --solo_volo=1 --secondi=22 --accanto=akagi:900:170:35`.

## Contraerea (23/12)
14 pezzi a terra nelle postazioni di sacchi dell'isola: 6 da 76 sui bordi, 8 mitragliere attorno a porto, depositi e piste. Navi: portaerei,
corazzate e incrociatori hanno 127 e mitragliere; cacciatorpediniere americani 127, giapponesi mitragliere (`ModoAtollo._flotte`). I Marines
avevano 76 e mitragliere ([Marines at Midway](https://ibiblio.org/hyperwar/USMC/I/USMC-I-V-3.html)); posizioni esatte e armamento per
classe semplificati [DA VERIFICARE]. Distrutta l'arma o affondata la nave, il suo fuoco finisce (`prova_contraerea_vera`).
Le scorte restano dov'erano: allargarne l'anello toglieva un terzo dei colpi a segno.
