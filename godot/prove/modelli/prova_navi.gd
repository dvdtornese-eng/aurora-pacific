extends Prova
## Ogni nave in mezzi/navi/: scheda, tetti di triangoli, parti col perno al posto giusto, ponte piatto alla quota scritta, texture.

const NAVI: String = "res://mezzi/navi/"
const TETTO_VICINO: int = 150000
const TETTO_LONTANO: int = 6000
## luminanza media minima (0-255) della vernice delle navi che danno la veste anche alle sorelle
const VERNICE_MINIMA: Dictionary = {"fletcher": 80.0, "minneapolis": 78.0, "mutsuki": 73.0, "mogami": 71.0, "haruna": 76.0}


func _navi() -> Array[SchedaMezzo]:
	var tutte: Array[SchedaMezzo] = []
	for d: String in DirAccess.get_directories_at(NAVI):
		if FileAccess.file_exists(NAVI + d + "/scheda.json"):
			tutte.append(SchedaMezzo.di(StringName(d), &"nave"))
	return tutte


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


static func _scatola(n: Node3D) -> AABB:
	var tutta: AABB = AABB()
	for m: MeshInstance3D in _maglie(n):
		var b: AABB = n.transform * n.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
		tutta = b if tutta.size == Vector3.ZERO else tutta.merge(b)
	return tutta


