extends Prova
## La Battaglia aperta non lascia mai chi gioca senza niente da fare, e resta bassa. A parte da prova_atollo.gd: sono due partite intere


func _apri(seme: int, scelte: Dictionary = {}, coi_grandi: bool = true) -> Battaglia:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f6f", "seme": seme, "computer": false}.merged(scelte, true))
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	if not coi_grandi:
		m["infinita"]["traversate"] = {}
	var b: Battaglia = Battaglia.new()
	b.prepara(m, seme)
	return b


func _passo(b: Battaglia, c: ComandiVolo) -> void:
	b.eventi.clear()
	b.passo(c)
	b.passo_n += 1


## Richiesta del 22/12: niente momenti vuoti. Chi gioca seguendo i segni non resta mai più di sei secondi senza un nemico entro due chilometri e mezzo,
## e la battaglia sta quasi sempre sotto le nuvole (base a 650 m): in alto ci si va solo per i bombardieri in picchiata.
## 30/12: le grandi formazioni passano a 1250 m e chi le insegue sale con loro (da 21% a 41% del tempo, stesso seme): la quota si misura nella partita
## senza di loro, i vuoti e chi compare in vista in tutte e due
func prova_mai_un_momento_vuoto() -> void:
	for seme: int in [5, 6]:
		var b: Battaglia = _apri(seme, {"aereo": ["f6f", "f4u", "a6m"][(seme - 1) % 3]}, seme != 5)
		var chi: PilotaFinto = PilotaFinto.new()
		var da: float = 0.0
		var peggio: float = 0.0
		var alti: int = 0
		var sguardi: int = 0
		var lontano: float = 0.0
		var testimone := preload("res://prove/giocate/testimone.gd").new()
		var scoperte: PackedStringArray = []
		while b.secondi() < 240.0:
			_passo(b, chi.decidi(b))
			for riga: String in testimone.guarda(b):
				if not riga.contains("(caduto)"):
					scoperte.append("%.0f s %s" % [b.secondi(), riga])
			if b.passo_n % 15 != 0:
				continue
			for a: Aereo in b.aerei:
				if a.vivo and a.squadra != b.giocatore.squadra and a.pos.distance_to(b.giocatore.pos) < 2500.0:
					da = b.secondi()
					break
			peggio = maxf(peggio, b.secondi() - da)
			sguardi += 1
			alti += int(b.giocatore.pos.y > 700.0)
			lontano = maxf(lontano, Compiti.piano(b.giocatore.pos, b.luogo(&"midway")))
		uguale(scoperte, PackedStringArray(), "seme %d: nessuno compare o sparisce dentro lo schermo" % seme)
		nota("seme %d: vuoto più lungo %.1f s, sopra le nuvole %d%%, al più a %.1f km dal centro" % [seme, peggio, alti * 100 / sguardi, lontano / 1000.0])
		verifica(peggio <= 6.0, "seme %d: %.1f secondi senza nemici" % [seme, peggio])
		verifica(seme != 5 or alti * 100 <= sguardi * 35, "seme %d: si combatte sotto le nuvole (sopra per %d%% del tempo)" % [seme, alti * 100 / sguardi])


## 28/12: chi volava dritto lontano dalle portaerei, o scortava i suoi, stava anche novanta secondi senza combattere: chi lo cercava partiva a due chilometri
## alle sue spalle e non lo raggiungeva mai, e bastava a dire che «un nemico c'è». Adesso gli vengono incontro, e la radio non lo ripete ogni sei secondi
func prova_chi_vola_dritto_trova_chi_lo_affronta() -> void:
	for caso: Array in [["a6m", 32, 0.0], ["f4f", 14, 90.0]]:
		var m: Dictionary = Modi.missione(&"atollo", {"aereo": caso[0], "seme": caso[1], "computer": false})
		(m["giocatore"] as Dictionary).merge({"pos": [-4000, 500, -6000], "rotta": caso[2]}, true)
		m["difficolta"] = "medio"
		m["senza_danni"] = true
		var b: Battaglia = Battaglia.new()
		b.prepara(m, caso[1])
		var da: float = 0.0
		var peggio: float = 0.0
		var primo: float = -1.0
		var detto: float = -INF
		var disco: float = INF
		while b.secondi() < 110.0:
			var c: ComandiVolo = ComandiVolo.new()
			b.tieni_dritto(c)
			_passo(b, c)
			for e: Evento in b.eventi:
				if e.tipo == Evento.Tipo.RADIO and String(e.nome).begins_with("atollo.radio.cacciatori"):
					disco = minf(disco, b.secondi() - detto)
					detto = b.secondi()
			if b.aerei.any(func(a: Aereo) -> bool: return a.vivo and a.squadra != b.giocatore.squadra and a.pos.distance_to(b.giocatore.pos) < Infinita.ADDOSSO):
				da = b.secondi()
				if primo < 0.0:
					primo = b.secondi()
			peggio = maxf(peggio, b.secondi() - da)
		verifica(primo >= 0.0 and primo <= 30.0, "%s: il primo gli è addosso entro 30 s (%.0f)" % [caso[0], primo])
		verifica(peggio <= 20.0, "%s: %.0f s senza nessuno addosso" % [caso[0], peggio])
		verifica(disco >= Infinita.FRA_CACCIA, "%s: «Caccia in arrivo!» al più ogni %.0f s (%.0f)" % [caso[0], Infinita.FRA_CACCIA, disco])
