extends "res://prove/nucleo/base_giocate.gd"
## L'operazione 3, Midway, giocata nel motore vero. Le prime tre missioni stanno ancora in prove/nucleo.


## su otto semi, a bravura 0,5, se ne vincono sette. Conta anche come: la seconda ondata arriva e il giocatore ci mette del suo
func prova_yorktown() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op3-m4", 0.5, 2)
	verifica(b.storia.scattati.has(&"si_dividono"), "arriva la seconda ondata, da due lati")
	verifica(b.abbattuti(&"val", &"giocatore") >= 2 and b.abbattuti(&"prua", &"giocatore") >= 1, "gli abbattimenti decisivi sono suoi")
