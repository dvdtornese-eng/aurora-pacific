extends Prova
## Ogni edificio in mezzi/edifici/ e ogni cannone o veicolo in mezzi/terra/: scheda, misure, tetti di triangoli, posto a terra, texture, rovina.

## [vicino e rovina, lontano]: i tetti del telefono, perché di modello vicino ce n'è uno solo per tutti i dispositivi
const TETTI: Dictionary = {&"edificio": [12000, 800], &"terra": [10000, 600]}
## una nave ormeggiata che si colpisce come un edificio (`nave_ferma` nella scheda): i tetti sono quelli di una nave, e lo zero è l'acqua
const TETTI_NAVE: Array = [50000, 6000]


func _tutti() -> Array[SchedaMezzo]:
	var tutti: Array[SchedaMezzo] = []
	for cat: StringName in TETTI:
		var cartella: String = SchedaMezzo.CARTELLE[cat]
		if not DirAccess.dir_exists_absolute(cartella):
			continue
		for d: String in DirAccess.get_directories_at(cartella):
			if FileAccess.file_exists(cartella + d + "/scheda.json"):
				tutti.append(SchedaMezzo.di(StringName(d), cat))
	return tutti


static func _tetti(s: SchedaMezzo) -> Array:
	return TETTI_NAVE if s.grezza.get("nave_ferma", false) else TETTI[s.categoria]


func _monta(s: SchedaMezzo) -> Node3D:
	var n: Node3D = (load(s.scena) as PackedScene).instantiate() as Node3D
	radice.add_child(n)
	return n


static func _maglie(n: Node) -> Array[MeshInstance3D]:
	var m: Array[MeshInstance3D] = []
	for x: Node in n.find_children("*", "MeshInstance3D", true, false):
		m.append(x as MeshInstance3D)
	if n is MeshInstance3D:
		m.append(n as MeshInstance3D)
	return m


static func _scatola(n: Node3D, senza: Array[StringName] = []) -> AABB:
	var tutta: AABB = AABB()
	for m: MeshInstance3D in _maglie(n):
		if m.name in senza:
			continue
		var b: AABB = m.global_transform * m.get_aabb()
		tutta = b if tutta.size == Vector3.ZERO else tutta.merge(b)
	return tutta


