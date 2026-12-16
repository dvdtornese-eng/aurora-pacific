# Aurora Squadron: Pacific 1942

Gioco di volo 3D nel browser (three.js, Jolt Physics, Effekseer), ambientato nel Pacifico del 1942.
Codice del gioco in `app-sorgenti/aurora-squadron/pacifico/` (leggi lì `STATO-PROGETTO.md`, `PIANO-MASTER.md`, `CREDITS.md`).

```bash
npm ci
npm run build     # compila in dist/_privato/apps/aurora-squadron/pacifico/
npm run dev       # server di sviluppo
```

Un push su `main` compila e carica il gioco su Aruba (`.github/workflows/pubblica.yml`, Secrets FTP del repository).
Il salvataggio online e l'accesso stanno nel sito privato tornil.it (`/api/…`): questo repository contiene solo il gioco.

## Licenze

I modelli 3D, i suoni e i caratteri di terzi hanno ciascuno la propria licenza, elencata in
[`CREDITS.md`](app-sorgenti/aurora-squadron/pacifico/CREDITS.md) (CC BY 4.0, SIL OFL, MIT). I modelli fatti con Meshy
chiedono il credito «Model created with Meshy – CC BY 4.0 License». Ciò che non è verificato è segnato `[DA VERIFICARE]`.
Il codice del gioco non ha ancora una licenza open source scelta: finché Davide non ne sceglie una, tutti i diritti restano riservati.
