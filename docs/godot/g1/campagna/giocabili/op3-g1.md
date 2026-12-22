# op3-g1 · Scorta su Midway

*DAWN ESCORT. Trenta miglia a nord-ovest di Midway, 4 giugno 1942. Ore 6:16.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op03.md).

**Porta la guida sopra l'isola e riportala fuori.** Farsi trovare in mezzo: i caccia scendono dall'alto, sparano una volta e tirano dritto. Non serve abbatterli, serve salire prima e stare sulla loro strada.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | giocatore, guardando gregario_1 | Da sotto lo Zero del giocatore, verso l'alto: la pancia chiara vicina e, sopra, i bombardieri come un soffitto. Suono: tanti motori insieme, un ronzio basso e fermo. |
| 3.4-6.4 | gregario_1 | La guida, dal lato del sole: tre uomini sotto un tettuccio lungo, la bomba appesa sotto. Il pilota guarda avanti e non si gira. È lui che bisogna riportare a casa. Suono: un motore grosso, regolare. |
| 6.4-9.0 | gregario_9 | Il Tre dall'alto, piegato di lato per guardare sotto di sé: solo mare, liscio e vuoto. Suono: vento, un colpo di timone. |
| 9.0-12.0 | nemico_1, guardando gregario_1 | Mille metri più su, alle spalle di un Wildcat: laggiù i bombardieri in fila, puntini d'oro, e nessuno che guarda in alto. L'obiettivo stringe. Suono: un altro motore, più acuto, che comincia a salire di giri. |
| 12.0-15.0 | giocatore | Dietro al giocatore: davanti e poco più in alto la fila dei bombardieri, giusta e tranquilla. La camera si ferma dove comincia il gioco, e un attimo dopo il capo grida. Suono: solo il motore. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 a6m | -12557, -15501 | 3490 | 148 | 78 | il giocatore |
| guida | 1 b5n | -12213, -14950 | 3660 | 148 | 74 | bombarda hangar |
| kate | 6 b5n | -110, 0, -8 da guida |  | 148 | 74 | bombarda serbatoi, deposito_nord |
| capo | 1 a6m | +70, +50, +6 da giocatore |  | 148 | 78 | scorta guida |
| tre | 1 a6m | -30, -60, +5 da giocatore |  | 148 | 78 | segui capo |
| altri | 3 a6m | -900, -420, -420 da guida |  | 148 | 78 | scorta kate |
| primi | 2 f4f | -9792, -11188 | 4950 | 328 | 120 | attacca kate |
| alti | 3 f4f | -4376, -7493 | 5100 | 290 | 120 | attacca guida, kate |
| destri | 3 f4f | -6634, -970 | 5000 | 10 | 120 | attacca guida, kate |
| ultimi | 3 f4f | -3200, -500 | 3100 | 300 | 140 | attacca guida |

