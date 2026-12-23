# Laboratorio degli scenari

La carta per schierare flotte, navi, aerei, edifici e cannoni (richiesta di Davide del 23/12). Legge e scrive gli stessi file che
legge il gioco: gli scenari di `godot/dati/modi/` (quelli con `flotte`) e le missioni di `godot/dati/campagna/missioni/`.
Non fa parte del gioco e non viene pubblicato.

```bash
node laboratorio/lab.mjs apri                     # la pagina su http://127.0.0.1:8765/ («Salva» scrive in godot/dati)
node laboratorio/lab.mjs controlla tutti          # navi a terra, edifici in mare, nomi e modelli che non esistono
node laboratorio/lab.mjs forze modi/midway.json   # chi c'è, e in quanti minuti arriva ogni ondata
node laboratorio/lab.mjs foto modi/midway.json carta.png [--zona=x,z,raggio]
node laboratorio/prova.mjs [--pagina]             # le prove (--pagina: trascinare e salvare nel browser vero)
```

- Sulla pagina: tocca per scegliere, trascina per spostare, «Aggiungi», «Copia», «Togli», «Annulla». Nel pannello si cambiano compito,
  bersagli, numeri. Spostare una flotta porta con sé navi, rotta e punti di rientro.
- Salvare cambia solo le righe toccate: il resto del file resta come era scritto. Cambiare una missione può richiedere di rifare le sue
  prove (`godot/strumenti/campagna/`).
- I mezzi a terra e le ronde stanno su un punto con un nome: trascinarli sposta il punto, e con lui chi lo usa.
- Le ondate non hanno un posto sulla carta: si scelgono dall'elenco e si cambiano nel pannello (`da`, `bersagli`, `tipo`, `quanti`).
- I minuti delle ondate sono una stima a volo dritto, all'80% della velocità massima.

**Manca**: l'accesso di Davide dal sito (protetto, solo per lui), e «prova la partita» che faccia correre lo scenario da solo.
