# Contratto della prova «volo, IA, formazioni, combattimento e danni» (Godot 4.8)

Prova isolata per preparare G1. Non è il gioco e non lo tocca: `app-sorgenti/` si legge soltanto.

## Regole del nucleo (`nucleo/`)
1. **Niente nodi di scena**: classi `RefCounted` con `class_name`, che girano senza finestra. La grafica legge lo stato, non lo decide.
2. **Deterministico**: niente `sin cos tan atan2 acos exp pow randf randi Time`, niente `Quaternion(asse, angolo)`, `Basis(asse, angolo)`, `rotated`, `slerp`, `angle_to`, `look_at`. Si usano `Numeri` e `Caso`. Ammessi `sqrt`, `absf`, `clampf`, `floorf`, `lerpf`, e su Vector3/Quaternion somma, prodotto, `dot`, `cross`, `length`, `normalized` (Godot si compila con `-ffp-contract=off` su tutte le piattaforme).
3. **GDScript tipizzato ovunque**, anche nei `for` e nei ritorni. Niente variabili senza tipo. Tabulazioni, commenti in italiano semplice, niente gergo inutile.
4. **Nessuna creazione di oggetti per passo e per aereo** nei percorsi caldi (niente Dictionary o Array nuovi a 60 Hz); gli eventi sì, sono rari.
5. Passo fisso 1/60 s. I modelli di volo possono fare sottopassi al loro interno.
6. Nessun numero inventato presentato come storico: fonte accanto al numero, oppure `[DA VERIFICARE]`.
7. **Mai modelli 3D costruiti in codice.**

## Assi e unità
x destra, y alto, −z avanti; metri, secondi, radianti, chilogrammi, newton. Segni in `nucleo/aereo.gd` e `nucleo/comandi_volo.gd`.

## Chi scrive che cosa (nessuno tocca i file di un altro)
| Pezzo | File |
|---|---|
| Base (già scritta, non si cambia senza chiedere) | `nucleo/{numeri,caso,aereo,comandi_volo,intento,menomazioni,modello_volo,mondo}.gd`, `prove/{prova,esegui,prova_numeri}.gd` |
| Volo di oggi, copia esatta | `nucleo/volo/volo_arcade.gd`, `strumenti/oro-volo-arcade.mjs`, `prove/prova_volo_arcade.gd`, `prove/oro/volo-arcade*.json` |
| Volo fisico, aiuti, autopilota | `nucleo/volo/{volo_fisico,aiuti_volo,autopilota,schede_volo}.gd`, `dati/aerodinamica.json`, `prove/prova_volo_fisico.gd`, `prove/prova_autopilota.gd` |
| IA del singolo pilota, volo leggero | `nucleo/volo/volo_lontano.gd`, `nucleo/ia/{pilota_ia,situazione,manovre,profili_ia}.gd`, `prove/prova_pilota_ia.gd`, `prove/prova_volo_lontano.gd` |
| Formazioni e coordinamento | `nucleo/ia/{formazione,squadriglia,coordinatore}.gd`, `prove/prova_formazioni.gd` |
| Armi e danni | `nucleo/combattimento/{armi,balistica,danni,sagome,eventi}.gd`, `dati/{armi,sagome}.json`, `prove/prova_combattimento.gd` |
| Dati storici con le fonti | `dati/storici.json`, `riferimenti/fonti-storiche.md` |
| JSBSim | `strumenti/jsbsim-*.py`, `riferimenti/jsbsim*.{md,json}` |
| Insieme, banco di misura, scena | `nucleo/battaglia.gd`, `prove/prova_battaglia.gd`, `prove/prova_costo.gd`, `scena/**`, documento |

## Come si incastrano i pezzi (ordine di un passo)
1. `Squadriglia`/`Coordinatore` assegna ruoli, posti e bersagli ai suoi aerei.
2. `PilotaIA.decidi(a, situazione)` scrive `a.intento` (chi è in formazione riceve l'intento da `Formazione`).
3. Vicino al giocatore: `Autopilota.comanda(a, dt)` trasforma `a.intento` in `a.comandi`, poi `VoloFisico.passo`. Lontano: `VoloLontano.passo` legge `a.intento` da solo.
4. `Balistica` spara, muove i colpi, trova gli impatti; `Danni` aggiorna `a.menomazioni`, che il volo legge al passo dopo.
5. Gli eventi (sparo, impatto, pezzo perso, incendio, esplosione) vanno in `Eventi`: grafica, audio e radio li consumano.

## Prove
`godot --headless --path . --import` (prima volta e dopo ogni classe nuova), poi `godot --headless --path . --script prove/esegui.gd -- parte_del_nome`.
Un file di prova estende `Prova`; i metodi cominciano con `prova_`. Ogni prova sta sotto i 20 secondi. Se più persone lavorano insieme, ognuno copia la cartella in `/tmp/<nome>/` per eseguire, e riporta qui i suoi file quando passano.
