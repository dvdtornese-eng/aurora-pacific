# op6-g1 · Operazione I

*OPERATION I-GO. Davanti a Tulagi, Isole Salomone, 7 aprile 1943, ore 15.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op06.md).

**Riporta fuori almeno sei bombardieri.** Scendere in picchiata accanto ai Val e proteggerli quando escono bassi e lenti.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-4.2 | gregario_1 | Il Sette da davanti, guardando indietro come guarda il mitragliere: il posto dietro, la coda, e gli Zero che seguono. Suono: vento, un motore solo. |
| 4.2-7.6 | giocatore | Il giocatore di tre quarti: ecco il muso di cui parla il mitragliere. |
| 7.6-10.5 | gregario_2 | Tutti e nove da davanti, stretti, con le nuvole sotto. Suono: i motori insieme. |
| 10.5-13.0 | giocatore | Dietro al giocatore: davanti i bombardieri. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | 9980, -16760 | 3460 | 240 | 84 | il giocatore |
| sette | 1 d3a | -250, +215, +10 da comandante |  | 240 | 82 | rotta |
| comandante | 1 d3a | 9716, -16377 | 3400 | 240 | 82 | rotta |
| prima | 2 d3a | -120, +30, +8 da comandante |  | 240 | 82 | rotta |
| seconda | 3 d3a | -150, -160, +12 da comandante |  | 240 | 82 | rotta |
| terza | 2 d3a | -170, +150, +12 da comandante |  | 240 | 82 | rotta |
| capo | 1 a6m | +70, -60, +14 da giocatore |  | 240 | 84 | scorta sette |
| tre | 1 a6m | -65, +60, +8 da giocatore |  | 240 | 84 | segui giocatore |
| altri | 3 a6m | -250, -420, +260 da comandante |  | 240 | 84 | scorta comandante |
| primi | 4 f4f | 4900, -13300 | 4200 | 64 | 125 | attacca seconda, terza |
| tuffo | 2 f4f | 11500, -17500 | 4100 | 240 | 170 | attacca seconda |
| asso | 1 f4f | 6500, -15600 | 1300 | 250 | 160 | attacca terza |
| ultimi | 3 f4u | -6500, -7000 | 1300 | 335 | 130 | attacca sette |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| kanawha | petroliera | 3000, -12500 | 250 | 8 |
| tappahannock | petroliera | 3800, -11100 | 230 | 12 |
| farenholt | cacciatorpediniere | 2200, -13900 | 240 | 18 |
| sterett | cacciatorpediniere | 4900, -13600 | 250 | 14 |
| adhara | trasporto | 700, -10700 | 220 | 10 |

