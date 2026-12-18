# Aggiungere un aereo pilotabile

*(12/12, W1 del piano del grande aggiornamento: il registro degli aerei.)*

Ogni aereo che il giocatore può pilotare è **una scheda**, `src/aerei/<id>.js`: tutto quello che il gioco sa di lui
(voce dell'hangar, modello, cabina, occhi del pilota, camere, canne, eliche, tettuccio, come si prepara il modello, lo
stesso aereo nella battaglia, crediti). Più **una riga** in `src/sim/aerei-dati.js` con i numeri che decidono la partita
(velocità, virata, danno, corazza): quella parte sta nella simulazione, che resta pura e uguale per tutti.

Il gioco legge solo il registro: hangar e selettore sopra FLY (`carriera.js`, `CATALOGO`), cambio d'aereo e cabina
(`scena.js`, `hud.js`, `grafica/cabine.js`), costruttori (`grafica/mustang.js` per il P-51D, `grafica/caccia.js` per gli
altri), battaglia (`grafica/carrelli.js`), strumenti (`crea-sagome.mjs`, `prepara-caccia.mjs`, `cuoci-dettagli.mjs`).
Non c'è un altro elenco da tenere in pari.

`strumenti/controlla-aerei.mjs` gira dentro `npm run build`: se una scheda è incompleta, punta a un file che non c'è o
manca dei crediti, **la pubblicazione si ferma** e dice cosa manca.

## La catena, in ordine

Gli strumenti si usano a mano dalla cartella `pacifico/`, con le librerie in una cartella a parte (le istruzioni sono
in testa a `strumenti/prepara-caccia.mjs`). Esempio con un aereo finto `f6f`.

1. **Il modello.** Cosa deve consegnare Davide: `strumenti/aereo-nuovo/SCHEDA-MODELLO.md`. Davide lo fa su Meshy (o lo cerca il thread: regola del 6/12). Licenza chiara (niente NC, ND, origine
   incerta): autore e licenza vanno in `CREDITS.md` nello stesso cambiamento.
