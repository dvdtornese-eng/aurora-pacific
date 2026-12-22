extends SceneTree
## Impronta del nucleo a pezzi separati, per confrontare due architetture (x86_64 e ARM64): se un numero diverge si vede dove.
## Stesso progetto (già importato), due eseguibili di Godot, e le righe che cominciano con «I » devono essere identiche:
##   godot --headless --path godot -s res://strumenti/oro/impronta_nucleo.gd | grep '^I '
##   QEMU_LD_PREFIX=/usr/aarch64-linux-gnu qemu-aarch64-static <godot arm64> --headless --path godot -s <come sopra> | grep '^I '
## La riga «C » (controllo) deve invece cambiare: dice che le due prove girano davvero su architetture diverse.

const DT: float = 1.0 / 60.0
const PASSI: int = 1200
const CAMPIONI: int = 4000


func _init() -> void:
	# il NaN di x86 ha il segno acceso, quello di ARM no: serve solo a riconoscere la macchina
	var zero: float = 0.0
	print("C %s nan=%s" % [Engine.get_architecture_name(), PackedFloat64Array([zero / zero]).to_byte_array().hex_encode()])
	_numeri()
	_vettori()
	_quaternioni()
	_basi()
	_volo_arcade()
	_volo_lontano()
	_volo_fisico()
	_balistica()
	quit()


func _riga(nome: String, v: PackedFloat64Array) -> void:
	print("I %-22s %08x  (%d numeri)" % [nome, Numeri.impronta(v), v.size()])


func _v3(v: PackedFloat64Array, a: Vector3) -> void:
	v.append(a.x)
	v.append(a.y)
	v.append(a.z)


func _q(v: PackedFloat64Array, q: Quaternion) -> void:
	v.append(q.x)
	v.append(q.y)
	v.append(q.z)
	v.append(q.w)


func _vettore(c: Caso, s: float) -> Vector3:
	var x: float = c.tra(-s, s)
	var y: float = c.tra(-s, s)
	var z: float = c.tra(-s, s)
	return Vector3(x, y, z)


func _quaternione(c: Caso) -> Quaternion:
	var x: float = c.tra(-1.0, 1.0)
	var y: float = c.tra(-1.0, 1.0)
	var z: float = c.tra(-1.0, 1.0)
	var w: float = c.tra(-1.0, 1.0)
	return Quaternion(x, y, z, w).normalized()


func _numeri() -> void:
	var c: Caso = Caso.new(11)
	var v: PackedFloat64Array = PackedFloat64Array()
	for i: int in CAMPIONI:
		var x: float = c.tra(-50.0, 50.0)
		var y: float = c.tra(-50.0, 50.0)
		v.append(Numeri.sen(x))
		v.append(Numeri.coseno(x))
		v.append(Numeri.arcotan2(y, x))
		v.append(Numeri.espo(x * 0.1))
		v.append(MondoSim.densita_relativa(absf(x) * 200.0))
		v.append(sqrt(absf(x * y)))
		v.append(Numeri.hash2(i, int(x * 1000.0), 7))
	_riga("Numeri", v)


func _vettori() -> void:
	var c: Caso = Caso.new(22)
	var punto: PackedFloat64Array = PackedFloat64Array()
	var croce: PackedFloat64Array = PackedFloat64Array()
	var uno: PackedFloat64Array = PackedFloat64Array()
	var lungo: PackedFloat64Array = PackedFloat64Array()
	# quanti di questi campioni cambierebbero se il prodotto scalare fosse fuso (FMA): se è zero la prova non vale niente
	var f32: PackedFloat32Array = PackedFloat32Array([0.0, 0.0])
	var sensibili: int = 0
	for i: int in CAMPIONI:
		var a: Vector3 = _vettore(c, 900.0)
		var b: Vector3 = _vettore(c, 900.0)
		punto.append(a.dot(b))
		_v3(croce, a.cross(b))
		_v3(uno, a.normalized())
		lungo.append(a.length())
		lungo.append(a.length_squared())
		# il prodotto di due float a 32 bit è esatto in double: così si imita fma(a.z, b.z, somma già arrotondata)
		f32[0] = a.x * b.x
		f32[1] = a.y * b.y
		f32[0] = f32[0] + f32[1]
		f32[1] = f32[0] + a.z * b.z
		if f32[1] != a.dot(b):
			sensibili += 1
	_riga("Vector3.dot", punto)
	_riga("Vector3.cross", croce)
	_riga("Vector3.normalized", uno)
	_riga("Vector3.length", lungo)
	print("S con FMA sul prodotto scalare cambierebbero %d campioni su %d" % [sensibili, CAMPIONI])


