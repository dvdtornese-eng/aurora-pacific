# op4-s2 · Occhi sulla Slot

*EYES ON THE SLOT. A sud di Rendova, isole Salomone, 14 novembre 1942. Mattina.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op04.md).

**Trova gli incrociatori e non perderli finché arrivano i nostri bombardieri.** Pedinare una squadra di incrociatori da nube a nube finché arrivano gli attaccanti.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | giocatore | Dalla coda: il mitragliere seduto all'indietro, un quaderno sulle ginocchia, conta le onde. Suono: il motore, vento, la matita che batte. |
| 3.4-6.6 | gregario_1 | Il secondo Dauntless sopra un tappeto di cumuli bassi: le ombre delle nuvole sul mare, nessuna scia. Suono: due motori che battono insieme e si sfasano. |
| 6.6-10.0 | nave_2 | L'incrociatore che brucia a prua, preso da pelo d'acqua: le torri ferme, il fumo che si piega all'indietro. Dietro, le altre navi in fila. Suono: turbine, fuoco, una voce all'altoparlante. |
| 10.0-12.0 | giocatore | Il giocatore si pulisce gli occhiali con il guanto e guarda la riga dell'orizzonte. Suono: il vento. |
| 12.0-15.0 | giocatore | Dietro al giocatore: nuvole basse a gruppi, e lontanissimo, dove il mare finisce, un filo di fumo. La camera si ferma dove comincia il gioco. Suono: il mitragliere si schiarisce la voce. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 sbd | 4700, 9900 | 1350 | 339 | 85 | il giocatore |
| due | 1 sbd | -35, +55, +6 da giocatore |  |  |  | segui giocatore |
| zero | 3 a6m | -2500, -9500 | 2300 | 170 | 110 | attacca giocatore |
| zero_altri | 3 a6m | -9500, -3500 | 2600 | 110 | 120 | attacca giocatore |
| attacco | 6 sbd | 7000, 8800 | 3600 | 326 | 90 | rotta |
| wildcat | 2 f4f | -300, +250, +200 da attacco |  | 326 | 100 | scorta attacco |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| chokai | incrociatore | -488, -1107 | 295 | 18 |
| kinugasa | incrociatore | 237, -769 | 295 | 18 |
| maya | incrociatore | 963, -431 | 295 | 18 |
| suzuya | incrociatore | 2322, 203 | 295 | 18 |
| isuzu | incrociatore | -765, 198 | 295 | 18 |
| arashio | cacciatorpediniere | -1575, -1614 | 295 | 18 |
| asashio | cacciatorpediniere | 920, -1996 | 295 | 18 |
| michishio | cacciatorpediniere | 1917, -1531 | 295 | 18 |
| kazagumo | cacciatorpediniere | 824, 1049 | 295 | 18 |

