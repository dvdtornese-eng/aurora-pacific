extends Prova
## Torrette e canne vere (strumenti/modelli/torrette.py): ogni postazione che il volo monta ha le sue nel modello, e girano verso dove
## sparano, sia i mitraglieri da soli sia chi gioca. Prima restavano ferme dove le aveva lasciate il modello.

const CARTELLA: String = "res://mezzi/aerei/"

var _armi: Armi = Armi.new()
var _sagome: Sagome = Sagome.new()


## le versioni di un aereo del volo ("" = quella di base) che hanno torrette
func _versioni(id: String) -> Array[StringName]:
	var fuori: Array[StringName] = []
	if not FileAccess.file_exists("res://dati/aerei/%s.json" % id):
		return fuori
	var d: Dictionary = DatiAerei.parte(StringName(id), "armamento")
	if not (d.get("torrette", []) as Array).is_empty():
		fuori.append(&"")
	var versioni: Dictionary = d.get("versioni", {})
	for v: String in versioni:
		if not ((versioni[v] as Dictionary).get("torrette", []) as Array).is_empty():
			fuori.append(StringName(v))
	return fuori


func _aereo(id: String, versione: StringName) -> Aereo:
	var a: Aereo = Aereo.new()
	a.tipo = StringName(id)
	a.versione = versione
	a.metti(Vector3(100.0, 900.0, -200.0), Vector3(60.0, 0.0, -60.0), 85.0)
	a.assetto = Quaternion.from_euler(Vector3(0.05, -0.8, 0.35))      # in virata: la mira è nel mondo, i modelli no
	a.danni = Danni.prepara(a, _sagome, _armi)
	return a


func _vista(a: Aereo) -> VistaAereo:
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	v.disegna(1.0, 0.016)
	return v


func _ferma(v: VistaAereo) -> void:
	for i: int in 3:
		v.disegna(1.0, 1.0)


## la bocca delle canne (il loro punto più lontano dal perno), nell'aereo
func _bocca(v: VistaAereo, canne: MeshInstance3D) -> Vector3:
	var lontano: Vector3 = Vector3.ZERO
	for p: Vector3 in canne.mesh.get_faces():
		if p.length_squared() > lontano.length_squared():
			lontano = p
	return v.global_transform.affine_inverse() * canne.global_transform * lontano


func prova_ogni_postazione_ha_le_sue_canne() -> void:
	var contate: int = 0
	for id: String in DirAccess.get_directories_at(CARTELLA):
		var mobili: Array = SchedaMezzo.di(StringName(id)).grezza.get("torrette_mobili", [])
		for versione: StringName in _versioni(id):
			for t: Armi.Torretta in _armi.armamento(StringName(id), versione).torrette:
				verifica(t.nome in mobili, "%s %s: «%s» non ha canne che girano nel modello (strumenti/modelli/torrette.json)" % [id, versione, t.nome])
				contate += 1
	verifica(contate > 30, "solo %d postazioni trovate" % contate)


func prova_le_canne_vanno_dove_si_spara() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		for versione: StringName in _versioni(id):
			var a: Aereo = _aereo(id, versione)
			var v: VistaAereo = _vista(a)
			var armamento: Armi.Armamento = (a.danni as Danni).armamento
			var mobili: Array = v.scheda.grezza.get("torrette_mobili", [])
			for t: Armi.Torretta in armamento.torrette:
				var n: int = mobili.find(t.nome) + 1
				var canne: MeshInstance3D = v.find_child("Canne_%d" % n, true, false) as MeshInstance3D
				verifica(canne != null, "%s: manca Canne_%d" % [id, n])
				if canne == null:
					continue
				var riposo: Vector3 = _bocca(v, canne)
				# verso il bordo del suo settore, da un lato
				var lato: Vector3 = t.asse.cross(Vector3.UP if absf(t.asse.y) < 0.9 else Vector3.RIGHT).normalized()
				var ora: Vector3 = a.assetto.inverse() * (-canne.global_basis.z.normalized())
				var voluto: Vector3 = (t.asse + lato * 0.6 + Vector3.UP * 0.15 * signf(t.asse.y + 0.01)).normalized()
				var altro: Vector3 = (t.asse - lato * 0.6 + Vector3.UP * 0.15 * signf(t.asse.y + 0.01)).normalized()
				if altro.angle_to(ora) > voluto.angle_to(ora):
					voluto = altro
				voluto.y = clampf(voluto.y, -0.9, 0.9)
				voluto = voluto.normalized()
				t.verso = a.assetto * voluto
				_ferma(v)
				var punta: Vector3 = -canne.global_basis.z.normalized()
				verifica(punta.angle_to(t.verso) < 0.02, "%s «%s»: le canne puntano a %.1f° dal bersaglio" % [id, t.nome, rad_to_deg(punta.angle_to(t.verso))])
				verifica(_bocca(v, canne).distance_to(riposo) > 0.15, "%s «%s»: le canne non si muovono" % [id, t.nome])
				var occhio: Vector3 = v.occhio_alle_canne(t.nome, t.verso)
				var perno: Vector3 = canne.global_position
				verifica(occhio.is_finite() and occhio.distance_to(perno) < 1.2, "%s «%s»: chi ci sta non guarda da dietro le canne" % [id, t.nome])
				t.verso = Vector3.ZERO
				_ferma(v)
				verifica(_bocca(v, canne).distance_to(riposo) < 0.03, "%s «%s»: senza bersaglio non tornano a riposo" % [id, t.nome])
			v.queue_free()


## i mitraglieri che sparano da soli dicono dove stanno puntando
func prova_chi_spara_da_solo_dice_dove() -> void:
	var a: Aereo = _aereo("b25", &"")
	a.id = 1
	a.squadra = Mezzo.USA
	var z: Aereo = _aereo("a6m", &"")
	z.id = 2
	z.squadra = Mezzo.GIAPPONE
	var armamento: Armi.Armamento = (a.danni as Danni).armamento
	var t: Armi.Torretta = armamento.torrette[0]
	z.pos = a.pos + a.assetto * t.asse * 200.0
	var bal: Balistica = Balistica.new(_armi)
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(7)
	var aerei: Array[Aereo] = [a, z]
	for i: int in 200:
		_armi.difesa(a, aerei, bal, eventi, Partita.DT, caso)
	verifica(t.verso != Vector3.ZERO and t.verso.angle_to((z.pos - a.pos).normalized()) < 0.2, "la torretta non dice che sta puntando il nemico")
	z.vivo = false
	for i: int in 200:
		_armi.difesa(a, aerei, bal, eventi, Partita.DT, caso)
	uguale(t.verso, Vector3.ZERO, "senza nemici le canne tornano a riposo")
