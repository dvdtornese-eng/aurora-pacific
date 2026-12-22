# op5-m1 · Fulmini sopra Buna

*LIGHTNING OVER BUNA. Buna, Nuova Guinea, 27 dicembre 1942. Mezzogiorno.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op05.md).

**Abbatti almeno due bombardieri in picchiata.** Uscire con la velocità: con uno Zero alle spalle non si vira, si corre dritti in picchiata, poi si ridà tutto alla quota.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | giocatore | Dietro e sopra la Sezione Rossa: quattro code doppie, il mare chiaro sulla barriera e la costa verde davanti. Suono: otto motori regolari, il vento. |
| 3.4-6.4 | gregario_1 | Il capo, da davanti: il muso con le armi tutte insieme, le due eliche che girano una contro l'altra. Guarda in basso. Suono: due motori vicini, puliti. |
| 6.4-9.8 | nemico_1 | Dietro ai bombardieri, tremila metri: sei aerei in due V, la bomba sotto la pancia, la costa che si avvicina. Suono: motori più rauchi, lontani. |
| 9.8-11.8 | giocatore | Il giocatore di profilo, fra i due motori: gira la testa verso il basso. Suono: il respiro nella maschera, poi le manette. |
| 11.8-15.0 | giocatore | Dietro al giocatore: sotto il muso, piccoli e scuri contro il mare, i bombardieri. La camera si ferma dove comincia il gioco. Suono: il vento che cresce. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 p38 | -5349, -12463 | 3850 | 116 | 148 | il giocatore |
| capo | 1 p38 | +80, -50, +6 da giocatore |  |  |  | rotta |
| tre | 1 p38 | -60, +120, +15 da giocatore |  |  |  | segui giocatore |
| quattro | 1 p38 | -120, +175, +20 da giocatore |  |  |  | segui tre |
| vala | 3 d3a | -2047, -12162 | 3000 | 142.9 | 80 | rotta |
| valb | 3 d3a | -90, +190, +10 da vala |  |  | 80 | rotta |
| scorta | 3 a6m | -150, -250, +380 da vala |  |  | 90 | scorta vala |
| alti | 3 ki43 | -1300, +250, +550 da giocatore |  |  | 140 | segui giocatore |
| ombra | 1 ki43 | -560, +215, +110 da giocatore |  |  | 125 | segui quattro |
| ultimi | 4 ki43 | -1500, +200, +900 da giocatore |  |  | 140 | attacca giocatore |
| bianca | 2 p38 | +4600, +250, +900 da giocatore |  |  |  | attacca ultimi |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|