Finché manca il modello giusto: `f4f` usa `f6f`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase sotto_ai_bombardieri |  |
| 0:00 | nuovo obiettivo: scorta |  |
| 0:01 |  | io: «Da qui sotto i bombardieri sembrano un soffitto.» |
| 0:08 |  | tre: «Due, giù non c'è nessuno. Solo mare.» |
| 0:16 |  | capo: «Sopra! Sono sopra di noi!» |
| 0:16 | comincia la fase sorpresa |  |
| 0:24 | cade kate (copione) |  |
| 0:27 | perde carburante guida |  |
| 0:27 |  | io: «Lì c'era un aereo. Adesso c'è il fumo.» |
| 0:33 |  | tre: «La guida perde benzina! Guarda, la riga bianca!» |
| 0:39 |  | capo: «Su! Davanti ai bombardieri! Più in alto di loro!» |
| 0:46 |  | io: «Tirano una volta e tirano dritto in giù. Quindi devo esserci prima.» |
| 1:00 | entra alti |  |
| 1:07 | comincia la fase prima_picchiata |  |
| 1:07 | nuovo obiettivo: davanti |  |
| 1:07 |  | tre: «Altri! Davanti, in alto! Scendono!» |
| 1:18 |  | io: «Ecco. Adesso per arrivare a loro devono passare da me.» |
| 1:19 | obiettivo riuscito: davanti |  |
| 1:25 |  | tre: «Virano! Non hanno nemmeno sparato!» |
| 1:27 | cade alti (giocatore) |  |
| 1:49 | cade alti (capo) |  |
| 1:58 |  | io: «La guida non si è spostata di un metro. Vola come se niente fosse.» |
| 1:58 | comincia la fase respiro |  |
| 2:08 | entra destri |  |
| 2:15 |  | capo: «Ancora! A destra, in alto!» |
| 2:15 | comincia la fase seconda_picchiata |  |
| 2:33 |  | io: «Passati di nuovo. E io guardavo da sotto.» |
| 2:37 | cade kate (copione) |  |
| 2:37 |  | io: «Un altro. Tre uomini.» |
| 2:49 |  | io: «Eccola. Due isole piatte, e una pista.» |
| 2:49 | comincia la fase atollo |  |
| 2:54 | punto di ripresa |  |
| 2:56 |  | capo: «Cannoni da terra! Noi fuori! Li aspettiamo all'uscita!» |
| 3:10 |  | io: «Loro entrano. Non possono scansarsi, o la bomba sbaglia.» |
| 3:35 |  | io: «Hanno sganciato. Adesso sono leggeri, e vogliono solo tornare.» |
| 3:35 | comincia la fase bombe |  |
| 3:49 | entra ultimi |  |
| 3:54 | bersaglio perso: deposito_nord |  |
| 3:59 |  | tre: «Da sotto! Stavolta salgono da sotto!» |
| 3:59 | comincia la fase da_sotto |  |
| 3:59 | perde carburante guida |  |
| 3:59 | nuovo obiettivo: sotto |  |
| 4:03 | bersaglio perso: hangar |  |
| 4:03 |  | io: «Fumo nero sull'isola. La pista c'è ancora.» |
| 4:07 |  | io: «Seguono la riga bianca. Porta dritto a lui.» |
| 4:13 |  | tre: «Uno brucia! Continua così!» |
| 4:13 | cade ultimi (giocatore) |  |
| 4:23 |  | capo: «Gli sono addosso! Due, adesso!» |
| 4:31 | cade ultimi (giocatore) |  |
| 4:31 | obiettivo riuscito: sotto |  |
| 4:39 |  | io: «Tornano indietro. Hanno finito i colpi, o gli aerei.» |
| 4:39 | cade ultimi (tre) |  |
| 4:39 | comincia la fase ritorno |  |
| 4:46 |  | guida: «La guida alle portaerei. Serve un secondo attacco. Ripeto: un secondo attacco.» |
| 4:47 | obiettivo riuscito: scorta |  |
| 4:47 | esito: vittoria |  |
| 4:54 |  | io: «Un secondo attacco. Quindi oggi si riparte. Anche lui, con quel serbatoio.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 2:49 | 0 | 100% | 0 |
| scarso | sconfitta | 2:49 | 0 | 88% | 0 |
| medio | vittoria | 5:02 | 3 | 85% | 1 |
| bravo | vittoria | 5:02 | 5 | 91% | 3 |
| asso | vittoria | 4:54 | 7 | 97% | 3 |
| insegue | sconfitta | 2:49 | 0 | 92% | 0 |
| non_scende | sconfitta | 4:47 | 2 | 92% | 0 |
| abbattuto | sconfitta | 3:17 | 1 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Il primo avvistamento dei caccia dei Marine è delle 06:16, a circa trenta miglia dall'atollo; le bombe caddero dalle 06:30. Qui passano meno di quattro minuti. [F6](https://ibiblio.org/hyperwar/USMC/I/USMC-I-V-4.html) [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html)
- `gruppi.guida`: Il capo dell'attacco volava su un B5N della Hiryu, la nave i cui bombardieri furono colpiti per primi. Al ritorno il suo aereo aveva un serbatoio bucato. [F2](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-4.html) [F41](https://www.usni.org/magazines/naval-history/2024/june/marine-airs-dark-day-midway)
- `gruppi.guida.pos`: I bombardieri volavano verso i 12.000 piedi, 3.660 metri, in formazione a V. [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html)
- `gruppi.kate.quanti`: 36 B5N, 36 D3A e 36 Zero in tutto; i B5N della Hiryu erano diciotto. Qui sette con la guida, e nessun D3A. [F2](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-4.html) [F6](https://ibiblio.org/hyperwar/USMC/I/USMC-I-V-4.html)
- `giocatore.pos`: Gli Zero erano più in basso dei bombardieri, sotto e dietro: per questo il primo attacco li prese di sorpresa. [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html) [F40](https://historynet.com/the-forgotten-story-of-midways-marine-defenders/)
- `gruppi.primi`: I Marine avevano il vantaggio della quota e quasi tutti fecero un solo passaggio. Per la maggior parte volavano su F2A Buffalo; qui sono tutti F4F. [F6](https://ibiblio.org/hyperwar/USMC/I/USMC-I-V-4.html) [F41](https://www.usni.org/magazines/naval-history/2024/june/marine-airs-dark-day-midway)
- `gruppi.ultimi`: Dei venticinque caccia che difesero la base quindici furono abbattuti e due soltanto rimasero pronti a volare. Che gli ultimi seguano la riga bianca è inventato. [F40](https://historynet.com/the-forgotten-story-of-midways-marine-defenders/) [F41](https://www.usni.org/magazines/naval-history/2024/june/marine-airs-dark-day-midway)
- `bersagli.hangar`: L'hangar degli idrovolanti e i serbatoi dell'isola di Sand furono colpiti e bruciarono. [F6](https://ibiblio.org/hyperwar/USMC/I/USMC-I-V-4.html) [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html)
- `bersagli.deposito_nord`: Un deposito di carburante a nord dell'hangar fu incendiato dai bombardieri. [F6](https://ibiblio.org/hyperwar/USMC/I/USMC-I-V-4.html)
- `inneschi.scoppi`: Le piste rimasero quasi intatte. [F6](https://ibiblio.org/hyperwar/USMC/I/USMC-I-V-4.html) [F7](https://ibiblio.org/hyperwar/USN/USN-CN-Midway/USN-CN-Midway-5.html)
- `inneschi.messaggio`: Il capo dell'attacco comunicò alle portaerei che serviva un secondo attacco. Le parole sono scritte per il gioco. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html)
- `inneschi.si_riparte`: Nel pomeriggio ripartì alla testa di dieci aerosiluranti, con il serbatoio ancora danneggiato. [F2](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-4.html)

**Inventato per il gioco:**

- Il giocatore, il capo e il Tre sono piloti immaginari; la guida non ha nome e le sue parole alla radio sono scritte per il gioco
- I caccia americani qui sono tutti Wildcat: quelli veri erano per la maggior parte Buffalo, un aereo più vecchio di cui non c'è ancora il modello
- Si vedono sette bombardieri dei diciotto della Hiryu, sei Zero e undici caccia nemici; i D3A non ci sono
- Gli attacchi arrivano a ondate ordinate, una da davanti e una da destra; quello vero fu un unico scontro confuso
- Che i caccia seguano la riga bianca all'uscita dall'isola è una scelta del gioco
- Venti minuti di volo diventano meno di quattro
