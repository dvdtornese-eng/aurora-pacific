extends Prova
## Il carrello: ogni tipo ha il suo tempo, le ruote fisse stanno sempre fuori, e in volo fisico frena solo quanto è uscito.


func prova_ogni_tipo_ha_il_suo_tempo() -> void:
	for t: StringName in SchedeVolo.tipi():
		var s: SchedeVolo.Scheda = SchedeVolo.scheda(t)
		if s.carrello_s == 0.0:
			verifica(t in [&"a5m", &"d3a"], "%s non ha le ruote fisse" % t)
			uguale(s.cd_carrello, 0.0, "%s: la resistenza delle ruote è già in quella dell'aereo" % t)
		else:
			verifica(s.carrello_s >= 5.0 and s.carrello_s <= 20.0, "%s: %.1f s" % [t, s.carrello_s])
	uguale(SchedeVolo.scheda(&"p51").carrello_s, 12.5, "P-51: da 10 a 15 secondi nel manuale dei piloti")
	uguale(SchedeVolo.scheda(&"p38").carrello_s, 15.0, "P-38: 30 secondi con una pompa sola, il doppio del normale")


func prova_si_muove_col_suo_tempo() -> void:
	var a: Aereo = Aereo.new()
	a.secondi_carrello = 12.0
	a.comandi.carrello = true
	for i: int in 360:
		a.muovi_carrello(1.0 / 60.0)
	vicino(a.carrello, 0.5, 0.01, "a metà strada")
	for i: int in 370:
		a.muovi_carrello(1.0 / 60.0)
	uguale(a.carrello, 1.0, "fuori e bloccato")
	a.comandi.carrello = false
	a.muovi_carrello(1.0 / 60.0)
	verifica(a.carrello < 1.0, "appena si muove non è più bloccato")
	var fisso: Aereo = Aereo.new()
	fisso.secondi_carrello = 0.0
	fisso.muovi_carrello(1.0 / 60.0)
	uguale(fisso.carrello, 1.0, "le ruote fisse sono sempre fuori")


func prova_con_le_ruote_fuori_si_rallenta() -> void:
	var v: Array[float] = []
	for fuori: float in [0.0, 1.0]:
		var a: Aereo = Aereo.new()
		a.tipo = &"p40"
		a.metti(Vector3(0.0, 1000.0, 0.0), Vector3.FORWARD, 100.0)
		a.carrello = fuori
		a.comandi.manetta = 0.6
		var m: VoloFisico = VoloFisico.new(SchedeVolo.scheda(&"p40"), AiutiVolo.arcade())
		a.modello = m
		var mondo: MondoSim = MondoSim.new()
		for i: int in 600:
			m.passo(a, 1.0 / 60.0, mondo)
		v.append(a.tas)
	verifica(v[1] < v[0] - 5.0, "ruote dentro %.0f m/s, fuori %.0f" % [v[0], v[1]])
