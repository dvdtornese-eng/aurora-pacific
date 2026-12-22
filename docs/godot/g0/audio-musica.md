# G0, area audio e musica

Base letta: main `4684658`. Percorsi sotto `app-sorgenti/aurora-squadron/pacifico/src/`. Ogni file audio in `audio.csv`. Le classi valide sono quelle dei CSV; qui sono riassunte per sistema.

| Sistema | File | Classe | Verso Godot |
|---|---|---|---|
| Mixer e gruppi | `audio/gioco.js` | B | bus di Godot: si tengono livelli, soglie, priorità |
| Motori e vento per sintesi | `audio/` | B | regole del regime da tenere, timbri da rifare con campioni veri |
| Fogli di campioni (armi, impatti, ambienti) | `audio/fogli/`, `apertura/suoni/` | A | importare come file separati, WAV o OGG |
| Bus sintetico di riserva, marcia di riserva | `suoni.js`, `musica.js`, `colpo-arma.js` | C e D | non servono in un'app con i file locali |
| Musica che segue l'azione | `musica/`, 20 file (19 A, 1 C) | A i brani, B la regola | `AudioStreamInteractive`; i brani restano solo se la licenza è a posto |
| Radio | `radio.js` (B), `radio-giap.js` (A) | A e B | oggi è solo testo: servono le voci |
| Fonica del trailer | `apertura/fonica.js` | C | tempi e idea da tenere come riferimento |

**Assenti oggi:** solo 2 timbri di motore per tutti gli aerei, un solo campione di mitragliatrice, nessuna voce radio in volo. Suono 3D: HRTF su computer, solo sinistra e destra su telefono.

**Difetti verificati:** i tempi dell'audio si ancorano male dopo una pausa e non c'è un tetto ai suoni identici (`audio/gioco.js:442-448, 1006`); la «voce4» cita i «Mustangs» nel 1942; `CREDITS.md:185` nomina un `radio.mp3` che non esiste.

**Licenze (da risolvere prima di vendere il gioco):**
1. 16 brani interi Pixabay, 28,7 MB, stanno in un repository **pubblico**. La licenza permette l'uso dentro un gioco anche venduto, ma non di offrire il brano da solo: chiunque oggi può scaricarli da qui. Rimedio: repository privato, oppure togliere i file dal repository.
2. 5 brani non hanno né titolo né pagina d'origine: `[DA VERIFICARE]` o da sostituire.
3. ACE-Step 1.5 ha il codice MIT, ma la licenza dei pesi ha punti aperti (issue 1392 del progetto): non usarlo per la musica definitiva finché non è chiaro.
