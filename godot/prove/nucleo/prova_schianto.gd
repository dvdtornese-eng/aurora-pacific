extends "res://prove/nucleo/base_battaglia.gd"
## Chi sbaglia si schianta (Davide, 23/12: «togli sta cazzata che non posso schiantare sul terreno, tu dici pull up ok, ma poi se sbaglio
## sbaglio»). Niente tiene su l'aereo di chi ha la barra in mano: mare, terra e navi uccidono anche nella fase di prova, dove restano senza
## effetto solo i colpi. «PULL UP» avvisa prima. E, senza più quel blocco, ci si posa su una pista e si riparte.

const Hud: GDScript = preload("res://interfaccia/hud/hud.gd")


func _volo(quota: float, dito: bool, altro: Dictionary = {}, mappa: String = "mare", x: float = 0.0, z: float = 0.0, rotta: float = 0.0) -> Array:
	var m: Dictionary = _missione([], {"senza_danni": true})
	m.merge(altro, true)
	var amb: Dictionary = TERRA.duplicate()
	amb["mappa"] = mappa
	m["ambiente"] = amb
	m["giocatore"]["pos"] = [x, quota, z]
	m["giocatore"]["rotta"] = rotta
	var b: Battaglia = _apri(m)
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = dito
	return [b, c]


## vola con la barra a `barra` finché si schianta o passano `secondi`: quando è caduto e da quando l'HUD gridava di tirare su
func _finche_cade(b: Battaglia, c: ComandiVolo, barra: float, secondi: float) -> Dictionary:
	var r: Dictionary = {"caduto": -1.0, "avviso": -1.0, "minimo": INF, "avvisi": 0}
	for i: int in int(secondi * 60.0):
		c.beccheggio = barra
		var io: Aereo = b.giocatore
		var alto: float = io.pos.y - b.mondo.quota_suolo(io.pos.x, io.pos.z)
		var avvisa: bool = Hud.pericolo(alto, io.vel.y, io.comandi.carrello) or (not io.comandi.carrello and Hud.muro_davanti(b, io.pos, io.vel))
		if avvisa:
			r["avvisi"] += 1
			if r["avviso"] < 0.0:
				r["avviso"] = i * Partita.DT
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		if not io.vivo:
			r["caduto"] = i * Partita.DT
			return r
		r["minimo"] = minf(r["minimo"], io.pos.y - b.mondo.quota_suolo(io.pos.x, io.pos.z))
	return r


func prova_chi_spinge_in_mare_si_schianta() -> void:
	for volo: String in ["arcade", "realistica"]:
		for dito: bool in [false, true]:
			for barra: float in [-0.3, -1.0]:
				var x: Array = _volo(150.0, dito, {"volo": {"profilo": volo}})
				var r: Dictionary = _finche_cade(x[0], x[1], barra, 40.0)
				var chi: String = "%s, %s, barra %.1f" % [volo, "dito" if dito else "tastiera", barra]
				verifica(r["caduto"] > 0.0, "%s: finisce in mare (quota %.0f m)" % [chi, x[0].giocatore.pos.y])
				verifica(r["avviso"] >= 0.0 and r["caduto"] - r["avviso"] > 0.7, "%s: «PULL UP» %.1f s prima" % [chi, r["caduto"] - r["avviso"]])


func prova_raso_in_piano_si_resta_e_tirando_si_sale() -> void:
	for dito: bool in [false, true]:
		var x: Array = _volo(12.0, dito)
		var r: Dictionary = _finche_cade(x[0], x[1], 0.0, 12.0)
		verifica(r["caduto"] < 0.0 and r["minimo"] > 7.0, "a 12 m con la barra ferma si resta lì (%.1f m)" % r["minimo"])
		uguale(r["avvisi"], 0, "e senza «PULL UP»")
		var y0: float = x[0].giocatore.pos.y
		_finche_cade(x[0], x[1], 0.6, 1.5)
		verifica(x[0].giocatore.pos.y - y0 > 15.0, "tirando si sale subito (%.0f m in un secondo e mezzo)" % (x[0].giocatore.pos.y - y0))


## colline: in piano e basso verso terra che sale, senza toccare la barra
func prova_contro_la_collina_si_muore_e_si_e_avvisati() -> void:
	var p: Array = _cerca("munda", func(q: Array) -> bool: return q[0] == 0.0 and q[1] < 20.0 and q[3] > 45.0 and q[4] > 60.0)
	for dito: bool in [false, true]:
		var x: Array = _volo(30.0, dito, {}, "munda", p[0], p[1], p[2])
		var r: Dictionary = _finche_cade(x[0], x[1], 0.0, 20.0)
		verifica(r["caduto"] > 0.0, "la collina non si scavalca da sola")
		verifica(r["avviso"] >= 0.0 and r["caduto"] - r["avviso"] > 0.7, "e «PULL UP» arriva %.1f s prima" % (r["caduto"] - r["avviso"]))


func prova_contro_una_nave_si_muore() -> void:
	var nave: Dictionary = {"id": "cv", "tipo": "hornet", "classe": "portaerei", "parte": "usa", "pos": [0, 0, 0], "rotta": 90, "nodi": 0,
			"compito": {"tipo": "naviga", "schiva_m": 0}}
	var x: Array = _volo(10.0, false, {"navi": [nave]}, "mare", 0.0, 700.0, 0.0)
	var r: Dictionary = _finche_cade(x[0], x[1], 0.0, 15.0)
	verifica(r["caduto"] > 0.0, "nella murata si esplode anche nella fase di prova")
	verifica(r["avviso"] >= 0.0 and r["caduto"] - r["avviso"] > 1.5, "nave davanti: «PULL UP» %.1f s prima" % (r["caduto"] - r["avviso"]))


