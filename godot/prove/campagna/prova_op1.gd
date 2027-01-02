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


## seme 2 e non 1: con le navi che virano e si difendono tutte (23/12) si vince 7 volte su 8 (prima 6), ma la persa è diventata la 1
func prova_bougainville_chi_gioca_vince() -> void:
	var b: Battaglia = _gioca(&"op1-m4", 0.6, 2)
	uguale(b.esito, &"vittoria", "chi gioca")
	verifica(b.abbattuti(&"bettya", &"giocatore") + b.abbattuti(&"bettyb", &"giocatore") >= 3, "gli abbattimenti sono suoi")


func prova_bougainville_a_mani_ferme_si_perde() -> void:
	verifica(_gioca(&"op1-m4", 0.0, 1).esito in NON_VINTA, "chi non fa niente non vince")


func prova_enterprise_si_vince_e_si_perde() -> void:
	uguale(_gioca(&"op1-s2", 0.6, 1).esito, &"vittoria", "chi gioca")
	verifica(_gioca(&"op1-s2", 0.0, 1).esito in NON_VINTA, "chi non fa niente non vince")


## chi gioca deve avere presto un nemico sotto gli occhi (un aereo o una nave a vista, 2500 m): non un minuto e mezzo di solo volo
func prova_il_primo_nemico_entro_un_minuto() -> void:
	for id: StringName in [&"op1-g1", &"op1-g2", &"op1-m2"]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(id).duplicate(true), 1)
		var chi: PilotaFinto = PilotaMissione.per(id, 1)
		chi.bravura = 0.5
		var apertura: float = Campagna.missione(id).get("apertura_s", 0.0)
		var visto: float = INF
		while visto == INF and b.secondi() <= 60.0:
			b.eventi.clear()
			var c: ComandiVolo = ComandiVolo.new()
			if b.secondi() < apertura:                   # durante il filmato l'aereo va dritto
				b.tieni_dritto(c)
			else:
				c = chi.decidi(b)
			b.passo(c)
			b.passo_n += 1
			var nemici: Array = (b.aerei as Array) + (b.navi as Array)
			if nemici.any(func(x: Mezzo) -> bool: return x.vivo and x.squadra != b.giocatore.squadra and x.pos.distance_to(b.giocatore.pos) <= 2500.0):
				visto = b.secondi()
		verifica(visto <= 60.0, "%s: il primo nemico entro un minuto (a %.0f s)" % [id, visto])


## si vola guardando il capo: giù con lui nella nuvola e nella pioggia, bombe insieme alle sue
func prova_mezzogiorno_su_wake_si_vince_e_si_perde() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op1-g2", 0.5, 1)
	verifica(b.storia.scattati.has(&"dentro") and b.storia.scattati.has(&"eccolo"), "la prima nuvola è davvero sulla strada, e se ne esce col capo davanti")
	verifica(b.storia.scattati.has(&"stringi") and b.storia.scattati.has(&"nelle_nuvole"), "si torna fino alle nuvole")


## op1-s2: chi gioca col pollice torna sulla scia un minuto dopo la prima passata, e più largo di un pilota finto: deve bastare
func prova_scia_c_e_tempo_per_tornare() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op1-s2"), 1)
	var io: Aereo = b.giocatore
	var prima: float = -1.0
	while b.secondi() < 200.0 and not b.storia.scattati.has(&"passa_2") and not b.storia.scattati.has(&"siluri"):
		if b.passo_n % 60 == 0:
			var scia: Vector3 = b.per_nave[&"periscopio"].pos
			var dove: Vector3 = Vector3(2100.0, 150.0, 1900.0)                    # l'onda da guardare
			if b.storia.scattati.has(&"mccall"):
				dove = scia + Vector3(260.0, 150.0, 0.0)
				if b.storia.scattati.has(&"passa_1"):
					prima = b.storia.scattati[&"passa_1"]
					if b.secondi() < prima + 60.0:
						dove = scia + Vector3(0.0, 400.0, 3000.0)
			io.metti(dove, Vector3(0.0, 0.0, -1.0), 80.0)
			(io.modello as VoloArcade).inizia(io)
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
	verifica(prima > 0.0, "la prima passata conta anche a duecentosessanta metri di lato")
	verifica(b.storia.scattati.has(&"passa_2"), "tornando dopo un minuto la scia si segna ancora")