Finché manca il modello giusto: `d3a` usa `b5n`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase in_quota |  |
| 0:00 | nuovo obiettivo: bombardieri |  |
| 0:00 |  | capo: «Rossi, davanti a noi, in basso. Sei bombardieri, e gli Zero seduti sopra.» |
| 0:06 |  | p40: «Fulmini, qui i P-40, più in basso. Quegli Zero sono troppo alti per noi.» |
| 0:12 |  | capo: «Dateci un minuto. Ve li portiamo giù noi.» |
| 0:17 |  | capo: «Due, a te i bombardieri. Attraversali una volta, veloce, ed esci dall'altra parte.» |
| 0:18 | comincia la fase primo_tuffo |  |
| 0:29 |  | tre: «Gli Zero ci hanno visti. Guarda come salgono. Troppo tardi, ragazzi.» |
| 0:34 | cade vala (giocatore) |  |
| 0:35 |  | quattro: «Il Due ne ha preso uno! È andato in pezzi!» |
| 0:39 | entra alti |  |
| 0:39 | comincia la fase in_coda |  |
| 0:41 |  | capo: «Due, Zero dietro di te. Non virare. Muso giù, manette avanti, dritto.» |
| 0:47 |  | tre: «Guarda indietro, Due. Non ti stanno dietro.» |
| 0:51 | comincia la fase risalita |  |
| 0:51 |  | capo: «Adesso tira su. Cambia quella velocità in quota, tutta.» |
| 1:22 |  | tre: «Ecco. Adesso sono sotto di noi. Aspettavo questa vista dall'estate.» |
| 1:22 | comincia la fase secondo_tuffo |  |
| 1:27 | entra ombra |  |
| 1:27 | nuovo obiettivo: quattro |  |
| 1:28 |  | quattro: «Ne ho uno in coda! Io giro, ma lui gira più stretto!» |
| 1:32 |  | capo: «Quattro, smetti di girare. Due, sei sopra di lui. Piomba su quello Zero.» |
| 1:40 |  | quattro: «Se n'è andato. Grazie, Due. Non giro più. Lo giuro.» |
| 1:41 | cade ombra (giocatore) |  |
| 1:41 | obiettivo riuscito: quattro |  |
| 1:45 | comincia la fase terzo_tuffo |  |
| 1:45 |  | capo: «Ecco di nuovo i bombardieri, dal mare. Due, ancora una volta, dall'alto.» |
| 1:49 | cade vala (giocatore) |  |
| 1:51 |  | tre: «E sono due. Mica male, l'aereo nuovo.» |
| 2:09 |  | tre: «Non guardare gli Zero, Due. Solo quelli con le bombe.» |
| 2:15 |  | quattro: «E tre! Lasciamene uno!» |
| 2:15 | cade vala (giocatore) |  |
| 2:27 |  | tre: «Vanno verso la costa. I cannoni sono proprio lì.» |
| 2:33 |  | cannoni: «Fulmini! Si buttano su di noi! Li abbiamo proprio sopra!» |
| 2:33 | comincia la fase picchiata |  |
| 2:33 | punto di ripresa |  |
| 2:38 |  | capo: «Seguili giù, Due. Quando si raddrizzano sono quasi fermi.» |
| 2:53 |  | cannoni: «Teste basse! Giù la testa, tutti!» |
| 3:15 |  | tre: «Altri quattro, in alto, dietro di te, Due! Vengono per te!» |
| 3:15 | entra ultimi |  |
| 3:15 | comincia la fase in_fuga |  |
| 3:15 | nuovo obiettivo: corri |  |
| 3:20 |  | capo: «Non salire e non girare. Dritto verso sud, con tutto quello che hai.» |
| 3:30 |  | bianca: «Rosso Due, qui Bianco. Ti vediamo. Passaci proprio sotto.» |
| 3:30 | entra bianca |  |
| 3:35 | bersaglio perso: magazzini |  |
| 3:36 |  | cannoni: «Ci hanno presi! Brucia il deposito! I cannoni ci sono ancora!» |
| 3:50 |  | bianca: «Li abbiamo noi, Rosso Due. Adesso puoi guardare indietro.» |
| 3:50 | comincia la fase salvo |  |
| 3:50 | obiettivo riuscito: corri |  |
| 3:52 | obiettivo riuscito: bombardieri |  |
| 3:52 | esito: vittoria |  |
| 3:52 | comincia la fase ritorno |  |
| 3:55 |  | capo: «Rossi, si torna a casa. Belli dritti.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Bersagli in piedi | Corazza alla fine | Stelle |
|---|---|---|---|---|---|---|
| fermo | sconfitta | 5:06 | 0 | 0 su 2 | 100% | 0 |
| medio | vittoria | 4:06 | 4 | 1 su 2 | 89% | 2 |
| bravo | vittoria | 4:06 | 4 | 2 su 2 | 96% | 3 |
| asso | vittoria | 4:06 | 4 | 1 su 2 | 98% | 2 |
| lento | sconfitta | 3:56 | 2 | 0 su 2 | 98% | 0 |
| gira_stretto | vittoria | 4:10 | 6 | 1 su 2 | 71% | 2 |
| lascia_quattro | vittoria | 4:41 | 3 | 0 su 2 | 89% | 1 |
| abbattuto | sconfitta | 1:40 | 1 | 2 su 2 | 0% | 0 |

## Che cosa è storico

- `giocatore.pos[1]`: I P-40 segnalarono gli Zero a 14.000 piedi (4.270 m); quasi tutti i P-38 attaccarono dall'alto. [F24](https://www.mcall.com/1984/03/04/history-buff-researches-career-of-valleys-world-war-ii-ace) [F22](https://rldunn.com/lockheed-p-38-lightning)
- `ambiente.ora`: Combattimento verso mezzogiorno, circa 15 minuti. [F3](https://img.pacificwrecks.com/people/veterans/bong/claim/01.html) [F22](https://rldunn.com/lockheed-p-38-lightning)
- `gruppi.capo`: La prima sezione, Rossa, era di quattro P-38; la Bianca e altre quattro arrivarono dopo. [F22](https://rldunn.com/lockheed-p-38-lightning)
- `gruppi.vala.quanti`: Dodici D3A partirono, sette od otto furono visti; qui sono sei. [F22](https://rldunn.com/lockheed-p-38-lightning) [F23](https://pacificwrecks.com/unit/jaaf/11.html)
- `gruppi.vala.compito`: Bersaglio: l'artiglieria alleata vicino al campo di Buna, che non fu colpita. [F23](https://pacificwrecks.com/unit/jaaf/11.html)
- `gruppi.alti`: Una sezione che stava per attaccare fu presa dall'alto da due gruppi di Zero, quattro e sei. [F22](https://rldunn.com/lockheed-p-38-lightning)
- `gruppi.ultimi`: Bong scappò in picchiata da tre Zero e si raddrizzò all'altezza degli alberi. [F25](https://historynet.com/richard-ira-bong-american-world-war-ii-ace-of-aces)

**Inventato per il gioco:**

- Il giocatore è un tredicesimo pilota immaginario aggregato al reparto; vola nella prima sezione.
- Sei bombardieri invece di dodici, e undici caccia in tutto invece di una quarantina.
- L'ordine dei fatti, le parole, il Quattro che gira stretto e il passaggio sotto la Sezione Bianca.
- La scorta dei bombardieri sono Zero, tutti gli altri Ki-43 con il fulmine dell'11 Sentai. Alla radio sono tutti Zero, come in alcuni rapporti dei piloti.
- I Ki-43 sono la seconda versione, con l'elica a tre pale: lì arrivò nel 1943, a Buna volava ancora la prima.
- Le due posizioni dei depositi vicino ai cannoni.
