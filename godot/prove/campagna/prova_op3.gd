extends "res://prove/nucleo/base_giocate.gd"
## L'operazione 3, Midway, giocata nel motore vero. Le prime tre missioni stanno ancora in prove/nucleo.


## su otto semi, a bravura 0,5, se ne vincono sette. Conta anche come: la seconda ondata arriva e il giocatore ci mette del suo
func prova_yorktown() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op3-m4", 0.5, 2)
	verifica(b.storia.scattati.has(&"si_dividono"), "arriva la seconda ondata, da due lati")
	verifica(b.abbattuti(&"val", &"giocatore") >= 2 and b.abbattuti(&"prua", &"giocatore") >= 1, "gli abbattimenti decisivi sono suoi")


## le portaerei giapponesi dalla parte degli Zero: su otto semi, a bravura 0,5, se ne vincono sei. Chi vola dritto lascia passare i siluri
## sul fianco della Kaga; e anche quando si vince, alla fine i picchiatori arrivano
func prova_cielo_scoperto() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op3-g2", 0.5, 3)
	verifica(b.abbattuti(&"sul_fianco", &"giocatore") >= 2, "il gruppo sul fianco della Kaga lo ferma il giocatore")
	verifica(b.storia.scattati.has(&"kaga_brucia") and b.storia.scattati.has(&"un_ponte"), "il finale non si può evitare: resta un ponte solo")


## la scorta vista dagli Zero: su otto semi, a bravura 0,5, se ne vincono sette. Chi si mette sulla strada dei caccia li fa girare prima
## che sparino; chi vola dritto li lascia passare tutte e due le volte
func prova_scorta_su_midway() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op3-g1", 0.5, 3)
	verifica(b.storia.scattati.has(&"in_mezzo") and b.storia.scattati.has(&"in_mezzo_2"), "li fa girare tutte e due le volte")
	verifica((b.gruppi[&"guida"].membri[0].danni as Danni).perdita > 0.0, "la guida torna con la sua riga bianca")
