extends "res://prove/nucleo/base_battaglia.gd"
## Il compito «atterra» (formato 22) e la pista in salita di Wau: un trasporto del computer scende nella valle, posa le ruote dal lato
## giusto, rulla in salita fino al suo posto e si ferma. Sulle piste in piano non cambia niente.

const FINALE: Array = [2524, 400, -1659]


func _wau(posto: Array, pos: Array = [4600, 760, -3200], rotta: float = 306.0) -> Battaglia:
	var g: Dictionary = _gruppo("cargo", "c47", "usa", 1, pos, rotta, {"tipo": "atterra", "pista": "wau", "punti": [FINALE], "posto": posto}, {"ruolo": "bombardiere", "velocita": 66})
	var m: Dictionary = _missione([g], {"punti": {"campo": [67, 300, 62]}, "area": {"centro": [0, 0], "raggio_m": 20000, "tetto_m": 6500}})
	m["ambiente"] = {"mappa": "wau", "ora": 9.0, "livello": 0.2, "foschia": 0.1, "vento": [0, 0, 0]}
	m["giocatore"]["pos"] = [-6000, 4000, 6000]
	return _apri(m)


func prova_scende_e_si_ferma_al_suo_posto() -> void:
	for posto: Array in [[330, 0], [300, 28], [270, -28]]:
		var b: Battaglia = _wau(posto)
		var a: Aereo = b.primo_di(&"cargo")
		var pista: Ponte = Portaerei.di(b, &"wau")
		var toccate: Array[Evento] = []
		var radente: float = INF
		var quando: float = 0.0
		for i: int in 200:
			for e: Evento in _vola(b, 1.0):
				if e.tipo == Evento.Tipo.TOCCO:
					toccate.append(e)
			if not a.a_terra:
				quando = b.secondi()
				if pista.dentro(a.pos).z < -700.0:
					radente = minf(radente, a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z))
		uguale(toccate.size(), 1, "tocca una volta sola")
		verifica(a.vivo and a.a_terra, "è a terra intero (%s, salute %.2f)" % [a.pos.round(), a.salute])
		if toccate.is_empty():
			continue
		var dove: Vector3 = pista.dentro(toccate[0].pos)
		verifica(dove.z > -pista.poppa and dove.z < -pista.poppa + 260.0, "posa le ruote all'inizio della pista, dal basso (%.0f m)" % (dove.z + pista.poppa))
		verifica(absf(dove.x) < 12.0, "in mezzo (%.0f m)" % dove.x)
		var fermo: Vector3 = pista.dentro(a.pos)
		verifica(a.vel.length() < 0.3, "si ferma")
		verifica(Vector2(fermo.z - float(posto[0]), fermo.x + float(posto[1])).length() < 22.0, "al suo posto (%.0f, %.0f)" % [fermo.z, -fermo.x])
		vicino(a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z), Rullaggio.ruote(&"c47"), 1.2, "con le ruote sull'erba")
		verifica(a.avanti().y > 0.05, "e il muso in salita")
		verifica(radente > 20.0, "nella valle non sfiora gli alberi (%.0f m)" % radente)
		verifica(quando < 95.0, "in tempo di gioco (%.0f s)" % quando)
		vicino(a.salute, 1.0, 0.001, "e non si rompe niente")


## chi lascia il giro mentre guarda dall'altra parte vira prima di scendere: sopra le colline resta alto (op5-m2, 22/12)
func prova_chi_parte_voltato_non_finisce_sulle_colline() -> void:
	for rotta: float in [60.0, 100.0, 140.0]:
		var b: Battaglia = _wau([330, 0], [3980, 892, -4047], rotta)
		var a: Aereo = b.primo_di(&"cargo")
		var pista: Ponte = Portaerei.di(b, &"wau")
		var basso: float = INF
		for i: int in 150:
			_vola(b, 1.0)
			if a.a_terra or not a.vivo:
				break
			if pista.dentro(a.pos).z < -2200.0:
				basso = minf(basso, a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z))
		verifica(a.vivo and a.a_terra, "rotta %.0f: atterra (%s)" % [rotta, a.pos.round()])
		verifica(basso > 80.0, "rotta %.0f: prima del finale resta sopra le colline (%.0f m)" % [rotta, basso])
		nota("rotta %.0f: a terra in %.0f s, mai sotto %.0f m" % [rotta, b.secondi(), basso])


## chi lo copre gli vola accanto: in finale il trasporto non si scansa, se no finisce fuori dalla pista (col pollice, op5-m2)
func prova_chi_gli_sta_accanto_non_lo_spinge_fuori() -> void:
	for lato: float in [-24.0, 24.0]:
		var b: Battaglia = _wau([330, 0])
		var a: Aereo = b.primo_di(&"cargo")
		var pista: Ponte = Portaerei.di(b, &"wau")
		var io: Aereo = b.giocatore
		for i: int in 110 * 60:
			if not a.vivo or a.a_terra:
				break
			if pista.dentro(a.pos).z > -1600.0:
				(io.modello as ModelloVolo).sposta(io, a.pos + Vector3(lato, 6.0, 0.0) - io.pos)
				io.vel = a.vel
			b.eventi.clear()
			b.passo(ComandiVolo.new())
			b.passo_n += 1
		verifica(a.vivo and a.a_terra, "atterra lo stesso (%s)" % pista.dentro(a.pos).round())
		verifica(absf(pista.dentro(a.pos).x) < 12.0, "in mezzo alla pista (%.0f m)" % pista.dentro(a.pos).x)


## in salita si corre di meno che in piano, in discesa di più
func prova_in_salita_ci_si_ferma_prima() -> void:
	var corse: Array[float] = []
	for pendenza: float in [0.085, 0.0, -0.085]:
		var p: Ponte = Ponte.di_pista({"nome": "x", "centro": [0, 0], "direzione": [0, -1], "lunghezza": 3000, "larghezza": 60, "quota": 100, "pendenza": pendenza})
		vicino(p.punto(0.0, 0.0).y, 100.0, 0.001, "il centro sta alla sua quota")
		vicino(p.punto(0.0, -500.0).y, 100.0 + 500.0 * pendenza, 1.0, "e la prua più in alto o più in basso")
		vicino(p.sentiero(p.punto(0.0, p.contatto)).y, 0.0, 1.0, "chi è sul punto di contatto è sul sentiero")
		var a: Aereo = Aereo.new()
		a.tipo = &"c47"
		a.modello = VoloLontano.new()
		var r: Rullaggio = Rullaggio.su(a, p, a.modello as ModelloVolo, 0.0, 1400.0)
		r.v = 45.0
		var mondo: MondoSim = MondoSim.new()
		for i: int in 60 * 60:
			r.passo(a, 1.0 / 60.0, mondo)
		corse.append(1400.0 - r.z)
		vicino(r.v, 0.0, 0.01, "e poi sta fermo")
	verifica(corse[0] < corse[1] * 0.9 and corse[2] > corse[1] * 1.1, "in salita %.0f m, in piano %.0f, in discesa %.0f" % [corse[0], corse[1], corse[2]])
