extends Prova
## Le figure di chi gioca nascono dalla leva, e solo quando le vuole.

func _volo(tipo: StringName = &"f6f", quota: float = 1500.0) -> Aereo:
	var a: Aereo = Aereo.new()
	a.tipo = tipo
	var m: VoloArcade = VoloArcade.new()
	m.muri = false
	m.accendi_acrobazie(tipo)
	a.modello = m
	a.metti(Vector3(0, quota, 0), Vector3.FORWARD, 82.0)
	return a


## mosse: [secondi, rollio, beccheggio]. Ritorna le figure viste, in ordine
func _mosse(a: Aereo, mosse: Array) -> Array[int]:
	var viste: Array[int] = []
	var mondo: MondoSim = MondoSim.new()
	var m: VoloArcade = a.modello
	var prima: int = 0
	for x: Array in mosse:
		for i: int in roundi(float(x[0]) * 60.0):
			a.comandi.rollio = x[1]
			a.comandi.beccheggio = x[2]
			m.passo(a, 1.0 / 60.0, mondo)
			if m.manovra != prima and m.manovra != 0:
				viste.append(m.manovra)
			prima = m.manovra
	return viste


func _rotta(a: Aereo) -> float:
	return rad_to_deg(a.avanti().angle_to(Vector3.FORWARD))


func prova_ogni_gesto_la_sua_figura() -> void:
	for tipo: StringName in [&"f6f", &"a6m", &"sbd"] as Array[StringName]:
		var a: Aereo = _volo(tipo)
		uguale(_mosse(a, [[0.5, 0, 0], [0.12, 1, 0], [0.1, 0, 0], [0.12, 1, 0], [2.5, 0, 0]]), [Acrobazie.BOTTE] as Array[int], "%s: due colpi, botte" % tipo)
		verifica(_rotta(a) < 30.0 and a.sopra().y > 0.9, "%s: dopo la botte è dritto (%.0f gradi, %.2f)" % [tipo, _rotta(a), a.sopra().y])
		a = _volo(tipo)
		uguale(_mosse(a, [[0.5, 0, 0], [0.45, 0.8, 0.8], [2.5, 0, 0]]), [Acrobazie.BOTTE] as Array[int], "%s: diagonale in alto, botte" % tipo)
		a = _volo(tipo)
		uguale(_mosse(a, [[0.5, 0, 0], [3.3, 0, 1], [4.5, 0, 0]]), [Acrobazie.LOOPING] as Array[int], "%s: tirare a fondo, looping" % tipo)
		verifica(_rotta(a) < 25.0 and a.sopra().y > 0.9, "%s: il giro si chiude (%.0f gradi)" % [tipo, _rotta(a)])
		a = _volo(tipo)
		uguale(_mosse(a, [[0.5, 0, 0], [2.0, 0, 1], [5.0, 0, 0]]), [Acrobazie.LOOPING, Acrobazie.IMMELMANN] as Array[int], "%s: lasciare in cima, Immelmann" % tipo)
		verifica(_rotta(a) > 155.0 and a.sopra().y > 0.9 and a.pos.y > 1550.0, "%s: rotta invertita e più in alto (%.0f gradi, %.0f m)" % [tipo, _rotta(a), a.pos.y])
		a = _volo(tipo)
		uguale(_mosse(a, [[0.5, 0, 0], [0.45, -0.8, -0.8], [6.0, 0, 0]]), [Acrobazie.SPLIT_S] as Array[int], "%s: diagonale in basso, split-S" % tipo)
		verifica(_rotta(a) > 150.0 and a.sopra().y > 0.9 and a.pos.y < 1450.0 and a.pos.y > 1200.0, "%s: rotta invertita e più in basso (%.0f gradi, %.0f m)" % [tipo, _rotta(a), a.pos.y])


func prova_senza_gesto_niente_figure() -> void:
	var niente: Array[int] = []
	uguale(_mosse(_volo(), [[0.5, 0, 0], [4, 1, 0], [4, -1, 0], [4, 1, 0]]), niente, "virate strette")
	uguale(_mosse(_volo(), [[0.5, 0, 0], [1, 1, 0], [3, 1, 0.9], [1, -1, 0.5]]), niente, "virata poi tirata")
	uguale(_mosse(_volo(), [[0.5, 0, 0], [0.5, 0, 1], [1, 0, 0], [0.5, 0, 1], [1, 0.4, 0.3]]), niente, "strattoni e mira")
	uguale(_mosse(_volo(&"f6f", 150.0), [[0.5, 0, 0], [0.45, 0.8, -0.8], [0.3, 0, 0]]), niente, "basso: niente split-S")
	var a: Aereo = _volo()
	(a.modello as VoloArcade).acrobazie.occupato = true
	uguale(_mosse(a, [[0.5, 0, 0], [0.6, 0.8, 0.8], [0.5, 0, 0]]), niente, "col nemico nel mirino la diagonale serve a mirare")


func prova_la_leva_contraria_restituisce_l_aereo() -> void:
	var a: Aereo = _volo()
	_mosse(a, [[0.5, 0, 0], [0.5, 0.8, 0.8], [0.05, -1, 0]])
	uguale((a.modello as VoloArcade).manovra, 0, "botte interrotta")
	a = _volo()
	_mosse(a, [[0.5, 0, 0], [1.6, 0, 1], [0.05, 0, -1]])
	uguale((a.modello as VoloArcade).manovra, 0, "looping interrotto")
