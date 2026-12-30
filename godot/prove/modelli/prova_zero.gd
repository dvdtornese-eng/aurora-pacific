extends Prova
## Lo Zero da vicino (29/12): al sole il grigio oliva usciva quasi bianco, i dischi rosa e le pale parevano di plastica.
## Si legge la pelle cotta nei punti dove stanno i triangoli del modello, con le stesse coordinate che usa il gioco.

const CARTELLA: String = "res://mezzi/aerei/a6m/"


static func _immagine(nome: String) -> Image:
	var im: Image = Image.new()
	im.load_webp_from_buffer(FileAccess.get_file_as_bytes(CARTELLA + nome))
	return im


## il colore dell'immagine al centro di ogni triangolo di «maglie» che passa da «quali» (punto nell'aereo, faccia in fuori)
static func _punti(maglie: Array[Node], im: Image, quali: Callable) -> Array[Color]:
	var presi: Array[Color] = []
	for n: MeshInstance3D in maglie:
		for s: int in n.mesh.get_surface_count():
			var a: Array = n.mesh.surface_get_arrays(s)
			if a[Mesh.ARRAY_TEX_UV] == null:
				continue
			var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i: int in range(0, idx.size(), 3):
				var dove: Vector3 = n.position + (p[idx[i]] + p[idx[i + 1]] + p[idx[i + 2]]) / 3.0
				var fuori: Vector3 = (p[idx[i + 2]] - p[idx[i]]).cross(p[idx[i + 1]] - p[idx[i]]).normalized()
				if quali.call(dove, fuori):
					var t: Vector2 = (uv[idx[i]] + uv[idx[i + 1]] + uv[idx[i + 2]]) / 3.0
					presi.append(im.get_pixel(clampi(int(t.x * im.get_width()), 0, im.get_width() - 1), clampi(int(t.y * im.get_height()), 0, im.get_height() - 1)))
	return presi


static func _mezzo(valori: Array[float]) -> float:
	valori.sort()
	return valori[valori.size() / 2] if not valori.is_empty() else -1.0


func prova_vernice_e_pale() -> void:
	var m: Node = (load(CARTELLA + "a6m.glb") as PackedScene).instantiate()
	var colore: Image = _immagine("a6m_colore.webp")
	var ali: Array[Color] = _punti(m.find_children("Corpo*", "MeshInstance3D", true, false), colore,
		func(d: Vector3, f: Vector3) -> bool: return absf(d.x) > 1.0 and d.z < 2.0 and f.y > 0.8)
	var luci: Array[float] = []
	var rossi: Array[float] = []
	var oliva: int = 0
	for c: Color in ali:
		if c.r > c.g * 2.0:
			rossi.append(c.r)
		else:
			luci.append(c.get_luminance())
			oliva += 1 if c.g >= c.r - 0.01 and c.g > c.b else 0
	verifica(luci.size() > 500 and rossi.size() > 50, "A6M: %d punti di grigio e %d di rosso sul dorso delle ali" % [luci.size(), rossi.size()])
	var luce: float = _mezzo(luci)
	verifica(luce > 0.38 and luce < 0.52, "A6M: il grigio delle ali ha luce %.2f, al sole pare bianco o nero" % luce)
	verifica(oliva > luci.size() * 0.8, "A6M: il grigio non è oliva (%d punti su %d)" % [oliva, luci.size()])
	var rosso: float = _mezzo(rossi)
	verifica(rosso < 0.6, "A6M: i dischi sono rosa (rosso %.2f)" % rosso)
	var pale: Array[Color] = _punti(m.find_children("Elica*", "MeshInstance3D", true, false), _immagine("a6m_orm.webp"),
		func(d: Vector3, _f: Vector3) -> bool: return Vector2(d.x, d.y - 0.17).length() > 0.8 and Vector2(d.x, d.y - 0.17).length() < 1.3)
	var metallo: Array[float] = []
	for c: Color in pale:
		metallo.append(c.b)
	verifica(pale.size() > 20 and _mezzo(metallo) > 0.3, "A6M: le pale sono di metallo (%.2f su %d punti)" % [_mezzo(metallo), pale.size()])
	# i cilindri si vedono solo dalla bocca del cofano: il passo che toglie la pelle nascosta se li portava via
	var cilindri: int = 0
	for c: Color in _punti(m.find_children("Corpo*", "MeshInstance3D", true, false), colore,
			func(d: Vector3, _f: Vector3) -> bool: return d.z > -2.1 and d.z < -1.6 and Vector2(d.x, d.y - 0.17).length() < 0.5):
		cilindri += 1 if c.get_luminance() > 0.31 else 0
	verifica(cilindri > 1200, "A6M: dentro il cofano manca il motore (%d triangoli chiari)" % cilindri)
	m.free()
