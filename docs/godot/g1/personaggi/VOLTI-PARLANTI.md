# Personaggi che parlano (bozza per G1, 22/12/2026)

Risposta breve: sì, in Godot i personaggi muovono la bocca a tempo con la voce, senza MetaHuman e senza comprare nulla. È provato con i due piloti
di Meshy di Davide e con il briefing di «Sopra l'atollo» (op3-m1), recitato in inglese e in italiano. Non è ancora stato visto su un iPhone vero.

## 1. Da dove si partiva

- I piloti del gioco attuale (`pilota-usa.glb`, `pilota-giap.glb`, circa 4.200 triangoli) hanno 13 ossa e nessuna forma della bocca. Oggi parlano con una
  macchia scura che si apre e si chiude da sola, sopra il volto.
- Il comandante del debriefing è un disegno piatto: non esiste un suo modello 3D.
- Le voci registrate sono quattro, tutte nel trailer. La radio è solo testo.
- Gli originali di Meshy dei due piloti, sul Mac, hanno 1,4 e 1,2 milioni di triangoli: i volti sono molto buoni e bastano per un primo piano.

## 2. Come funziona

1. **Volto** (Blender): dall'originale si tiene il busto, si alleggerisce, si taglia la linea delle labbra e si aggiungono 12 forme: mandibola, labbra
   chiuse, a imbuto, a bacio, tirate, sorriso, labbro sopra e sotto, sopracciglia su e giù, palpebre. I nomi sono quelli standard di Apple (ARKit).
2. **Voce**: Kokoro legge le frasi. Il file è asciutto; il filtro radio lo mette il gioco.
3. **Bocca**: Rhubarb ascolta la voce e scrive quando le labbra si chiudono, si arrotondano, si aprono. `cuoci_battute.gd` ne fa un'animazione.
4. **In gioco**: `parla(&"op3-m1_briefing")`, e alla fine il segnale `finito`. La bocca insegue l'orologio della voce, quindi resta a tempo anche se il telefono
   perde un colpo. Quando tace, il personaggio batte le palpebre e muove appena la testa.

| Pezzo | Dove |
|---|---|
| `Personaggio`: `parla`, `zitto`, segnali `frase(chiave)` e `finito` | `godot/personaggi/personaggio.gd`, `pilota-usa/`, `pilota-giap/` |
| `Battuta`: voce, movimenti, inizio delle frasi | `godot/personaggi/battuta.gd`, `voci/<lingua>/<chiave>.res` |
| `PalcoBriefing`: luci, fondale, inquadratura, `presenta`, `salta` | `godot/personaggi/palco/` |
| Catena di lavorazione | `godot/strumenti/personaggi/LEGGIMI.md` |
| Prove | `godot/prove/personaggi/` |

La stessa `Battuta`, senza volto, serve alla radio in volo: si usa solo `voce`.

## 3. Quanto pesa

| | Pieno (High, Ultra, Medium) | Leggero (Mobile, Low) |
|---|---|---|
| Triangoli, americano / giapponese | 25.489 / 27.786 | 9.232 / 9.585 |
| Texture in memoria video | 8,8 MB | 2,3 MB |
| File | 3,7 / 3,5 MB | 1,5 / 1,4 MB |
| Una battuta di 20 secondi | 150 KB in tutto | la stessa |

Affiancati a 780 punti di altezza i due livelli si distinguono appena. Per un telefono è poco: nel briefing c'è solo il volto. **Il tempo di disegno su iPhone non è
misurato** `[DA VERIFICARE in G2, con Xcode]`.

## 4. Dove usarli

| Momento | Che cosa si vede | Quando |
|---|---|---|
| Briefing e debriefing | Primo piano pieno, voce e sottotitoli | G2: solo op3-m1 |
| Filmati d'operazione | Lo stesso volto, in cabina o sul ponte | dopo G2, con la campagna |
| Volo, cabina vicina | Mandibola e palpebre sul pilota seduto, solo da vicino | dopo G2; con la maschera d'ossigeno basta la testa |
| Volo, radio | Solo voce, con filtro | G2, thread interfaccia e audio |

