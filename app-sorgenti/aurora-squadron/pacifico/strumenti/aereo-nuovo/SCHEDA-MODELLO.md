# Scheda del modello: cosa consegna Davide per un aereo nuovo

*(16/12, resti di N5. Si legge insieme a `AGGIUNGERE-UN-AEREO.md`, che dice cosa ne fa la catena, e a `nuovo-aereo.mjs`, che prepara lo scheletro.)*

Per partire bastano il file e le prime righe. Il resto lo misura chi lavora al codice sul file preparato: ciò che non si sa resta `[DA MISURARE]` nella scheda e `pronto: false` finché manca.

## 1. Il file 3D (obbligatorio)

- Un `.glb` dell'aereo intero (fatto su Meshy o scelto da Davide), con **elica, tettuccio e carrello** per quanto possibile separati o riconoscibili.
- **Licenza chiara**: niente NC, ND, origine incerta. Autore, link e licenza vanno in `CREDITS.md` nello stesso cambiamento; se non si sa, `[DA VERIFICARE]`, mai inventata.
- Meglio con le ruote giù e il muso in una direzione sola: la posa (carrello su, pale ferme) la rifà `prepara-caccia.mjs`.

## 2. I dati dell'hangar (li scrive Davide, in poche righe)

| Voce | Come | Esempio |
| --- | --- | --- |
| `id` | minuscole e cifre, comincia con una lettera; è anche il nome dei file | `f6f` |
| Nome intero | come compare in hangar | `F6F HELLCAT` |
| Sigla | grande nel selettore «◀ P-51D ▶» sopra FLY, **al massimo 8 caratteri** | `F6F` |
| Quando si apre | `free`, `punti` o `premium`, e quanti punti | `punti`, 3000 |
| Frase dell'hangar | una riga, in inglese | `Rugged carrier fighter…` |
| Motore | `merlin` (V12) o `radiale`: è il suono che si sente (altri motori vanno prima aggiunti all'audio) | `radiale` |
| Quanti motori | uno o due: decide le eliche e le canne da misurare | uno |
| Numeri di gioco | i cinque fattori (velocità, beccheggio, virata, danno, corazza; 1 = P-51D). Se non li dà Davide si propongono e restano `[DA VERIFICARE con Davide]` | `0.98, 1.04, 1.06, 1.1, 0.9` |

## 3. Cosa fa il thread, non Davide

Misure sul file preparato (apertura, occhi, camere, canne, eliche, scatole del carrello, tettuccio col pilota dentro), la cabina COCKPIT con Blender, la sagoma del selettore (`crea-sagome.mjs`), i modelli leggeri per la battaglia, i crediti nel menu. La regola del 4/12 vale sempre: niente `pronto: true` senza il tettuccio di vetro col pilota dentro.

## 4. Cosa resta fuori

Il suono di un motore nuovo, le armi d'attacco (bombe, razzi: fase D) e le immagini dell'hangar non fanno parte di questa scheda: se servono, si chiedono a parte.

## 5. Quando è consegnato

`node strumenti/aereo-nuovo/nuovo-aereo.mjs <id> <sigla> "<NOME>"` crea lo scheletro; la build resta ferma (`controlla-aerei.mjs`) finché ogni `[DA MISURARE]` non è rifatto.
