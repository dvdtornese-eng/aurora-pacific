# Architettura di Aurora Squadron: Pacific 1942

Una pagina: com'è fatto il gioco, chi possiede cosa, come si controlla. Il dettaglio dei file è in `PROPRIETA.json` (regole di proprietà, controllate dalla build).

## Strati (dall'interno all'esterno)
1. **Simulazione** `src/sim/`: deterministica, senza three.js, senza `Math.random`/`Date.now`. Volo, nemici, armi, navi, missioni, mondo. Se una regola cambia, cambia `VERSIONE_REGOLE` (`src/registro.js`).
2. **Dati di gioco** `src/aerei/` (una scheda per aereo), `src/sim/*-dati.js`.
3. **Disegno** `src/grafica/`, `scena.js`, `nemici3d.js`, `modelli/`: trasforma lo stato della simulazione in immagini (three.js). Non decide mai regole di gioco. L'hangar del menu è una scena 3D a parte (`grafica/hangar3d.js`, usata da `scena.js`).
4. **Effetti e animazioni** `src/grafica/fx/`, `nastri`, `effetti`, kill cam, trailer (`src/apertura/`).
5. **Audio** `src/audio/`, `src/musica/`, `suoni.js`, radio: legge eventi della simulazione, non li cambia.
6. **Interfaccia e campagna** `menu.js`, `hangar.js`, `hud.js`, `carriera.js`, `lingua/`, `sincro.js` (parla col server solo via `/api/…`).
7. **Collante** `src/main.js` (ciclo, HUD, aggancio dei moduli) e `src/registro.js`: file condivisi, modifiche piccole e coordinate dalla Guardia.
8. **Build e strumenti** `vite.config.js`, `strumenti/`, workflow in `.github/`. Esce in `dist/_privato/apps/aurora-squadron/pacifico/`.

Regola di direzione: la simulazione non importa disegno, audio né interfaccia; disegno e audio leggono la simulazione; l'interfaccia può chiamare tutti.

## Aree e agenti fissi (uno per area, in `.claude/agents/`)
| Area | Agente | Possiede |
|---|---|---|
| volo | **Icaro** (`agente-volo`) | modello di volo, aerei e dati, piste, atterraggio/decollo, comandi, rifornimento |
| combattimento | **Marte** (`agente-combattimento`) | nemici, armi, gregari e ordini, navi, sbarco, missioni, carichi, danni |
| mondo3d | **Atlante** (`agente-mondo3d`) | terreno, isole, erba/alberi, navi e portaerei d'epoca, texture, modelli, piloti (aspetto), mare e cielo |
| vfx | **Vulcano** (`agente-vfx`) | esplosioni, fumo, fuoco, acqua, scie, kill cam, trailer e animazioni |
| audio | **Eco** (`agente-audio`) | motori, armi, impatti, ambienti, musica, radio, mixaggio |
| campagna | **Menu** (`agente-campagna`) | menu, hangar, HUD, frecce e indicatori, carriera, lingue, addestramento |
| strumenti | **Officina** (`agente-strumenti`) | Vite, strumenti, catena modelli |
| flusso | **Semaforo** (`semaforo`) | lucchetto e luce verso main, regole dei commit, cancello del workflow |
| qa | **Guardia** (`guardia-qa`) | main.js, registro.js, index.html, workflow, controlli di regressione, rilascio |

Di chi è un file: `node app-sorgenti/aurora-squadron/pacifico/strumenti/controlla-proprieta.mjs --di <file>`. Quali aree tocca un push: `--diff origin/main`. Una modifica in un'altra area si chiede all'agente di quell'area o alla Guardia (`.claude/REGOLE-AGENTI.md`).

## Portabilità (la cartella si può spostare)
- Il gioco usa solo indirizzi relativi (`base: './'`); gli unici indirizzi dalla radice del sito sono quelli del server (`/api/…`, uscita al portale), elencati in `controlla-portabilita.mjs`.
- Gli strumenti ricavano i percorsi dalla propria posizione (`strumenti/comune.mjs`: `PAC`, `REPO`, `RAD`, `playwright()`); nessun percorso del computer nel codice.
- **Controllo automatico** (`npm run build`, ultimo passo; `npm run controlla-portabilita`): copia il repo in una cartella con altro nome e uno spazio nel percorso, compila lì e pretende file identici (stessi nomi, stessi byte); cerca percorsi del computer nei sorgenti e nella build; se c'è un browser apre la build da due indirizzi diversi e pretende stesse risorse, nessun errore, nessuna risorsa mancante.
