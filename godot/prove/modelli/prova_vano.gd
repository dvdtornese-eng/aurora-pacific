extends Prova
## I portelli del vano bombe (strumenti/modelli/vano.py): sono la pancia vera tagliata, si aprono in giù coi loro perni, dentro c'è il
## vano con le bombe appese. Prima del 23/12 erano chiusi per sempre e le bombe stavano appese fuori, sotto la pancia.

const COL_VANO: Array[StringName] = [&"b17", &"b25", &"b26", &"b29", &"pb4y", &"tbf", &"g4m", &"ki21"]


func _con(tipo: StringName, carico: StringName) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.id = 7
	a.tipo = tipo
	a.portati.assign(Ordigno.CARICHI[carico])
	a.appeso = a.portati[0]
	a.carico_rimasto = a.portati.size()
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/high.tres") as ProfiloGrafico)
	return v


func _punti(v: VistaAereo, n: Node3D) -> PackedVector3Array:
	var t: Transform3D = v.global_transform.affine_inverse() * n.global_transform
	return t * (n as MeshInstance3D).mesh.get_faces()


func _apri(v: VistaAereo, secondi: float) -> void:
	(v.mezzo as Aereo).vano_s = secondi
	v._muovi_vano(v.mezzo as Aereo, 3.0)


func prova_i_portelli_si_aprono_in_giu_e_richiudono() -> void:
	for id: StringName in COL_VANO:
		var v: VistaAereo = _con(id, &"bombe_250_250")
		var portelli: Array[Node] = v.find_children("Vano*_?x", "MeshInstance3D", true, false)
		uguale(portelli.size(), 4 if id == &"b29" else 2, "%s: i portelli" % id)
		var fondo: Node3D = v.find_child("Vano_fondo", true, false) as Node3D
		verifica(fondo != null and not fondo.visible, "%s: a portelli chiusi l'interno non si disegna" % id)
		var chiusi: Array[AABB] = []
		for n: Node in portelli:
			chiusi.append(_scatola(_punti(v, n as Node3D)))
		_apri(v, 1.0)
		uguale(v.apertura_vano(), 1.0, "%s: aperti" % id)
		verifica(fondo.visible, "%s: si vede il vano" % id)
		for i: int in portelli.size():
			var aperto: AABB = _scatola(_punti(v, portelli[i] as Node3D))
			var verso: float = 1.0 if String(portelli[i].name).ends_with("dx") else -1.0
			verifica(aperto.get_center().x * verso > chiusi[i].get_center().x * verso + 0.1, "%s %s: si scosta verso il suo fianco" % [id, portelli[i].name])
			if id != &"pb4y":      # quelli del B-24 salgono a serranda
				verifica(aperto.position.y < chiusi[i].position.y - 0.1, "%s %s: pende sotto la pancia" % [id, portelli[i].name])
			else:
				verifica(aperto.end.y > chiusi[i].end.y + 0.2, "%s %s: sale lungo il fianco" % [id, portelli[i].name])
		_apri(v, 0.0)
		uguale(v.apertura_vano(), 0.0, "%s: richiusi" % id)
		verifica(not fondo.visible, "%s: e l'interno sparisce" % id)
		v.queue_free()


func _scatola(p: PackedVector3Array) -> AABB:
	var r: AABB = AABB(p[0], Vector3.ZERO)
	for x: Vector3 in p:
		r = r.expand(x)
	return r


## le bombe stanno DENTRO: sopra la pancia a portelli chiusi, fra le pareti del vano
func prova_le_bombe_stanno_dentro() -> void:
	for d: Array in [[&"b17", &"bombe_500_x4"], [&"b25", &"bombe_500_x4"], [&"b26", &"bombe_500_x4"], [&"b29", &"bombe_500_x4"], [&"pb4y", &"bombe_500_x4"],
			[&"g4m", &"bombe_250_250"], [&"ki21", &"bombe_250_250"], [&"tbf", &"siluro_mk13"]]:
		var v: VistaAereo = _con(d[0], d[1])
		_apri(v, 1.0)
		uguale(v._appesi.size(), Ordigno.CARICHI[d[1]].size(), "%s: tutte appese" % d[0])
		var fondo: AABB = _scatola(_punti(v, v.find_child("Vano_fondo", true, false) as Node3D))
		for b: Node3D in v._appesi:
			verifica(b.visible, "%s: a portelli aperti si vedono" % d[0])
			var s: SchedaMezzo = SchedaMezzo.di(StringName(String(b.name).rstrip("_234")) if not String(b.name).begins_with("siluro") else &"siluro_mk13", &"ordigno")
			var mezzo_alto: float = s.misure.y * 0.5 if s != null else 0.2
			verifica(b.position.y - mezzo_alto > fondo.position.y - 0.05 and b.position.y + mezzo_alto < fondo.end.y + 0.05,
				"%s: la bomba a %s sta nel vano (da %.2f a %.2f)" % [d[0], b.position, fondo.position.y, fondo.end.y])
			verifica(absf(b.position.x) < 0.5 and b.position.z > fondo.position.z and b.position.z < fondo.end.z, "%s: e non in fuori (%s)" % [d[0], b.position])
		v.queue_free()


## il siluro di chi non ha il posto dentro (B-25, B-26, G4M) resta sotto la pancia, come i razzi sotto le ali
func prova_il_siluro_fuori_resta_fuori() -> void:
	var v: VistaAereo = _con(&"g4m", &"siluro_91")
	uguale(v._appesi.size(), 1, "appeso")
	verifica(v._appesi[0].visible and v._appesi[0].position.y < v.scheda.punto(&"carichi").y, "si vede sotto la pancia")
	v.queue_free()
