extends SceneTree
## Dove stanno le scritte di chi gioca su ogni aereo: scrive mezzi/viste/posti_scritte.json guardando la fiancata del modello.
## Si rifà quando cambia un modello o arriva un aereo nuovo:
##   godot --headless --path . -s res://strumenti/interfaccia/posti_scritte.gd

const AEREI: String = "res://mezzi/aerei"
const USCITA: String = "res://mezzi/viste/posti_scritte.json"
const LARGHEZZA_MASSIMA: float = 1.9   ## m: oltre |x| sono ali e gondole, non fiancata
## dove al posto di sempre c'è il cerchio dell'insegna: il numero sta più avanti (z in metri, guardato in foto)
const NUMERO_DAVANTI: Dictionary = {"p40": 2.64, "b5n": 2.64, "b6n": 3.12, "d3a": 2.14, "d4y": 2.72}


func _init() -> void:
	var tutti: Dictionary = {}
	for id: String in DirAccess.get_directories_at(AEREI):
		var p: Variant = _posto(id)
		if p != null:
			tutti[id] = p
		else:
			printerr("senza posto per le scritte: ", id)
	var f: FileAccess = FileAccess.open(USCITA, FileAccess.WRITE)
	f.store_string(JSON.stringify(tutti, "  ") + "\n")
	f.close()
	print("scritti i posti di ", tutti.size(), " aerei")
	quit()


func _posto(id: String) -> Variant:
	var scheda: Variant = JSON.parse_string(FileAccess.get_file_as_string("%s/%s/scheda.json" % [AEREI, id]))
	if typeof(scheda) != TYPE_DICTIONARY or not (scheda["punti"].has("occhi") or scheda["punti"].has("muso")):
		return null
	var scena: Node3D = (load("%s/%s/%s.tscn" % [AEREI, id, id]) as PackedScene).instantiate() as Node3D
	var tri: Array = _triangoli(scena)
	scena.free()
	var occhi: Vector3
	if scheda["punti"].has("occhi"):
		var o: Array = scheda["punti"]["occhi"][0]
		occhi = Vector3(o[0], o[1], o[2])
	else:
		# i grandi senza cabina modellata: l'abitacolo sta poco sotto e dietro il punto del muso
		var m: Array = scheda["punti"]["muso"][0]
		occhi = Vector3(0.0, m[1] - 0.65, m[2] - 0.2)
	var scala: float = clampf(scheda["misure"][0] / 13.0, 1.0, 1.7)   # sui grandi si scrive più grande
	var coda: float = scheda["punti"]["coda"][0][2] if scheda["punti"].has("coda") else occhi.z + scheda["misure"][2] * 0.6
	var z_pilota: float = occhi.z + 0.15
	var p: Dictionary = _fiancata(tri, z_pilota, occhi.y)
	if p.is_empty():
		return null
	var z_nome: float = occhi.z - 1.6
	var n: Dictionary = _fiancata(tri, z_nome, occhi.y)
	while n.is_empty() and z_nome < occhi.z - 0.3:
		z_nome += 0.2
		n = _fiancata(tri, z_nome, occhi.y)
	if n.is_empty():
		n = p
	# i cerchi delle insegne stanno a un terzo della coda: il numero va più dietro, la fascia più dietro ancora
	var z_num: float = lerpf(occhi.z, coda, 0.52)
	var u: Dictionary = _fiancata(tri, z_num, occhi.y)
	var z_emb: float = minf(occhi.z + 1.1, z_num - 0.6)
	var e: Dictionary = _fiancata(tri, z_emb, occhi.y)
	var z_fascia: float = lerpf(occhi.z, coda, 0.66)
	var f: Dictionary = _fiancata(tri, z_fascia, occhi.y)
	# senza fusoliera dietro (bitrave): il numero va sul muso e la fascia di coda non c'è
	if u.is_empty():
		z_num = z_nome - 1.0
		u = _fiancata(tri, z_num, occhi.y)
	if e.is_empty() or u.is_empty():
		return null
	if NUMERO_DAVANTI.has(id):
		z_num = NUMERO_DAVANTI[id]
		u = _fiancata(tri, z_num, occhi.y)
	var h_p: float = minf(0.17 * scala, maxf(0.11, 0.2 * p["alta"]))
	# subito sotto il bordo dell'abitacolo: più in basso lo nasconde l'ala
	var y_p: float = clampf(p["cima"] - h_p * 0.8, occhi.y - 0.6, occhi.y - 0.2)
	var h_n: float = minf(0.24 * scala, maxf(0.11, 0.22 * n["alta"]))
	var y_n: float = maxf(n["mezzo"], n["cima"] - h_n * 1.1)
	var elementi: Dictionary = {
		"pilota": [z_pilota, y_p, h_p],
		"bandierine": [z_pilota, y_p - h_p - 0.06, minf(0.1, h_p * 0.65)],
		"nome": [z_nome, y_n, h_n],
		"dedica": [z_nome, y_n - h_n, h_n * 0.6],
		"emblema": [z_emb, e["cima"] - 0.3 * e["alta"], minf(0.4 * scala, 0.4 * e["alta"])],
		"numero": [z_num, u["mezzo"], minf(0.6 * scala, 0.55 * u["alta"])],
	}
	var riquadro: Array = [INF, INF, -INF, -INF]
	for k: String in elementi:
		var q: Array = elementi[k]
		var mezza: float = q[2] * (4.5 if k != "emblema" and k != "numero" else 1.2)
		riquadro = [minf(riquadro[0], q[0] - mezza), minf(riquadro[1], q[1] - q[2] * 1.6), maxf(riquadro[2], q[0] + mezza), maxf(riquadro[3], q[1] + q[2] * 1.6)]
	var largo: float = maxf(p["mezza"], maxf(n["mezza"], maxf(u["mezza"], e["mezza"]))) + 0.08
	var r: Dictionary = {"riquadro": riquadro, "largo": largo, "elementi": elementi,
		"fascia": [z_fascia, z_fascia + 0.4, f["basso"] - 0.03, f["cima"] + 0.03, f["mezza"] + 0.05] if not f.is_empty() else [0.0, 0.0, 0.0, 0.0, 0.0]}
	return _arrotonda(r)


