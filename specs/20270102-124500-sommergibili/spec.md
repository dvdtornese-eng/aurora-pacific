# Sommergibili nella Battaglia aperta di Midway

**Creata**: 2027-01-02

## Che cosa vede chi gioca

1. **Sommergibili veri (P1).** Due americani (classe Gato) e due giapponesi (I-15), unità della battaglia come le altre navi: navigano, si
   colpiscono, affondano. *Prova*: compaiono in mappa e in HUD quando sono in superficie o a quota periscopio.
2. **Emersi e immersi (P2).** Con un aereo nemico vicino o una nave grande in vista scendono per gradi fino alla quota periscopio; dopo il
   lancio vanno a fondo e scappano; poi riemergono. *Prova*: si vedono scendere, con l'acqua che ribolle, e risalire.
3. **Attaccano (P3).** Tre siluri a ventaglio, con scia e impatto come quelli delle navi.
4. **Si fanno cacciare (P4).** I cacciatorpediniere nemici accorrono e lasciano cariche di profondità; da quota periscopio si prendono anche
   con le bombe; emersi, con tutto.

## Requisiti

- **R1** Nessun sistema parallelo: posa, danni, affondamento, vista, siluri, eventi e registro sono quelli delle navi.
- **R2** Ogni scoppio ha una causa: evento della simulazione con chi l'ha causato (`da`); le cariche sono `SCOPPIO_BOMBA` di nome `profondita`.
- **R3** A fondo non li vede e non li tocca niente: mirino, contraerea, siluri, segnali.
- **R4** Partita deterministica: stesso seme, stessa partita.
- **R5** Modelli già fatti con Meshy, con copia lontana e texture piccole per il telefono.

## Riuscita

- **S1** Passo della partita non oltre il 10% in più.
- **S2** Prova automatica `prove/nucleo/prova_sommergibili.gd` verde.
