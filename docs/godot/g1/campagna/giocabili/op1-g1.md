# op1-g1 · La scorta sopra Luzon

*ESCORT TO CLARK. Clark Field, Luzon, 8 dicembre 1941. Verso le 12:20.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op01.md).

**Riporta a casa i bombardieri: perderne al massimo due su nove.** Parlare con le ali: due colpi a destra e a sinistra per farsi guardare, per fermare il capo, per dire di no.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.8 | gregario_1 | Davanti al capofila: nove bimotori in tre frecce, le ali quasi si toccano, il sole a picco sulle capotte. Vengono verso di noi. Suono: diciotto motori che battono insieme, un tuono che non finisce. |
| 3.8-6.6 | gregario_10 | Il capo, da dietro e di lato: sotto la sua ala i bombardieri, più sotto le montagne di Luzon. Suono: il motore di uno Zero solo, più acuto, e il vento. |
| 6.6-9.5 | gregario_11 | Il Tre di profilo. Si gira verso il giocatore e gli mostra qualcosa di bianco: una polpetta di riso. Suono: la carta del pranzo, vicinissima, come se fossimo in cabina con lui. |
| 9.5-12.0 | gregario_1 | Dall'alto, dietro la formazione: le croci chiare degli aerei sopra le risaie, tutte con la stessa rotta. In fondo, a sud, la pianura di Clark. Suono: i motori più lontani, il vento più forte. |
| 12.0-15.0 | giocatore | Dietro al giocatore: davanti a destra il capo, a sinistra il Tre, sotto i bombardieri. La camera si ferma dove comincia il gioco. Suono: solo il motore, e un respiro. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | 300, -9400 | 5500 | 180 | 80 | il giocatore |
| nell | 9 g3m | 0, -9100 | 5000 | 180 | 74 | bombarda fila_1, fila_2, fila_3 |
| capo | 1 a6m | +70, +45, +8 da giocatore |  |  | 80 | scorta nell |
| tre | 1 a6m | +20, -45, +5 da giocatore |  |  | 80 | segui giocatore |
| altri | 3 a6m | -150, +700, +60 da giocatore |  |  | 80 | scorta nell |
| esercito | 6 ki21 | 3717, -200 | 4100 | 350 | 80 | rotta |
| p40a | 3 p40 | -9260, -7770 | 4300 | 80 | 95 | attacca nell |
| quarto | 1 p40 | -3000, -1300 | 4700 | 345 | 120 | segui tre |
| p40b | 3 p40 | -10800, -13170 | 5700 | 80 | 105 | attacca nell |

