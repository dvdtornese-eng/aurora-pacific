extends "res://prove/nucleo/base_giocate.gd"
## L'operazione 4, Guadalcanal, giocata nel motore vero.


## conta anche come si vince: il giocatore ne abbatte più dei compagni, e il secondo gruppo arriva davvero
func prova_enterprise() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op4-m1", 0.5, 2)
	verifica(b.storia.scattati.has(&"di_nuovo"), "arriva il secondo gruppo")
	verifica(b.abbattuti(&"val", &"giocatore") >= 2 and b.abbattuti(&"val_nord", &"giocatore") >= 1, "gli abbattimenti decisivi sono suoi")
	verifica(b.per_nave[&"northcarolina"].bombe == 0, "la corazzata si difende da sola")
