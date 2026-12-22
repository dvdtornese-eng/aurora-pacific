# op4-g2 · Fino al tramonto

*UNTIL SUNSET. Fra New Georgia e Santa Isabel, 14 novembre 1942. Tardo pomeriggio.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op04.md).

**Fa' arrivare al tramonto almeno quattro trasporti.** Scegliere chi coprire: le navi che vanno ancora, o quella ferma con gli uomini in acqua.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.6 | nave_9 | Un cacciatorpediniere fermo in mezzo al mare, dal pelo dell'acqua, con la luce d'oro di taglio. Dietro, il trasporto che brucia. Suono: acqua contro lo scafo, voci lontane, il fuoco. |
| 3.6-7.0 | nave_1 | La prima nave della fila, carica, lenta. Dietro di lei le altre, sparse, ognuna per conto suo. Suono: macchine lente, profonde. |
| 7.0-10.0 | gregario_2 | Il Tre, di profilo: non guarda il cielo come dovrebbe, guarda giù. Suono: motore, e un respiro nella radio che nessuno commenta. |
| 10.0-12.0 | giocatore | Il giocatore conta con le dita sul bordo della cabina: si ferma a sette. Suono: solo il motore. |
| 12.0-15.0 | giocatore | Dietro al giocatore: sotto, sette scie bianche sul mare d'oro. La camera si ferma dove comincia il gioco. Suono: il vento. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | -1527, -825 | 3100 | 130 | 95 | il giocatore |
| capo | 1 a6m | +45, +34, +4 da giocatore |  |  |  | rotta |
| tre | 1 a6m | -35, -50, +6 da giocatore |  |  |  | segui giocatore |
| picchia | 2 sbd | -8130, 6054 | 2500 | 45 | 74 | picchiata arizona, shinanogawa |
| scorta_1 | 2 f4f | -300, +250, +450 da picchia |  | 45 | 90 | scorta picchia |
| vivi | 3 tbf | 6579, 2858 | 350 | 292 | 64 | silura nako, kinugawa, yamatsuki |
| relitto | 2 tbf | -1176, -7809 | 350 | 200 | 64 | silura brisbane |
| dal_sole | 4 sbd | -5706, 1854 | 1900 | 72 | 74 | picchiata nako, kinugawa, yamatsuki, yamaura |
| solo | 1 sbd | -2491, 4614 | 1900 | 55 | 74 | picchiata hirokawa |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| hirokawa | trasporto | 227, 974 | 130 | 11 |
| nako | trasporto | -821, 356 | 130 | 11 |
| kinugawa | trasporto | 704, -62 | 130 | 11 |
| yamatsuki | trasporto | -235, -654 | 130 | 11 |
| yamaura | trasporto | -1118, -612 | 130 | 11 |
| arizona | trasporto | -2129, -807 | 130 | 11 |
| shinanogawa | trasporto | -699, -1500 | 130 | 11 |
| brisbane | trasporto | -3309, -2124 | 130 | 0 |
| kawakaze | cacciatorpediniere | -3438, -1814 | 118 | 0 |
| hayashio | cacciatorpediniere | 1762, 1478 | 130 | 11 |

