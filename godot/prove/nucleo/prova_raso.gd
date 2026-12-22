extends "res://prove/nucleo/base_battaglia.gd"
## Si vola raso terra e raso mare (Davide, 22/12: «mi blocchi con pull up e a un certo punto inizio a rimbalzare»). Si arriva giù e ci si resta,
## senza strattoni, senza rimbalzi e senza avvisi; le colline si scavalcano; tirando si sale subito.

## il mare aperto: [nome, mappa, x, z, rotta]
const POSTI: Array = [["mare", "mare", 0, 0, 0]]


func _basso(posto: Array, quota: float, dito: bool) -> Array:
	var m: Dictionary = _missione([], {"senza_danni": true})
	var amb: Dictionary = TERRA.duplicate()
	amb["mappa"] = posto[1]
	m["ambiente"] = amb
	m["giocatore"]["pos"] = [posto[2], quota, posto[3]]
	m["giocatore"]["rotta"] = posto[4]
	var b: Battaglia = _apri(m)
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = dito
	return [b, c]


## vola con la barra ferma a `barra` e racconta: quanto è sceso, quanto è risalito, urti, salti e avvisi
func _vola_basso(b: Battaglia, c: ComandiVolo, barra: float, secondi: float) -> Dictionary:
	var r: Dictionary = {"minimo": INF, "dopo": 0.0, "urti": 0, "salto": 0.0, "avvisi": 0, "passi": int(secondi * 60.0)}
	var giu: bool = false
	for i: int in r["passi"]:
		c.beccheggio = barra
		b.eventi.clear()
		var y0: float = b.giocatore.pos.y
		b.passo(c)
		b.passo_n += 1
		var io: Aereo = b.giocatore
		var alto: float = io.pos.y - b.mondo.quota_suolo(io.pos.x, io.pos.z)
		r["minimo"] = minf(r["minimo"], alto)
		giu = giu or alto < 9.0
		if giu:
			r["dopo"] = maxf(r["dopo"], alto)
		r["salto"] = maxf(r["salto"], io.pos.y - y0)
		r["urti"] += _quanti(b.eventi, Evento.Tipo.COLLISIONE)
		if i >= 300 and b.suolo_stretto() == 1:          # dopo i primi cinque secondi: scendendo a tuffo l'avviso ci sta
			r["avvisi"] += 1
	return r


func prova_sul_mare_si_resta_bassi_e_lisci() -> void:
	for dito: bool in [false, true]:
		for barra: float in [-0.3, -1.0]:
			var x: Array = _basso(POSTI[0], 45.0, dito)
			var r: Dictionary = _vola_basso(x[0], x[1], barra, 14.0)
			var chi: String = "%s, barra %.1f" % ["dito" if dito else "tastiera", barra]
			verifica(r["minimo"] > 2.5 and r["minimo"] < 6.0, "%s: si arriva a pelo d'acqua (%.1f m)" % [chi, r["minimo"]])
			verifica(r["dopo"] < 10.0, "%s: e ci si resta, senza rimbalzare (poi fino a %.1f m)" % [chi, r["dopo"]])
			uguale(r["urti"], 0, "%s: senza toccare" % chi)
			uguale(r["avvisi"], 0, "%s: e, una volta giù, senza «PULL UP»" % chi)


func prova_da_raso_tirando_si_sale_subito() -> void:
	var x: Array = _basso(POSTI[0], 12.0, false)
	_vola_basso(x[0], x[1], -1.0, 6.0)
	var b: Battaglia = x[0]
	var y0: float = b.giocatore.pos.y
	_vola_basso(b, x[1], 0.6, 1.5)
	verifica(b.giocatore.pos.y - y0 > 15.0, "in un secondo e mezzo sale di %.0f m" % (b.giocatore.pos.y - y0))


## un colpo di barra e poi si molla: l'aereo si rimette in piano basso, non risale da solo
func prova_tuffo_e_lascio_la_barra() -> void:
	for barra: float in [-0.4, -1.0]:
		var x: Array = _basso(POSTI[0], 120.0, false)
		_vola_basso(x[0], x[1], barra, 2.0)
		var r: Dictionary = _vola_basso(x[0], x[1], 0.0, 8.0)
		var b: Battaglia = x[0]
		verifica(r["minimo"] > 2.5 and b.giocatore.pos.y < 14.0 and absf(b.giocatore.vel.y) < 2.0,
				"barra %.1f e poi ferma: resta a %.1f m, in piano (%.1f m/s)" % [barra, b.giocatore.pos.y, b.giocatore.vel.y])


## colline: si parte in volo basso e piano verso terra che sale
func prova_le_colline_si_scavalcano() -> void:
	for posto: Array in _salite():
		var x: Array = _basso(posto, 30.0, false)
		var r: Dictionary = _vola_basso(x[0], x[1], -0.3, 14.0)
		verifica(r["minimo"] > 2.0, "%s: mai dentro il terreno (%.1f m)" % [posto[0], r["minimo"]])
		uguale(r["urti"], 0, "%s: senza toccare" % posto[0])
		verifica(r["salto"] < 2.5, "%s: nessun salto (%.2f m in un passo)" % [posto[0], r["salto"]])
		verifica(x[0].giocatore.vivo, "%s: vola ancora" % posto[0])


## due posti veri, cercati nelle mappe: dal mare verso la spiaggia di Midway e verso le colline di Munda
func _salite() -> Array:
	return [_cerca("spiaggia", "midway", func(q: Array) -> bool: return q[0] == 0.0 and q[1] == 0.0 and q[3] > 1.0 and q[3] < 12.0),
			_cerca("collina", "munda", func(q: Array) -> bool: return q[0] == 0.0 and q[1] < 20.0 and q[3] > 35.0 and q[4] > 60.0)]


## `q` sono le quote del terreno a 0, 300, 600, 900 e 1200 m di rotta: il primo punto che va bene
func _cerca(nome: String, mappa: String, va: Callable) -> Array:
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
					return [nome, mappa, x, z, r]
	verifica(false, "sulla mappa %s c'è il posto per la prova «%s»" % [mappa, nome])
	return [nome, mappa, 0, 0, 0]


## fase di prova: chi tocca non viene lanciato 25 m più su
func prova_chi_tocca_non_rimbalza() -> void:
	var x: Array = _basso(POSTI[0], 500.0, false)
	var b: Battaglia = x[0]
	var io: Aereo = b.giocatore
	for velocita: Vector3 in [Vector3(0.0, -2.0, -80.0), Vector3(0.0, -30.0, -75.0)]:
		io.pos = Vector3(0.0, 0.4, 0.0)
		io.vel = velocita
		b.sfiora(io)
		verifica(io.pos.y > 2.0 and io.pos.y < 6.0, "scendendo a %.0f m/s resta a %.1f m" % [-velocita.y, io.pos.y])


func prova_l_avviso_solo_vicino_all_urto() -> void:
	var Hud: GDScript = load("res://interfaccia/hud/hud.gd")
	verifica(not Hud.pericolo(50.0, -8.0, false), "scendendo piano a 50 m nessun avviso")
	verifica(not Hud.pericolo(20.0, -6.0, false), "e nemmeno a 20 m")
	verifica(Hud.pericolo(8.0, -8.0, false), "a un secondo dall'acqua sì")
	verifica(Hud.pericolo(400.0, -110.0, false), "in picchiata piena l'avviso arriva per tempo")