func _quaternioni() -> void:
	var c: Caso = Caso.new(33)
	var vett: PackedFloat64Array = PackedFloat64Array()
	var prod: PackedFloat64Array = PackedFloat64Array()
	var norm: PackedFloat64Array = PackedFloat64Array()
	var catena: Quaternion = Quaternion.IDENTITY
	for i: int in CAMPIONI:
		var q: Quaternion = _quaternione(c)
		var r: Quaternion = _quaternione(c)
		var a: Vector3 = _vettore(c, 900.0)
		_v3(vett, q * a)
		_v3(vett, q.inverse() * a)
		_q(prod, q * r)
		# catena come nell'integrazione di VoloFisico: un errore di un bit si accumula
		var giro: Quaternion = catena * Quaternion(a.x * 0.001, a.y * 0.001, a.z * 0.001, 0.0)
		catena = (catena + giro * DT).normalized()
		_q(norm, catena)
	_riga("Quaternion*Vector3", vett)
	_riga("Quaternion*Quaternion", prod)
	_riga("Quaternion.normalized", norm)


func _basi() -> void:
	var c: Caso = Caso.new(44)
	var orto: PackedFloat64Array = PackedFloat64Array()
	var rot: PackedFloat64Array = PackedFloat64Array()
	for i: int in CAMPIONI:
		# assi quasi ortonormali, come quelli che VoloLontano ricava dal muso e dalla bancata
		var g: Basis = Basis(_quaternione(c))
		var b: Basis = Basis(g.x + _vettore(c, 0.05), g.y + _vettore(c, 0.05), g.z + _vettore(c, 0.05))
		var o: Basis = b.orthonormalized()
		_v3(orto, o.x)
		_v3(orto, o.y)
		_v3(orto, o.z)
		_q(rot, o.get_rotation_quaternion())
		_q(rot, b.get_rotation_quaternion())
		_q(rot, Quaternion(o))
	_riga("Basis.orthonormalized", orto)
	_riga("Basis.get_rotation_q", rot)


func _stato(v: PackedFloat64Array, a: Aereo) -> void:
	_v3(v, a.pos)
	_v3(v, a.vel)
	_q(v, a.assetto)
	_v3(v, a.omega)
	v.append_array(PackedFloat64Array([a.tas, a.alfa, a.beta, a.carico, a.stallo, a.bancata, a.giri]))


func _aereo(tipo: StringName, quota: float, velocita: float) -> Aereo:
	var a: Aereo = Aereo.new()
	a.tipo = tipo
	a.metti(Vector3(130.0, quota, -270.0), Vector3(0.31, 0.07, -0.95), velocita)
	return a


## comandi nuovi ogni mezzo secondo, uguali ovunque perché vengono da Caso
func _comanda(a: Aereo, c: Caso) -> void:
	var k: ComandiVolo = a.comandi
	k.rollio = c.tra(-1.0, 1.0)
	k.beccheggio = c.tra(-1.0, 1.0)
	k.imbardata = c.tra(-1.0, 1.0)
	k.manetta = c.numero()
	k.emergenza = c.numero() > 0.7
	k.freno = c.numero() > 0.9
	k.flap = 1.0 if c.numero() > 0.85 else 0.0


func _volo_arcade() -> void:
	var c: Caso = Caso.new(55)
	var mondo: MondoSim = MondoSim.new()
	mondo.vento = Vector3(-5.4, 0.0, 7.2)
	var a: Aereo = _aereo(&"f4u", 1200.0, 82.0)
	var m: VoloArcade = VoloArcade.new()
	m.inizia(a)
	var dentro: PackedFloat64Array = PackedFloat64Array()
	var fuori: PackedFloat64Array = PackedFloat64Array()
	var stato: PackedFloat64Array = PackedFloat64Array()
	for i: int in PASSI:
		if i % 30 == 0:
			_comanda(a, c)
			m.manovra_chiesta = c.numero() > 0.8
		m.passo(a, DT, mondo)
		m.stato_in(stato)
		dentro.append_array(stato)
		_stato(fuori, a)
	_riga("VoloArcade (double)", dentro)
	_riga("VoloArcade (Aereo)", fuori)


