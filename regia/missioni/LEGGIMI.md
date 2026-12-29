Missioni e campagne pubblicate dalla Regia. Ogni conferma crea un file; un push su `main` li mette insieme in
`missioni.txt`, che il gioco legge (`.github/workflows/regia-scene.yml`, `laboratorio/online/scene.mjs`).

- `<chiave>-<data e ora>.json`: la missione (`chiave` = `m` e 14 cifre, sempre la stessa per la stessa missione). Per ogni
  chiave vale l'ultimo file; `{"studio":1,"chiave":…,"via":true}` la ritira.
- `ordine-<data e ora>.json`: `{"ordine":{"<chiave>":{"campagna","capitolo","numero"}}}`, sposta le missioni già pubblicate
  (una pubblicata dopo porta il suo posto).

Un file che non si legge si salta, con un avviso nel registro del lavoro.
