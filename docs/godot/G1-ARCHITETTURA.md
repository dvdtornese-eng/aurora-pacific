# Architettura del progetto Godot

Le regole pratiche per chi scrive codice stanno in [`godot/CONTRATTI.md`](../../godot/CONTRATTI.md). Qui ci sono le ragioni.

## 1. Lo schema

```
 comandi (tocco, tastiera, controller, IA di prova, replay)
        │  ComandiVolo, 60 volte al secondo
        ▼
 NUCLEO  godot/nucleo/   solo numeri, nessun nodo, stesso risultato ovunque
   Partita → Battaglia: aerei, navi, colpi, IA, danni, missione
        │  stato (posizioni, assetti, danni)          │  Evento (scoppio, colpo, abbattuto…)
        ▼                                             ▼
 SCENA   VistaMezzo, regia, cielo, mare, isole   effetti, audio, radio, HUD, filmati
        ▲
 COMUNE  Impostazioni · Mondo (origine, sole, aria) · Sessione (la partita in corso)
```

Il nucleo non sa che esiste uno schermo. La scena legge e non scrive mai.

## 2. Le scelte

| # | Scelta | Perché | Che cosa si è scartato |
|---|---|---|---|
| A1 | Godot 4.8, GDScript **tipizzato** (una variabile senza tipo non si compila) | richiesto dalla direttiva; il tipo trova gli errori prima di giocare e accelera l'esecuzione | C#: su iPhone è ancora sperimentale |
| A2 | Simulazione separata, a passo fisso di 60 Hz, deterministica | è la parte migliore del gioco di oggi: si confronta numero per numero, dà il replay quasi gratis, si prova senza schermo | logica nei nodi: non si prova e non si ripete |
| A3 | Replay = seme + comandi (6 byte a passo) + versione delle regole | 10 minuti stanno in circa 210 KB; serve anche alle classifiche controllate dal server | registrare le posizioni: 100 volte più pesante e falsificabile |
| A4 | Zero della scena che segue il giocatore, a scatti di 1.024 m | misurato: a 2 km dallo zero la cabina trema 10 volte più che a zero, a 16 km 80 | Godot a doppia precisione: motore da ricompilare per ogni piattaforma, più lento sui telefoni |
| A5 | Forward+ su computer, renderer Mobile su telefoni e tablet | luce e nebbia volumetrica dove si può, fluidità dove serve | un solo renderer per tutti; il browser (vedi piano piattaforme) |
| A6 | Rilievo del terreno come **dato** (`.bin` a 16 bit), letto sia dalla simulazione sia dal disegno | l'aereo tocca la terra che si vede; lo stesso file serve a carta, IA e alberi | quota calcolata in uno shader: la simulazione non la vede |
| A7 | Onde solo visive, mare a quota 0; il moto della nave lo decide la simulazione | sul ponte si atterra, quindi deve essere uguale su ogni macchina | leggere l'altezza dell'onda dalla scheda grafica: arriva in ritardo e cambia da telefono a telefono |
| A8 | Dati in JSON, con la fonte accanto al numero | li leggono anche gli strumenti di controllo e chi non apre Godot | risorse `.tres` scritte a mano: difficili da confrontare |
| A9 | Pezzi montati se ci sono: un'area che manca non rompe il gioco | nove lavori in parallelo, consegne in ordine qualsiasi | una scena unica scritta da tutti |
| A10 | Jolt per i soli rottami; il volo non usa la fisica di Godot | il volo deve essere ripetibile e tarabile | corpi rigidi per gli aerei |
| A11 | Modello di volo nostro, con tre profili (arcade, realistico, personalizzato) sulla stessa interfaccia `ModelloVolo` | si parte dalle formule già giudicate da Davide | JSBSim: licenza LGPL problematica sull'App Store |

## 3. Bilancio di un fotogramma

Da confermare su iPhone in G2: **questi sono limiti scelti, non misure.**

| Voce | iPhone, 60 fps (16,6 ms) | Mac e PC, 60 fps |
|---|---|---|
| Simulazione, un passo con 40 aerei | 4 ms | 4 ms |
| Resto degli script | 2 ms | 3 ms |
| Scheda grafica | 12 ms | 12 ms |
| Chiamate di disegno | 400 | 1.500 |
| Triangoli a fotogramma | 700.000 | 4.000.000 |
| Memoria totale | 1,2 GB | 4 GB |

**Se la simulazione costa troppo.** GDScript è molto più lento di C++. Prima si dirada (i lontani si calcolano meno spesso, già previsto da `VoloLontano`), poi si passa il solo `nucleo/` in C++ con GDExtension, a interfaccia invariata. Lo si decide in G2 con i numeri in mano: il nucleo è separato anche per questo.

## 4. Sicurezza

- Nel gioco non c'è nessuna chiave. L'accesso a Tornil usa un token personale, che scade e si può revocare, tenuto nel portachiavi del dispositivo dove esiste.
- Le classifiche non si fidano del punteggio: il server riceve il replay (seme e comandi) e può rigiocarlo.
- Il gioco funziona senza rete. Un salvataggio si manda solo all'account che lo ha creato.
- Le note sulla sicurezza del server non stanno in questo repository, che è pubblico.

## 5. File pesanti

Gli originali 3D (fino a 2 milioni di triangoli) restano fuori da git, nelle Release del repository, con nome e impronta scritti in `RISORSE.json`. In git entra solo il file pronto per il gioco, sotto i 25 MB.

## 6. Controlli automatici

`godot/strumenti/prova.sh`: struttura e proprietà delle cartelle, nomi doppi, risorse senza licenza, file troppo grandi, compilazione di ogni script e shader, prove di ogni area. Un errore di Godot durante una prova la fa fallire, anche se la prova «passa».