func _volo_lontano() -> void:
	var c: Caso = Caso.new(66)
	var mondo: MondoSim = MondoSim.new()
	var a: Aereo = _aereo(&"a6m", 1500.0, 90.0)
	var m: VoloLontano = VoloLontano.new()
	a.modello = m
	var dentro: PackedFloat64Array = PackedFloat64Array()
	var fuori: PackedFloat64Array = PackedFloat64Array()
	for i: int in PASSI:
		if i % 45 == 0:
			a.intento.dir = _vettore(c, 1.0).normalized()
			a.intento.vel = c.tra(60.0, 140.0)
			a.intento.virata_max = c.tra(0.5, 1.5)
		m.passo(a, DT, mondo)
		dentro.append_array(PackedFloat64Array([m.x, m.y, m.z, m.fx, m.fy, m.fz, m.v, m.banc, m.carico]))
		_stato(fuori, a)
	_riga("VoloLontano (double)", dentro)
	_riga("VoloLontano (Aereo)", fuori)


func _volo_fisico() -> void:
	var mondo: MondoSim = MondoSim.new()
	mondo.vento = Vector3(-5.4, 0.0, 7.2)
	var profili: Array[AiutiVolo] = [AiutiVolo.arcade(), AiutiVolo.realistica()]
	var nomi: Array[String] = ["VoloFisico arcade", "VoloFisico realistico"]
	for p: int in 2:
		var c: Caso = Caso.new(77 + p)
		var a: Aereo = _aereo(&"f6f", 2000.0, 110.0)
		var m: VoloFisico = VoloFisico.new(SchedeVolo.scheda(a.tipo), profili[p])
		a.modello = m
		var v: PackedFloat64Array = PackedFloat64Array()
		for i: int in PASSI:
			if i % 30 == 0:
				_comanda(a, c)
			if i == 700:
				a.menomazioni.portanza_sx = 0.6
			m.passo(a, DT, mondo)
			_stato(v, a)
		_riga(nomi[p], v)


func _balistica() -> void:
	var c: Caso = Caso.new(88)
	var sagome: Sagome = Sagome.new()
	var armi: Armi = Armi.new()
	var mondo: MondoSim = MondoSim.new()
	var eventi: Eventi = Eventi.new()
	var bal: Balistica = Balistica.new(armi)
	var aerei: Array[Aereo] = []
	# cinque bersagli a ventaglio, inclinati: l'urto passa dall'assetto inverso e dalle sagome
	for j: int in 5:
		var a: Aereo = _aereo(&"a6m", 800.0, 90.0)
		a.id = j + 1
		a.squadra = Mezzo.GIAPPONE
		a.pos = Vector3(float(j - 2) * 9.0, 800.0, -220.0)
		a.assetto = _quaternione(c)
		a.vel = a.assetto * Vector3.FORWARD * 90.0
		Danni.prepara(a, sagome, armi)
		aerei.append(a)
	var w: Armi.Arma = armi.arma(&"m2_50")
	for i: int in 200:
		# metà mirati sui bersagli (con poco errore), metà sparsi verso il basso, fino al mare
		var da: Vector3 = Vector3(c.tra(-2.0, 2.0), 800.0 + c.tra(-1.0, 1.0), 0.0)
		var meta: Vector3 = aerei[i % 5].pos + aerei[i % 5].vel * 0.26 + _vettore(c, 1.5)
		if i % 2 == 1:
			meta = Vector3(c.tra(-300.0, 300.0), c.tra(0.0, 900.0), c.tra(-900.0, -300.0))
		bal.lancia(da, (meta - da).normalized() * w.velocita, w.indice, 0, Mezzo.USA, false)
	var v: PackedFloat64Array = PackedFloat64Array()
	var h: int = 2166136261
	var passi: int = 0
	while bal.quanti > 0 and passi < 240:
		for a: Aereo in aerei:
			a.pos += a.vel * DT
		bal.passo(DT, aerei, mondo, eventi, c)
		h = bal.impronta(h)
		passi += 1
	for a: Aereo in aerei:
		h = (a.danni as Danni).impronta(h)
		_stato(v, a)
	v.append_array(PackedFloat64Array([float(h), float(bal.urti), float(passi)]))
	_riga("Balistica (200 colpi)", v)
	print("S balistica: %d colpi a segno in %d passi" % [bal.urti, passi])