Finché manca il modello giusto: `f4f` usa `f6f`, `chokai` usa `haruna`, `kinugasa` usa `haruna`, `maya` usa `haruna`, `suzuya` usa `haruna`, `isuzu` usa `nagara`, `arashio` usa `fubuki`, `asashio` usa `fubuki`, `michishio` usa `fubuki`, `kazagumo` usa `fubuki`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase ricerca |  |
| 0:00 | nave colpita kinugasa (copione) |  |
| 0:00 | nuovo obiettivo: contatto |  |
| 0:01 |  | mitragliere: «Due ore d'acqua. Se vedo un'altra onda, scendo.» |
| 0:09 |  | due: «Trovarli, contarli, non perderli. Ci hanno chiesto solo questo.» |
| 0:20 |  | mitragliere: «Fumo, dritto davanti. Qualcuno è arrivato prima di noi. I Marines, scommetto.» |
| 0:33 |  | due: «Guarda quelle nuvole. Ricordati dove sono. Può servircene una in fretta.» |
| 0:53 | comincia la fase contatto |  |
| 0:53 |  | mitragliere: «Scie! Quattro, cinque… sono di più. Portami più vicino, le devo contare.» |
| 1:14 |  | due: «Scoppi neri! Ci hanno visti! Non volare dritto!» |
| 1:28 |  | mitragliere: «Nove navi! Cinque grandi, quattro piccole. L'ultima sembra piatta… è una portaerei?» |
| 1:28 | comincia la fase rapporto |  |
| 1:28 | punto di ripresa |  |
| 1:35 |  | mitragliere: «Contatto. Nove navi, forse una portaerei. Rotta due nove cinque. Diciotto nodi.» |
| 1:42 |  | due: «Forse? Manderanno tutti contro quella portaerei. Va' a guardarla.» |
| 1:42 | nuovo obiettivo: coda |  |
| 1:46 | entra zero |  |
| 1:47 |  | mitragliere: «Niente ponte di volo! Idrovolanti a poppa, cannoni a prua. È un incrociatore!» |
| 1:52 | obiettivo riuscito: coda |  |
| 1:53 |  | mitragliere: «Correzione. Nessuna portaerei. Quattro incrociatori pesanti, uno leggero, quattro cacciatorpediniere.» |
| 2:14 |  | mitragliere: «Ricevuto. I nostri bombardieri arrivano. Noi dobbiamo solo restare vicini a queste navi.» |
| 2:37 |  | mitragliere: «Caccia! Tre Zero, da nord, sopra di noi! Scegli una nuvola, una qualsiasi!» |
| 2:37 | comincia la fase nascondino |  |
| 2:39 | entra attacco |  |
| 2:39 | entra wildcat |  |
| 3:03 |  | mitragliere: «Altri tre Zero! E le navi hanno preso le misure! La trovi, una nuvola?» |
| 3:03 | entra zero_altri |  |
| 3:09 |  | due: «Ho un buco nella fusoliera. Ci passa un piatto. Volo ancora.» |
| 3:16 |  | mitragliere: «Girano in tondo, là fuori. Aspettano che usciamo.» |
| 3:21 |  | attacco: «Attacco della Enterprise ai ricognitori. Abbiamo sentito il rapporto. Siamo vicini.» |
| 3:27 |  | mitragliere: «Non le vedo più. Metti fuori il naso, solo un momento.» |
| 3:32 |  | due: «Hai guardato la benzina? Alla nave non ci torniamo. Non con questa.» |
| 3:49 |  | attacco: «Dovremmo esserci sopra. Vedo soltanto nuvole. Dove siete?» |
| 3:56 |  | mitragliere: «Troppo tempo qui dentro. Diamo un'occhiata, poi torniamo.» |
| 3:56 | comincia la fase faro |  |
| 3:56 | punto di ripresa |  |
| 3:56 | nuovo obiettivo: faro |  |
| 4:01 |  | mitragliere: «Se sparano a noi, i nostri vedono gli scoppi. Esci, sopra le navi!» |
| 4:09 |  | due: «Adesso sparano tutti a noi. L'idea era questa, vero? Vero?» |
| 4:18 |  | attacco: «Scoppi neri, dritto davanti! Vi vedo. E vedo anche loro. Scendiamo!» |
| 4:18 | comincia la fase picchiata |  |
| 4:18 | obiettivo riuscito: faro |  |
| 4:27 |  | due: «Eccoli. Col sole alle spalle, uno dietro l'altro.» |
| 4:40 |  | mitragliere: «Laggiù tutti i cannoni si girano verso di loro. Poveretti.» |
| 4:55 |  | due: «Dritti giù in mezzo a tutti quegli scoppi. Io non guardo.» |
| 5:40 |  | attacco: «Bombe sganciate. Richiamo.» |
| 5:45 | nave colpita kinugasa (attacco) |  |
| 5:45 | nave colpita chokai (attacco) |  |
| 5:47 | nave colpita kinugasa (copione) |  |
| 5:47 | nave colpita kinugasa (copione) |  |
| 5:47 | nave colpita kinugasa (copione) |  |
| 5:47 | nave colpita kinugasa (copione) |  |
| 5:47 | bersaglio perso: kinugasa |  |
| 5:47 | nave colpita kinugasa (copione) |  |
| 5:48 | comincia la fase silenzio |  |
| 5:48 |  | mitragliere: «Due a segno… tre. Si rovescia. Dio mio. Tutti quegli uomini.» |
| 5:50 | nave colpita kinugasa (attacco) |  |
| 5:50 | nave colpita chokai (attacco) |  |
| 5:50 | obiettivo riuscito: contatto |  |
| 5:50 | esito: vittoria |  |
| 5:55 | nave colpita kinugasa (attacco) |  |
| 5:55 | nave colpita chokai (attacco) |  |
| 5:56 |  | due: «E noi? La nave è troppo lontana. Ho rifatto il conto tre volte.» |
| 6:02 |  | mitragliere: «Allora si va a Guadalcanal. Quel campo l'hanno bombardato stanotte. Speriamo che ci sia ancora.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 4:13 | 0 | 100% | 0 |
| scarso | vittoria | 6:22 | 0 | 55% | 2 |
| medio | vittoria | 6:10 | 0 | 68% | 3 |
| bravo | vittoria | 6:10 | 0 | 81% | 3 |
| asso | vittoria | 6:10 | 0 | 94% | 3 |
| non_guarda | vittoria | 6:11 | 0 | 78% | 2 |
| dorme | vittoria | 6:10 | 0 | 87% | 2 |
| timido | sconfitta | 5:39 | 0 | 96% | 0 |
| sparito | sconfitta | 4:35 | 0 | 96% | 0 |
| abbattuto | sconfitta | 3:07 | 0 | 0% | 0 |