## 5. Voci e lingue

| Lingua | Voci maschili di Kokoro | Voto dell'autore |
|---|---|---|
| Inglese americano | michael, fenrir, puck | C+ |
| Italiano | nicola | C |
| Giapponese | kumo | C- |
| Spagnolo, portoghese | alex, santa | senza voto |
| Francese | nessuna maschile | |
| Tedesco | nessuna | |

**Proposta:** voce inglese per gli americani, giapponese per i giapponesi, sottotitoli nelle sette lingue. È anche più credibile per il 1942. L'italiano resta pronto
per confronto. Una voce umana registrata si può mettere al posto di quella sintetica in ogni momento senza rifare il volto.

## 6. Licenze

| Che cosa | Licenza | Va bene in un repository pubblico |
|---|---|---|
| Piloti di Meshy | di Davide (piano a pagamento) | sì |
| Kokoro-82M, modello e voci | Apache 2.0 | sì |
| kokoro-onnx, Rhubarb | MIT; non entrano nel gioco | sì |
| espeak-ng (pronuncia) | GPL-3; usato solo in lavorazione, non distribuito | sì |

**MetaHuman: scartato.** Il contratto dell'Unreal Engine è cambiato il 10 dicembre 2026: ora consente senza royalty i soli prodotti «lineari», che non contengono tecnologia
di Epic. La pagina di MetaHuman dice ancora che i volti si possono usare in ogni motore, ma si appoggia ai termini vecchi. Per un gioco in Godot la posizione non è chiara
`[DA VERIFICARE con Epic]`, e i volti di Meshy la rendono inutile. Fonti: unrealengine.com/eula/unrealengine, unrealengine.com/eula-change-log/unreal, metahuman.com/license.

**Baked Lipsync: non serve.** È gratuito (MIT) e il suo autore lo dichiara adatto fino a Godot 4.8, ma usa nove bocche a scatti e si appoggia allo stesso Rhubarb.
La nostra cottura dà passaggi morbidi senza componenti aggiunti. Non è stato avviato in Godot 4.8. Fonte: store.godotengine.org/asset/fbcosentino/baked-lipsync.

## 7. Che cosa è provato e che cosa no

Provato in Godot 4.8 (`strumenti/prova.sh personaggi`: 7 prove): le 12 forme ci sono in tutti e quattro i modelli; aprire la bocca non muove fronte e casco; su M, B e P le labbra
si chiudono; nessuna forma supera i limiti; bocca e voce distano meno di 5 millesimi di secondo nel 95% dei fotogrammi, anche dopo un blocco di un terzo di secondo; volto intero e testo
libero su iPhone e iPad nei due versi e su Mac. Le foto sono fatte col renderer Mobile e una scheda grafica simulata.

Non provato o provvisorio:

- **iPhone, iPad e Mac veri**: né prestazioni né audio.
- **Pronuncia delle voci**: nessuno le ha ancora ascoltate.
- **Denti e interno della bocca** non vengono da Meshy: sono superfici semplici aggiunte in Blender dallo script, in ombra dietro le labbra. Sono provvisori; vedi il punto 2 sotto.
- **Occhi**: sono dipinti sul volto, quindi lo sguardo non si sposta.

## 8. Prossimi passi

1. **G2**: vedere il briefing sull'iPhone. Accettato se resta a 60 fotogrammi al secondo, se la bocca appare a tempo anche con le cuffie Bluetooth e se Davide approva volto e voce.
2. **Bocca vera**: sostituire denti e lingua con un modello. Candidati gratuiti: un modello della community di Meshy; Google GNM Head (Apache 2.0, con denti, lingua e occhi), da scaricare sul Mac.
   Con gli occhi separati si muove anche lo sguardo.
3. **Comandante**: manca il modello. Prima la community di Meshy, poi i crediti rimasti: volto a labbra chiuse, senza occhiali né pipa, almeno 1 milione di triangoli.
4. **Recitazione**: l'iPhone registra i movimenti del viso con gli stessi nomi delle nostre forme. Per i filmati più importanti Davide potrebbe recitare la parte.