func _arrotonda(v: Variant) -> Variant:
	if v is float:
		return snappedf(v, 0.001)
	if v is Array:
		return v.map(_arrotonda)
	if v is Dictionary:
		var r: Dictionary = {}
		for k: Variant in v:
			r[k] = _arrotonda(v[k])
		return r
	return v


## la fiancata destra a quella z: {basso, cima, mezzo, alta, mezza}, il tratto continuo più alto vicino all'abitacolo
func _fiancata(tri: Array, z: float, y_occhi: float) -> Dictionary:
	var vicini: Array = tri.filter(func(t: Array) -> bool: return t[0] <= z and t[1] >= z)
	var tratti: Array = []
	var y: float = y_occhi - 3.0
	while y <= y_occhi + 0.6:
		var x: float = _tocco(vicini, y, z)
		if x > 0.12:
			if tratti.is_empty() or y - tratti[-1][1] > 0.13:
				tratti.append([y, y, x])
			else:
				tratti[-1][1] = y
				tratti[-1][2] = maxf(tratti[-1][2], x)
		y += 0.04
	var scelto: Array = []
	for t: Array in tratti:
		var dentro: float = minf(t[1], y_occhi - 0.05) - maxf(t[0], y_occhi - 2.2)
		if dentro > 0.0 and t[1] - t[0] >= 0.12 and (scelto.is_empty() or t[1] - t[0] > scelto[1] - scelto[0]):
			scelto = t
	if scelto.is_empty():
		return {}
	return {"basso": scelto[0], "cima": scelto[1], "mezzo": (scelto[0] + scelto[1]) * 0.5, "alta": scelto[1] - scelto[0], "mezza": scelto[2]}


## il punto più esterno della fiancata destra lungo la riga (y, z); -1 se non c'è
func _tocco(tri: Array, y: float, z: float) -> float:
	var meglio: float = -1.0
	for t: Array in tri:
		var a: Vector3 = t[2]
		var b: Vector3 = t[3]
		var c: Vector3 = t[4]
		var d: float = (b.z - c.z) * (a.y - c.y) + (c.y - b.y) * (a.z - c.z)
		if absf(d) < 1e-9:
			continue
		var l1: float = ((b.z - c.z) * (y - c.y) + (c.y - b.y) * (z - c.z)) / d
		var l2: float = ((c.z - a.z) * (y - c.y) + (a.y - c.y) * (z - c.z)) / d
		var l3: float = 1.0 - l1 - l2
		if l1 < 0.0 or l2 < 0.0 or l3 < 0.0:
			continue
		var x: float = l1 * a.x + l2 * b.x + l3 * c.x
		if x > meglio and x <= LARGHEZZA_MASSIMA:
			meglio = x
	return meglio


## i triangoli del modello da vicino, nello spazio del mezzo, rivolti di fianco: [z minima, z massima, a, b, c]
func _triangoli(scena: Node3D) -> Array:
	var r: Array = []
	for n: Node in scena.get_node(^"Vicino").find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		var nome: String = String(m.name)
		if nome.begins_with("Elica") or nome.begins_with("Carrello") or nome.begins_with("Portello"):
			continue
		var t: Transform3D = m.transform
		var p: Node = m.get_parent()
		while p != scena and p is Node3D:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		for s: int in m.mesh.get_surface_count():
			var mat: Material = m.mesh.surface_get_material(s)
			if mat != null and mat.resource_name in ["vetro", "cruscotto"]:
				continue
			var arr: Array = m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nor: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var ind: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for i: int in range(0, ind.size(), 3):
				var verso: Vector3 = t.basis * (nor[ind[i]] + nor[ind[i + 1]] + nor[ind[i + 2]])
				if verso.x <= 0.4 * verso.length():
					continue
				var a: Vector3 = t * v[ind[i]]
				var b: Vector3 = t * v[ind[i + 1]]
				var c: Vector3 = t * v[ind[i + 2]]
				r.append([minf(a.z, minf(b.z, c.z)), maxf(a.z, maxf(b.z, c.z)), a, b, c])
	return r
