# op3-m2 · Sei Avenger da Midway

*SIX AVENGERS. A nord-ovest di Midway, 4 giugno 1942. Ore 07:05.*

> Pagina generata dai dati di `godot/dati/campagna/`: non correggerla a mano. Il formato è in [FORMATO-MISSIONI.md](../FORMATO-MISSIONI.md), la storia nella [scheda dell'operazione](../schede/op03.md).

**Lancia il siluro contro una nave, poi riporta l'equipaggio a Midway.** Riportare a casa un aereo senza bussola, con il sole sull'ala sinistra, la voce del gregario e il fumo di Midway.

## Sequenza d'apertura

| Secondi | Soggetto | Si vede e si sente |
|---|---|---|
| 0.0-3.4 | gregario_1 | Da dietro e da sopra, gli Avenger vanno verso l'orizzonte velato: in fondo, i primi puntini scuri delle navi. Suono: motori pesanti, vento, la voce del capo. |
| 3.4-6.2 | giocatore | L'aereo del giocatore di tre quarti da dietro: la torretta del mitragliere che gira, la lunga cabina, il sole sulle ali. Suono: un motore solo e il fischio dell'aria sulla torretta. |
| 6.2-9.4 | nave_1 | La portaerei a tutta forza, prua alta, bassa sull'acqua nella foschia; dietro, le scorte. Suono: la prua che taglia il mare, un allarme lontano. |
| 9.4-12.0 | nemico_1, guardando gregario_1 | Alle spalle di uno Zero che si butta: sotto di lui, piccoli sull'acqua, gli Avenger. Suono: motore acuto che sale, il grido del mitragliere. |
| 12.0-15.0 | giocatore | Dalla coda del giocatore la camera scivola dietro e si ferma dove comincia il gioco, con la flotta davanti. Suono: tamburi bassi, senza melodia. |

## Chi c'è e dove comincia

| Gruppo | Quanti e che cosa | Partenza (x, z, oppure avanti, destra, su) | Quota | Rotta | Velocità m/s | Compito |
|---|---|---|---|---|---|---|
| giocatore | 1 tbf | -10465, -9425 | 1220 | 320 | 82 | il giocatore |
| prima | 3 tbf | +150, -70, +14 da giocatore |  |  |  | silura hiryu |
| seconda | 2 tbf | +55, +30, +6 da giocatore |  |  |  | silura hiryu |
| sei | 1 tbf | +18, -34, +3 da giocatore |  |  |  | silura hiryu |
| b26 | 4 b26 | -14300, -8900 | 500 | 328 | 98 | silura akagi |
| zero_a | 6 a6m | -13900, -14100 | 2300 | 143 | 105 | attacca prima, seconda, giocatore |
| zero_b | 4 a6m | -19500, -15500 | 1800 | 150 | 100 | attacca b26 |
| zero_coda | 2 a6m | -17500, -21800 | 1500 | 90 | 95 | pattuglia hiryu |

| Nave | Classe | Partenza (x, z) | Rotta | Nodi |
|---|---|---|---|---|
| hiryu | portaerei | -17504, -19836 | 60 | 28 |
| akagi | portaerei | -20123, -18290 | 60 | 28 |
| nagara | incrociatore | -15956, -16435 | 60 | 28 |
| scorta_est | cacciatorpediniere | -14837, -18679 | 60 | 28 |
| scorta_ovest | cacciatorpediniere | -18821, -15337 | 60 | 28 |

Finché manca il modello giusto: `b26` usa `b25`, `hiryu` usa `portaereiGiap`, `akagi` usa `portaereiGiap`, `nagara` usa `trento`.

## Come va, secondo per secondo

Prova a secco con il giocatore finto di bravura media. I tempi veri li darà il gioco.

| Tempo | Succede | Radio |
|---|---|---|
| 0:00 | comincia la fase avvicinamento |  |
| 0:00 | nuovo obiettivo: siluro |  |
| 0:01 |  | capo: «Navi all'orizzonte. Quindici miglia. Vedo le portaerei.» |
| 0:09 |  | mitragliere: «Caccia! In alto, ci vengono addosso!» |
| 0:15 |  | capo: «Tutti giù! Motore al massimo, fino a pelo d'acqua!» |
| 0:15 | comincia la fase discesa |  |
| 0:34 |  | capo: «Bene. Restiamo qui. Da sotto non ci arrivano.» |
| 0:40 | cade prima (copione) |  |
| 0:40 |  | sei: «Ne hanno preso uno dei nostri. È andato giù dritto.» |
| 0:43 | comincia la fase contraerea |  |
| 0:45 |  | capo: «Contraerea davanti. Bassi, e non scartate.» |
| 1:00 | cade seconda (copione) |  |
| 1:00 |  | mitragliere: «Un altro colpito, a destra! Sono dappertutto!» |
| 1:07 |  | sei: «Bimotori a sinistra. Sono dei nostri! Vanno dentro anche loro!» |
| 1:26 |  | capo: «La portaerei a destra, quella è nostra. Tenetelo fermo.» |
| 1:32 | cade b26 (copione) |  |
| 1:32 | cade b26 (copione) |  |
| 1:37 |  | sei: «Il capo è caduto! Avanti, Sette, avanti!» |
| 1:37 | cade prima (copione) |  |
| 1:37 | cade prima (copione) |  |
| 1:50 | il giocatore sgancia su hiryu |  |
| 1:50 | comincia la fase uscita |  |
| 1:50 | cade seconda (copione) |  |
| 1:53 |  | sei: «Adesso via! Basso, non guardare indietro!» |
| 2:22 |  | mitragliere: «La bussola è a pezzi. Il quadro non c'è più. Da che parte è casa?» |
| 2:22 | comincia la fase inseguimento |  |
| 2:22 | strumenti spenti: bussola, mappa |  |
| 2:22 | punto di ripresa |  |
| 2:29 |  | sei: «Sette, qui Sei. Ci sono ancora. Vieni a destra e seguimi.» |
| 2:37 |  | mitragliere: «Due Zero dietro al Sei! Andiamo da lui!» |
| 2:37 | nuovo obiettivo: copri_sei |  |
| 2:55 |  | mitragliere: «Sta virando... Mancata. Le è passato accanto.» |
| 2:59 |  | sei: «Non me li tolgo! Sette, dove sei?» |
| 3:03 | cade zero_coda (giocatore) |  |
| 3:16 |  | sei: «Stai andando a sud, Sette. Vieni a sinistra, verso il sole.» |
| 3:16 | comincia la fase ritorno |  |
| 3:25 | cade zero_coda (giocatore) |  |
| 3:25 | obiettivo riuscito: copri_sei |  |
| 3:25 |  | sei: «Me l'hai tolto. Grazie, Sette. Adesso andiamo a casa.» |
| 3:31 |  | sei: «Ancora un po' a sinistra. Hai il sole dietro, non va bene.» |
| 3:46 |  | sei: «Stai andando a sud, Sette. Vieni a sinistra, verso il sole.» |
| 4:01 |  | sei: «Ancora un po' a sinistra. Hai il sole dietro, non va bene.» |
| 4:06 |  | sei: «Così. Il sole sull'ala sinistra. Tienilo lì.» |
| 4:31 |  | mitragliere: «Fumo! Fumo nero, laggiù! È Midway!» |
| 4:31 | comincia la fase fumo_di_midway |  |
| 4:56 |  | controllo: «Aereo a nord-ovest di Midway, identificatevi.» |
| 5:02 |  | sei: «Due Avenger, Midway. Soltanto due.» |
| 5:36 | obiettivo riuscito: siluro |  |
| 5:36 | esito: vittoria |  |
| 5:36 | comincia la fase casa |  |
| 5:36 |  | controllo: «Vi vediamo. Venite dentro. Bentornati a casa.» |

## Come finisce, a seconda di chi gioca

| Giocatore finto | Esito | Durata | Abbattuti | Corazza alla fine | Stelle |
|---|---|---|---|---|---|
| fermo | sconfitta | 3:35 | 0 | 29% | 0 |
| scarso | vittoria | 6:01 | 0 | 15% | 1 |
| medio | vittoria | 5:50 | 2 | 44% | 2 |
| bravo | vittoria | 5:35 | 2 | 68% | 3 |
| asso | vittoria | 5:35 | 0 | 85% | 3 |
| solo | vittoria | 5:59 | 0 | 41% | 3 |
| lontano | sconfitta | 0:54 | 0 | 93% | 0 |
| abbattuto | sconfitta | 1:48 | 0 | 0% | 0 |

## Che cosa è storico

- `giocatore.pos[1]`: I sei Avenger volavano a 4.000 piedi (1.220 m). [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html) [F21](https://www.usni.org/magazines/proceedings/1964/october/torpedo-squadron-eight-other-chapter)
- `giocatore.rotta`: Rotta 320 gradi veri, mai cambiata. [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html) [F21](https://www.usni.org/magazines/proceedings/1964/october/torpedo-squadron-eight-other-chapter)
- `giocatore.velocita`: 160 nodi (82 m/s) in crociera. [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html) [F21](https://www.usni.org/magazines/proceedings/1964/october/torpedo-squadron-eight-other-chapter)
- `gruppi.prima.formazione`: Due sezioni di tre aerei; qui prima, seconda e sei insieme fanno i sei veri. [F21](https://www.usni.org/magazines/proceedings/1964/october/torpedo-squadron-eight-other-chapter)
- `ambiente.ora`: Portaerei avvistate verso le 07:00, a circa 15 miglia; la caccia attaccò quasi nello stesso momento. Qui la distanza è accorciata a 12 km. [F21](https://www.usni.org/magazines/proceedings/1964/october/torpedo-squadron-eight-other-chapter)
- `inneschi.giu`: Picchiata a tutto gas fino a circa 200 piedi (60 m). [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html) [F21](https://www.usni.org/magazines/proceedings/1964/october/torpedo-squadron-eight-other-chapter)
- `gruppi.b26.quanti`: Quattro B-26 attaccarono la Akagi nello stesso momento; ne tornarono due. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html) [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html)
- `navi.hiryu`: Gli Avenger andarono sulla Hiryu, alla loro destra, e la nave schivò i siluri. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html) [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html)
- `navi.nagara`: L'aereo che tornò, senza più comandi, lanciò sull'incrociatore leggero Nagara e lo mancò. [F1](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-006/h-006-3.html) [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html)
- `inneschi.fuori`: Bussola e quadro strumenti distrutti. [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html) [F21](https://www.usni.org/magazines/proceedings/1964/october/torpedo-squadron-eight-other-chapter)
- `gruppi.zero_coda.quanti`: Due Zero inseguirono l'aereo per circa dieci minuti, poi finirono i colpi e tornarono indietro. Qui un minuto. [F21](https://www.usni.org/magazines/proceedings/1964/october/torpedo-squadron-eight-other-chapter)
- `inneschi.tieni_cosi`: Il pilota tornò orientandosi con il sole. [F21](https://www.usni.org/magazines/proceedings/1964/october/torpedo-squadron-eight-other-chapter)
- `bersagli.serbatoi`: Midway si riconobbe da lontano per la colonna di fumo nero dei depositi in fiamme. [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html) [F21](https://www.usni.org/magazines/proceedings/1964/october/torpedo-squadron-eight-other-chapter)
- `ambiente.livello`: Nubi sparse e buona visibilità all'andata; la foschia è una scelta di gioco, perché il fumo si veda tardi. [F3](https://history.navy.mil/about-us/leadership/director/directors-corner/h-grams/h-gram-072/h-072-1.html)

**Inventato per il gioco:**

- Il giocatore pilota un settimo TBF immaginario: nella realtà erano sei
- Il Sei che parla per radio e fa strada: l'aereo che tornò davvero era solo e con la radio muta
- Il siluro del giocatore: se arriva a segno non scoppia, così la storia resta quella vera
- La rotta di ritorno è accorciata
