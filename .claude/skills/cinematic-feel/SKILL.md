---
name: cinematic-feel
description: "Aurora Pacific: make aircraft motion, propellers, camera moves, cutscenes, effect timing and positional sound feel physical and cinematic without hurting control."
user-invocable: true
disable-model-invocation: true
---

# Sensazione da cinema: movimento, camera, tempi, suono nello spazio

Versione 1.0 (30/12/2026). Non si carica da sola. Usa le skill generiche `camera-system`, `particles-vfx` per le API; qui le regole del progetto.

## 1. Scopo
Far sentire gli aerei come macchine con massa (velocità, accelerazione, inclinazione, inerzia, danno, motore) e la camera come una regia, senza togliere controllo.

## 2. Ambito
Animazione di gioco e dei mezzi (superfici mobili, eliche, carrello, tettuccio, torrette), animazione procedurale (vibrazioni, flessione, oscillazioni), camera e regia, filmati sopra la partita, tempi degli effetti (motion design), suono nello spazio (distanza, ritardo, Doppler).

## 3. Quando usarla
Cambi a `godot/regia/`, ai filmati `dati/campagna/filmati/`, alle animazioni dei mezzi, ai tempi degli effetti, alla posizione dei suoni.

## 4. Quando no
Modello di volo e numeri di gioco (area volo-ia: **non si toccano** per ragioni di estetica); taratura dei nemici.

## 5. Cosa serve
Video o sequenza di foto del momento (movimento non si giudica da una foto), la regola già approvata che lo riguarda (`docs/art-direction/CAMERA-AND-CINEMATOGRAPHY.md`).

## 6. Vincoli del progetto
- Una sola camera, `Regia`; nessun altro la sposta. Dagli effetti solo `scuoti(forza, pos)`.
- Da dietro la camera guarda sempre dritto; orizzonte dritto in virata, max 15° nel duello; aereo a 0,55 dell'altezza; colpi al centro.
- Sensazioni uguali in ogni partita (`Regia.sensazioni(p)`); camera e HUD non chiedono mai la modalità.
- Scossa minima allo sparo, regolabile a zero. Grana e vignettatura spente in volo.
- I filmati muovono solo la camera: gli aerei li muovono simulazione e autopilota.
- Suono: bus fissi (`Master`, `Musica`, `Motori`, `Armi`, `Effetti`, `Ambiente`, `Voci`, `Interfaccia`); la parte audio è dell'agente audio.

## 7. Procedimento
1. Registra il momento (video dal browser o sequenza di foto).
2. Separa: è la simulazione (non toccare), l'animazione visiva, la camera o il tempo dell'effetto?
3. Cambia solo la parte visiva: superfici che seguono i comandi con un piccolo ritardo, elica che passa da pale a disco con il regime, vibrazione proporzionale a motore e danno, carrello e tettuccio con accelerazione e arresto morbidi.
4. Camera: ritardo morbido, mai più veloce di un occhio; passaggi senza stacchi neri non voluti (≤0,3 s).
5. Effetti: attacco rapido, coda lunga; quattro tempi delle esplosioni; suono lontano in ritardo con la distanza.
6. Prova `godot/strumenti/prova.sh` dell'area e video prima/dopo dallo stesso punto.

## 8. Considerazioni tecniche
- Animazioni dei meccanismi nel `.glb` (`carrello`, `gancio`, `ali_piegate`, `tettuccio`); parti mobili coi nomi di `CONTRATTI.md` §7.
- Movimenti procedurali nel `_process` visivo, mai nella fisica; nel browser niente thread: lavori lunghi a passi.
- Elica: `elica.gdshader` e `elica_disco.gdshader`, il passaggio dipende dai giri.
- Suono nello spazio: ritardo = distanza / 343 m/s; il Doppler va contenuto (le voci e la musica no).

## 9. Lista rapida
Massa visibile · niente parte/ferma di colpo · camera dritta · orizzonte leggibile · scossa solo vicina · filmato saltabile · effetti in quattro tempi · suono lontano in ritardo · controllo mai tolto.

## 10. Errori comuni
Inclinare la camera per «fare cinema»; scossa a ogni colpo; effetti di camera che nascondono il nemico; cambiare il volo per far sembrare più pesante l'aereo; tempi diversi per lo stesso effetto in due modalità.

## 11. Fatto quando
Video prima/dopo, regole approvate rispettate, prova dell'area verde, nessun numero di gioco cambiato.

## 12. Documenti
`docs/art-direction/CAMERA-AND-CINEMATOGRAPHY.md`, `VFX-STYLE-GUIDE.md`, `godot/CONTRATTI.md` §12, `docs/godot/RIFERIMENTI-VIDEO-2312.md`, `docs/godot/g1/interfaccia/02-audio.md`.