Finché manca il modello giusto: `f4f` usa `f6f`, `hayashio` usa `fubuki`, `kawakaze` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase convoglio |  |
| 0:00 | nuovo obiettivo: convoglio |  |
| 0:01 |  | io: «Stamattina erano undici. Ne conto sette.» |
| 0:06 |  | io: «Dietro, una è ferma e brucia. Un cacciatorpediniere le sta accanto e tira su gli uomini.» |
| 0:14 |  | tre: «Due. Mio fratello è su una di quelle. Non so quale.» |
| 0:20 |  | io: «E adesso le guardo tutte come se fosse quella.» |
| 0:27 | comincia la fase prima_ondata |  |
| 0:27 |  | capo: «Bombardieri! Sud-ovest! In alto! Su!» |
| 0:34 |  | io: «I caccia se li prende lui. A me restano quelli con le bombe.» |
| 0:53 |  | io: «Sono gli stessi da stamattina. Vanno, caricano, tornano. La loro pista è vicina.» |
| 1:15 | cade picchia (giocatore) |  |
| 1:15 |  | tre: «È giù! Uno di meno, Due! Uno di meno!» |
| 1:25 |  | io: «Si ribaltano. Adesso. Quello davanti, ce l'ha ancora.» |
| 1:37 |  | capo: «Indietro! Tornate sulle navi!» |
| 1:37 | cade picchia (giocatore) |  |
| 1:37 | comincia la fase tregua |  |
| 1:45 |  | capo: «Siluranti! Bassi! Davanti!» |
| 1:45 | comincia la fase siluranti |  |
| 1:45 | entra vivi |  |
| 1:45 | entra relitto |  |
| 1:45 | punto di ripresa |  |
| 1:53 |  | io: «Tre da davanti, per quelle che vanno. Due da nord. Quelli vogliono il relitto.» |
| 1:53 | nuovo obiettivo: soccorsi |  |
| 2:01 |  | capo: «Quelli davanti li prendo io! Due, decidi tu!» |
| 2:10 |  | io: «Quella nave è già persa. Ma intorno, l'acqua è piena di teste.» |
| 2:17 |  | tre: «C'è gente laggiù! Due, non possono spostarsi!» |
| 2:27 | cade vivi (capo) |  |
| 2:37 |  | io: «Il mare è piatto. Le scialuppe sembrano unghie, tanto sono piccole.» |
| 2:42 | cade relitto (giocatore) |  |
| 2:57 |  | io: «È in acqua. Vira. Dai, bestione, vira.» |
| 3:04 |  | io: «Laggiù non hanno nemmeno alzato la testa. Continuano a tirare su gente.» |
| 3:04 | cade relitto (giocatore) |  |
| 3:04 | comincia la fase attesa |  |
| 3:04 | obiettivo riuscito: soccorsi |  |
| 3:09 |  | capo: «Il cambio non c'è! Restiamo noi!» |
| 3:12 |  | io: «Guardo la benzina. Poi le navi. Poi smetto di guardare la benzina.» |
| 3:19 |  | io: «Il sole è basso. Se fossi in loro, arriverei da lì.» |
| 3:19 | comincia la fase seconda_ondata |  |
| 3:19 | entra dal_sole |  |
| 3:19 | punto di ripresa |  |
| 3:28 |  | tre: «Nel sole! Sono nel sole!» |
| 3:46 |  | io: «Stavolta non hanno caccia con loro. Allora sono stanchi anche laggiù.» |
| 4:01 | cade dal_sole (giocatore) |  |
| 4:23 | cade dal_sole (giocatore) |  |
| 4:23 |  | capo: «Scendono! In mezzo a loro! Via!» |
| 4:33 |  | io: «I mitraglieri. Di fianco, sempre. Da dietro mai.» |
| 4:45 | cade dal_sole (giocatore) |  |
| 5:07 | cade dal_sole (giocatore) |  |
| 5:07 | comincia la fase quasi_sera |  |
| 5:07 |  | tre: «Capo, ho la benzina per tornare. Non una goccia di più.» |
| 5:13 |  | capo: «Allora restiamo fino a quella!» |
| 5:19 | comincia la fase ultimo |  |
| 5:19 | entra solo |  |
| 5:19 | nuovo obiettivo: ultimo |  |
| 5:19 |  | io: «Un altro. Da solo, a quest'ora. Vuole la prima della fila.» |
| 5:34 |  | io: «È stanco anche lui. Vola dritto, come uno al terzo viaggio.» |
| 5:50 | cade solo (giocatore) |  |
| 5:50 | comincia la fase sera |  |
| 5:50 | obiettivo riuscito: ultimo |  |
| 5:50 |  | io: «Cade piano. Stavolta alla radio non grida nessuno.» |
| 5:51 | obiettivo riuscito: convoglio |  |
| 5:51 | esito: vittoria |  |
| 5:55 |  | io: «Il cacciatorpediniere di testa lampeggia. Non tornano indietro. Avanti.» |
| 6:01 |  | io: «Undici, stamattina. E queste poche vanno avanti, come se niente fosse.» |
| 6:07 |  | tre: «È su una di quelle, vero? Una di quelle che vanno?» |
| 6:13 |  | io: «Sì, gli dico. Una di quelle. Per una volta la radio funziona benissimo.» |
| 6:18 |  | capo: «A casa. La pista è larga venticinque metri. E sarà buio.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 6:23 | 0 | 100% | 0 |
| scarso | vittoria | 7:08 | 6 | 51% | 1 |
| medio | vittoria | 6:24 | 9 | 76% | 3 |
| bravo | vittoria | 5:31 | 9 | 90% | 3 |
| asso | vittoria | 5:17 | 9 | 97% | 3 |
| solo_i_vivi | vittoria | 6:26 | 8 | 81% | 2 |
| distratto | vittoria | 6:06 | 7 | 84% | 2 |
| abbattuto | sconfitta | 4:00 | 4 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Gli attacchi del pomeriggio furono alle 12:50, 14:30, 15:30, 16:10 e un ultimo aereo alle 17:30; alle 17:41 arrivò l'ordine di proseguire. Qui gli ultimi stanno in sei minuti, nella luce della fine. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html) [F23](https://www.history.navy.mil/content/history/nhhc/browse-by-topic/wars-conflicts-and-operations/world-war-ii/1942/guadalcanal/naval-battle-of-guadalcanal/guadalcanal-chronology.html) [F36](https://www.combinedfleet.com/Shinanogawa_t.htm)
- `navi`: Partirono undici trasporti in quattro colonne a undici nodi, con undici o dodici cacciatorpediniere. A sera navigavano ancora Hirokawa, Kinugawa, Yamatsuki e Yamaura, sparpagliati. Qui i cacciatorpediniere sono due. [F35](https://www.usni.org/magazines/proceedings/1956/august/japans-losing-struggle-guadalcanal) [F36](https://www.combinedfleet.com/Shinanogawa_t.htm)
- `gruppi.picchia`: Verso le 15:30 otto SBD della Enterprise, con dodici caccia, colpirono Shinanogawa e Arizona, poi abbandonati. Qui sono due, con due caccia. [F35](https://www.usni.org/magazines/proceedings/1956/august/japans-losing-struggle-guadalcanal) [F36](https://www.combinedfleet.com/Shinanogawa_t.htm)
- `navi.kawakaze`: Il Brisbane fu affondato verso le 14:30; il cacciatorpediniere Kawakaze raccolse 550 uomini. [F36](https://www.combinedfleet.com/Shinanogawa_t.htm)
- `navi.nako`: Il Nako fu affondato nell'attacco delle 16:10; il Suzukaze raccolse 1.100 uomini. [F36](https://www.combinedfleet.com/Shinanogawa_t.htm)
- `gruppi.relitto`: Quattro siluranti TBF, con sei caccia di scorta, trovarono Arizona e Shinanogawa fermi e vicini. Qui sono due e trovano il Brisbane. [F36](https://www.combinedfleet.com/Shinanogawa_t.htm)
- `giocatore`: Gli aerei della Hiyo, da Buin, coprirono il convoglio il 13 e il 14 novembre. All'attacco delle 12:50 i caccia sopra le navi erano sei. [F19](https://www.combinedfleet.com/hiyo.htm) [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.prima_finita`: Alle 16:30 un gruppo di Henderson attaccò senza la scorta promessa: così è la seconda ondata. Gli americani riarmavano a Henderson e tornavano fino al buio. [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-012/h-012-4.html) [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.a_casa`: La pista vicino a Buin era lunga 700 metri e larga 25. [F35](https://www.usni.org/magazines/proceedings/1956/august/japans-losing-struggle-guadalcanal)
- `inneschi.quante`: I cacciatorpediniere raccolsero circa cinquemila uomini, i morti furono circa quattrocento. I quattro trasporti si arenarono la notte dopo; a terra scesero circa duemila uomini. [F35](https://www.usni.org/magazines/proceedings/1956/august/japans-losing-struggle-guadalcanal) [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-012/h-012-4.html) [F5](https://ibiblio.org/hyperwar/AAF/IV/AAF-IV-2.html)

**Inventato per il gioco:**

- I tre piloti sono immaginari, e anche il fratello del Tre.
- Che gli Zero fossero tre e che il cambio non arrivi: è una scena nostra, ispirata agli attacchi in cui sopra le navi c'erano pochi caccia o nessuno.
- Le ondate sono compresse e più piccole. I siluri sulla nave ferma sono nostri: i siluranti veri trovarono altre due navi ferme.
- Una bomba basta a fermare un trasporto.
