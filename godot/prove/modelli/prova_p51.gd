extends Prova
## La pelle del P-51D (30/12): era un grigio tutto uguale con una griglia di righe, come plastica, e sullo sportello della gamba
## restavano le strisce europee. Si guardano i colori dove cadono sul modello.

const CARTELLA: String = "res://mezzi/aerei/p51/"


## per ogni triangolo di un nodo: centro (m, nell'aereo), verso di fuori e chiarezza della texture lì. «locale» e «suo» sono
## centro e verso nel pezzo, per il carrello che sta ruotato sul suo perno
func _punti(nodo: String) -> Array[Dictionary]:
	var pelle: Image = Image.new()
	pelle.load_webp_from_buffer(FileAccess.get_file_as_bytes(CARTELLA + "p51_colore.webp"))
	var m: Node = (load(CARTELLA + "p51.glb") as PackedScene).instantiate()
	var n: MeshInstance3D = m.find_child(nodo, true, false) as MeshInstance3D
	var tutti: Array[Dictionary] = []
	for s: int in n.mesh.get_surface_count():
		var a: Array = n.mesh.surface_get_arrays(s)
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
		var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for i: int in range(0, idx.size(), 3):
			var locale: Vector3 = (p[idx[i]] + p[idx[i + 1]] + p[idx[i + 2]]) / 3.0
			var t: Vector2 = (uv[idx[i]] + uv[idx[i + 1]] + uv[idx[i + 2]]) / 3.0
			var suo: Vector3 = (p[idx[i + 2]] - p[idx[i]]).cross(p[idx[i + 1]] - p[idx[i]]).normalized()
			tutti.append({"dove": n.transform * locale, "locale": locale, "suo": suo, "fuori": (n.transform.basis * suo).normalized(),
				"luce": pelle.get_pixel(clampi(int(t.x * pelle.get_width()), 0, pelle.get_width() - 1), clampi(int(t.y * pelle.get_height()), 0, pelle.get_height() - 1)).get_luminance()})
	m.free()
	return tutti


func _mezzo(v: Array[float]) -> float:
	v.sort()
	return v[v.size() >> 1] if not v.is_empty() else -1.0


func prova_lamiere_di_toni_diversi() -> void:
	# fianco di metallo nudo davanti, lontano da insegne e scritte: una fascia per ogni ordinata
	var fasce: Dictionary[int, Array] = {}
	for q: Dictionary in _punti("Corpo"):
		var d: Vector3 = q["dove"]
		var f: Vector3 = q["fuori"]
		if f.x * signf(d.x) < 0.7 or absf(d.x) < 0.3 or d.y < -0.45 or d.y > -0.15 or d.z < -2.45 or d.z > -0.34:
			continue
		var chiave: int = [-1.9, -1.32, -0.75].filter(func(z: float) -> bool: return d.z > z).size() * 2 + (1 if d.x > 0.0 else 0)
		if not fasce.has(chiave):
			var vuota: Array[float] = []
			fasce[chiave] = vuota
		fasce[chiave].append(q["luce"])
	var toni: Array[float] = []
	for chiave: int in fasce:
		if fasce[chiave].size() >= 8:
			toni.append(_mezzo(fasce[chiave]))
	toni.sort()
	verifica(toni.size() >= 4, "poche lamiere sul fianco: %d" % toni.size())
	if toni.size() >= 4:
		verifica(toni[-1] - toni[0] > 0.04, "il fianco è di un grigio solo: fra le lamiere %.3f" % (toni[-1] - toni[0]))


func prova_alettoni_staccati_dall_ala() -> void:
	var ala: Array[float] = []
	for q: Dictionary in _punti("Corpo"):
		var d: Vector3 = q["dove"]
		if (q["fuori"] as Vector3).y > 0.8 and d.x > 1.2 and d.x < 3.0 and d.z > -0.6 and d.z < 0.6 and d.y < -0.1:
			ala.append(q["luce"])
	var alettone: Array[float] = []
	for q: Dictionary in _punti("Alettone_dx"):
		if (q["fuori"] as Vector3).y > 0.8:
			alettone.append(q["luce"])
	verifica(ala.size() > 50 and alettone.size() > 50, "ala %d, alettone %d triangoli" % [ala.size(), alettone.size()])
	verifica(_mezzo(ala) - _mezzo(alettone) > 0.05, "l'alettone si confonde con l'ala: %.3f contro %.3f" % [_mezzo(alettone), _mezzo(ala)])


func prova_sportello_senza_strisce() -> void:
	for nodo: String in ["Carrello_dx", "Carrello_sx"]:
		var verso: float = 1.0 if nodo.ends_with("dx") else -1.0
		var guardati: int = 0
		var strisce: int = 0
		for q: Dictionary in _punti(nodo):
			var l: Vector3 = q["locale"]
			if (q["suo"] as Vector3).x * verso > 0.8 and l.x * verso > 0.02:
				guardati += 1
				strisce += 1 if (q["luce"] as float) < 0.3 or (q["luce"] as float) > 0.82 else 0
		verifica(guardati > 20 and strisce == 0, "%s: %d facce su %d dello sportello ancora a strisce" % [nodo, strisce, guardati])


## il bordo dell'abitacolo finiva a denti di sega: nel modello cotto ci sono i vertici del bordo raddrizzato
func prova_bordo_dell_abitacolo_senza_scalini() -> void:
	var tutti: Array[Dictionary] = _punti_del_corpo()
	for dove: Vector3 in [Vector3(0.353, 0.121, 1.812), Vector3(0.373, 0.125, 1.813), Vector3(0.193, 0.49, -0.35), Vector3(0.183, 0.473, -0.35)]:
		for lato: float in [1.0, -1.0]:
			var cercato: Vector3 = Vector3(dove.x * lato, dove.y, dove.z)
			verifica(tutti.any(func(v: Dictionary) -> bool: return (v["dove"] as Vector3).distance_to(cercato) < 0.01),
				"p51: manca il bordo raddrizzato in %s" % cercato)


func _punti_del_corpo() -> Array[Dictionary]:
	var m: Node = (load(CARTELLA + "p51.glb") as PackedScene).instantiate()
	var n: MeshInstance3D = m.find_child("Corpo", true, false) as MeshInstance3D
	var tutti: Array[Dictionary] = []
	for s: int in n.mesh.get_surface_count():
		for p: Vector3 in (n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			tutti.append({"dove": n.transform * p})
	m.free()
	return tutti
