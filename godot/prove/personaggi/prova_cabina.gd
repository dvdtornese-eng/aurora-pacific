extends Prova
## Il pilota in cabina: peso, ossa, mani sui comandi, testa che guarda dove serve, uguale a 30 e a 120 fotogrammi.

const OSSA: Array[StringName] = [&"Bacino", &"Colonna", &"Petto", &"Collo", &"Testa", &"BraccioDx", &"AvambraccioDx", &"ManoDx", &"BraccioSx", &"AvambraccioSx", &"ManoSx"]
const SQUADRE: Array[int] = [Mezzo.USA, Mezzo.GIAPPONE]


func prova_peso_e_ossa() -> void:
	for squadra: int in SQUADRE:
		var p: PilotaInCabina = _pilota(squadra)
		var ossa: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
		for o: StringName in OSSA:
			verifica(ossa.find_bone(o) >= 0, "squadra %d: manca l'osso %s" % [squadra, o])
			verifica(ossa.get_bone_global_rest(ossa.find_bone(o)).basis.is_equal_approx(Basis.IDENTITY), "squadra %d: l'osso %s non è dritto, rifare con cabina.py" % [squadra, o])
		var maglia: Mesh = (p.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
		uguale(maglia.get_surface_count(), 1, "un materiale solo")
		var triangoli: int = (maglia as ArrayMesh).surface_get_array_index_len(0) / 3
		verifica(triangoli <= 4300, "squadra %d: %d triangoli, tetto 4300" % [squadra, triangoli])
		var mt: BaseMaterial3D = maglia.surface_get_material(0) as BaseMaterial3D
		var memoria: int = 0
		for t: Texture2D in [mt.albedo_texture, mt.normal_texture] as Array[Texture2D]:
			memoria += t.get_image().get_data_size()
			verifica(t.get_image().is_compressed(), "texture non compressa per la scheda grafica: " + t.resource_path)
		nota("squadra %d: %d triangoli, texture %.1f MB in memoria" % [squadra, triangoli, memoria / 1048576.0])
		p.queue_free()


## i segni sono quelli di ComandiVolo: rollio + = ala destra giù, beccheggio + = si tira
func prova_mani_sui_comandi() -> void:
	for squadra: int in SQUADRE:
		var riposo: Dictionary[StringName, Vector3] = _dopo(squadra, 0.0, 0.0, 0.6)
		var destra: Dictionary[StringName, Vector3] = _dopo(squadra, 1.0, 0.0, 0.6)
		var tira: Dictionary[StringName, Vector3] = _dopo(squadra, 0.0, 1.0, 0.6)
		var gas: Dictionary[StringName, Vector3] = _dopo(squadra, 0.0, 0.0, 1.0)
		var chi: String = "squadra %d: " % squadra
		vicino((destra[&"ManoDx"] - riposo[&"ManoDx"]).x, 0.06, 0.004, chi + "stick a destra, la mano destra va a destra")
		vicino((tira[&"ManoDx"] - riposo[&"ManoDx"]).z, 0.05, 0.004, chi + "si tira, la mano destra viene indietro")
		vicino((gas[&"ManoSx"] - riposo[&"ManoSx"]).z, -0.04, 0.004, chi + "tutta manetta, la mano sinistra va avanti")
		vicino(destra[&"ManoSx"].distance_to(riposo[&"ManoSx"]), 0.0, 0.004, chi + "lo stick non muove la mano della manetta")
		for posa: Dictionary in [riposo, destra, tira, gas] as Array[Dictionary]:
			for l: String in ["Dx", "Sx"]:
				for tratto: Array in [["Braccio", "Avambraccio"], ["Avambraccio", "Mano"]]:
					var a: StringName = StringName((tratto[0] as String) + l)
					var b: StringName = StringName((tratto[1] as String) + l)
					vicino((posa[a] as Vector3).distance_to(posa[b] as Vector3), riposo[a].distance_to(riposo[b]), 0.001, "%s%s: il braccio si allunga" % [chi, a])


func prova_mani_ferme() -> void:
	var a: Aereo = _aereo(Mezzo.USA)
	var p: PilotaInCabina = _pilota(Mezzo.USA)
	p.mani_ferme = true
	_vola(p, a, 60)
	var prima: Vector3 = p.posto(&"ManoDx")
	var prima_sx: Vector3 = p.posto(&"ManoSx")
	a.comandi.rollio = -1.0
	a.comandi.beccheggio = 1.0
	a.comandi.manetta = 1.0
	_vola(p, a, 60)
	vicino(p.posto(&"ManoDx").distance_to(prima), 0.0, 0.001, "mani ferme: la destra non segue lo stick")
	vicino(p.posto(&"ManoSx").distance_to(prima_sx), 0.0, 0.001, "mani ferme: la sinistra non segue la manetta")
	p.queue_free()


func prova_dove_guarda() -> void:
	var a: Aereo = _aereo(Mezzo.USA)
	a.metti(Vector3(4000.0, 2500.0, -9000.0), Vector3(1.0, 0.0, 0.0), 120.0)      # verso est: destra è il sud, +z
	var p: PilotaInCabina = _pilota(Mezzo.USA)
	for caso: Array in [["davanti", Vector3(500.0, 0.0, 0.0), 0.0], ["a destra", Vector3(0.0, 0.0, 500.0), -90.0], ["a sinistra", Vector3(0.0, 0.0, -500.0), 90.0]]:
		p.bersaglio = a.pos + (caso[1] as Vector3)
		_vola(p, a, 90)
		vicino(rad_to_deg(_giro_testa(p)), caso[2] as float, 8.0, "un nemico %s: la testa si gira lì" % caso[0])
	p.bersaglio = a.pos + Vector3(-500.0, 40.0, 5.0)
	_vola(p, a, 120)
	var dietro: float = rad_to_deg(absf(_giro_testa(p)))
	verifica(dietro > 100.0 and dietro < 140.0, "un nemico alle spalle: guarda sopra la spalla senza torcersi il collo (%.0f°)" % dietro)
	p.bersaglio = Vector3.INF
	a.comandi.rollio = 1.0
	var somma: float = 0.0
	for i: int in 600:
		_vola(p, a, 1)
		somma += _giro_testa(p)
	verifica(somma < 0.0, "da solo, virando a destra, guarda in media a destra")
	p.queue_free()


## stessa posa dopo due secondi, che lo schermo vada a 30 o a 120
func prova_uguale_a_ogni_ritmo() -> void:
	var pose: Array[Vector3] = []
	for ritmo: int in [30, 120]:
		var a: Aereo = _aereo(Mezzo.USA)
		a.comandi.rollio = 0.7
		a.comandi.beccheggio = 0.5
		a.carico = 4.0
		var p: PilotaInCabina = _pilota(Mezzo.USA)
		for i: int in ritmo * 2:
			p.segui(a, 1.0 / ritmo)
		pose.append(p.posto(&"ManoDx"))
		pose.append(p.posto(&"Testa"))
		p.queue_free()
	vicino(pose[0].distance_to(pose[2]), 0.0, 0.003, "la mano a 30 e a 120 fotogrammi")
	vicino(pose[1].distance_to(pose[3]), 0.0, 0.006, "la testa a 30 e a 120 fotogrammi")


func prova_perso_e_soggettiva() -> void:
	var a: Aereo = _aereo(Mezzo.GIAPPONE)
	var p: PilotaInCabina = _pilota(Mezzo.GIAPPONE)
	_vola(p, a, 60)
	var in_piedi: float = p.posto(&"Testa").y
	var ossa: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	p.in_soggettiva = true
	_vola(p, a, 1)
	verifica(ossa.get_bone_pose_scale(ossa.find_bone(&"Testa")).x < 0.01, "dalla cabina la sua testa non si vede")
	p.in_soggettiva = false
	a.menomazioni.pilota = 0.0
	_vola(p, a, 120)
	verifica(p.posto(&"Testa").y < in_piedi - 0.02, "chi ha perso i sensi si accascia (%.3f m)" % (in_piedi - p.posto(&"Testa").y))
	p.queue_free()


## venti piloti vicini insieme devono restare una spesa piccola anche su un telefono (qui, senza scheda grafica, si misura solo il calcolo)
func prova_quanto_costa() -> void:
	const PILOTI: int = 20
	const GIRI: int = 100
	var a: Aereo = _aereo(Mezzo.USA)
	a.comandi.rollio = 0.6
	var tutti: Array[PilotaInCabina] = []
	for i: int in PILOTI:
		tutti.append(_pilota(Mezzo.USA))
	var da: int = Time.get_ticks_usec()
	for g: int in GIRI:
		for p: PilotaInCabina in tutti:
			p.segui(a, 1.0 / 60.0)
	var ms: float = (Time.get_ticks_usec() - da) / 1000.0 / GIRI
	nota("%d piloti: %.2f ms a fotogramma" % [PILOTI, ms])
	verifica(ms < 4.0, "%d piloti costano %.2f ms a fotogramma, tetto 4" % [PILOTI, ms])
	for p: PilotaInCabina in tutti:
		p.queue_free()


func _aereo(squadra: int) -> Aereo:
	var a: Aereo = Aereo.new()
	a.squadra = squadra
	a.id = 7
	a.comandi.manetta = 0.6
	return a


func _pilota(squadra: int) -> PilotaInCabina:
	var p: PilotaInCabina = PilotaInCabina.per_squadra(squadra)
	radice.add_child(p)
	return p


func _vola(p: PilotaInCabina, a: Aereo, passi: int) -> void:
	for i: int in passi:
		p.segui(a, 1.0 / 60.0)


## dove stanno le ossa dopo un secondo e mezzo con questi comandi
func _dopo(squadra: int, rollio: float, beccheggio: float, manetta: float) -> Dictionary[StringName, Vector3]:
	var a: Aereo = _aereo(squadra)
	a.comandi.rollio = rollio
	a.comandi.beccheggio = beccheggio
	a.comandi.manetta = manetta
	var p: PilotaInCabina = _pilota(squadra)
	_vola(p, a, 90)
	var dove: Dictionary[StringName, Vector3] = {}
	for o: StringName in OSSA:
		dove[o] = p.posto(o)
	p.queue_free()
	return dove


## di quanto è girata la testa rispetto all'aereo, + = a sinistra
func _giro_testa(p: PilotaInCabina) -> float:
	var ossa: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var naso: Vector3 = ossa.get_bone_global_pose(ossa.find_bone(&"Testa")).basis.orthonormalized() * Vector3.FORWARD
	return atan2(-naso.x, -naso.z)


## in ogni aereo che c'è, comunque si giri, la testa resta sotto il vetro e fuori dallo schienale: dal centro della testa a ogni punto
## del casco niente in mezzo. Nel poggiatesta imbottito può affondare di un paio di centimetri, nel vetro no.
func prova_testa_sotto_il_vetro() -> void:
	var pose: Dictionary[String, Array] = {   # rollio, beccheggio, g, dove guarda negli assi dell'aereo (0 = da solo)
		"fermo": [0.0, 0.0, 1.0, Vector3.ZERO], "vira a destra": [1.0, 1.0, 6.0, Vector3.ZERO], "vira a sinistra": [-1.0, 1.0, 6.0, Vector3.ZERO],
		"spinge": [0.0, -1.0, -1.0, Vector3.ZERO], "dietro a destra": [0.0, 0.0, 1.0, Vector3(40, 15, 60)],
		"dietro a sinistra": [0.0, 0.0, 1.0, Vector3(-40, 15, 60)], "in alto": [0.0, 0.0, 1.0, Vector3(0, 60, -20)],
	}
	for id: String in DirAccess.get_directories_at("res://mezzi/aerei/"):
		var scheda: SchedaMezzo = SchedaMezzo.di(StringName(id))
		if scheda == null or not scheda.punti.has(&"occhi"):
			continue
		var aereo: Node3D = (load(scheda.scena) as PackedScene).instantiate() as Node3D
		radice.add_child(aereo)
		var peggio: Vector2 = Vector2.ZERO
		var gusci: Array[MeshInstance3D] = []
		for n: Node in aereo.get_node(^"Vicino").find_children("*", "MeshInstance3D", true, false):
			if not String(n.name).begins_with("Elica"):
				gusci.append(n as MeshInstance3D)
		for squadra: int in SQUADRE:
			var p: PilotaInCabina = PilotaInCabina.per_squadra(squadra)
			radice.add_child(p)
			p.siedi(scheda.punto(&"occhi"))
			for nome: String in pose:
				var a: Aereo = _aereo(squadra)
				a.comandi.rollio = pose[nome][0]
				a.comandi.beccheggio = pose[nome][1]
				a.carico = pose[nome][2]
				p.bersaglio = a.pos + a.assetto * (pose[nome][3] as Vector3) if pose[nome][3] != Vector3.ZERO else Vector3.INF
				_vola(p, a, 90)
				var affonda: Vector2 = _affonda(p, gusci)
				var dove: String = "%s, squadra %d, %s: la testa " % [id, squadra, nome]
				verifica(affonda.x <= 0.0, dove + "esce dal vetro di %.1f cm: abbassare «occhi» nella scheda" % (affonda.x * 100.0))
				verifica(affonda.y <= 0.025, dove + "entra nello schienale o nella lamiera di %.1f cm: spostare «occhi» nella scheda" % (affonda.y * 100.0))
				peggio = peggio.max(affonda)
			p.queue_free()
		nota("%s: la testa affonda al massimo di %.1f cm nel poggiatesta e di %.1f nel vetro" % [id, peggio.y * 100.0, peggio.x * 100.0])
		aereo.queue_free()


## di quanti metri la testa passa il vetro (x) e il resto dell'aereo (y)
func _affonda(p: PilotaInCabina, gusci: Array[MeshInstance3D]) -> Vector2:
	var ossa: Skeleton3D = p.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	var maglia: MeshInstance3D = ossa.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var dati: Array = maglia.mesh.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var chi: PackedInt32Array = dati[Mesh.ARRAY_BONES]
	var quanto: PackedFloat32Array = dati[Mesh.ARRAY_WEIGHTS]
	var per_punto: int = chi.size() / punti.size()
	var testa: int = ossa.find_bone(&"Testa")
	var posa: Transform3D = ossa.global_transform * ossa.get_bone_global_pose(testa)
	var somma: Vector3 = Vector3.ZERO
	var casco: PackedVector3Array = []
	for i: int in punti.size():
		for k: int in per_punto:
			var osso: int = maglia.skin.get_bind_bone(chi[i * per_punto + k])
			if osso < 0:
				osso = ossa.find_bone(maglia.skin.get_bind_name(chi[i * per_punto + k]))
			if osso == testa and quanto[i * per_punto + k] > 0.8:
				casco.append(posa * (maglia.skin.get_bind_pose(chi[i * per_punto + k]) * punti[i]))
				somma += casco[-1]
				break
	verifica(casco.size() > 200, "la testa ha %d punti" % casco.size())
	var centro: Vector3 = somma / casco.size()
	var quanto_fuori: Vector2 = Vector2.ZERO
	for g: MeshInstance3D in gusci:
		var inverso: Transform3D = g.global_transform.affine_inverse()
		for i: int in g.mesh.get_surface_count():
			var materiale: Material = g.mesh.surface_get_material(i)
			var asse: int = Vector2.AXIS_X if materiale != null and materiale.resource_name == "vetro" else Vector2.AXIS_Y
			var solo_questa: ArrayMesh = ArrayMesh.new()
			solo_questa.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, g.mesh.surface_get_arrays(i))
			var rete: TriangleMesh = solo_questa.generate_triangle_mesh()
			for v: Vector3 in casco:
				var urto: Dictionary = rete.intersect_segment(inverso * centro, inverso * v)
				if not urto.is_empty():
					quanto_fuori[asse] = maxf(quanto_fuori[asse], (g.global_transform * (urto["position"] as Vector3)).distance_to(v))
	return quanto_fuori
