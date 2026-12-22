extends "res://prove/nucleo/base_giocate.gd"
## Le missioni giocate dall'inizio alla fine senza grafica, con un pilota automatico che usa gli stessi comandi di una mano vera:
## chi gioca bene vince, chi non fa niente perde, nel tempo previsto e dentro il costo per passo.

func prova_midway_chi_gioca_bene_vince() -> void:
	var b: Battaglia = _gioca(&"op3-m1", 0.6, 1)
	uguale(b.esito, &"vittoria", "esito")
	verifica(b.secondi() > 200.0 and b.secondi() < 420.0, "dura %.0f s" % b.secondi())
	verifica(b.abbattuti(&"kate", &"giocatore") >= 2, "gli abbattimenti sono del giocatore")


## i compagni sanno mirare e una volta su otto se la cavano da soli (misurato su 8 semi): conta la maggioranza di tre
func prova_midway_chi_non_fa_niente_perde() -> void:
	var perse: int = 0
	for seme: int in [1, 2, 3]:
		var b: Battaglia = _gioca(&"op3-m1", 0.0, seme, "medio", &"", &"", true)
		if b.esito != &"sconfitta":
			continue
		perse += 1
		verifica(b.storia.stati["difendi"] == &"fallito", "le bombe arrivano sulla base")
		verifica(b.secondi() > 200.0, "la base cade dopo %.0f s, non prima" % b.secondi())
	verifica(perse >= 2, "chi non fa niente perde: %d volte su 3" % perse)
	uguale(_gioca(&"op3-m1", 0.0, 1).esito, &"abbandono", "e chi vola via ha abbandonato")


func prova_siluranti_il_siluro_poi_a_casa() -> void:
	var b: Battaglia = _gioca(&"op3-m2", 1.0, 1, "medio", &"hiryu", &"sand")
	uguale(b.esito, &"vittoria", "esito")
	verifica(b.secondi() > 200.0 and b.secondi() < 420.0, "dura %.0f s" % b.secondi())


func prova_siluranti_a_mani_ferme_si_perde() -> void:
	verifica(_gioca(&"op3-m2", 0.0, 1).esito in NON_VINTA, "chi non fa niente non vince")


func prova_tuffatori_la_kaga() -> void:
	var b: Battaglia = _gioca(&"op3-m3", 1.0, 1, "medio", &"kaga", &"casa")
	uguale(b.esito, &"vittoria", "esito")
	verifica(b.per_nave[&"kaga"].bombe >= 4, "la Kaga è stata colpita (%d bombe)" % b.per_nave[&"kaga"].bombe)


func prova_tuffatori_a_mani_ferme_si_perde() -> void:
	verifica(_gioca(&"op3-m3", 0.0, 1).esito in NON_VINTA, "chi non fa niente non vince")
