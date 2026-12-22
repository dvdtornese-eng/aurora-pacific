extends SceneTree
## Spacca i modelli VERI del gioco in pezzi e li salva in effetti/rottami/maglie/. Non costruisce niente: prende i
## triangoli del .glb e decide a quale pezzo appartiene ciascuno (celle di Voronoi con seme fisso sui baricentri,
## separate per parte: ali, fusoliera, coda, motore, così i pezzi si riconoscono).
##   godot --headless --path . -s res://strumenti/frantuma.gd [-- f4u zero fletcher]
## Ogni maglia è nel riferimento dell'aereo (metri, prua verso -Z, origine del modello) e porta:
##   CUSTOM0 = perno del pezzo (xyz) e numero del pezzo (w); CUSTOM1 = metri dai (fino a) tre spigoli strappati del
##   triangolo (xyz, per coordinate baricentriche: il bordo resta netto anche sui triangoli grandi) e raggio del pezzo (w).
## I triangoli con un lato lungo si suddividono (stessa superficie, stesse UV) perché il taglio tra i pezzi non lasci
## punte di un metro.
##   meta "perni", "raggi", "nomi", "triangoli_modello"

const USCITA := "res://effetti/rottami/maglie/"
const SEME := 1942
## triangoli della versione leggera (telefono), prima della suddivisione
const LEGGERI := 3800
## lato massimo di un triangolo in metri: versione piena e leggera
const LATO := 0.55
const LATO_LEGGERO := 1.6

## per modello: prua nel file, apertura/lunghezza in metri (0 = già in metri), semi per parte
const RICETTE: Dictionary[String, Dictionary] = {
	"f4u": {"giro": 0.0, "misura": 0.0, "ali_z": 2.4, "ala_x": 0.85, "coda_z": 2.55, "motore_z": -3.45, "stab_x": 0.42, "deriva_y": 1.25,
		"semi": [
			["motore sx", "motore", Vector3(-0.6, 0.7, -4.1)], ["motore dx", "motore", Vector3(0.6, 0.7, -4.1)],
			["muso", "fusoliera", Vector3(0, 1.0, -2.6)], ["abitacolo", "fusoliera", Vector3(0, 1.3, -0.5)],
			["ventre", "fusoliera", Vector3(0, -0.2, -1.1)], ["fusoliera dietro", "fusoliera", Vector3(0, 0.8, 1.4)],
			["tronco di coda", "coda", Vector3(0, 0.6, 3.6)], ["deriva", "deriva", Vector3(0, 1.9, 4.0)],
			["piano di coda sx", "stab_sx", Vector3(-1.5, 0.6, 4.0)], ["piano di coda dx", "stab_dx", Vector3(1.5, 0.6, 4.0)],
			["radice ala sx", "ala_sx", Vector3(-1.6, -0.4, -1.4)], ["ala sx", "ala_sx", Vector3(-3.5, -0.3, -1.4)],
			["punta ala sx", "ala_sx", Vector3(-5.4, 0.0, -1.3)],
			["radice ala dx", "ala_dx", Vector3(1.6, -0.4, -1.4)], ["ala dx", "ala_dx", Vector3(3.5, -0.3, -1.4)],
			["punta ala dx", "ala_dx", Vector3(5.4, 0.0, -1.3)],
		]},
	"zero": {"giro": -90.0, "misura": 12.0, "ali_z": 2.4, "ala_x": 0.8, "coda_z": 2.5, "motore_z": -3.7, "stab_x": 0.35, "deriva_y": -0.15,
		"semi": [
			["motore sx", "motore", Vector3(-0.6, 0.4, -4.5)], ["motore dx", "motore", Vector3(0.6, 0.4, -4.5)],
			["muso", "fusoliera", Vector3(0, 0.5, -3.0)], ["abitacolo", "fusoliera", Vector3(0, 0.9, -1.1)],
			["ventre", "fusoliera", Vector3(0, -0.6, -1.3)], ["fusoliera dietro", "fusoliera", Vector3(0, 0.1, 1.2)],
			["tronco di coda", "coda", Vector3(0, -0.7, 3.5)], ["deriva", "deriva", Vector3(0, 0.8, 4.3)],
			["piano di coda sx", "stab_sx", Vector3(-1.5, -0.9, 4.1)], ["piano di coda dx", "stab_dx", Vector3(1.5, -0.9, 4.1)],
			["radice ala sx", "ala_sx", Vector3(-1.6, -0.2, -1.4)], ["ala sx", "ala_sx", Vector3(-3.5, 0.0, -1.5)],
			["punta ala sx", "ala_sx", Vector3(-5.3, 0.2, -1.5)],
			["radice ala dx", "ala_dx", Vector3(1.6, -0.2, -1.4)], ["ala dx", "ala_dx", Vector3(3.5, 0.0, -1.5)],
			["punta ala dx", "ala_dx", Vector3(5.3, 0.2, -1.5)],
		]},
	# la nave: solo quello che sta sopra la coperta (torri, plancia, fumaioli, alberi): lo scafo affonda intero
	"fletcher": {"giro": -90.0, "misura": 114.7, "sopra": 9.5, "quanti": 16},
}

