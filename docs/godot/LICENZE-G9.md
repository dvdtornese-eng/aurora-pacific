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
Il 29/12 (scelta di Davide: «Sostituiscili») sono stati rifatti con pezzi di modelli CC0 già nel gioco, con ingombri, scatole di collisione e punti di prima (`strumenti/modelli/pezzi_liberi.py`, `roccia_isole.py`; autori nei `RISORSE.json`):
- `mezzi/edifici/hangar_bombardieri` (hangar di federic20), `posto_comando` (caserma di msbsbkdjmkhshsowk, sacchi di rg6166328).
- `mezzi/terra/flak_76` e `mitragliere_25` (sacchi di rg6166328, affusto di dom111, canne di Fiona Ford e mgg8).
- `mezzi/edifici/deposito_munizioni` e i sacchi di `deposito_carburante` (deposito di rg6166328).
- La roccia delle isole (`isole/modelli/piante`: muro di «Mossy Battery» di hogemin).

Resta solo l'hangar del menu (`interfaccia/hangar/sala`, «Industrial Hangar at Dawn», 1.705.838 triangoli): per scelta non si tocca. Se viene dalla Community è CC0, ma il repository non lo dimostra.
I vecchi file restano nella storia di git (e nel vecchio gioco web, roccia compresa).

Trovati il 28/12 (stesso numero di triangoli, CC0): corazzata (Fiona Ford: `ncarolina`, `sdakota`, `corazzata_in_porto`), hangar dei caccia e degli idrovolanti (federic20), centrale (msbsbkdjmkhshsowk), cannone da 127 (hogemin), fabbrica e ciminiera (SonicBadger796). Zero e G4M parcheggiati rifatti dagli aerei CC0 di mgg8.

## 3. Non definitivo (il G9 chiede audio e modelli definitivi)
- A5M: controfigura ricavata dal Ki-27.
- Icona del gioco: provvisoria.
- Voci: in rifacimento la sera del 23/12 (battute più veloci, stesso motore).
- Raffiche: Davide ha chiesto una via di mezzo («pam pam pam»), tre varianti da ascoltare.

## 4. Prima di vendere o andare negli store (G7)
Piano Meshy dei modelli vecchi, CC BY dentro un'app con protezione, nomi e livree di marca: vedi [modelli/licenze.md](modelli/licenze.md).

## 5. Corretto il 23/12 e il 28/12
- Jolt Physics e FreeType, dentro il motore del browser, ora sono nei crediti del gioco.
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
