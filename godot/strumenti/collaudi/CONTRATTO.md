# Collaudi Godot: contratto tra i pezzi

Banco di prova che funziona con **qualunque** progetto Godot del repository (cartella con `project.godot`): controlli, prove, foto confrontate, misure, build per ogni piattaforma. Il progetto non deve contenere niente di suo: il banco ne fa una **copia** in una cartella temporanea, ci mette dentro il motore di collaudo (`addons/collaudo/`) e lavora lì. Così il gioco che si pubblica non contiene codice di prova.

## Regole
1. Niente percorsi assoluti nel codice; niente dipendenze nuove (Node 22 con le sue librerie, GDScript). I programmi vengono da `GODOT=` oppure dal PATH.
2. **Mai modelli 3D costruiti in codice.** Mai password, chiavi, firme o dati personali: il repository è pubblico.
3. GDScript tipizzato ovunque, tabulazioni. Commenti e messaggi in italiano semplice.
4. Ogni controllo ha la sua **controprova**: un caso guasto che deve diventare rosso. Un controllo mai visto rosso non vale. Le controprove stanno in un file `prova-*.mjs` accanto, eseguito a ogni giro.
5. Un programma che finisce bene esce con 0; con difetti trovati esce con 1; se non ha potuto lavorare (manca un programma, un file illeggibile, zero cose controllate) esce con 2. **Mai verde per mancanza di prove.**
6. Ciò che non è stato eseguito si chiama «non verificato», mai «superato».

## Cartelle
| Cartella | Contenuto |
|---|---|
| `collauda.mjs`, `collaudi.json` | comando unico e impostazioni (progetti, formati di schermo) |
| `motore/` | GDScript iniettato nella copia: scatta, misura, esegue le prove |
| `controlli/` | controlli sul progetto senza disegnarlo (script, scene, risorse, modelli) |
| `immagini/` | confronto delle foto con i riferimenti e pagina HTML del resoconto |
| `prestazioni/` | tetti per profilo e giudizio sulle misure |
| `registro/` | ogni difetto già successo e il suo controllo in Godot |
| `piattaforme/` | esportazione e prova su iPhone, iPad, Mac, Android, Windows |
| `godot-prove/riferimenti/<progetto>/<piattaforma>/<formato>/<tappa>.png` | foto approvate |

## Uscite di un giro
`godot-prove/uscite/<progetto>/<piattaforma>/<formato>/` contiene `<tappa>.png` e `rapporto.json`. `piattaforma` è `linux`, `macos`, `ios`, `android` o `windows`; `formato` è una voce di `collaudi.json`. `uscite/` non va in git.

`attesa_di` in `collaudi.json` è il nodo che copre il gioco mentre si apre: le tappe cominciano quando se ne va (`attesa_ms`, al massimo 600 s). Se cambia nome, foto e misure tornano a essere quelle della schermata di caricamento.

```json
{
  "versione": 1, "progetto": "banco", "piattaforma": "linux", "formato": "iphone-lato", "profilo": "mobile", "finito": true,
  "dispositivo": {
    "sistema": "Linux", "versione_sistema": "", "modello": "", "scheda": "llvmpipe", "api": "1.4", "renderer": "mobile", "driver": "vulkan",
    "godot": "4.8-stable", "finestra": [844, 390], "schermo": [844, 390], "scala": 1.0, "area_sicura": [59, 0, 726, 369],
    "processori": 4, "memoria_mb": 16000, "software": true, "debug": true
  },
  "avvio_ms": 1200, "attesa_ms": 20000,
  "tappe": [{
    "nome": "volo", "foto": "volo.png", "fotogrammi": 120,
    "ms": { "mediano": 16.6, "p95": 17.0, "p99": 20.1, "peggiore": 31.0 },
    "cpu_ms": { "mediano": 3.1, "p95": 4.0 }, "gpu_ms": { "mediano": 7.0, "p95": 8.0 },
    "script_ms": 1.2, "fisica_ms": 0.4,
    "chiamate": 81, "chiamate_scena": 60, "chiamate_ombre": 21, "chiamate_schermo": 12, "triangoli": 113800, "oggetti": 60, "pezzi_schermo": 140, "nodi": 210, "nodi_orfani": 0, "particelle": 0,
    "memoria_mb": 60.0, "memoria_video_mb": 120.0, "memoria_buffer_mb": 9.0, "memoria_texture_mb": 90.0, "shader_compilati": 0
  }],
  "errori": [{ "tipo": "script", "testo": "…", "dove": "res://x.gd:12" }],
  "avvisi": []
}
```
`software: true` vuol dire disegnato dal processore (cloud): **tempi e fps non valgono niente**, contano solo conteggi, memoria, errori e foto. Un campo che la piattaforma non sa dare vale `null`, mai 0.

