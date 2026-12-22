extends "res://prove/nucleo/base_giocate.gd"
## Operazione 9, il Golfo di Leyte: ogni missione si vince giocando e non si vince a mani ferme.


## op9-g2: due gruppi di Avenger arrivano insieme. Chi va dagli hangar li tiene in piedi, i parcheggi no, e la radio lo sa
func prova_op9_g2_gli_hangar() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op9-g2", 0.5, 1)
	_risponde(b, [&"agli_hangar", &"in_piedi_hangar", &"fine_hangar"], [&"dai_ragazzi", &"in_piedi_file", &"fine_ragazzi"])
	uguale(_gioca(&"op9-g2", 0.0, 7, "medio", true).esito, &"sconfitta", "op9-g2: i compagni e la contraerea non bastano da soli")


## la stessa mano, dall'altra parte: si vince anche così, e alla fine parla l'aviere dei parcheggi
func prova_op9_g2_i_ragazzi() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-g2").duplicate(true), 3)
	var chi: PilotaMissione = PilotaMissione.per(&"op9-g2", 3)
	chi.bravura = 0.5
	for p: Dictionary in chi._copione:
		if p.get("chi") == ["nord"]:
			p["chi"] = ["sud"]
	while not b.finita and b.secondi() < 600.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	uguale(b.esito, &"vittoria", "op9-g2: chi va dai parcheggi vince")
	_risponde(b, [&"dai_ragazzi", &"in_piedi_file", &"fine_ragazzi"], [&"agli_hangar", &"in_piedi_hangar", &"fine_hangar"])


func _risponde(b: Battaglia, si: Array[StringName], no: Array[StringName]) -> void:
	for id: StringName in si:
		verifica(b.storia.scattati.has(id), "op9-g2: si passa da «%s»" % id)
	for id: StringName in no:
		verifica(not b.storia.scattati.has(id), "op9-g2: non si passa da «%s»" % id)


## op9-s2: tre volte uno di troppo, e chi va a guardare lo trova prima che arrivi alle navi
func prova_op9_s2_uno_di_troppo() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op9-s2", 0.5, 1)
	for id: StringName in [&"cinque", &"primo_visto", &"dietro_di_noi", &"betty_visto", &"al_suo_posto", &"terzo_visto", &"fanno_quattro"]:
		verifica(b.storia.scattati.has(id), "op9-s2: si passa da «%s»" % id)
	for g: String in ["blu", "gialli", "verdi", "rossi"]:
		verifica(b.gruppi[StringName(g)].membri.all(func(a: Aereo) -> bool: return a.vivo), "op9-s2: i %s tornano tutti a casa" % g)


## il gesto: finché nessuno lo guarda, il quinto sta in fila con i quattro e porta il segno degli amici. Chi resta sopra le navi lo vede
## solo quando si butta, e se non fa niente la nave viene colpita
func prova_op9_s2_chi_non_guarda() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op9-s2").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op9-s2", 1) as PilotaMissione
	chi._copione = [{"fai": "vai", "dove": "banjo", "quota": 1500.0}]
	var lui: Aereo = b.primo_di(&"senza_biglietto")
	var capo: Aereo = b.primo_di(&"blu")
	var lontano_m: float = 0.0
	var in_fila: int = 0
	while b.secondi() < 110.0 and b.per_nave[&"mercy"].integrita >= 1.0:
		if not b.storia.scattati.has(&"primo_giu"):
			if b.passo_n % 600 == 0:
				verifica(not lui.pare_nemico(b.giocatore), "op9-s2: a %.0f s il quinto ha ancora il segno degli amici" % b.secondi())
			lontano_m = maxf(lontano_m, lui.pos.distance_to(capo.pos))
			in_fila = b.aerei.filter(func(a: Aereo) -> bool: return a.vivo and not a.pare_nemico(b.giocatore) and a.pos.distance_to(capo.pos) < 420.0).size()
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	nota("in fila %d, il quinto mai oltre %.0f m dal capo dei Blu; la Mercy colpita a %.0f s" % [in_fila, lontano_m, b.secondi()])
	uguale(in_fila, 5, "op9-s2: sono partiti in quattro, se ne contano cinque")
	verifica(lontano_m < 420.0, "op9-s2: resta nascosto fra loro (%.0f m)" % lontano_m)
	verifica(b.storia.scattati.has(&"primo_giu") and not b.storia.scattati.has(&"primo_visto"), "op9-s2: chi non va a guardare lo vede solo quando si butta")
	verifica(lui.pare_nemico(b.giocatore), "op9-s2: da lì in poi è un nemico")
	verifica(b.per_nave[&"mercy"].integrita < 1.0, "op9-s2: se nessuno lo ferma la nave viene colpita")