## Che cosa è storico

- `ambiente.ora`: Alle 8:50 due SBD della ricerca dell'alba lanciata dalla Enterprise alle 7:12 trovarono la formazione che aveva bombardato Henderson; alle 9:15 cominciarono a trasmettere. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `ambiente.lat`: Il punto: 8 45 S, 157 10 E, a sud dell'isola di Rendova. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `ambiente.livello`: A nord delle portaerei il tempo era buono: soffitto a 17.000 piedi o più, poche nuvole sparse fra 3.000 e 4.000 piedi, venti leggeri. Parte delle navi era a tratti coperta dalle nuvole. Nel gioco le nuvole sono di più. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `navi`: Con Mikawa: incrociatori pesanti Chokai, Kinugasa, Maya e Suzuya, leggeri Isuzu e Tenryu, sei cacciatorpediniere. I ricognitori ne videro nove: qui sono nove, senza il Tenryu e due caccia. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html) [F32](http://www.combinedfleet.com/kinugasa_t.htm)
- `inneschi.via`: Il Kinugasa bruciava già: poco dopo le 8 gli aerei dei Marines da Guadalcanal gli avevano messo una bomba nella plancia, che accese il deposito di olio leggero a prua. [F23](https://www.history.navy.mil/content/history/nhhc/browse-by-topic/wars-conflicts-and-operations/world-war-ii/1942/guadalcanal/naval-battle-of-guadalcanal/guadalcanal-chronology.html) [F32](http://www.combinedfleet.com/kinugasa_t.htm)
- `inneschi.nove`: Il primo rapporto diceva: nove navi, forse una è una portaerei convertita. Non c'era nessuna portaerei. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.scoppi`: La contraerea fu pesante per venti minuti. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.buco`: L'aereo del secondo pilota tornò con un buco di otto pollici, venti centimetri, nella fusoliera. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.cercano`: Il gruppo d'attacco della Enterprise intercettò i rapporti, trovò le navi alle 11:15 e prima di attaccare cercò la portaerei che non c'era. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `gruppi.attacco`: Diciassette SBD della Enterprise, scortati da caccia. Qui sono sei. [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-012/h-012-4.html) [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.col_sole`: I ricognitori si buttarono col sole alle spalle; qui lo fanno gli attaccanti. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)
- `inneschi.affonda`: Il Kinugasa si rovesciò e affondò alle 11:22, con 511 uomini. [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-012/h-012-4.html) [F32](http://www.combinedfleet.com/kinugasa_t.htm)
- `inneschi.guadalcanal`: I due ricognitori non avevano più benzina per tornare alla portaerei: atterrarono a Henderson Field, a Guadalcanal. [F14](https://www.ibiblio.org/hyperwar/USN/USN-CN-Guadalcanal/USN-CN-Guadalcanal-2.html)

**Inventato per il gioco:**

- La coppia del giocatore è immaginaria e non sostituisce i piloti veri.
- I ricognitori veri avevano una bomba da 500 libbre e la usarono: qui hanno solo le armi di bordo.
- Volavano a 5.000 metri; nel gioco si vola fra le nuvole, a mille.
- Gli Zero sopra gli incrociatori, e gli scoppi della contraerea che fanno da segnale agli attaccanti.
- Le nuvole sono più fitte di quelle di quel giorno.
