# Voli liberi, foto e ripresa finale

Ciò che il gioco web aveva fuori dalla campagna e che nel gioco nuovo mancava. Codice in `godot/modi/` e `godot/foto/`, prove in `godot/prove/modi/` e `godot/prove/foto/`.

## I voli
| Volo | Che cos'è | Dove |
|---|---|---|
| Dogfight | tre ondate di caccia, un asso nell'ultima; niente carichi né atterraggio | `modi/dogfight.gd` |
| Battaglia libera | due flotte, siluranti e bombardieri dalle due parti; vince chi salva la sua portaerei | `modi/libera.gd` |
| Sopravvivenza | venti ondate attorno alla portaerei, sempre più grosse ed esperte; chi gioca così così arriva alla settima, in dieci minuti | `modi/sopravvivenza.gd` |
| Sfida del giorno | la sopravvivenza di oggi, uguale per tutti: stesso posto, stessi nemici, una difficoltà in più (notte, tempesta o assi) | `ModoSopravvivenza.scelte_del_giorno` |

- Un volo libero è una **missione scritta al momento** (`Modi.missione(id, scelte)`) nello stesso formato di quelle della campagna: HUD, radio, obiettivi e scarico a pezzi la leggono senza sapere che non è scritta a mano. «Riprova» ne scrive un'altra con le stesse scelte; nella sfida del giorno il mondo resta lo stesso (la data, in tempo universale, decide tutto).
- Si comincia sempre in un pezzo di cielo senza nuvole fra noi e il nemico (`ScritturaModi.in_chiaro`): `prova_non_si_comincia_in_una_nuvola` guarda 24 semi per volo.
- I primati stanno nella carriera (`Archivio.fine_sopravvivenza`): il migliore di sempre e quello di oggi.
- Taratura: `prove/nucleo/racconta.tscn -- --missione=libera --bravura=0.5 --seme=N --aereo=a6m --riassunto`. A metà bravura si vince quasi sempre, a mani ferme mai.

## Modo foto (`foto/modo_foto.gd`)
Dalla pausa. Un dito gira attorno all'aereo, due avvicinano; sei pellicole (`filtro.gdshader`). La partita è ferma, il mare e il cielo seguono la camera. Nel browser la foto passa da `PaginaWeb.salva_foto`: sul telefono si apre il foglio «Condividi» (da lì si salva in Foto), sul computer si scarica.

## Ripresa finale (`foto/ripresa_finale.gd`)
Vinto il dogfight si rivede l'ultimo abbattimento dal davanti e al rallentatore; un tocco la salta. Non è un filmato: è la partita rifatta. Quando un colpo va a segno sull'ultimo nemico si prende un ritratto della partita (al massimo uno ogni 4 s, 8 ms l'uno), poi `Sessione.rigioca(ritratto)` rilegge i comandi registrati da lì in poi. Mentre si rivede, `Sessione.in_ripresa()` è vero: niente radio, premi o strumenti.
**Ogni comando nuovo di `ComandiVolo` deve entrare in `Registrazione`**, altrimenti la ripresa mostra un'altra battaglia: `prova_registrazione_conserva_i_comandi` e `prova_si_rivede_lo_stesso_abbattimento` se ne accorgono.

## Foto delle schermate
`prove/foto/vedi.tscn` con `strumenti/mondo/scatta.sh` (opzioni in testa a `vedi.gd`): in volo, pausa, modo foto, sfida di un giorno qualsiasi (`--giorno=2026-12-25`) e la ripresa finale (`--ripresa --passo 10`).
