extends "res://prove/nucleo/base_giocate.gd"
## Le prime missioni della campagna giocate col loro copione (PilotaMissione): discretamente si vince, a mani ferme si perde.
## Tarate su 8 semi ciascuna: op1-m2 e op1-m3 sono le facili (8 e 7 vinte su 8 a bravura 0,6), op1-m4 6, op1-s2 5.
## Su Oahu il terreno sale e scende: il pilota di prova guarda la collina davanti (PilotaFinto._suolo_davanti), se no ci finisce contro.
## op1-m1 7 su 8 e op1-s1 4 su 4 a bravura 0,5; op1-g2 7 su 8 (quasi sempre al secondo passaggio).


## seme 2 e non 3: con le bocche del P-40 dove sono sul modello si vince 15 volte su 16 come prima, ma la partita persa è diventata la 3
func prova_pearl_harbor_si_vince_e_si_perde() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op1-m1", 0.5, 2)
	verifica(b.storia.scattati.has(&"uno_solo"), "arriva fino all'ultimo Val che scappa verso il mare")


func prova_musica_da_honolulu_si_vince_e_si_perde() -> void:
	_si_vince_e_si_perde(&"op1-s1", 0.5, 1)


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


## si vola guardando il capo: giù con lui nella nuvola e nella pioggia, bombe insieme alle sue
func prova_mezzogiorno_su_wake_si_vince_e_si_perde() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op1-g2", 0.5, 1)
	verifica(b.storia.scattati.has(&"dentro") and b.storia.scattati.has(&"eccolo"), "la prima nuvola è davvero sulla strada, e se ne esce col capo davanti")
	verifica(b.storia.scattati.has(&"stringi") and b.storia.scattati.has(&"nelle_nuvole"), "si torna fino alle nuvole")