## `q` sono le quote del terreno a 0, 300, 600, 900 e 1200 m di rotta: il primo punto che va bene, [x, z, rotta]
func _cerca(mappa: String, va: Callable) -> Array:
	var mondo: MondoSim = MondoSim.new()
	mondo.apri(mappa)
	for x: int in range(-7500, 7500, 250):
		for z: int in range(-8000, 7000, 250):
			for r: int in range(0, 360, 45):
				var d: Vector2 = Vector2(sin(deg_to_rad(r)), -cos(deg_to_rad(r)))
				var q: Array = []
				for s: int in [0, 300, 600, 900, 1200]:
					q.append(mondo.quota_suolo(x + d.x * s, z + d.y * s))
				if va.call(q):
					return [float(x), float(z), float(r)]
	verifica(false, "sulla mappa %s c'è il posto per la prova" % mappa)
	return [0.0, 0.0, 0.0]


## ci si posa a mano sulla pista sud di Midway e si riparte. Con la tastiera il carrello è di chi gioca; a dito il secondo pilota è fuori
## (nemici vicini o barra ripresa) e le ruote devono uscire da sole
func prova_a_mano_ci_si_posa_e_si_riparte() -> void:
	for tipo: String in ["f4f", "f6f", "b25"]:
		for dito: bool in [false, true]:
			_posa_e_riparte(tipo, dito)


func _posa_e_riparte(tipo: String, dito: bool) -> void:
	var chi: String = "%s, %s" % [tipo, "a dito" if dito else "con la tastiera"]
	var m: Dictionary = VoloLibero.dati({"aereo": tipo})
	var amb: Dictionary = TERRA.duplicate()
	amb["mappa"] = "midway"
	m.merge({"ambiente": amb, "gruppi": [], "navi": [], "obiettivi": [], "contraerea": [], "senza_danni": true}, true)
	var b: Battaglia = _apri(m)
	var p: Ponte = Portaerei.di(b, &"sud")
	var io: Aereo = b.giocatore
	var verso: Vector3 = Vector3(Numeri.sen(p.rotta), 0.0, -Numeri.coseno(p.rotta))
	var ruote: float = Rullaggio.ruote(io.tipo)
	io.metti(p.punto(p.corsia, p.contatto + 1400.0, 75.0 + ruote), verso, 75.0)
	(io.modello as VoloArcade).inizia(io)
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = dito
	b.secondo._niente_fino = 1.0e9                      # il secondo pilota non lo prende: la barra è di chi gioca
	c.manetta = 0.3
	c.carrello = not dito
	var toccato: bool = false
	var ruote_fuori: float = 0.0
	for i: int in 60 * 60:
		var r: Rullaggio = io.modello as Rullaggio
		if r != null:
			toccato = true
			ruote_fuori = io.carrello
			break
		var s: Vector3 = p.dentro(io.pos)
		var manca: float = s.z - p.contatto
		var giu: float = -clampf((s.y - ruote) * io.tas / maxf(manca, 80.0), 1.5, 8.0)
		c.beccheggio = clampf(4.0 * (giu - io.vel.y) / io.tas, -0.6, 0.6)
		c.rollio = 0.0
		if not dito:                                      # con la tastiera manetta giù e freni li dà chi gioca
			c.manetta = 0.0 if manca < 700.0 else 0.3
			c.freno = manca < 700.0
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		if not io.vivo:
			break
	verifica(io.vivo and toccato, "%s: tocca la pista intero (%s, %.0f m/s giù)" % [chi, p.dentro(io.pos).round(), -io.vel.y])
	if not io.vivo or not toccato:
		return
	verifica(ruote_fuori >= 1.0, "%s: con le ruote giù" % chi)
	# fermo, e poi di nuovo via
	var fermo: bool = false
	var in_aria: bool = false
	for i: int in 90 * 60:
		var r: Rullaggio = io.modello as Rullaggio
		if r == null:
			in_aria = true
			break
		fermo = fermo or r.v < 1.0
		c.freno = not fermo and not dito
		c.manetta = 1.0 if fermo else 0.0
		c.emergenza = fermo and not dito
		c.beccheggio = 0.4 if fermo and r.v > 30.0 and not dito else 0.0
		c.carrello = not dito
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		if not io.vivo:
			break
	verifica(fermo, "%s: si ferma sulla pista" % chi)
	verifica(io.vivo and in_aria, "%s: e decolla" % chi)


func prova_l_avviso_solo_vicino_all_urto() -> void:
	verifica(not Hud.pericolo(50.0, -8.0, false), "scendendo piano a 50 m nessun avviso")
	verifica(not Hud.pericolo(20.0, -6.0, false), "e nemmeno a 20 m")
	verifica(Hud.pericolo(8.0, -8.0, false), "a un secondo dall'acqua sì")
	verifica(Hud.pericolo(400.0, -110.0, false), "in picchiata piena l'avviso arriva per tempo")
	verifica(not Hud.pericolo(10.0, -5.0, true), "atterrando col carrello giù no")
	verifica(Hud.pericolo(40.0, -40.0, true), "ma a picco anche col carrello giù sì")