2. **La scheda, prima metà.** Copia la scheda di un aereo simile (`src/aerei/p47.js` per un monomotore, `p38.js` per un
   bimotore), cambia `id` (uguale al nome del file, minuscole e cifre), `catalogo` (nome, sigla corta, punti, la frase
   dell'hangar in inglese) e metti `pronto: false`. In `preparazione` misura sul file l'apertura vera (`misura`), il
   `beccheggio`, i `dischi` delle eliche e le scatole del carrello (il significato di ogni campo è in testa a
   `prepara-caccia.mjs`; `SOLO_POSA=1` e `MISURA=1` scrivono i modelli da misurare).
3. **Registralo**: una riga in `src/aerei/index.js` (`import f6f from './f6f.js'` e in `AEREI_GIOCO`) e una riga in
   `src/sim/aerei-dati.js` (i cinque fattori; 1 = come il P-51D). Una riga nuova non cambia le partite con gli altri
   aerei (`node prova.mjs` deve dare la stessa impronta); **cambiare i numeri di un aereo che c'è già cambia la
   simulazione**: allora si alza `VERSIONE_REGOLE` in `src/registro.js`.
4. **`prepara-caccia.mjs`**: `PESANTE=/tmp/f6f-pesante.glb node strumenti/prepara-caccia.mjs f6f originale.glb
   src/modelli/giocatore-f6f.glb` — posa, carrello e pale ferme via, origine sull'asse dell'elica, 20.000 triangoli.
5. **`cuoci-dettagli.mjs`**: `CUOCI=4096 LATO=2048 node strumenti/cuoci-dettagli.mjs giocatore-f6f
   /tmp/f6f-pesante.glb src/modelli/giocatore-f6f.glb` — le texture vere dal modello pieno (prende l'apertura dalla
   scheda).
6. **`togli-isole.mjs`**: `node strumenti/togli-isole.mjs src/modelli/giocatore-f6f.glb --togli` — i pezzi rimasti
   staccati dopo i tagli (`controlla-modelli.mjs` ferma la build se ne resta uno più lungo di 10 cm).
7. **`raddrizza-scritte.mjs`**, solo se sul fianco destro scritte e numeri escono allo specchio (Meshy dipinge il
   modello simmetrico). Oggi conosce solo il P-51D (`MODELLI` lì dentro): per un aereo nuovo si aggiungono le sue
   scatole delle scritte.
8. **La scheda, seconda metà**, misurando sul file preparato (muso verso −z, y in alto, origine sull'asse dell'elica):
   `occhi`, `attacchi` delle visuali (si provano con `?debug`), `bocche` (le canne dell'ala destra), `eliche`,
   `tettuccio` (bordo della cabina, archi del telaio, posto del pilota: il significato è in testa a
   `creaTettuccioDalFile`, in `grafica/tettuccio.js`). **Regola di Davide del 4/12**: visto da fuori l'aereo del
   giocatore ha il tettuccio di vetro trasparente col pilota dentro; finché non ce l'ha, `pronto: false`.
   Se il vetro esce con buchi, schegge nere e il bordo a denti, il guscio di Meshy ha pochi triangoli lunghi e pieghe dei telai in rilievo
   (misura: `|cos| < 0,2` col fuori): `strumenti/a6m46-liscia-vetro.mjs` rilassa la pelle del tettuccio e la rimette sul modello pieno (A6M-46: 32
   triangoli di taglio → 0); poi `assiale: true` e `liscia` basso (2) nella scheda.
9. **La cabina**: l'immagine della visuale COCKPIT si costruisce e si fotografa con Blender
   (`strumenti/cabine/cabina.py`, una funzione per aereo come `p47` lì dentro, poi `converti.py` →
   `src/grafica/cabine/f6f.webp`), e va in `cabina` nella scheda.
10. **La battaglia**: se lo stesso aereo vola anche come gregario o nemico, in `battaglia` il nome del modello in
    `grafica/flotta.js` e le sue scatole del carrello e delle pale ferme; altrimenti `{ modello: 'f6f', carrello: [],
    elica: null }`.
11. **Crediti**: in `crediti.file` tutti i file dell'aereo (modello del giocatore, modello della battaglia, cabina), ognuno
    nominato in `CREDITS.md`; in `crediti.menu` il nome come compare nei crediti del menu (`index.html`).
12. **La sagoma** nel selettore «◀ P-51D ▶» sopra FLY (dal 15/12 una riga sottile, non più una fila): `node strumenti/crea-sagome.mjs` (riscrive `src/menu/sagome.css`; se il muso
    non viene in su, `sagoma.giro` nella scheda).
13. **Controlla**: `node strumenti/controlla-aerei.mjs`, poi `pronto: true` e di nuovo il controllo. Poi le prove di
    sempre (`node prova.mjs`, `controlla-modelli.mjs`, la foto in volo) e il budget di `REGOLE-GRAFICA.md`.

## Cosa controlla `controlla-aerei.mjs`

| Controllo | Quando ferma la build |
| --- | --- |
| Elenco | un file in `src/aerei/` che non è nel registro, un id diverso dal nome del file, un id ripetuto |
| Campi | manca un campo o ha il tipo sbagliato (catalogo, modello, sagoma, cabina, occhi, attacchi, bocche, eliche o elica, tettuccio, preparazione, battaglia, crediti) |
| File | il modello `.glb` o l'immagine della cabina `.webp` non c'è |
| Simulazione | manca la riga in `sim/aerei-dati.js`, un fattore non è un numero positivo, o c'è una riga senza scheda |
| Crediti | un file dei crediti non è in `CREDITS.md`, il nome non è nei crediti del menu |
| Sagoma | un aereo pronto senza la sua sagoma in `src/menu/sagome.css` |
| Regola del 4/12 | un aereo pronto senza tettuccio |

La prova a secco del 12/12 (un F6F finto, un file toccato alla volta): scheda nuova non registrata → ferma; registrata
senza riga della simulazione → ferma; con la riga → passa; modello che non c'è → ferma; `pronto: true` senza sagoma →
ferma; nome del menu che non c'è → ferma.

## Il P-51D è diverso

Il primo aereo (`PRIMO` in `src/aerei/index.js`) ha un costruttore suo, `grafica/mustang.js` (`modello.costruttore:
'mustang'`): ogiva rossa disegnata in codice (`elica.ogiva`), tettuccio a bolla disegnato su misura (`creaTettuccio`,
campi `bordo`, `cima`, `pianta`), superfici di comando che si muovono (`grafica/superfici.js`). Il suo modello si prepara
con `prepara-p51.mjs`, non con `prepara-caccia.mjs`. Gli aerei nuovi usano `costruttore: 'caccia'`.

## Carico sotto le ali, pilota, fazione (16/12)

- `carico` (scheda): `z` unico per tutti i pezzi (assi paralleli alla fusoliera), `ala` = quota del ventre misurata sul modello lungo quella z
  ([[x, y]…], lato destro), `stazioni`: x dei pezzi. Le bombe vanno da dentro a fuori, i grappoli da fuori a dentro (così con 2 bombe + 1 grappolo
  o con 1 bomba + 2 grappoli non si sovrappongono), i razzi dalla punta dell'ala verso l'interno. Per misurare e fotografare:
  `node strumenti/foto-carichi.mjs --foto=cartella` (misure: `--misure=file.json --z='{"p51":-1.56,…}'`). Le stazioni stanno fuori dal carrello e
  dal bimotore; con carico completo non devono toccarsi (distanza ≥ larghezza dei pezzi).
- `tettuccio.pilotaScala` (1 = taglia del P-51D): il pilota si scala attorno alla testa; le cabine larghe dei modelli Meshy vogliono più di 1.
  Foto della cabina: `strumenti/foto-carichi.mjs --cabine --foto=cartella`.
- Gregari e avversari per fazione (regole 51, `sim/lato.js`, nemici3d.js): prova `strumenti/prova-fazioni-browser.mjs` (`AEREI=a6m,f4u`).