Finché manca il modello giusto: `p40` usa `f6f`, `g3m` usa `g4m`, `ki21` usa `g4m`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: scorta |  |
| 0:01 |  | io: «Niente radio. L'abbiamo lasciata a Formosa: diciassette chili in meno.» |
| 0:06 |  | io: «La nebbia ci ha fatto perdere la mattina. Ormai ci aspettano.» |
| 0:11 |  | io: «Ci parliamo con le ali. Due colpi, a destra e a sinistra: guardami, Tre.» |
| 0:16 | batte le ali giocatore |  |
| 0:16 | fa un segno (rovescio): tre |  |
| 0:17 |  | io: «Eccolo. Si è messo a testa in giù. E sta mangiando.» |
| 0:22 |  | io: «Mezza polpetta di riso adesso, mezza al ritorno. Fa sempre così.» |
| 0:30 | comincia la fase dischi_rossi |  |
| 0:30 | fa un segno (ali): capo |  |
| 0:30 |  | io: «Il capo batte le ali: nemici. Bimotori, più bassi, ci vengono incontro.» |
| 0:46 |  | io: «Il capo è già lontano. Da qui non capisco di chi sono quegli aerei.» |
| 0:53 | nuovo obiettivo: ferma |  |
| 0:53 |  | io: «Dischi rossi sulle ali. Sono nostri! Sono dell'Esercito!» |
| 0:59 |  | io: «Le ali. Devo battere le ali vicino a lui, che mi veda.» |
| 1:02 | batte le ali giocatore |  |
| 1:02 | obiettivo riuscito: ferma |  |
| 1:05 |  | io: «Mi ha visto. Ha tirato su il muso. Un altro secondo e...» |
| 1:10 |  | io: «Torniamo sui nostri. Adesso so com'è facile.» |
| 1:16 |  | io: «Clark. Gli aerei sono a terra, in fila. Come a una parata.» |
| 1:17 | comincia la fase clark |  |
| 1:22 |  | io: «La guerra è cominciata da dieci ore. Possibile che non lo sappiano?» |
| 1:27 |  | io: «Poche nuvolette, e tutte molto più sotto. Sparano con quello che hanno.» |
| 1:33 |  | io: «Le bombe vanno giù tutte insieme. Per mezzo minuto non succede niente.» |
| 2:03 | bersaglio perso: fila_1 |  |
| 2:03 | bersaglio perso: fila_2 |  |
| 2:03 | bersaglio perso: fila_3 |  |
| 2:03 | comincia la fase ritorno |  |
| 2:05 |  | io: «Poi la fila degli aerei non c'è più.» |
| 2:09 |  | io: «Gli altri scendono a mitragliare. Noi tre restiamo coi bombardieri. Ordini.» |
| 2:14 | fa un segno (ali): tre |  |
| 2:15 |  | io: «Il Tre batte le ali e indica giù. Vuole andare anche lui.» |
| 2:15 | entra p40a |  |
| 2:20 |  | io: «Le ali, accanto a lui: no, Tre. Resta qui.» |
| 2:27 |  | io: «È andato. Da solo.» |
| 2:29 | comincia la fase prima_ondata |  |
| 2:29 | punto di ripresa |  |
| 2:30 |  | io: «Tre caccia, da ovest, ancora in salita. Muso lungo: non sono nostri.» |
| 2:30 | entra quarto |  |
| 2:47 |  | io: «Non girano nemmeno. Ci hanno presi per i loro.» |
| 2:50 | nuovo obiettivo: tre |  |
| 2:52 |  | io: «Un P-40 dietro al Tre, laggiù. E non ho modo di dirglielo.» |
| 2:58 |  | io: «Preso mentre saliva. Adesso subito indietro, dai bombardieri.» |
| 2:58 | cade p40a (giocatore) |  |
| 3:03 | cade nell (p40a) |  |
| 3:03 |  | io: «Un bombardiere in fiamme. Sono sette uomini.» |
| 3:09 |  | io: «Loro girano larghi. Io giro stretto: questo aereo è nato per farlo.» |
| 3:20 | cade p40a (giocatore) |  |
| 3:41 |  | io: «Quelli rimasti tornano indietro. Non hanno più un campo dove tornare.» |
| 3:48 | entra p40b |  |
| 3:54 |  | io: «Altri tre. Questi sono già in alto.» |
| 3:54 | comincia la fase seconda_ondata |  |
| 3:54 | punto di ripresa |  |
| 4:14 |  | io: «Scendono, sparano e tirano dritto. Devo essere lì prima di loro.» |
| 4:18 | cade p40b (tre) |  |
| 4:19 | cade tre (copione) |  |
| 4:19 | obiettivo fallito: tre |  |
| 4:20 |  | io: «Il Tre ne ha preso uno. Tranquillo, come se mangiasse.» |
| 4:21 | cade p40b (giocatore) |  |
| 4:24 |  | io: «Il Tre. Non l'ha nemmeno visto arrivare.» |
| 4:37 |  | io: «Risalgono. Ancora un giro, poi la benzina finisce anche a loro.» |
| 4:43 | cade p40b (giocatore) |  |
| 4:43 | comincia la fase raduno |  |
| 4:43 |  | io: «È finita. Batto le ali: chi c'è, venga qui.» |
| 4:48 |  | io: «Il capo mi risponde. Si mette alla mia destra.» |
| 4:48 | batte le ali giocatore |  |
| 4:48 | fa un segno (ali): capo |  |
| 4:49 | obiettivo riuscito: scorta |  |
| 4:49 | esito: vittoria |  |
| 4:54 |  | io: «A sinistra resta il posto vuoto. Ne aveva lasciata metà per il ritorno.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:42 | 0 | 100% | 0 |
| scarso | vittoria | 5:34 | 2 | 33% | 3 |
| medio | vittoria | 5:03 | 4 | 68% | 2 |
| bravo | vittoria | 4:40 | 5 | 86% | 3 |
| asso | vittoria | 4:31 | 5 | 96% | 3 |
| salvatore | vittoria | 4:56 | 3 | 76% | 3 |
| distratto | vittoria | 5:18 | 4 | 68% | 1 |
| disobbediente | sconfitta | 4:42 | 0 | 71% | 0 |
| abbattuto | sconfitta | 3:17 | 1 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: 8 dicembre 1941: la prima formazione compare su Clark dopo mezzogiorno, fra le 12:15 e le 12:40 secondo la fonte. Qui si comincia alle 12:20. [F15](https://ibiblio.org/hyperwar/USA/USA-P-PI/USA-P-PI-5.html) [F55](https://airforcemag.com/article/disaster-in-the-philippines/)
- `gruppi.nell`: Verso Clark e Iba partono 108 bimotori della Marina, in formazioni di nove. Qui una sola formazione. [F15](https://ibiblio.org/hyperwar/USA/USA-P-PI/USA-P-PI-5.html) [F16](https://en.wikipedia.org/wiki/Attack_on_Clark_Field)
- `gruppi.esercito`: La scorta alta si butta su una formazione di bombardieri creduti americani e si ferma in tempo: sono dell'Esercito giapponese. Accadde sulla rotta da Formosa, qui è davanti a Clark. [F50](https://acesofww2.com/japan/aces/sakai)
- `gruppi.p40a`: Da Clark si alzano solo pochi P-40, in mezzo alle bombe; un pilota scambia gli Zero per aerei amici finché non sparano. [F15](https://ibiblio.org/hyperwar/USA/USA-P-PI/USA-P-PI-5.html) [F52](https://pacificwrecks.com/people/veterans/keator/index.html)
- `bersagli`: Gli aerei americani sono a terra, allineati; la contraerea scoppia molto sotto i bombardieri. [F15](https://ibiblio.org/hyperwar/USA/USA-P-PI/USA-P-PI-5.html) [F50](https://acesofww2.com/japan/aces/sakai)
- `giocatore`: Gli Zero volano quasi tutti senza radio e si capiscono a gesti. [F53](https://j-aircraft.com/research/gregspringer/radios/radio_systems.htm) [F54](https://historynet.com/myth-of-the-zero)

**Inventato per il gioco:**

- I tre piloti, i loro gesti e tutti i pensieri.
- Che il pranzo si mangi a testa in giù, quel giorno, e che ne avanzi metà.
- Il posto dell'incontro con l'Esercito: quello vero fu molto più a nord, sulla rotta da Formosa.
- I P-40 già in quota: quelli veri arrivarono in ritardo e quasi tutti più in basso.
- Che un aereo si possa fermare o trattenere con due colpi d'ala a pochi secondi dal fuoco.
- Il tempo stretto: il volo vero da Formosa durò ore, e fra una cosa e l'altra passarono minuti.
- Che i bombardieri persi siano due o tre: quel giorno ne cadde al massimo uno.
