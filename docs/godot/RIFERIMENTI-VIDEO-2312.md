# Riferimenti video di Davide (23/12): traccianti, visuali del duello, suoni di guerra

Davide: «come riferimento … una via di mezzo tra realtà e gioco». Sono **solo un riferimento**: niente immagini o audio presi da lì nel gioco o nel repository.

| | Video | Che cos'è |
|---|---|---|
| V1 | `youtube.com/shorts/nORuhEdplzc` (13 s) | cinemitragliera di un P-51 su un treno, colorata; suono **aggiunto dall'autore** |
| V2 | `youtube.com/shorts/l68rqijBZ2A` (18 s) | duello P-51 contro Bf 109, ricostruzione ritoccata (il più vicino a «visuale di gioco») |
| V3 | `youtube.com/watch?v=ycV1JpTTwoI` (31 min) | documentario con filmati veri colorati; guardato a campioni |
| V4 | `youtube.com/watch?v=7t5RnUDseAM` (22 s) | contraerea navale a Midway, filmato d'archivio |

**Metodo e limiti.** Guardati a fotogrammi in un browser, senza scaricarli. L'audio è **misurato** (spettro, ritmo, code), non ascoltato a orecchio. In V3 la voce narrante copre gli spari; in V4 c'è un rombo continuo senza colpi separati: **lo sparo dei cannoni navali non si ricava da qui**. Le percentuali sono rispetto al fotogramma.

## 1. Traccianti (a «Rendere realistici esplosioni, fumo e acqua»)

**Nei video**
- V2: nucleo bianco appena azzurro, senza alone arancio. Trattino lungo 3–9 % della larghezza (V2 è verticale), spesso circa 1 %. Se ne vedono **1–3 insieme**, ognuno per 1–2 fotogrammi.
- V3 (veri): trattini chiari piccolissimi (lunghi 1–1,5 % della larghezza, spessi circa 0,3 %), a catene e grappoli di 10–30; ondulati perché la camera vibra.
- Colpo a segno: punto bianco-giallo tondo, 3 % circa, 0,1–0,2 s. Aereo in fiamme: ellisse arancio compatta col cuore chiaro (3–10 %), poi scia continua da arancio a bianco.
- Contraerea (V4): nuvole **grigio-viola** irregolari, 5–8 % l'una, 10–20 insieme, restano per secondi.

**Oggi** (`effetti/traccianti/`): larghezza 0,7–1,2 % dell'altezza dello schermo; esposizione 0,022 s (circa 20 m di riga); cuore giallo con alone arancio marcato; 8 botte/s per i .50; `LENTO` 0,65. Contraerea bruno-ruggine, sbuffi isolati.

**Da affinare** (Davide ha già scelto sottili e più lenti: non si ricomincia)
1. Larghezza 0,5–0,8 % dell'altezza, tenendo il minimo di 1,8 px del telefono.
2. Cuore più bianco (circa 255,244,214), alone arancio più stretto e debole (circa −30 %). I .50 restano caldi (scelta del 5/12).
3. Riga un po' più corta: `espo` da 0,022 a circa 0,016 s.
4. Numero e velocità **invariati**.
5. Contraerea: tinta verso il grigio-viola (circa 78,72,84) e qualche grappolo più fitto nelle battaglie navali. Costo su iPhone da misurare [DA VERIFICARE].
6. Colpi a segno: invariati (gli piacciono così, «meno fumi»).

Per giudicare: foto prima/dopo dallo stesso punto, su iPhone di lato e in piedi.

## 2. Visuali del duello (a «Rendere appassionante l'inseguimento nel dogfight»)

**Nei video**
- V2: da dietro e poco sopra il nemico. Il nemico occupa circa 5 % della larghezza da lontano, 30 % nell'inseguimento, 70–90 % nel passaggio ravvicinato. Si muove nel 60 % centrale, non è mai inchiodato al centro.
- Orizzonte inclinato di 30–45° quasi sempre; la camera rolla con chi insegue.
- Tremolio: circa 1 % della larghezza (punte 2,7 %). In V1, da cinemitragliera: 0,6 % mentre spara contro 0,4 % a riposo.

**Oggi** (`regia/`): 16 m dietro, 2,7 m sopra, campo 60°. A 200 m un caccia è largo circa 2–3 % dello schermo di lato (calcolo, non misurato). Orizzonte dritto in virata, camera ferma: trema solo per scoppi e colpi presi (**regole di Davide**).

**Da fare**
1. Nemico più grande: quando gli si è in coda entro circa 250 m e si spara, campo da 60° a circa 50° in mezzo secondo, e ritorno. La mira non deve spostarsi.
2. Favorire il passaggio ravvicinato e il nemico che scorre nel quadro, invece di tenerlo fermo al centro.
3. Scelto da Davide con una scheda il 23/12: **«Prova leggera, solo nel duello»**. L'orizzonte si inclina al massimo di 15° con la virata e la camera trema appena mentre si spara, da giudicare giocando. Vale solo nel duello: altrove restano le regole di `regia.gd`. Valori di partenza proposti: un quarto della bancata, con tetto 15° e passaggio morbido; tremolio circa 0,2 % dell'altezza dello schermo (l'aereo resta intero; da dietro trema il mondo, non l'aereo).

## 3. Suoni di guerra e spari (a «Migliorare suoni e musica in volo»)

Quote di energia per banda, in Hz:

| | sotto 120 | 120–450 | 450–1200 | 1200–3000 | 3000–7000 | ritmo | stacco tra i colpi |
|---|---|---|---|---|---|---|---|
| V1, raffica | 6 % | 18–29 % | 21–31 % | 31 % | 11–16 % | circa 20/s | quasi nessuno |
| Gioco, .50 (mix scelto) | 0 % | 46 % | 21 % | 27 % | 5 % | 8/s | 34 dB |
| Gioco, 20 mm | 0 % | 35 % | 31 % | 29 % | 4 % | 6/s | 39 dB |

- V1: raffiche di 0,4–3 s, circa 11 dB sopra il motore; coda −12 dB in 0,15 s e −20 dB in 0,3–0,8 s; rombo del motore continuo sotto.
- V2: motore forte e raffiche brevi (0,6–0,8 s) più brillanti, poco sopra il motore.
- V4: rombo continuo e ovattato, quasi niente sopra 3000 Hz.
- Gioco oggi: cannone navale 66 % fra 120 e 450 Hz, coda −12 dB in 0,16 s; contraerea in 0,31 s. Misure fatte sul ramo `claude/project-thread-yynjdl` (0f51e00a).

**Da fare.** Il timbro e gli 8 colpi al secondo li ha appena approvati: tre varianti numerate, registrate dal gioco, e sceglie lui.
1. Mix scelto con più schiocco fra 3000 e 7000 Hz (circa 12 % dell'energia).
2. Mix scelto con una coda corta (0,15–0,3 s) che riempie lo stacco fra i colpi (da 34 a circa 18 dB).
3. Mix scelto con un secondo crepitio piano (−10 dB) sfalsato a metà, per dare l'idea di più armi (circa 16/s all'orecchio).

In più, nelle battaglie: un fondo di guerra continuo e ovattato (contraerea e motori lontani, filtrato sopra 3000 Hz), più basso di spari e motore. Sotto 120 Hz l'iPhone non suona: non contarci.