Finché manca il modello giusto: `farenholt` usa `fletcher`, `sterett` usa `sims`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase andata |  |
| 0:00 | nuovo obiettivo: scorta |  |
| 0:01 |  | coda: «Qui il Sette. Dal sedile dietro ti vedo il muso. Bella vista.» |
| 0:06 |  | coda: «Io sto girato indietro. I posti non li vedo arrivare. Li vedo andar via.» |
| 0:08 | entra primi |  |
| 0:13 |  | capo: «Wildcat, davanti e in alto! Quattro. Rompeteli prima dei bombardieri!» |
| 0:13 | comincia la fase primi |  |
| 0:26 |  | capo: «Bene, adesso vogliono te. Però non restare qui: guarda i bombardieri.» |
| 0:33 | cade primi (giocatore) |  |
| 0:49 | entra tuffo |  |
| 0:49 |  | coda: «Altri due dietro di noi, scendono! Non li tiene nessuno!» |
| 0:58 | cade tuffo (giocatore) |  |
| 0:58 |  | capo: «Hanno mollato i bombardieri. Adesso raggiungili!» |
| 1:03 |  | capo: «Le navi sparano. Passateci in mezzo, non virate.» |
| 1:20 |  | capo: «Si tuffano! Giù con loro, accanto a loro!» |
| 1:20 | comincia la fase picchiata |  |
| 1:20 | comincia la fase picchiata |  |
| 1:20 | nuovo obiettivo: giu |  |
| 1:40 |  | coda: «Ti vedo! In picchiata io guardo il cielo. E ci sei tu!» |
| 1:41 | obiettivo riuscito: giu |  |
| 1:50 | cade comandante (copione) |  |
| 1:55 |  | coda: «La petroliera brucia! Il comandante... non l'ho visto risalire.» |
| 1:55 | nave colpita kanawha (copione) |  |
| 1:55 | nave colpita kanawha (copione) |  |
| 1:55 | nave colpita kanawha (copione) |  |
| 2:02 |  | capo: «Adesso sono bassi e lenti, tutti verso ovest. Il nostro lavoro è questo.» |
| 2:02 | comincia la fase uscita |  |
| 2:08 |  | coda: «C'è una riga bianca dietro di noi. È benzina. Bella, però.» |
| 2:08 | punto di ripresa |  |
| 2:08 | perde carburante sette |  |
| 2:08 | nuovo obiettivo: sette |  |
| 2:10 | entra asso |  |
| 2:16 |  | coda: «Dietro, a destra! È uno solo. Uno contro tutti noi!» |
| 2:17 | comincia la fase asso |  |
| 2:22 |  | capo: «Si gira contro di te. Questo sa volare.» |
| 2:30 |  | coda: «Non molla. Quasi mi piace.» |
| 2:34 | perde carburante asso |  |
| 2:34 | entra ultimi |  |
| 2:34 |  | capo: «Fuma. Se ne torna verso Tulagi.» |
| 2:39 |  | capo: «È finito in acqua. Agita un braccio, è vivo. Lascialo stare.» |
| 2:39 | cade asso (copione) |  |
| 2:44 | comincia la fase ultimi |  |
| 2:44 |  | capo: «Corsair, da sinistra, bassi! Tre!» |
| 2:51 |  | coda: «Ho finito i colpi. Li miro lo stesso, così non lo sanno.» |
| 3:09 |  | coda: «Tre puntini, in fila. Hanno imparato ad aspettare.» |
| 3:21 |  | coda: «Sono qui dietro! Gli vedo la faccia!» |
| 3:37 |  | capo: «Sette. Sette, rispondi.» |
| 3:37 | cade sette (copione) |  |
| 3:37 | obiettivo fallito: sette |  |
| 4:01 |  | capo: «Uno dei primi è giù. In acqua.» |
| 4:01 | cade prima (copione) |  |
| 4:07 |  | io: «Mi hanno preso. Vola ancora. Niente strappi, adesso.» |
| 4:14 |  | capo: «Tornano indietro. È finita. Rallentate, restate con loro.» |
| 4:14 | comincia la fase silenzio |  |
| 4:20 |  | io: «Il muso adesso non me lo guarda più nessuno.» |
| 4:28 |  | capo: «Contate i bombardieri.» |
| 4:29 | obiettivo riuscito: scorta |  |
| 4:29 | esito: vittoria |  |
| 4:32 |  | capo: «Ricontateli.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 3:16 | 0 | 100% | 0 |
| scarso | sconfitta | 4:25 | 2 | 33% | 0 |
| medio | vittoria | 4:38 | 2 | 59% | 2 |
| bravo | vittoria | 3:56 | 7 | 81% | 3 |
| abbattuto | sconfitta | 2:46 | 3 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il gruppo 582 attaccò le navi davanti a Tulagi verso le 15:00, attraverso le nuvole; il radar delle Russell aveva visto l'incursione verso le 14:00. [F17](https://img.pacificwrecks.com/date/1943/04/07.html) [F45](https://warfarehistorynetwork.com/article/jfks-first-brush-with-death/)
- `gruppi.comandante`: Il gruppo 582 mandò diciotto Val e ne perse quattro, compreso quello del capo della formazione. Qui sono nove, e il modo in cui cade è inventato. [F17](https://img.pacificwrecks.com/date/1943/04/07.html)
- `gruppi.altri`: Centodieci Zero scortavano sessantasette Val, partiti da portaerei e da basi a terra. [F45](https://warfarehistorynetwork.com/article/jfks-first-brush-with-death/)
- `gruppi.primi`: Da Guadalcanal si alzarono settantasei caccia: Wildcat, Corsair, P-38 e P-39. [F17](https://img.pacificwrecks.com/date/1943/04/07.html) [F45](https://warfarehistorynetwork.com/article/jfks-first-brush-with-death/)
- `gruppi.asso`: Il tenente James Swett, alla prima missione di combattimento, seguì i Val nella picchiata e poi ne attaccò altri da solo; con il motore colpito scese in acqua a Tulagi e fu salvato. Qui non ha nome e il suo volo è inventato. [F17](https://img.pacificwrecks.com/date/1943/04/07.html) [F46](https://npshistory.com/publications/wapa/npswapa/extContent/usmc/pcn-190-003122-00/sec7.htm) [F47](https://thisdayinaviation.com/tag/aichi-d3a-type-99)
- `navi.kanawha`: La petroliera Kanawha fu attaccata da quindici picchiatori poco dopo le 15, colpita da cinque bombe e portata in secca. [F17](https://img.pacificwrecks.com/date/1943/04/07.html) [F45](https://warfarehistorynetwork.com/article/jfks-first-brush-with-death/)
- `navi.farenholt`: Attorno al cacciatorpediniere Farenholt caddero almeno tre bombe vicine; altre sfiorarono la Tappahannock e l'Adhara. [F17](https://img.pacificwrecks.com/date/1943/04/07.html)

**Inventato per il gioco:**

- I tre Zero, il mitragliere del Sette e tutte le loro parole.
- Come cade il comandante della formazione, e che un Val perda carburante.
- Il pilota americano solo ricorda ciò che fece Swett, ma il suo volo è nostro e non ha nome.
- Le navi sono messe vicine: quel giorno erano sparse nello stretto.