## Prove
File `prova_*.gd` nel progetto, che estendono una classe con `errori: Array[String]`, `note: Array[String]`, `controlli: int`; i metodi cominciano con `prova_` (convenzione già usata dalla prova di volo e IA). Zero controlli = prova fallita.

## Chi scrive
Ognuno scrive **solo** nella propria cartella. Motore, `collauda.mjs`, `piattaforme/`, `godot-prove/banco/` e workflow: coordinatore del thread. Niente commit dagli agenti: li fa il coordinatore.
Nel cloud ci sono 4 processori divisi con altri: un solo Godot per agente alla volta, comandi sotto il minuto dove si può.

## Giri e grafica
Telefoni ed emulatori fanno il piano due volte, dritto e di lato: un'azione con `"dal_secondo_giro": true` riporta il gioco al punto di partenza. Il collaudo passa `--profilo=` del formato e il gioco deve usarlo davvero, altrimenti è rosso.

## Azioni e attese di una tappa

`{"chiama": nodo, "metodo", "argomenti"}` · `{"comando": azione, "premi"}` · `{"tocco": [x, y], "su": nome}` · `{"prova": "res://prove/….gd", "metodo", "argomenti"}` per un aiutante
del progetto (nelle app di prova `prove/` c'è, in quella dei giocatori no) · `"dal_secondo_giro": true` solo dal secondo formato in poi. `attesa` = sessantesimi di secondo;
`disegna` = quanti di quelli, gli ultimi, si disegnano quando non c'è una scheda grafica (il mondo costa oltre 1 s a fotogramma).

## Prova lunga e schermi Retina

`"lunga": "res://prove/….gd"` nel piano: l'aiutante della prova lunga (`--lunga MINUTI`). `comincia()` tiene viva la partita, `in_gioco` è falso mentre carica (quei
fotogrammi non contano), `partite` le conta. `serie.json` ha per ogni minuto fotogrammi al secondo, p95, p99, `gpu_ms` e memoria.
I formati sono in punti: su un Mac Retina il motore raddoppia finestra e tacca. `--scala 2` lo finge altrove; una finestra più grande dello schermo è un errore.

`traccia.json` ha una riga al secondo (con `stato()` dell'aiutante): i cali di pochi secondi nella media del minuto spariscono.

## Quanto costa ogni parte dell'immagine

`--piano prove/prestazioni/pesi.json --formati mac --misura 1`: a scena ferma l'aiutante scritto in `"pesi"` spegne una parte per volta e rimisura; il rapporto e il diario
(`COLLAUDO PESO`) dicono quanti millisecondi si risparmiano. Vale solo con una scheda grafica vera.

`--tappe volo,cambio_scala` esegue solo quelle tappe del piano. `cambio_scala` percorre la risoluzione del 3D in volo: chi rifà le sue texture a ogni cambio e le toglie
mentre il fotogramma le usa ancora lascia un errore del motore, e il collaudo è rosso.

Altri piani: `memoria.json` pesa immagini, maglie e tele dello schermo (righe `COLLAUDO MEMORIA` del diario); `tremolio.json` misura quanto lampeggia l'immagine in movimento
con ogni ingrandimento; `missioni.json --lunga 14` gioca le missioni del menu una dopo l'altra a risoluzione ferma. `nodi.json` da dove vengono i nodi; `vola.json` i secondi da «Vola» al volo e gli scatti nel briefing. `prestazioni/avvio.mjs` apre il gioco senza shader pronti
e poi con, e mostra i vuoti più lunghi.

`'--grafica=--rendering-method gl_compatibility --rendering-driver opengl3_es'` con `MESA_EXTENSION_OVERRIDE=-GL_OES_texture_float_linear` fa da telefono Android con OpenGL
in tre minuti (servono libegl1 e libgles2). La tappa `danni` colpisce di proposito l'aereo di chi gioca: se i segni non si aggiornano è rossa.

## Tappe senza foto

`"foto": false` nel piano scrive `senza_foto: true` nel rapporto: il confronto lo accetta. Una foto che manca senza questa scelta non è mai verde.

## Suono

Nel piano una tappa può chiedere `"suono": true` (si deve sentire qualcosa) oppure un numero, il picco minimo in decibel: `"suono": -8` nella tappa degli spari distingue la mitraglia dal rumore del mare. Il motore registra ciò che esce dal canale finale, quindi sente anche i suoni brevi partiti durante un fotogramma lento.
