# op4-g1 · La rotta lunga

*THE LONG WAY. Lo stretto davanti a Guadalcanal, 7 agosto 1942. Dopo quattro ore di volo.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op04.md).

**Riporta fuori almeno sei bombardieri su nove.** Restare: volare piano accanto a un bombardiere con un motore solo, e svegliare con le ali il gregario che si è addormentato.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-4.0 | gregario_1 | I bombardieri da davanti e dall'alto, stretti, che vengono verso chi guarda. Sotto, mare e foschia. Suono: diciotto motori, bassi, sempre uguali. |
| 4.0-7.2 | giocatore | Il giocatore di tre quarti. Muove le spalle, prova a stirare una gamba che non si stira. Suono: solo il motore, e un respiro lungo. |
| 7.2-10.0 | gregario_11 | Il Tre di profilo: si pulisce la bocca con il guanto. La testa gli va giù per un attimo, e la rialza. Suono: niente di diverso, è questo il punto. |
| 10.0-12.0 | gregario_9 | L'ultimo a destra, da dietro: la postazione di coda, il mitragliere che guarda indietro. Suono: vento. |
| 12.0-15.0 | giocatore | Dietro al giocatore: davanti i bombardieri, e in fondo, piccole, le scie delle navi. La camera si ferma dove comincia il gioco. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | -15554, -1995 | 3755 | 127 | 80 | il giocatore |
| betty | 8 g4m | -15240, -1847 | 3800 | 127 | 80 | bombarda mccawley |
| zoppo | 1 g4m | -60, +150, -6 da betty |  | 127 | 63 | segui betty |
| capo | 1 a6m | +70, +50, +6 da giocatore |  |  | 80 | scorta betty |
| tre | 1 a6m | -65, -60, +8 da giocatore |  |  | 80 | segui giocatore |
| altri | 3 a6m | -200, -420, +350 da betty |  | 127 | 80 | scorta betty |
| primi | 2 f4f | -9425, 407 | 4900 | 283 | 125 | attacca betty |
| veri | 3 f4f | -5321, 2372 | 4700 | 275 | 120 | attacca betty |
| cacciatori_1 | 2 f4f | -2700, 7000 | 2950 | 328 | 120 | attacca zoppo |
| cacciatori_2 | 2 f4f | -8750, -4700 | 3300 | 155 | 110 | attacca zoppo |
| di_passata | 2 f4f | -3500, 7000 | 4200 | 305 | 115 | attacca giocatore |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| mccawley | trasporto | -3500, 7000 | 300 | 12 |
| barnett | trasporto | -2750, 7430 | 300 | 12 |
| elliott | trasporto | -2000, 7860 | 300 | 12 |
| alchiba | trasporto | -3150, 6150 | 300 | 12 |
| hayes | trasporto | -2400, 6580 | 300 | 12 |
| adams | trasporto | -1650, 7010 | 300 | 12 |
| vincennes | incrociatore | -5000, 6700 | 300 | 14 |
| mugford | cacciatorpediniere | -4400, 5100 | 300 | 16 |
| patterson | cacciatorpediniere | -3200, 8900 | 300 | 16 |

