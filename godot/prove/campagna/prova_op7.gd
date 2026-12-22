extends "res://prove/nucleo/base_giocate.gd"
## Operazione 7, dalle Gilbert a Truk: ogni missione giocata col suo copione (prove/campagna/piloti/op7-*.json).
## Quante volte si vince su otto semi lo misura strumenti/campagna/semi.sh.


## chi scende a guardare contro la luce trova la fila e salva l'Independence; chi vola dritto no (7 su 8 e 0 su 8 il 22/12)
func prova_ombre_nel_tramonto() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op7-m1")
	verifica(b.storia.scattati.has(&"visti"), "la fila è stata trovata contro la luce")
	verifica(b.storia.scattati.has(&"dal_buio"), "sono arrivati anche quelli dal lato buio")
