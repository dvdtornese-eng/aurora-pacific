# Battaglia infinita (`atollo`)

Un volo libero con tutto insieme: flotte, duelli, bombardieri, siluranti, sbarchi, basi e contraerea sulla laguna di Truk. Non finisce:
chi gioca fa quello che vuole e smette dalla pausa («Finisci la battaglia»), coi punti salvi. Richiesta di Davide del 22/12.

| Che cosa | Dove |
|---|---|
| Lo scenario: mappa, ora, nuvole, rotte, basi, da dove si parte | `godot/dati/modi/laguna.json` |
| Quale scenario oggi (occasioni con dal/al, per esempio Natale) | `godot/dati/modi/scenari.json` |
| Chi c'è sempre, episodi, pesi, stelle | `godot/modi/atollo.gd` (`ModoAtollo`) |
| La regia: chi arriva, quando, obiettivi, punti, grado | `godot/nucleo/missione/infinita.gd` (`Infinita`) |
| Chi esce e chi torna senza farsi vedere | `godot/nucleo/missione/riserve.gd` (`Riserve`) |
| Primato | `Archivio.fine_infinita`, chiave `infinita` della carriera (partite, record, episodi) |

**Un'altra occasione**: un file nuovo accanto a `laguna.json` con `"da": "laguna"` e le sole chiavi che cambiano, più una riga in `occasioni`.
Nessun codice.

**Regole**
- Nessun momento vuoto: mezzo secondo senza un nemico entro 2,4 km, o sei secondi con uno solo, e parte uno dei tre gruppi di cacciatori.
  `prove/modi/prova_atollo_vuoti.gd` gioca tre partite e si ferma se il vuoto supera 6 secondi.
- Si combatte sotto le nuvole (base a 650 m): `quota_caccia_m` della scena vale per tutti i caccia; se chi gioca sale, chi insegue resta 350 m sotto.
- La battaglia a terra sta sulla pista di Eten: le altre isole hanno il bosco e i carri sotto gli alberi non si vedono.
- Si rientra solo dove nessuno guarda: navi ed edifici a 9 km o fuori vista, aerei ad almeno 3,5 km.
- Al massimo 17 aerei e 11 navi insieme. Gli aerei caduti si lasciano andare dalla memoria: 40 minuti simulati, 138 MB fermi.
- Lo stato sta nei campi con un tipo (`Copia`), quindi un ritratto della partita riparte identico.
- Stelle: 3, 8 e 15 obiettivi riusciti. Nella fase di prova (`FaseProva.SENZA_DANNI`) chi gioca non cade: la finisce lui.

**Provare**
- `prove/modi/prova_atollo.gd`: rotte in acqua, memoria, ritorni, momenti vuoti, punti, fine.
- `prove/modi/lunga.tscn -- --minuti=40 --seme=7 [--aereo --carico --episodi --fermo --danni]`: partita lunga, una riga al minuto.
- Filmato con suono: `SCENA=res://prove/giocate/gioca.tscn strumenti/mondo/scatta.sh --renderer gl_compatibility --profilo=web --res 1054x486
  --passo 20 --uscita F.avi --missione=atollo --aereo=f4u --seme=2 --tocco=1.25 --filmato --fino=37 --foto=DIR` (senza scheda grafica circa 1,3 s a fotogramma).

**Manca**: carri, jeep e contraerea autonomi (`agenti`, vedi `docs/godot/agenti/AGENTI.md`), poi navi e sbarchi come agenti; fluidità su un iPhone vero
[DA VERIFICARE].
