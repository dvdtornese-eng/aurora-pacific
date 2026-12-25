# Missioni diverse nella Battaglia aperta di Midway

**Ramo**: `claude/project-thread-ht7p50` · **Creata**: 2026-12-25 · **Richiesta**: Davide, 25/12 13:13 (registro `docs/godot/RICHIESTE-DAVIDE.md`)

> «all'interno dell'open space battle prevedi proprio una varietà di missioni diverse in modo che io possa vedere sia aerei avversari che aerei
> miei, ma un po' tutti i tipi di aerei […] missioni concorrenti […] mezzi da sbarco, navi […] isole dove ci sono delle basi avversarie»

## Che cosa vede chi gioca

1. **Tanti tipi di aerei (P1).** Ogni ondata, ronda e caccia nemico ha un tipo suo; una parte dei tipi cambia da una battaglia all'altra.
   *Prova*: in poche battaglie di fila compaiono tutti i 28 tipi del gioco; in una sola se ne vedono almeno 14.
2. **Missioni in corso insieme (P2).** Oltre a siluranti e picchiatori: ricognitori, trasporti che atterrano, bombardieri pesanti, caccia che
   mitragliano. Partono, fanno il loro lavoro e tornano, che chi gioca ci badi o no. *Prova*: ognuna finisce da sola almeno una volta.
3. **Basi avversarie sulle isolette (P3).** Ovest (giapponese, con pista vera), Sud (giapponese, con uno sbarco americano), Est (americana).
   Edifici e cannoni si colpiscono e si distruggono; distrutta o no, la base torna quando nessuno guarda. *Prova*: attaccate da soli e da chi gioca.

## Requisiti

- **R1** Obiettivi facoltativi, più d'uno aperto insieme: mai una sequenza. Si rigenera all'infinito.
- **R2** Il tetto degli aerei insieme (`tetto_aerei`, 26) e quello dei mezzi a terra (24) non si alzano: si ruotano i tipi.
- **R3** Solo mezzi veri: tutto si colpisce e si distrugge. Nessun modello nuovo e nessuno costruito in codice.
- **R4** La scena del film resta: Akagi, Kaga e Soryu in fiamme, Hiryu intera, Dauntless proposto, prime ondate già per strada.
- **R5** Tutto nei dati (`dati/modi/midway.json`), con i sistemi che ci sono già.
- **R6** Danni dei colpi nemici spenti, come adesso.

## Riuscita

- **S1** Mai più di 6 s senza un nemico entro 2,5 km (come oggi).
- **S2** Il passo della partita non costa più del 15% in più; nel browser restano sotto i tetti `web` di `tetti.json`.
- **S3** Sul telefono, prima del decollo, al massimo 3 MB in più.
- **S4** Provata su iPhone, iPad (in piedi e di lato) e computer.

## Scelte di gioco (Davide può cambiarle)

Nel giugno 1942 Hellcat, Mustang, Superfortress, Raiden e altri non c'erano: qui ci sono perché li ha chiesti lui. Lo stesso per le basi sulle isolette.
