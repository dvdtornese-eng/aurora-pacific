@abstract
class_name SorgenteComandi
extends RefCounted
## Da dove arrivano i comandi del giocatore: tocco, controller, tastiera e mouse, replay, pilota automatico di prova.
## Sessione ne ha sempre una sola e la legge una volta per passo di simulazione (60 volte al secondo).

## scrive in `c` che cosa si chiede all'aereo nel passo `passo`. Segni in nucleo/comandi_volo.gd
@abstract func leggi(c: ComandiVolo, passo: int) -> void
