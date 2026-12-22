extends "res://prove/nucleo/base_giocate.gd"
## Le prime missioni della campagna giocate col loro copione (PilotaMissione): discretamente si vince, a mani ferme si perde.
## Tarate su 8 semi ciascuna: op1-m2 e op1-m3 sono le facili (8 e 7 vinte su 8 a bravura 0,6), op1-m4 6, op1-s2 5.
## Mancano op1-m1 e op1-s1: si giocano su Oahu, che non ha ancora la mappa.


func prova_wake_si_vince_e_si_perde() -> void:
	uguale(_gioca(&"op1-m2", 0.6, 1).esito, &"vittoria", "chi gioca")
	verifica(_gioca(&"op1-m2", 0.0, 1).esito in NON_VINTA, "chi non fa niente non vince")


## i due caccia giapponesi raggiungono chi scappa verso il sole: prima restavano due chilometri indietro
func prova_roi_i_caccia_arrivano() -> void:
	var b: Battaglia = _gioca(&"op1-m3", 0.6, 1)
	uguale(b.esito, &"vittoria", "chi gioca")
	verifica(b.storia.scattati.has(&"fermo_cosi"), "i caccia gli sono addosso e la scena si vede")
	verifica(_gioca(&"op1-m3", 0.0, 1).esito in NON_VINTA, "chi non fa niente non vince")


func prova_bougainville_chi_gioca_vince() -> void:
	var b: Battaglia = _gioca(&"op1-m4", 0.6, 1)
	uguale(b.esito, &"vittoria", "chi gioca")
	verifica(b.abbattuti(&"bettya", &"giocatore") + b.abbattuti(&"bettyb", &"giocatore") >= 3, "gli abbattimenti sono suoi")


func prova_bougainville_a_mani_ferme_si_perde() -> void:
	verifica(_gioca(&"op1-m4", 0.0, 1).esito in NON_VINTA, "chi non fa niente non vince")


func prova_enterprise_si_vince_e_si_perde() -> void:
	uguale(_gioca(&"op1-s2", 0.6, 1).esito, &"vittoria", "chi gioca")
	verifica(_gioca(&"op1-s2", 0.0, 1).esito in NON_VINTA, "chi non fa niente non vince")
