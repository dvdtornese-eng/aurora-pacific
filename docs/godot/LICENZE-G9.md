# Licenze e autori: stato per il G9 (23/12/2026)

Il repository è pubblico: entra solo ciò che si può ripubblicare.

**Controllato:** le voci di tutti i `godot/**/RISORSE.json`, i file senza voce, voci, musica, caratteri e il resto del repository.
**Non controllato [DA VERIFICARE]:** le pagine di origine (Sketchfab, archive.org, freesound, incompetech, Meshy): la rete dell'ambiente le blocca, quindi licenze e autori sono quelli scritti quando i file sono entrati.

## 1. File che non si potevano ripubblicare: tolti il 23/12 (scelta di Davide)
Stavano solo nel vecchio gioco web: 23 mp3 Pixabay (17 di musica e 6 fogli di suoni) e `terra-m71.glb` (Sketchfab Standard).
- Al loro posto: musica di volo e del trailer di Kevin MacLeod (CC BY 4.0), suoni CC0 (USC, Freesound) e una voce Qwen3-TTS (Apache 2.0) per il «mayday», contraerea col modello `terra-flak.glb` rimpicciolito.
- `strumenti/controlla-licenze.mjs`, in `npm run build`, ferma la pubblicazione se uno torna, anche con un altro nome.
- Restano nella storia di git: per toglierli anche da lì servirebbe riscriverla (non fatto).

## 2. Origine non provata: modelli scaricati da Meshy, autore mai trovato
Se vengono dalla Community sono CC0, ma il repository non lo dimostra. Per chiuderli: ritrovare la pagina o rifarli con Meshy.
- `mezzi/edifici/`: aerei_parcheggiati, bimotore_parcheggiato, centrale_elettrica, corazzata_in_porto, deposito_carburante (i sacchi), deposito_munizioni, hangar_bombardieri, hangar_caccia, hangar_idrovolanti, posto_comando.
- `mezzi/navi/`: ncarolina, sdakota. `mezzi/terra/`: flak_76, mitragliere_127, mitragliere_25.
- L'hangar del menu (`interfaccia/hangar/sala`) e la roccia delle isole (`isole/modelli/piante`).
- Autore probabile ma non provato, SonicBadger796: `mezzi/citta/pacifico`, `tokyo`, `tokyo_centro`, `mezzi/edifici/deposito_carburante`, `serbatoi_carburante`.

## 3. Non definitivo (il G9 chiede audio e modelli definitivi)
- A5M: controfigura ricavata dal Ki-27.
- Icona del gioco: provvisoria.
- Voci: in rifacimento la sera del 23/12 (battute più veloci, stesso motore).
- Raffiche: Davide ha chiesto una via di mezzo («pam pam pam»), tre varianti da ascoltare.

## 4. Prima di vendere o andare negli store (G7)
Piano Meshy dei modelli vecchi, CC BY dentro un'app con protezione, nomi e livree di marca: vedi [modelli/licenze.md](modelli/licenze.md).

## 5. Corretto il 23/12
- Crediti delle voci: dicevano Kokoro, sono Qwen3-TTS.
- Pezzi degli aerei abbattuti: F6F e B5N accreditati alla persona sbagliata, 48 file senza nessuna riga.
- Emblemi e mappe delle quote senza riga; crediti dei dati di quota completi.
- Hangar e roccia: tolta l'attribuzione non provata. Corsair dell'icona e del banco di prova: autore giusto.
- Riconoscimenti nel gioco: ora mostrano il collegamento alla licenza CC BY, che cosa è stato modificato e il copyright di caratteri e icone.
- Controlli automatici in `strumenti/controlla-struttura.mjs`.

## Minori, non corretti
- `.claude/skills/archify` contiene il marchio Vue (CC BY-NC-SA), dichiarato; non entra nel gioco.
- Caratteri della prima edizione web e del vecchio gioco senza il file di licenza accanto (copyright dentro i woff2).
- `godot-prove/mondo/modelli` ed `effetti-combattimento/modelli`: copie dal vecchio gioco senza `RISORSE.json`.
- Il trailer del vecchio gioco ha musica Pixabay dentro il video: consentito, possibile Content ID.
