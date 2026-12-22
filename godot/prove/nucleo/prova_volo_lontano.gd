extends Prova
## VoloLontano: identico a gira() del gioco di oggi, e coerente quando muove un Aereo.

const DT: float = 1.0 / 60.0


func prova_uguale_a_gira_di_oggi() -> void:
	var oro: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://prove/nucleo/oro/volo-lontano.json"))
	var r: Caso = Caso.new(int(oro["seme"]))
	var v: PackedFloat64Array = PackedFloat64Array()
	# rollio, bancata massima, pedaliera, virata
	var casi: Array = [[1.5, Numeri.PIG, 0.3, 0.72], [1.5, Numeri.PIG, 0.3, 0.5], [0.45, 0.55, 0.04, 0.2]]
	for c: Array in casi:
		var m: VoloLontano = VoloLontano.new()
		m.y = 1500.0
		m.v = 92.0
		var dx: float = 0.0
		var dy: float = 0.0
		var dz: float = -1.0
		var vv: float = 92.0
		for i: int in 2000:
			if i % 90 == 0:
				var a: float = r.numero() * 2.0 - 1.0
				var b: float = r.numero() * 2.0 - 1.0
				var cc: float = r.numero() * 2.0 - 1.0
				var l: float = sqrt(a * a + b * b + cc * cc)
				dx = a / l
				dy = b / l
				dz = cc / l
				vv = 60.0 + r.numero() * 80.0
			if i % 500 == 250:
				dx = -m.fx
				dy = -m.fy
				dz = -m.fz
			m.gira(dx, dy, dz, c[3], DT, c[0], c[1], c[2])
			m.avanza(vv, DT, 0.9, 0.6, INF, INF, 55.0, 150.0, 0.0)
			v.append(m.x)
			v.append(m.y)
			v.append(m.z)
			v.append(m.fx)
			v.append(m.fy)
			v.append(m.fz)
			v.append(m.v)
			v.append(m.banc)
			v.append(m.carico)
	verifica(v.size() / 9 == int(oro["passi"]) and v.size() / 9 >= 2000, "numero di passi diverso")
	verifica("%08x" % Numeri.impronta(v) == oro["impronta"], "gira + velocità: impronta diversa da JavaScript (%08x, %s)" % [Numeri.impronta(v), oro["impronta"]])


func _aereo(tipo: StringName) -> Aereo:
	var a: Aereo = Aereo.new()
	a.tipo = tipo
	a.metti(Vector3(0, 1500, 0), Vector3.FORWARD, VoloLontano.vel_crociera(tipo))
	a.modello = VoloLontano.new()
	return a


func _vola(a: Aereo, secondi: float, mondo: MondoSim) -> void:
	var m: VoloLontano = a.modello as VoloLontano
	for i: int in int(secondi * 60.0):
		m.passo(a, DT, mondo)


func prova_intento_e_assetto() -> void:
	var mondo: MondoSim = MondoSim.new()
	var a: Aereo = _aereo(&"f6f")
	a.intento.dir = Vector3.RIGHT
	a.intento.vel = 100.0
	_vola(a, 1.0, mondo)
	verifica(a.bancata > 0.3, "virando a destra l'ala destra scende")
	verifica(a.destra().y < -0.2, "assetto coerente con la bancata")
	verifica(a.avanti().dot(a.vel.normalized()) > 0.999, "muso lungo la velocità")
	_vola(a, 12.0, mondo)
	verifica(a.avanti().x > 0.98, "arriva sulla direzione voluta")
	# la salita costa velocità, la picchiata la dà
	var su: Aereo = _aereo(&"f6f")
	su.intento.dir = Vector3(0, 0.7, -0.7).normalized()
	su.intento.vel = 100.0
	_vola(su, 10.0, mondo)
	var giu: Aereo = _aereo(&"f6f")
	giu.intento.dir = Vector3(0, -0.5, -0.85).normalized()
	giu.intento.vel = 170.0
	_vola(giu, 10.0, mondo)
	verifica(su.tas < 85.0 and giu.tas > 125.0, "energia: salita %.0f, picchiata %.0f" % [su.tas, giu.tas])
	verifica(VoloLontano.raggio_virata(&"a6m", 90.0) < VoloLontano.raggio_virata(&"f4u", 90.0), "lo Zero gira più stretto")
	# Aereo.metti dopo il volo: il modello rilegge
	a.metti(Vector3(500, 900, 0), Vector3.RIGHT, 90.0)
	a.intento.dir = Vector3.RIGHT
	_vola(a, 1.0, mondo)
	verifica(a.pos.x > 580.0 and absf(a.pos.y - 900.0) < 10.0, "riparte da dove è stato messo")


func prova_guasti_e_ali_piatte() -> void:
	var mondo: MondoSim = MondoSim.new()
	var a: Aereo = _aereo(&"b25")
	a.intento.dir = Vector3.RIGHT
	a.intento.ali_livellate = true
	a.intento.vel = 80.0
	_vola(a, 3.0, mondo)
	verifica(absf(a.bancata) <= 0.121, "ali piatte")
	var sano: Aereo = _aereo(&"f4u")
	var rotto: Aereo = _aereo(&"f4u")
	rotto.menomazioni.spinta = 0.3
	for x: Aereo in [sano, rotto]:
		x.intento.dir = Vector3.FORWARD
		x.intento.vel = 140.0
		_vola(x, 20.0, mondo)
	verifica(rotto.tas < sano.tas - 20.0, "motore guasto più lento")