static func _triangoli(n: Node3D) -> int:
	var t: int = 0
	for m: MeshInstance3D in _maglie(n):
		for i: int in m.mesh.get_surface_count():
			t += (m.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	return t


func prova_misure_e_triangoli() -> void:
	verifica(not _tutti().is_empty(), "nessun edificio in mezzi/edifici")
	for s: SchedaMezzo in _tutti():
		var n: Node3D = _monta(s)
		# la scheda misura la bomba senza la calotta: quella col paracadute la porta nello stesso .glb
		var b: AABB = _scatola(n.get_node("Vicino") as Node3D, [&"Cupola", &"Funi"])
		for k: int in 3:
			vicino(b.size[k], s.misure[k], 0.1, "%s: misura %d della scheda" % [s.id, k])
		# poggia a terra: può affondare un po' (una fondazione), mai restare sospeso
		var ferma: bool = s.grezza.get("nave_ferma", false)
		var fondo: Vector2 = Vector2(-10.0, -2.0) if ferma else Vector2(-0.6, 0.05)
		verifica(b.position.y > fondo.x and b.position.y < fondo.y, "%s: lo zero è il suolo, o l'acqua (il punto più basso è a %.2f m)" % [s.id, b.position.y])
		var c: Vector3 = b.get_center()
		verifica(Vector2(c.x, c.z).length() < 0.02 * maxf(b.size.x, b.size.z), "%s: lo zero è al centro della pianta" % s.id)
		var l: AABB = _scatola(n.get_node("Lontano") as Node3D)
		verifica(l.size.distance_to(b.size) < 0.04 * b.size.length(), "%s: la copia lontana ha un'altra misura (%s e %s)" % [s.id, l.size, b.size])
		uguale(_maglie(n.get_node("Lontano")).size(), 1, "%s: la copia lontana è una maglia sola" % s.id)
		var tv: int = _triangoli(n.get_node("Vicino") as Node3D)
		var tl: int = _triangoli(n.get_node("Lontano") as Node3D)
		nota("%s: %d triangoli da vicino, %d da lontano, %.1f x %.1f x %.1f m" % [s.id, tv, tl, b.size.x, b.size.z, b.size.y])
		verifica(tv <= _tetti(s)[0], "%s: %d triangoli da vicino" % [s.id, tv])
		verifica(tl <= _tetti(s)[1], "%s: %d triangoli da lontano" % [s.id, tl])


func prova_rovina() -> void:
	for s: SchedaMezzo in _tutti():
		var n: Node3D = _monta(s)
		if not n.has_node(VistaTerra.ROVINA):
			continue
		var r: Node3D = n.get_node(VistaTerra.ROVINA) as Node3D
		var b: AABB = _scatola(n.get_node("Vicino") as Node3D)
		var q: AABB = _scatola(r)
		verifica(_triangoli(r) <= _tetti(s)[0], "%s: %d triangoli nella rovina" % [s.id, _triangoli(r)])
		uguale(_maglie(r).size(), 1, "%s: la rovina è una maglia sola" % s.id)
		# prende il posto dell'edificio senza saltare: stessa pianta, le macerie arrivano poco più in là
		verifica(b.grow(0.12 * maxf(b.size.x, b.size.z)).encloses(q), "%s: la rovina esce dal suo posto (%s, l'edificio è %s)" % [s.id, q, b])
		verifica(q.size.x > b.size.x * 0.6 and q.size.z > b.size.z * 0.6, "%s: la rovina occupa troppo poco posto" % s.id)
		var fondo: float = -10.0 if s.grezza.get("nave_ferma", false) else -1.5
		verifica(q.position.y > fondo and q.position.y < 0.3, "%s: la rovina poggia a terra (%.2f m)" % [s.id, q.position.y])


## bombe e siluri: piccoli, lunghi verso −z e con lo zero sull'asse, che è dove li appende l'aereo e dove li tiene la simulazione
func prova_ordigni() -> void:
	var cartella: String = SchedaMezzo.CARTELLE[&"ordigno"]
	if not DirAccess.dir_exists_absolute(cartella):
		return
	for d: String in DirAccess.get_directories_at(cartella):
		var s: SchedaMezzo = SchedaMezzo.di(StringName(d), &"ordigno")
		verifica(Ordigno.PESI.has(s.id) or Ordigno.SILURI.has(s.id), "%s: la simulazione non conosce questo ordigno" % s.id)
		var n: Node3D = _monta(s)
		# la scheda misura la bomba senza la calotta: quella col paracadute la porta nello stesso .glb
		var b: AABB = _scatola(n.get_node("Vicino") as Node3D, [&"Cupola", &"Funi"])
		for k: int in 3:
			vicino(b.size[k], s.misure[k], 0.05, "%s: misura %d della scheda" % [s.id, k])
		verifica(b.size.z > b.size.x * 2.0 and b.size.z > b.size.y * 2.0, "%s: è lungo verso −z" % s.id)
		verifica(absf(b.get_center().x) < 0.05 and absf(b.get_center().y) < 0.12, "%s: lo zero è sull'asse (centro %s)" % [s.id, b.get_center()])
		var t: int = _triangoli(n.get_node("Vicino") as Node3D)
		nota("%s: %d triangoli da vicino, %d da lontano, lungo %.2f m" % [s.id, t, _triangoli(n.get_node("Lontano") as Node3D), b.size.z])
		verifica(t <= 1500, "%s: %d triangoli, troppi per un ordigno" % [s.id, t])
		verifica(_triangoli(n.get_node("Lontano") as Node3D) <= 160, "%s: troppi triangoli da lontano" % s.id)


func prova_texture() -> void:
	for s: SchedaMezzo in _tutti():
		var n: Node3D = _monta(s)
		var base: String = s.scena.get_basename()
		var nomi: Dictionary[String, bool] = {}
		for m: MeshInstance3D in _maglie(n):
			for i: int in m.mesh.get_surface_count():
				var mat: Material = m.mesh.surface_get_material(i)
				nomi[mat.resource_name] = true
				for q: String in ["albedo_texture", "normal_texture"]:
					verifica(mat.get(q) == null, "%s: il .glb si porta dentro un'immagine" % s.id)
		for nome: String in nomi:
			var b: String = base + ("" if nome == "vernice" else "_" + nome)
			for mappa: String in (["colore"] if nome == "lontano" else ["colore", "orm", "normali"]):
				verifica(ResourceLoader.exists("%s_%s.webp" % [b, mappa]), "%s: manca %s_%s.webp" % [s.id, b.get_file(), mappa])
				if nome == "vernice":
					verifica(ResourceLoader.exists("%s_%s_telefono.webp" % [b, mappa]), "%s: manca la texture %s per il telefono" % [s.id, mappa])
		var colore: Image = (load(base + "_colore.webp") as Texture2D).get_image()
		if colore.is_compressed():
			colore.decompress()
		colore.resize(64, 64, Image.INTERPOLATE_LANCZOS)
		var luce: float = 0.0
		for y: int in 64:
			for x: int in 64:
				luce += colore.get_pixel(x, y).get_luminance() / 4096.0
		# il primo hangar era uscito nero: lo script aveva preso l'immagine sbagliata dell'originale
		verifica(luce > 0.12, "%s: la vernice è quasi nera (%.2f)" % [s.id, luce])
