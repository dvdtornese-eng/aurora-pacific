extends "res://prove/nucleo/base_giocate.gd"
## Mar dei Coralli, giocate intere: chi gioca vince, chi vola dritto e basta no.


## la bomba si mette anticipando la nave, e i siluranti tornano tutti solo se qualcuno li difende
func prova_la_shoho() -> void:
	_si_vince_e_si_perde(&"op2-m3")


## i siluranti si prendono bassi, dove rallentano: a chi li aspetta altrove la nave affonda
func prova_la_lady_lex() -> void:
	_si_vince_e_si_perde(&"op2-m4")