static func _triangoli(n: Node3D) -> int:
	var t: int = 0
	for m: MeshInstance3D in _maglie(n):
		for i: int in m.mesh.get_surface_count():
			t += (m.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	return t


func prova_misure_e_triangoli() -> void:
	verifica(not _navi().is_empty(), "nessuna nave in mezzi/navi")
	for s: SchedaMezzo in _navi():
		var n: Node3D = _monta(s)
		var vicino: Node3D = n.get_node("Vicino") as Node3D
		var lontano: Node3D = n.get_node("Lontano") as Node3D
		var b: AABB = _scatola(vicino)
		for k: int in 3:
			self.vicino(b.size[k], s.misure[k], 0.3, "%s: misura %d della scheda" % [s.id, k])
		self.vicino(b.position.y, -float(s.grezza["pescaggio"]), 0.3, "%s: la chiglia sta al pescaggio, lo zero è il pelo dell'acqua" % s.id)
		var l: AABB = _scatola(lontano)
		verifica(l.size.distance_to(b.size) < b.size.length() * 0.02, "%s: la copia lontana ha un'altra misura (%s e %s)" % [s.id, l.size, b.size])
		verifica(l.get_center().distance_to(b.get_center()) < b.size.length() * 0.01, "%s: la copia lontana è spostata" % s.id)
		var tv: int = _triangoli(vicino)
		var tl: int = _triangoli(lontano)
		nota("%s: %d triangoli da vicino, %d da lontano, %.1f x %.1f m" % [s.id, tv, tl, b.size.x, b.size.z])
		verifica(tv <= TETTO_VICINO, "%s: %d triangoli da vicino" % [s.id, tv])
		verifica(tl <= TETTO_LONTANO, "%s: %d triangoli da lontano" % [s.id, tl])
		uguale(_maglie(lontano).size(), 1, "%s: la copia lontana è una maglia sola" % s.id)


## il pezzo connesso più piccolo della maglia, in metri (lato maggiore); i vertici si uniscono per posizione
static func _pezzo_minimo(m: ArrayMesh) -> float:
	var padre: PackedInt32Array = PackedInt32Array()
	var posto: Dictionary[Vector3i, int] = {}
	var punti: PackedVector3Array = PackedVector3Array()
	var usati: PackedInt32Array = PackedInt32Array()
	for k: int in m.get_surface_count():
		var a: Array = m.surface_get_arrays(k)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for i: int in a[Mesh.ARRAY_INDEX] as PackedInt32Array:
			var c: Vector3i = Vector3i((v[i] * 50.0).round())
			if not posto.has(c):
				posto[c] = padre.size()
				padre.append(padre.size())
				punti.append(v[i])
			usati.append(posto[c])
	for t: int in range(0, usati.size(), 3):
		for j: int in [1, 2]:
			var x: int = usati[t]
			var y: int = usati[t + j]
			while padre[x] != x:
				padre[x] = padre[padre[x]]
				x = padre[x]
			while padre[y] != y:
				padre[y] = padre[padre[y]]
				y = padre[y]
			padre[x] = y
	var scatole: Dictionary[int, AABB] = {}
	for i: int in padre.size():
		var x: int = i
		while padre[x] != x:
			x = padre[x]
		scatole[x] = (scatole[x] as AABB).expand(punti[i]) if scatole.has(x) else AABB(punti[i], Vector3.ZERO)
	var minimo: float = INF
	for b: AABB in scatole.values():
		minimo = minf(minimo, b.get_longest_axis_size())
	return minimo


## 22/12: da lontano restavano in aria pezzetti d'albero staccati dallo scafo
func prova_lontano_senza_pezzi_sospesi() -> void:
	for s: SchedaMezzo in _navi():
		if s.misure[2] < 50.0:
			continue
		for m: MeshInstance3D in _maglie(_monta(s).get_node("Lontano")):
			var minimo: float = _pezzo_minimo(m.mesh as ArrayMesh)
			verifica(minimo > 6.0, "%s: da lontano c'è un pezzo staccato di %.1f m" % [s.id, minimo])


func prova_ponte_e_ascensori() -> void:
	for s: SchedaMezzo in _navi():
		if not s.grezza.has("ponte"):
			continue
		var p: Dictionary = s.grezza["ponte"]
		var vicino: Node3D = _monta(s).get_node("Vicino") as Node3D
		var piano: MeshInstance3D = vicino.find_child("Ponte", true, false) as MeshInstance3D
		if piano == null:
			errori.append("%s: manca il Ponte" % s.id)
			continue
		var b: AABB = piano.global_transform * piano.get_aabb()
		self.vicino(b.end.y, p["quota"], 0.02, "%s: quota del ponte" % s.id)
		self.vicino(b.position.z, p["prua_z"], 0.3, "%s: prua del ponte" % s.id)
		self.vicino(b.end.z, p["poppa_z"], 0.3, "%s: poppa del ponte" % s.id)
		# il piano è uno solo: ogni faccia che guarda in su sta alla stessa quota
		var facce: PackedVector3Array = piano.mesh.get_faces()
		var storte: int = 0
		for i: int in range(0, facce.size(), 3):
			var su: bool = absf((facce[i + 1] - facce[i]).cross(facce[i + 2] - facce[i]).normalized().y) > 0.5
			if su and absf((piano.global_transform * facce[i]).y - float(p["quota"])) > 0.02:
				storte += 1
		uguale(storte, 0, "%s: facce del ponte fuori dal piano" % s.id)
		for a: Dictionary in p["ascensori"]:
			var n: Node3D = vicino.find_child(a["nome"], true, false) as Node3D
			if n == null:
				errori.append("%s: manca %s" % [s.id, a["nome"]])
				continue
			var c: Vector3 = Vector3(a["centro"][0], a["centro"][1], a["centro"][2])
			verifica(n.global_position.distance_to(c) < 0.05, "%s: il perno di %s non è al centro del piano" % [s.id, a["nome"]])
			verifica(absf(c.x) + float(a["misure"][0]) * 0.5 < b.end.x, "%s: %s esce dal ponte" % [s.id, a["nome"]])
		for z: float in p["cavi_z"]:
			verifica(z > float(p["prua_z"]) and z < float(p["poppa_z"]), "%s: cavo d'arresto fuori dal ponte (%s)" % [s.id, z])


func prova_texture_e_facce_visibili() -> void:
	for s: SchedaMezzo in _navi():
		var n: Node3D = _monta(s)
		var nomi: Dictionary[String, bool] = {}
		for m: MeshInstance3D in _maglie(n):
			for i: int in m.mesh.get_surface_count():
				var mat: Material = m.mesh.surface_get_material(i)
				nomi[mat.resource_name] = true
				for q: String in ["albedo_texture", "normal_texture"]:
					verifica(mat.get(q) == null, "%s: il .glb si porta dentro un'immagine" % s.id)
		for nome: String in nomi:
			if nome in ["vetro", "cruscotto"]:       # il vetro non ha immagini; il cruscotto è quello di tutti gli aerei, senza copia da telefono (il PBY posato in acqua è lo stesso modello che vola)
				continue
			var b: String = Vestito.base_immagini(s, nome)                              # una nave ricavata veste le immagini della sua base
			for mappa: String in (["colore"] if nome == "lontano" else ["colore", "orm", "normali"]):
				var t: Texture2D = load("%s_%s.webp" % [b, mappa]) as Texture2D
				if nome == "lontano":
					verifica(t.get_width() <= 1024, "%s: texture lontana di %d px" % [s.id, t.get_width()])
					continue
				var f: Texture2D = load("%s_%s_telefono.webp" % [b, mappa]) as Texture2D
				verifica(f.get_width() <= 2048 and f.get_height() <= 2048, "%s: texture del telefono troppo grande" % s.id)
				# il colore a metà; rilievi e materiali al massimo di 1024 di lato (strumenti/pacchetti/rilievi.mjs): nel browser si scaricano
				var lato: int = maxi(t.get_width(), t.get_height())
				var scala: float = 0.5 if mappa == "colore" else minf(0.5, 1024.0 / lato)
				uguale(f.get_width(), int(t.get_width() * scala), "%s: %s del telefono alla misura giusta" % [s.id, mappa])


func prova_torri() -> void:
	for s: SchedaMezzo in _navi():
		if not s.grezza.has("torri"):
			continue
		var vicino: Node3D = _monta(s).get_node("Vicino") as Node3D
		for t: Dictionary in s.grezza["torri"]:
			var m: MeshInstance3D = vicino.find_child(t["nome"], true, false) as MeshInstance3D
			if m == null:
				errori.append("%s: manca %s" % [s.id, t["nome"]])
				continue
			var c: Vector3 = Vector3(t["centro"][0], t["centro"][1], t["centro"][2])
			verifica(m.global_position.distance_to(c) < 0.05, "%s: il perno di %s non è dove dice la scheda" % [s.id, t["nome"]])
			var b: AABB = m.get_aabb()
			verifica(b.position.x < 0.0 and b.end.x > 0.0 and b.position.z < 0.0 and b.end.z > 0.0, "%s: il perno di %s sta fuori dalla torre" % [s.id, t["nome"]])
			verifica(absf(b.position.y) < 0.2, "%s: %s non poggia sul suo perno (%.2f m)" % [s.id, t["nome"], b.position.y])


## Il Kingfisher del salvataggio naviga come una nave: l'elica gira, più forte quando corre, e i due a bordo stanno seduti ai loro
## posti, chi guida verso la prua e il marconista verso la coda. Le navi vere non hanno né eliche in vista né piloti
func prova_idrovolante_elica_ed_equipaggio() -> void:
	var v: VistaNave = _naviga(&"os2u", &"idrovolante", 0.0)
	var elica: Node3D = v.find_child("Elica", true, false) as Node3D
	if elica == null:
		verifica(false, "os2u: manca l'elica")
		return
	uguale(v.a_bordo().size(), 2, "os2u: pilota e marconista a bordo")
	if v.a_bordo().size() == 2:
		vicino(v.a_bordo()[0].position.distance_to(v.scheda.punto(&"occhi")), 0.0, 0.01, "os2u: il pilota è al suo posto")
		verifica(v.a_bordo()[0].basis.z.z > 0.99, "os2u: il pilota guarda verso la prua")
		verifica(v.a_bordo()[1].basis.z.z < -0.99, "os2u: il marconista guarda verso la coda")
	var ferma: float = _giri(v, elica)
	verifica(ferma > 20.0, "os2u: col motore al minimo l'elica gira (%.1f rad/s)" % ferma)
	(v.mezzo as Nave).nodi = 25.0
	verifica(_giri(v, elica) > ferma * 1.5, "os2u: a 25 nodi gira più forte")
	(v.mezzo as Nave).affonda = true
	verifica(_giri(v, elica) < 1.0, "os2u: se affonda il motore si ferma")
	v.queue_free()
	var n: VistaNave = _naviga(&"fubuki", &"cacciatorpediniere", 20.0)
	verifica(n.a_bordo().is_empty(), "una nave vera non ha piloti in cabina")
	n.queue_free()


func _naviga(tipo: StringName, classe: StringName, nodi: float) -> VistaNave:
	var n: Nave = Nave.new()
	n.id = 1
	n.tipo = tipo
	n.classe = classe
	n.nodi = nodi
	var v: VistaNave = VistaNave.new()
	radice.add_child(v)
	v.prepara(n, load("res://profili/high.tres") as ProfiloGrafico)
	return v


## rad/s dell'elica a regime: si lascia assestare il motore per dieci secondi, poi si misura un passo solo
func _giri(v: VistaNave, elica: Node3D) -> float:
	for i: int in 300:
		v.disegna(1.0, 1.0 / 30.0)
	var prima: Basis = elica.basis
	v.disegna(1.0, 0.004)
	return prima.x.angle_to(elica.basis.x) / 0.004


## Da vicino non devono tornare una massa scura e liscia: vernice leggibile, oblò e vetri di plancia nella ricetta
func prova_le_navi_da_vicino_non_tornano_scure_e_lisce() -> void:
	for id: String in VERNICE_MINIMA:
		var img: Image = Image.load_from_file(ProjectSettings.globalize_path(NAVI + id + "/" + id + "_colore.webp"))
		img.resize(256, 256, Image.INTERPOLATE_NEAREST)
		var somma: float = 0.0
		var n: int = 0
		for y: int in 256:
			for x: int in 256:
				var l: float = img.get_pixel(x, y).get_luminance() * 255.0
				if l > 2.0:
					somma += l
					n += 1
		var media: float = somma / maxi(n, 1)
		verifica(media >= float(VERNICE_MINIMA[id]), "%s: vernice troppo scura (%.0f)" % [id, media])
		var ricetta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://strumenti/modelli/ricette/%s.json" % id))
		verifica((ricetta["livrea"] as Dictionary).has("oblo") and ricetta.has("finestre"), "%s: la ricetta ha perso oblò o vetri di plancia" % id)


## Le navi ricavate tagliando un'altra: dove si è tolto qualcosa resta una coperta piana, non un telo buttato sopra
## (poppa dell'Atlanta) né le barbette delle torri che non ci sono più (poppa del Tone).
func prova_i_tagli_delle_navi_ricavate_sono_chiusi_in_piano() -> void:
	var avanzi: int = 0
	for p: Vector3 in _punti_scafo("tone"):
		if absf(p.x) < 3.5 and p.z > 40.0 and p.z < 50.0 and p.y > 6.2 and p.y < 8.5:
			avanzi += 1
	verifica(avanzi == 0, "tone: restano le barbette sul ponte di poppa (%d punti)" % avanzi)
	var storti: float = 0.0
	var v: PackedVector3Array = _punti_scafo("atlanta")
	for i: int in range(0, v.size(), 3):
		var c: Vector3 = (v[i] + v[i + 1] + v[i + 2]) / 3.0
		var n: Vector3 = (v[i + 1] - v[i]).cross(v[i + 2] - v[i])
		var area: float = n.length() / 2.0
		if c.z > 12.0 and c.z < 40.0 and c.y > 8.5 and area > 3.0 and absf(n.normalized().y) > 0.2 and absf(n.normalized().y) < 0.97:
			storti += area
	verifica(storti < 10.0, "atlanta: facce grandi e storte sopra la tuga di poppa (%.0f m²)" % storti)


## tolto il fumaiolo di poppa, del Sims non devono restare in aria le piattaforme dei proiettori
func prova_il_sims_senza_fumaiolo_di_poppa_non_lascia_pezzi_in_aria() -> void:
	var rimasti: int = 0
	for p: Vector3 in _punti_scafo("sims"):
		if absf(p.x) < 4.5 and p.z > 2.0 and p.z < 7.0 and p.y > 8.0:
			rimasti += 1
	verifica(rimasti == 0, "sims: restano pezzi sospesi dov'era il fumaiolo di poppa (%d punti)" % rimasti)


## i triangoli dello scafo, tre punti alla volta, nelle misure della nave
func _punti_scafo(id: String) -> PackedVector3Array:
	var n: Node3D = (load(NAVI + id + "/" + id + ".tscn") as PackedScene).instantiate() as Node3D
	radice.add_child(n)
	var fuori: PackedVector3Array = PackedVector3Array()
	for m: MeshInstance3D in _maglie(n):
		if m.name != "Scafo":
			continue
		var t: Transform3D = n.global_transform.affine_inverse() * m.global_transform
		for p: Vector3 in m.mesh.get_faces():
			fuori.append(t * p)
	n.free()
	return fuori