Finché manca il modello giusto: `mugford` usa `sims`, `patterson` usa `sims`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase andata |  |
| 0:00 | nuovo obiettivo: scorta |  |
| 0:01 |  | io: «Quattro ore su questo sedile. Le gambe non le sento più.» |
| 0:08 | entra primi |  |
| 0:09 |  | io: «Il Tre ha finito la polpetta di riso. Metà la tiene sempre per il ritorno.» |
| 0:17 |  | io: «Lo stretto è pieno di navi. Le ho contate due volte: due numeri diversi.» |
| 0:24 | fa un segno (ali): capo |  |
| 0:24 | comincia la fase esca |  |
| 0:24 |  | io: «Il capo batte le ali. Lassù, a sinistra. Vengono giù!» |
| 0:32 | cade betty (copione) |  |
| 0:32 |  | io: «Erano nove. Uno è già una riga di fumo.» |
| 0:36 | nuovo obiettivo: resta |  |
| 0:37 |  | io: «Quei due continuano a scendere, e nemmeno tanto forte. Vogliono che li segua.» |
| 0:40 | entra veri |  |
| 0:43 |  | io: «Gli altri tre gli vanno dietro. Va bene. Allora restiamo noi tre.» |
| 0:54 | comincia la fase prima_ondata |  |
| 0:54 | fa un segno (ali): capo |  |
| 0:54 |  | io: «Eccoli, quelli veri. Tre, davanti, a sinistra, e alti.» |
| 1:07 | obiettivo riuscito: resta |  |
| 1:07 |  | io: «Adesso devono prima passare da me. Non gli piace.» |
| 1:16 |  | io: «Uno in meno. Adesso indietro, in fretta: i bombardieri non mi aspettano.» |
| 1:16 | cade veri (giocatore) |  |
| 1:34 | cade veri (giocatore) |  |
| 1:43 |  | io: «I bombardieri sono già piccoli. Sto andando dalla parte sbagliata.» |
| 1:52 | cade veri (giocatore) |  |
| 1:53 |  | io: «Nuvolette nere. Adesso sparano le navi, e i nostri devono andare dritti.» |
| 1:53 | comincia la fase navi |  |
| 1:56 | entra di_passata |  |
| 2:14 |  | io: «L'ultimo a destra. Uno scoppio sotto l'ala, e un'elica si ferma.» |
| 2:14 | un motore fermo zoppo |  |
| 2:24 |  | io: «Sganciano tutti insieme. Adesso mezzo minuto in cui nessuno respira.» |
| 2:52 |  | io: «Colonne bianche, una accanto all'altra. Tutte in acqua. Nemmeno una nave.» |
| 2:58 | comincia la fase ritorno |  |
| 2:59 |  | io: «Gli altri virano verso casa. Lui non gli sta dietro: un motore su due.» |
| 3:02 | entra cacciatori_1 |  |
| 3:05 |  | io: «Il capo batte le ali e me lo indica. Più chiaro di così.» |
| 3:06 | fa un segno (ali): capo |  |
| 3:06 | punto di ripresa |  |
| 3:06 | nuovo obiettivo: zoppo |  |
| 3:11 | comincia la fase zoppo |  |
| 3:11 |  | io: «Altri due, salgono dalle navi. Hanno visto che zoppica.» |
| 3:23 |  | io: «Il suo mitragliere di coda spara a raffiche corte. Conta i colpi.» |
| 3:32 |  | io: «Mi ha sentito dietro. Lo lascia.» |
| 3:37 | cade cacciatori_1 (giocatore) |  |
| 3:52 | entra cacciatori_2 |  |
| 3:55 | cade cacciatori_1 (giocatore) |  |
| 3:59 |  | io: «E due davanti. Ma quanti sono?» |
| 4:21 |  | io: «Virano larghi per andargli in coda. Ho ancora il tempo di mettermi in mezzo.» |
| 4:28 |  | io: «Gli sono addosso! E io sono qui a guardare.» |
| 4:33 |  | io: «Anche questo. Non serve abbatterli tutti. Serve esserci.» |
| 4:38 | cade cacciatori_2 (giocatore) |  |
| 4:56 |  | io: «Tornano indietro. Loro hanno la nave qui sotto. Noi abbiamo quattro ore.» |
| 4:56 | cade cacciatori_2 (giocatore) |  |
| 4:56 | comincia la fase silenzio |  |
| 4:56 | obiettivo riuscito: zoppo |  |
| 5:04 |  | io: «Adesso piano. Se volo come so volare io, lo lascio indietro.» |
| 5:20 | comincia la fase sonno |  |
| 5:20 |  | io: «Il Tre scende. Piano, senza virare. Nessuno l'ha colpito.» |
| 5:29 | nuovo obiettivo: tre |  |
| 5:29 |  | io: «Ha la testa sul petto. Dorme.» |
| 5:34 |  | io: «Niente radio. Devo andargli proprio accanto e battere queste ali.» |
| 5:39 | fa un segno (ali): zoppo |  |
| 5:40 |  | io: «Il mitragliere mi guarda e alza una mano. La alzo anch'io.» |
| 5:44 | batte le ali giocatore |  |
| 5:44 | fa un segno (ali): tre |  |
| 5:44 | obiettivo riuscito: tre |  |
| 5:46 |  | io: «Fa un salto. Guarda me, guarda il mare, e tira su.» |
| 5:53 | fa un segno (rovescio): tre |  |
| 5:53 |  | io: «Si è messo a testa in giù. Stavolta non per mangiare: per stare sveglio.» |
| 6:02 |  | io: «Due isole, e in mezzo un varco. La strada di casa passa di lì.» |
| 6:03 | obiettivo riuscito: scorta |  |
| 6:03 | esito: vittoria |  |
| 6:08 |  | io: «Un motore solo, e noi attorno. Nessuno va più forte di lui.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 1:48 | 0 | 100% | 0 |
| scarso | vittoria | 6:44 | 2 | 48% | 1 |
| medio | vittoria | 6:17 | 7 | 67% | 3 |
| bravo | vittoria | 5:48 | 7 | 83% | 3 |
| ingenuo | sconfitta | 1:48 | 0 | 90% | 0 |
| prudente | vittoria | 5:34 | 3 | 78% | 2 |
| abbattuto | sconfitta | 3:40 | 1 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Partiti da Vunakanau alle 08:06, sganciarono verso le 12:20: più di quattro ore solo per arrivare. [F8](https://img.pacificwrecks.com/unit/ijn/tainan/08-07-42.html)
- `gruppi.betty`: Ventisette G4M in formazione stretta. Qui sono nove, e uno vola da solo in fondo a destra. [F8](https://img.pacificwrecks.com/unit/ijn/tainan/08-07-42.html) [F42](http://angelof.web.fc2.com/sub52.htm)
- `gruppi.betty.pos`: I bombardieri furono visti sopra Savo fra 10.000 e 14.000 piedi, cioè fra 3.050 e 4.270 metri, diretti sui trasporti davanti a Guadalcanal. [F45](https://www.ibiblio.org/hyperwar/USN/USN-CN-Solomons/USN-CN-Solomons-15.html)
- `gruppi.altri`: Diciassette Zero, sei dei quali di scorta ravvicinata. Qui la scorta ravvicinata sono i tre del giocatore e altri tre. [F8](https://img.pacificwrecks.com/unit/ijn/tainan/08-07-42.html) [F42](http://angelof.web.fc2.com/sub52.htm)
- `gruppi.primi`: I Wildcat venivano dalla Saratoga e dalla Enterprise e attaccarono a gruppi, prima e dopo lo sgancio. Che i primi facciano da esca è inventato. [F45](https://www.ibiblio.org/hyperwar/USN/USN-CN-Solomons/USN-CN-Solomons-15.html)
- `inneschi.corte`: Le bombe caddero corte, tutte insieme: nessuna nave fu colpita. [F45](https://www.ibiblio.org/hyperwar/USN/USN-CN-Solomons/USN-CN-Solomons-15.html)
- `inneschi.colpito`: Gli americani videro un bombardiere cadere in mare, uno in fiamme e uno scendere fumando verso le colline. Il motore fermo di questo è inventato. [F45](https://www.ibiblio.org/hyperwar/USN/USN-CN-Solomons/USN-CN-Solomons-15.html)
- `inneschi.soli`: Quattro G4M abbattuti, uno sceso in mare a Buka e uno distrutto all'atterraggio a Rabaul; il Tainan perse due Zero. [F42](http://angelof.web.fc2.com/sub52.htm)
- `inneschi.tre_scende`: Un pilota del Tainan quel giorno restò in volo quasi nove ore. Il sonno del Tre è inventato. [F46](https://warfarehistorynetwork.com/article/saburo-sakai-zero-ace-over-guadalcanal/)

**Inventato per il gioco:**

- Il pilota del giocatore, il capo e il Tre sono immaginari: sono gli stessi di «La scorta sopra Luzon».
- Che quel giorno volassero senza radio è una scelta del gioco [DA VERIFICARE].
- L'esca dei primi due Wildcat, il motore fermo e il sonno del Tre sono inventati.
- Il volo di andata è già finito quando si comincia, e il rientro è ridotto al primo tratto, fino alle isole.
