extends "res://prove/nucleo/base_giocate.gd"
## Operazione 8, le Marianne: ogni missione si vince giocando e non si vince a mani ferme.


## op8-m2: due ondate. Alla seconda arrivano due gruppi insieme e uno va affidato al Tre con un ordine
func prova_op8_m2_il_giorno_del_tiro_al_bersaglio() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op8-m2", 0.5, 4)
	verifica(b.storia.scattati.has(&"affidati"), "op8-m2: il Tre prende il gruppo che il giocatore gli indica")
	verifica(not b.storia.scattati.has(&"faccio_io"), "op8-m2: chi ha dato l'ordine non si sente dire che è tardi")


## chi non la gioca perde la portaerei: nessuno la vince al posto suo
func prova_op8_m2_senza_giocatore_la_flotta_perde() -> void:
	uguale(_gioca(&"op8-m2", 0.0, 7, "medio", true).esito, &"sconfitta", "op8-m2: chi vola dritto e basta")