var _rumore := FastNoiseLite.new()


func _init() -> void:
	_rumore.seed = SEME
	_rumore.frequency = 1.0
	_rumore.fractal_octaves = 3
	DirAccess.make_dir_recursive_absolute(USCITA)
	var scelti: PackedStringArray = OS.get_cmdline_user_args()
	for nome: String in RICETTE:
		if scelti.is_empty() or scelti.has(nome):
			_spacca(nome)
	quit()


func _spacca(nome: String) -> void:
	var ricetta: Dictionary = RICETTE[nome]
	var scena: Node3D = (load("res://modelli/%s.glb" % nome) as PackedScene).instantiate() as Node3D
	var mi := scena.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var t: Transform3D = mi.transform
	var p: Node = mi.get_parent()
	while p != scena:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	var k: float = 1.0
	if float(ricetta["misura"]) > 0.0:
		var s: AABB = t * mi.get_aabb()
		k = float(ricetta["misura"]) / maxf(s.size.x, s.size.z)
	t = Transform3D(Basis(Vector3.UP, deg_to_rad(ricetta["giro"])).scaled(Vector3.ONE * k), Vector3.ZERO) * t
	var a: Array = _trasforma(mi.mesh.surface_get_arrays(0), t)
	var tri_modello: int = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	var fine_: float = 4.0 if ricetta.has("sopra") else 1.0      # la nave è grande: lati in proporzione
	_salva(nome, ricetta, _suddividi(a, LATO * fine_), tri_modello, USCITA + nome + ".res")
	var leggero: Array = a.duplicate()
	if tri_modello > LEGGERI * 1.2:
		leggero[Mesh.ARRAY_INDEX] = _riduci(a)
	_salva(nome, ricetta, _suddividi(leggero, LATO_LEGGERO * fine_), tri_modello, USCITA + nome + "_leggero.res")
	scena.free()


