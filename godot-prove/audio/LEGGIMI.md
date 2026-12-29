# Prova del motore audio in Godot 4.8

**Cosa dimostra**: il direttore `audio/audio.gd` (autoload `Audio`) coi suoni del gioco: bus con limitatore, radio che
abbassa il mondo, Merlin e radiale a strati, 3D con doppler, aria e ritardo (343 m/s), raffica a 12/s, tetto di voci
con priorita', musica calma/ingaggio/asso a battuta, volumi per categoria (`user://impostazioni_audio.cfg`).

**Come si lancia** (Linux, ffmpeg, numpy, xvfb; `GODOT=` per un altro binario):
`./prova.sh` (circa 3 min) · `./prova.sh --rompi` (ogni guasto deve dare rosso) · `./prova.sh --demo file.mp3`
`suoni/` non va nel repo: la rifa' `./prepara-suoni.sh` dal gioco (3,8 MB).

**Risultato vero (22/12/2026, Linux, audio Dummy + Movie Maker)**: verde; 13 guasti, tutti rossi.
volume -3,1 dBFS (demo) e -1,4 (caso peggiore) · doppler 0,01% (tono) e 0,06% (Merlin) · radio -9,2 dB
raffica 37 onde d'attacco in 3 s (36 colpi piu' la coda), 68-99 ms fra colpi · 1 km: 2,892 s (formula 2,886)
tetto 32, al massimo 24 voci con 40 aerei + 40 eventi · musica: cambio a 2 battute esatte.

**Che cosa e' finto o derivato**
- Strato «alto» del radiale: non c'e' una registrazione, e' l'anello basso accelerato e saturato.
- Fruscio, clic di squelch e di interfaccia: fabbricati dallo script. Voci: Kokoro-82M, gia' nel gioco.
- Licenze: quelle di CREDITS.md del gioco. Dal 23/12 i tre brani Pixabay che `prepara_suoni.py` leggeva non ci sono più: il prototipo non si rifà così com'è.

**Limiti**
- Misurato, MAI ascoltato: timbro, gusto del mix, giunzioni degli anelli, stacchi della musica, voci.
- Non provato su iPhone ne' in esportazione web. Sul web serve la riproduzione «Stream» (gia' impostata): col
  predefinito «Sample» non ci sono effetti di bus. Latenza e CPU [DA VERIFICARE su Safari].
- Colpi allineati al blocco di mix (~11 ms): intervalli irregolari di +-16 ms; il gioco web e' al campione.
- Doppler e distanza dei motori sono istantanei (nessun ritardo di propagazione). Niente HRTF: Godot fa solo pan.
- BPM dei tre brani stimati. Mancano: terra, vento, picchiata, mayday, sirena, riverbero/eco, ducking della musica.