## vertici, normali e tangenti nel riferimento dell'aereo
func _trasforma(a: Array, t: Transform3D) -> Array:
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var giro: Basis = t.basis.orthonormalized()
	for i: int in pos.size():
		pos[i] = t * pos[i]
		n[i] = (giro * n[i]).normalized()
		var v: Vector3 = (giro * Vector3(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2])).normalized()
		tg[i * 4] = v.x
		tg[i * 4 + 1] = v.y
		tg[i * 4 + 2] = v.z
	var f: Array = []
	f.resize(Mesh.ARRAY_MAX)
	f[Mesh.ARRAY_VERTEX] = pos
	f[Mesh.ARRAY_NORMAL] = n
	f[Mesh.ARRAY_TANGENT] = tg
	f[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]
	f[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
	return f


## divide a metà gli spigoli più lunghi di `lato` (la stessa scelta per i due triangoli che li condividono: niente
## fessure), finché non ce ne sono più
func _suddividi(a: Array, lato: float) -> Array:
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for giro: int in 6:
		var medi: Dictionary[Vector2i, int] = {}
		var nuovi: PackedInt32Array = []
		var cambiato: bool = false
		for f: int in idx.size() / 3:
			var v: Array[int] = [idx[f * 3], idx[f * 3 + 1], idx[f * 3 + 2]]
			var m: Array[int] = [-1, -1, -1]      # punto di mezzo dello spigolo c -> c+1
			var quanti: int = 0
			for c: int in 3:
				var p: int = v[c]
				var q: int = v[(c + 1) % 3]
				if pos[p].distance_to(pos[q]) <= lato:
					continue
				var k := Vector2i(mini(p, q), maxi(p, q))
				if not medi.has(k):
					medi[k] = pos.size()
					pos.append((pos[p] + pos[q]) * 0.5)
					n.append((n[p] + n[q]).normalized() if (n[p] + n[q]).length_squared() > 0.01 else n[p])
					uv.append((uv[p] + uv[q]) * 0.5)
					var t := Vector3(tg[p * 4] + tg[q * 4], tg[p * 4 + 1] + tg[q * 4 + 1], tg[p * 4 + 2] + tg[q * 4 + 2]).normalized()
					tg.append_array([t.x, t.y, t.z, tg[p * 4 + 3]])
				m[c] = medi[k]
				quanti += 1
			if quanti == 0:
				nuovi.append_array([v[0], v[1], v[2]])
				continue
			cambiato = true
			if quanti == 3:
				nuovi.append_array([v[0], m[0], m[2], m[0], v[1], m[1], m[2], m[1], v[2], m[0], m[1], m[2]])
				continue
			# si gira il triangolo in modo che il primo spigolo diviso sia 0 (e l'eventuale secondo 1)
			var r: int = 0
			while not (m[r] >= 0 and (quanti == 1 or m[(r + 1) % 3] >= 0)):
				r += 1
			var x: int = v[r]
			var y: int = v[(r + 1) % 3]
			var z: int = v[(r + 2) % 3]
			if quanti == 1:
				nuovi.append_array([x, m[r], z, m[r], y, z])
			else:
				var d: int = m[r]
				var e: int = m[(r + 1) % 3]
				nuovi.append_array([d, y, e, x, d, e, x, e, z])
		idx = nuovi
		if not cambiato:
			break
	var f_: Array = []
	f_.resize(Mesh.ARRAY_MAX)
	f_[Mesh.ARRAY_VERTEX] = pos
	f_[Mesh.ARRAY_NORMAL] = n
	f_[Mesh.ARRAY_TANGENT] = tg
	f_[Mesh.ARRAY_TEX_UV] = uv
	f_[Mesh.ARRAY_INDEX] = idx
	return f_


## il livello di dettaglio di Godot (meshoptimizer) più vicino ai triangoli voluti
func _riduci(a: Array) -> PackedInt32Array:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(180.0, 180.0, [])
	var meglio: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for i: int in im.get_surface_lod_count(0):
		var ind: PackedInt32Array = im.get_surface_lod_indices(0, i)
		if ind.size() / 3 >= 3000 and ind.size() < meglio.size():
			meglio = ind
		if meglio.size() / 3 <= LEGGERI * 1.15:
			break
	return meglio


## a quale parte appartiene un punto (con il bordo frastagliato dal rumore)
func _parte(r: Dictionary, c: Vector3) -> String:
	var j := Vector3(_rumore.get_noise_3dv(c * 0.9), _rumore.get_noise_3dv(c * 0.9 + Vector3(31, 0, 0)), _rumore.get_noise_3dv(c * 0.9 + Vector3(0, 57, 0))) * 0.55
	var q: Vector3 = c + j
	if q.z < float(r["motore_z"]):
		return "motore"
	if q.z < float(r["ali_z"]) and absf(q.x) > float(r["ala_x"]):
		return "ala_sx" if q.x < 0.0 else "ala_dx"
	if q.z > float(r["coda_z"]):
		if absf(q.x) > float(r["stab_x"]):
			return "stab_sx" if q.x < 0.0 else "stab_dx"
		if q.y > float(r["deriva_y"]):
			return "deriva"
		return "coda"
	return "fusoliera"


static func _spigolo(a: Vector3, b: Vector3) -> Array:
	var u := Vector3i((a * 2000.0).round())
	var v := Vector3i((b * 2000.0).round())
	return [u, v] if u < v else [v, u]


func _salva(nome: String, ricetta: Dictionary, a: Array, tri_modello: int, via: String) -> void:
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var centri: PackedVector3Array = []
	var aree: PackedFloat32Array = []
	for f: int in idx.size() / 3:
		var x: Vector3 = pos[idx[f * 3]]
		var y: Vector3 = pos[idx[f * 3 + 1]]
		var z: Vector3 = pos[idx[f * 3 + 2]]
		centri.append((x + y + z) / 3.0)
		aree.append((y - x).cross(z - x).length() * 0.5 + 1e-6)

	# 1. quali triangoli entrano (per la nave solo sopra la coperta) e a quale pezzo vanno
	var di_chi: PackedInt32Array = []
	di_chi.resize(centri.size())
	di_chi.fill(-1)
	var nomi: PackedStringArray = []
	if ricetta.has("sopra"):
		var basso: float = INF
		for v: Vector3 in pos:
			basso = minf(basso, v.y)
		var dentro: PackedInt32Array = []
		for f: int in centri.size():
			if centri[f].y > basso + float(ricetta["sopra"]):
				dentro.append(f)
		# semi ben distanziati (il più lontano dagli altri), sempre gli stessi
		var semi_: PackedVector3Array = [centri[dentro[0]]]
		while semi_.size() < int(ricetta["quanti"]):
			var scelto: Vector3 = semi_[0]
			var lontano: float = -1.0
			for f: int in dentro:
				var d: float = INF
				for s: Vector3 in semi_:
					d = minf(d, centri[f].distance_squared_to(s))
				if d > lontano:
					lontano = d
					scelto = centri[f]
			semi_.append(scelto)
		for f: int in dentro:
			var q: Vector3 = centri[f] + Vector3.ONE * _rumore.get_noise_3dv(centri[f] * 0.4) * 2.0
			var meglio: int = 0
			for s: int in semi_.size():
				if q.distance_squared_to(semi_[s]) < q.distance_squared_to(semi_[meglio]):
					meglio = s
			di_chi[f] = meglio
		# le briciole (meno di 40 triangoli) vanno col pezzo più vicino
		for s: int in semi_.size():
			if di_chi.count(s) >= 40:
				continue
			for f: int in dentro:
				if di_chi[f] != s:
					continue
				var meglio: int = -1
				for u: int in semi_.size():
					if u != s and di_chi.count(u) >= 40 and (meglio < 0 or centri[f].distance_squared_to(semi_[u]) < centri[f].distance_squared_to(semi_[meglio])):
						meglio = u
				di_chi[f] = meglio
		for s: int in semi_.size():
			nomi.append("sovrastruttura %d" % s)
	else:
		var semi: Array = ricetta["semi"]
		for f: int in centri.size():
			var parte: String = _parte(ricetta, centri[f])
			var j := Vector3(_rumore.get_noise_3dv(centri[f] * 1.4), _rumore.get_noise_3dv(centri[f] * 1.4 + Vector3(0, 0, 77)), _rumore.get_noise_3dv(centri[f] * 1.4 + Vector3(13, 0, 0))) * 0.8
			var meglio: int = -1
			var vicino: float = INF
			for s: int in semi.size():
				if semi[s][1] != parte:
					continue
				var v: Vector3 = centri[f] + j - (semi[s][2] as Vector3)
				if parte.begins_with("ala"):
					v.z *= 0.45     # la corda resta intera: i pezzi d'ala si riconoscono
				var d: float = v.length_squared()
				if d < vicino:
					vicino = d
					meglio = s
			di_chi[f] = meglio
		for s: Array in semi:
			nomi.append(s[0])

	# 2. si tolgono i pezzi rimasti vuoti e si rinumera
	var conta: PackedInt32Array = []
	conta.resize(nomi.size())
	for f: int in di_chi.size():
		if di_chi[f] >= 0:
			conta[di_chi[f]] += 1
	var nuovo: PackedInt32Array = []
	var nomi_veri: PackedStringArray = []
	for s: int in nomi.size():
		nuovo.append(nomi_veri.size() if conta[s] > 0 else -1)
		if conta[s] > 0:
			nomi_veri.append(nomi[s])
	var n: int = nomi_veri.size()

	# 3. perno (baricentro pesato con le aree) e raggio di ogni pezzo
	var perni: PackedVector3Array = []
	var pesi: PackedFloat32Array = []
	var raggi: PackedFloat32Array = []
	perni.resize(n)
	pesi.resize(n)
	raggi.resize(n)
	for f: int in di_chi.size():
		if di_chi[f] >= 0:
			di_chi[f] = nuovo[di_chi[f]]
			perni[di_chi[f]] += centri[f] * aree[f]
			pesi[di_chi[f]] += aree[f]
	for s: int in n:
		perni[s] /= pesi[s]
	for f: int in di_chi.size():
		if di_chi[f] >= 0:
			raggi[di_chi[f]] = maxf(raggi[di_chi[f]], centri[f].distance_to(perni[di_chi[f]]))

	# 4. bordo strappato: gli spigoli che hanno di qua un pezzo e di là un altro
	var spigoli: Dictionary = {}
	for f: int in di_chi.size():
		if di_chi[f] < 0:
			continue
		for c: int in 3:
			var chiave: Array = _spigolo(pos[idx[f * 3 + c]], pos[idx[f * 3 + (c + 1) % 3]])
			if not spigoli.has(chiave):
				spigoli[chiave] = {}
			spigoli[chiave][di_chi[f]] = true

	# 5. la maglia unica: i vertici di confine si sdoppiano (uno per pezzo, e per triangolo dove c'è il bordo)
	var v_pos: PackedVector3Array = []
	var v_n: PackedVector3Array = []
	var v_tg: PackedFloat32Array = []
	var v_uv: PackedVector2Array = []
	var c0: PackedFloat32Array = []
	var c1: PackedFloat32Array = []
	var ind: PackedInt32Array = []
	var fatti: Dictionary[Vector2i, int] = {}
	var tg: PackedFloat32Array = a[Mesh.ARRAY_TANGENT]
	for f: int in di_chi.size():
		var q: int = di_chi[f]
		if q < 0:
			continue
		# distanze dei tre vertici da ciascuno degli spigoli strappati (9 = nessun bordo)
		var dist: Array[Vector3] = [Vector3.ONE * 9.0, Vector3.ONE * 9.0, Vector3.ONE * 9.0]
		var sul_bordo: bool = false
		for c: int in 3:
			var x: Vector3 = pos[idx[f * 3 + c]]
			var y: Vector3 = pos[idx[f * 3 + (c + 1) % 3]]
			if (spigoli[_spigolo(x, y)] as Dictionary).size() < 2:
				continue
			sul_bordo = true
			var z: Vector3 = pos[idx[f * 3 + (c + 2) % 3]]
			var alto: float = (z - x).cross(y - x).length() / maxf(x.distance_to(y), 1e-5)
			for k: int in 3:
				dist[k][c] = alto if k == (c + 2) % 3 else 0.0
		for c: int in 3:
			var i: int = idx[f * 3 + c]
			var chiave := Vector2i(i, q)
			if sul_bordo or not fatti.has(chiave):
				var nuovo_: int = v_pos.size()
				if not sul_bordo:
					fatti[chiave] = nuovo_
				v_pos.append(pos[i])
				v_n.append(a[Mesh.ARRAY_NORMAL][i])
				for j: int in 4:
					v_tg.append(tg[i * 4 + j])
				v_uv.append(a[Mesh.ARRAY_TEX_UV][i])
				c0.append_array([perni[q].x, perni[q].y, perni[q].z, float(q)])
				c1.append_array([dist[c].x, dist[c].y, dist[c].z, raggi[q]])
				ind.append(nuovo_)
			else:
				ind.append(fatti[chiave])
	var f_: Array = []
	f_.resize(Mesh.ARRAY_MAX)
	f_[Mesh.ARRAY_VERTEX] = v_pos
	f_[Mesh.ARRAY_NORMAL] = v_n
	f_[Mesh.ARRAY_TANGENT] = v_tg
	f_[Mesh.ARRAY_TEX_UV] = v_uv
	f_[Mesh.ARRAY_CUSTOM0] = c0
	f_[Mesh.ARRAY_CUSTOM1] = c1
	f_[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, f_, [], {},
		(Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) | (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
	m.set_meta("perni", perni)
	m.set_meta("raggi", raggi)
	m.set_meta("nomi", nomi_veri)
	m.set_meta("triangoli_modello", tri_modello)
	m.set_meta("triangoli_scelti", ind.size() / 3)
	var esito: int = ResourceSaver.save(m, via, ResourceSaver.FLAG_COMPRESS)
	var per_pezzo: PackedStringArray = []
	for s: int in n:
		per_pezzo.append("%s %d" % [nomi_veri[s], di_chi.count(s)])
	print("%s: %d pezzi, %d triangoli (modello %d), %d vertici, salvato %d\n   %s" % [via, n, ind.size() / 3, tri_modello, v_pos.size(), esito, ", ".join(per_pezzo)])
