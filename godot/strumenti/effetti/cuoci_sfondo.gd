extends SceneTree
## Cuoce le copie leggerissime della battaglia di sfondo (effetti/sfondo/modelli/): dalla maglia «da lontano» di ogni modello, con
## molti meno triangoli, e il suo colore ridotto a 256 px. Si rilancia solo se cambia un modello:
##   godot --headless --path godot --script res://strumenti/effetti/cuoci_sfondo.gd
## Non usa l'importazione: legge i .glb e i .webp così come stanno nel repository.
## I carri e la jeep partono invece dagli originali scaricati, che nel repository non ci sono: `-- --terra=<cartella originali-mac>`.
## Senza, restano le copie già cotte (e le loro voci in RISORSE.json).

const DESTINAZIONE: String = "res://effetti/sfondo/modelli/"
## id -> [glb, colore, triangoli voluti, lato della texture]
## il D3A non c'è: la sua maglia «da lontano» nel repository è rotta (un triangolo a delta)
const AEREI: Array[String] = ["f4f", "f6f", "f4u", "sbd", "p38", "p47", "p40", "tbf", "b25", "a6m", "b5n", "d4y", "b6n", "g4m"]
const NAVI: Array[String] = ["fletcher", "minneapolis", "casablanca", "essex", "fubuki", "mogami", "nagara", "haruna", "trasporto", "mezzo_da_sbarco"]
const TERRA: Array[String] = ["flak_76"]
const TRI_AEREO: int = 650
const TRI_NAVE: int = 1800
const TRI_PICCOLI: int = 1000      ## un mezzo da sbarco ne ha già meno
const TRI_CANNONE: int = 2200
## id -> [originale, lunghezza vera in metri, gradi da girare perché il muso guardi -z, triangoli, colore se senza texture,
##        pagina, autore]
const VEICOLI: Dictionary = {
	"chi_ha": ["chi_ha/type_97_chi-ha.glb", 5.5, 0.0, 700, Color(), "https://sketchfab.com/3d-models/type-97-chi-ha-d3568f32ec4440848e243e4b893a8ba6", "snrnsrk5 (Sketchfab)"],
	"ha_go": ["ha_go/type_95_ha-go.glb", 4.38, 180.0, 700, Color(), "https://sketchfab.com/3d-models/9ebd80d2ea12441dae8e41ad695d939d", "JesperLandin (Sketchfab)"],
	"sherman": ["m4_sherman/low_poly_m4a375w_sherman_tank.glb", 5.84, 180.0, 800, Color(0.27, 0.29, 0.17), "https://sketchfab.com/3d-models/0d5533e114bf4849bc8c9213e4ee9cf9", "Dezryelle (Sketchfab)"],
	"jeep": ["willys/willys_mb_jeep_low_poly.glb", 3.33, 180.0, 500, Color(), "https://sketchfab.com/3d-models/1320959ea88c445fbe3add44e02411d3", "BedoyaCamilo (Sketchfab)"],
}


var _risorse: Array = []


func _init() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DESTINAZIONE))
	for id: String in AEREI:
		_cuoci("res://mezzi/aerei/%s/%s" % [id, id], id, TRI_AEREO, 256, true)
	for id: String in NAVI:
		_cuoci("res://mezzi/navi/%s/%s" % [id, id], id, TRI_PICCOLI if id == "mezzo_da_sbarco" else TRI_NAVE, 256, true)
	for id: String in TERRA:
		_cuoci("res://mezzi/terra/%s/%s" % [id, id], id, TRI_CANNONE, 128, true)
	var originali: String = ""
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--terra="):
			originali = a.trim_prefix("--terra=")
	_veicoli(originali)
	var f := FileAccess.open(DESTINAZIONE + "RISORSE.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"risorse": _risorse}, " ", false) + "\n")
	quit()


func _cuoci(base: String, id: String, voluti: int, lato: int, lontano: bool) -> void:
	var glb: String = base + ("_lontano.glb" if lontano and FileAccess.file_exists(base + "_lontano.glb") else ".glb")
	var colore: String = base + ("_lontano_colore.webp" if lontano and FileAccess.file_exists(base + "_lontano_colore.webp") else "_colore.webp")
	if not FileAccess.file_exists(glb) or not FileAccess.file_exists(colore):
		print("manca ", id)
		return
	var letto: Array = _leggi(ProjectSettings.globalize_path(glb), {})
	if letto.is_empty():
		return
	var punti: PackedVector3Array = letto[0]
	var normali: PackedVector3Array = letto[1]
	var uv: PackedVector2Array = letto[2]
	var indici: PackedInt32Array = letto[3]
	var meno: PackedInt32Array = _semplifica(punti, normali, uv, indici, voluti)
	var maglia: ArrayMesh = _compatta(punti, normali, uv, meno)
	ResourceSaver.save(maglia, DESTINAZIONE + id + ".res", ResourceSaver.FLAG_COMPRESS)
	var im := Image.load_from_file(ProjectSettings.globalize_path(colore))
	im.resize(lato, lato, Image.INTERPOLATE_LANCZOS)
	im.save_webp(ProjectSettings.globalize_path(DESTINAZIONE + id + "_colore.webp"), true, 0.88)
	_dichiara(base, glb, id + ".res", "*.glb")
	_dichiara(base, colore, id + "_colore.webp", "*.webp")
	print("%s: %d -> %d triangoli" % [id, indici.size() / 3, meno.size() / 3])


## legge un .glb e mette tutte le sue superfici in un'unica lista: [punti, normali, uv, indici]. Con `atlante` pieno, le uv di
## ogni superficie finiscono nel riquadro del suo materiale (le texture ripetute, come i cingoli, diventano il loro colore medio)
func _leggi(percorso: String, atlante: Dictionary) -> Array:
	var doc := GLTFDocument.new()
	var stato := GLTFState.new()
	if doc.append_from_file(percorso, stato) != OK:
		print("non si apre ", percorso)
		return []
	var scena: Node = doc.generate_scene(stato)
	var punti := PackedVector3Array()
	var normali := PackedVector3Array()
	var uv := PackedVector2Array()
	var indici := PackedInt32Array()
	for n: Node in scena.find_children("*", "", true, false):
		var maglia: ArrayMesh = null
		if n is ImporterMeshInstance3D:
			maglia = (n as ImporterMeshInstance3D).mesh.get_mesh()
		elif n is MeshInstance3D:
			maglia = (n as MeshInstance3D).mesh as ArrayMesh
		if maglia == null:
			continue
		var posa: Transform3D = _posa(n as Node3D, scena)
		for s: int in maglia.get_surface_count():
			var a: Array = maglia.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var nn: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var u := PackedVector2Array()
			if a[Mesh.ARRAY_TEX_UV] != null:
				u = a[Mesh.ARRAY_TEX_UV]
			u.resize(v.size())
			var riquadro := Rect2(0.0, 0.0, 1.0, 1.0)
			var tinta_sola: bool = false
			if not atlante.is_empty():
				var m: Material = maglia.surface_get_material(s)
				var nome: String = m.resource_name if m != null else ""
				var voce: Array = _nel_atlante(atlante, nome, m as BaseMaterial3D, u)
				riquadro = voce[0]
				tinta_sola = voce[1]
			var primo: int = punti.size()
			for i: int in v.size():
				punti.append(posa * v[i])
				normali.append((posa.basis * nn[i]).normalized())
				var dove: Vector2 = u[i]
				if not atlante.is_empty():
					dove = riquadro.get_center() if tinta_sola else riquadro.position + dove.clamp(Vector2(0.01, 0.01), Vector2(0.99, 0.99)) * riquadro.size
				uv.append(dove)
			for i: int in (a[Mesh.ARRAY_INDEX] as PackedInt32Array):
				indici.append(primo + i)
	scena.free()
	return [punti, normali, uv, indici]


## il riquadro di un materiale nell'atlante 2x2 (lo crea la prima volta): [Rect2, se basta il colore medio]
func _nel_atlante(atlante: Dictionary, nome: String, m: BaseMaterial3D, uv: PackedVector2Array) -> Array:
	var voci: Dictionary = atlante["voci"]
	if voci.has(nome):
		return voci[nome]
	var i: int = mini(voci.size(), 3)
	var riquadro := Rect2(Vector2(i % 2, i / 2) * 0.5, Vector2(0.5, 0.5))
	var foglio: Image = atlante["foglio"]
	var lato: int = foglio.get_width() / 2
	var minimo := Vector2.INF
	var massimo := -Vector2.INF
	for q: Vector2 in uv:
		minimo = minimo.min(q)
		massimo = massimo.max(q)
	var ripetuta: bool = (massimo - minimo).x > 1.6 or (massimo - minimo).y > 1.6
	var im: Image = null
	if m != null and m.albedo_texture != null:
		im = m.albedo_texture.get_image()
	if im == null:
		im = Image.create(4, 4, false, Image.FORMAT_RGBA8)
		var tinta: Color = atlante["colore"]
		if tinta == Color():
			tinta = m.albedo_color if m != null else Color(0.3, 0.3, 0.2)
		im.fill(tinta)
	else:
		im = im.duplicate()
		if im.is_compressed():
			im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	if ripetuta:
		im.resize(1, 1, Image.INTERPOLATE_BILINEAR)
	im.resize(lato, lato, Image.INTERPOLATE_LANCZOS)
	foglio.blit_rect(im, Rect2i(0, 0, lato, lato), Vector2i((i % 2) * lato, (i / 2) * lato))
	voci[nome] = [riquadro, ripetuta]
	return voci[nome]


## carri e jeep: muso verso -z, a terra in y=0, lunghi quanto quelli veri
func _veicoli(originali: String) -> void:
	for id: String in VEICOLI:
		var v: Array = VEICOLI[id]
		if originali.is_empty():
			_conserva(id)
			continue
		var foglio := Image.create(256, 256, false, Image.FORMAT_RGBA8)
		foglio.fill(Color(0.2, 0.2, 0.15))
		var atlante: Dictionary = {"voci": {}, "foglio": foglio, "colore": v[4]}
		var letto: Array = _leggi(originali.path_join(v[0]), atlante)
		if letto.is_empty():
			_conserva(id)
			continue
		var punti: PackedVector3Array = letto[0]
		var normali: PackedVector3Array = letto[1]
		var giro := Basis(Vector3.UP, deg_to_rad(v[2]))
		var ingombro := AABB(giro * punti[0], Vector3.ZERO)
		for i: int in punti.size():
			punti[i] = giro * punti[i]
			normali[i] = giro * normali[i]
			ingombro = ingombro.expand(punti[i])
		var scala: float = float(v[1]) / ingombro.size.z
		var appoggio := Vector3(ingombro.get_center().x, ingombro.position.y, ingombro.get_center().z)
		for i: int in punti.size():
			punti[i] = (punti[i] - appoggio) * scala
		var uv: PackedVector2Array = letto[2]
		var indici: PackedInt32Array = letto[3]
		var meno: PackedInt32Array = _semplifica(punti, normali, uv, indici, v[3])
		ResourceSaver.save(_compatta(punti, normali, uv, meno), DESTINAZIONE + id + ".res", ResourceSaver.FLAG_COMPRESS)
		foglio.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		foglio.save_webp(ProjectSettings.globalize_path(DESTINAZIONE + id + "_colore.webp"), true, 0.9)
		for file: String in [id + ".res", id + "_colore.webp"]:
			_risorse.append({"file": file,
				"origine": "Copia alleggerita di %s (strumenti/effetti/cuoci_sfondo.gd), scaricato il 22/12 da Sketchfab con l'accesso di Davide." % v[5],
				"licenza": "cc-by-4.0", "autore": v[6],
				"prova_licenza": "Creative Commons Attribution 4.0 (CC BY 4.0), pagina del modello su Sketchfab",
				"modifiche": "Modificato: triangoli ridotti, orientato, portato a %s m e texture ridotta a 128 px" % str(v[1])})
		print("%s: %d -> %d triangoli" % [id, indici.size() / 3, meno.size() / 3])


## una copia non ricotta tiene le sue voci
func _conserva(id: String) -> void:
	var vecchie: Variant = JSON.parse_string(FileAccess.get_file_as_string(DESTINAZIONE + "RISORSE.json"))
	if vecchie is Dictionary:
		for r: Dictionary in (vecchie as Dictionary)["risorse"]:
			if String(r["file"]) in [id + ".res", id + "_colore.webp"]:
				_risorse.append(r)


## una copia alleggerita ha la stessa licenza e lo stesso autore di ciò da cui viene
func _dichiara(base: String, da: String, file: String, voce: String) -> void:
	var suo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(base.get_base_dir() + "/RISORSE.json"))
	var scelta: Dictionary = suo["risorse"][0]
	for r: Dictionary in suo["risorse"]:
		if da.get_file().match(String(r["file"])) or String(r["file"]) == voce:
			scelta = r
			break
	var nuova: Dictionary = {"file": file,
		"origine": "Copia alleggerita di %s (strumenti/effetti/cuoci_sfondo.gd). %s" % [da.trim_prefix("res://"), scelta["origine"]],
		"licenza": scelta["licenza"]}
	for k: String in ["autore", "prova_licenza"]:
		if scelta.has(k):
			nuova[k] = scelta[k]
	if file.ends_with(".res") or file.ends_with(".webp"):
		nuova["modifiche"] = "Modificato: triangoli ridotti e texture a %s px per i mezzi visti da lontano" % ("128-256")
	_risorse.append(nuova)


func _posa(n: Node3D, radice: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var p: Node = n
	while p != null and p != radice:
		if p is Node3D:
			t = (p as Node3D).transform * t
		p = p.get_parent()
	return t


## Semplifica a collassi di spigolo (errore quadratico) fino ai triangoli voluti. I semplificatori di Godot si fermano alle
## cuciture della texture e lasciano 2.400 triangoli a un caccia; qui le posizioni uguali sono un punto solo e ogni angolo di
## faccia tiene la sua coordinata di texture. Si lavora a giri: in ognuno ogni punto si muove al massimo una volta.
func _semplifica(punti: PackedVector3Array, _normali: PackedVector3Array, _uv: PackedVector2Array, indici: PackedInt32Array, voluti: int) -> PackedInt32Array:
	var dove: Array[Vector3] = []
	var di: Dictionary = {}
	var punto_di := PackedInt32Array()
	punto_di.resize(punti.size())
	for i: int in punti.size():
		var chiave: Vector3i = Vector3i((punti[i] * 200.0).round())
		if not di.has(chiave):
			di[chiave] = dove.size()
			dove.append(punti[i])
		punto_di[i] = di[chiave]
	var facce: Array[PackedInt32Array] = []      # tre vertici (con la loro texture) per faccia
	for f: int in indici.size() / 3:
		var t := PackedInt32Array([indici[f * 3], indici[f * 3 + 1], indici[f * 3 + 2]])
		if punto_di[t[0]] != punto_di[t[1]] and punto_di[t[1]] != punto_di[t[2]] and punto_di[t[0]] != punto_di[t[2]]:
			facce.append(t)
	var q: Array[PackedFloat64Array] = []
	for i: int in dove.size():
		var z := PackedFloat64Array()
		z.resize(10)
		q.append(z)
	var bordi: Dictionary = {}
	for t: PackedInt32Array in facce:
		var a: Vector3 = dove[punto_di[t[0]]]
		var n: Vector3 = (dove[punto_di[t[1]]] - a).cross(dove[punto_di[t[2]]] - a)
		var area: float = n.length()
		if area < 1.0e-9:
			continue
		n /= area
		for c: int in 3:
			_piano(q[punto_di[t[c]]], n, -n.dot(a), area)
			var u: int = punto_di[t[c]]
			var v: int = punto_di[t[(c + 1) % 3]]
			var k := Vector2i(mini(u, v), maxi(u, v))
			bordi[k] = [] if bordi.has(k) else [u, v, n]
	for k: Vector2i in bordi:      # un bordo libero (il filo di un'ala sottile) costa caro da muovere
		var b: Array = bordi[k]
		if b.is_empty():
			continue
		var lato: Vector3 = dove[b[1]] - dove[b[0]]
		var m: Vector3 = lato.cross(b[2]).normalized()
		for u: int in [b[0], b[1]]:
			_piano(q[u], m, -m.dot(dove[b[0]]), lato.length_squared() * 2.0)
	var giri: int = 0
	while facce.size() > voluti and giri < 40:
		giri += 1
		var attorno: Array[PackedInt32Array] = []
		attorno.resize(dove.size())
		for f: int in facce.size():
			for c: int in 3:
				attorno[punto_di[facce[f][c]]].append(f)
		var scelte: Array = []
		var visti: Dictionary = {}
		for t: PackedInt32Array in facce:
			for c: int in 3:
				var u: int = punto_di[t[c]]
				var v: int = punto_di[t[(c + 1) % 3]]
				var k := Vector2i(mini(u, v), maxi(u, v))
				if visti.has(k):
					continue
				visti[k] = true
				var cu: float = _errore(q[u], q[v], dove[v])
				var cv: float = _errore(q[u], q[v], dove[u])
				scelte.append([cu, u, v] if cu <= cv else [cv, v, u])
		scelte.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		var fermi: Dictionary = {}
		var tolte: Dictionary = {}
		var restano: int = facce.size()
		for s: Array in scelte.slice(0, maxi(scelte.size() / 2, 64)):
			if restano <= voluti:
				break
			var via: int = s[1]
			var resta: int = s[2]
			if fermi.has(via) or fermi.has(resta):
				continue
			var mappa: Dictionary = {}       # texture di `via` -> texture di `resta`, dalle facce che li hanno tutti e due
			var spare: int = -1
			var rovescia: bool = false
			for f: int in attorno[via]:
				var t: PackedInt32Array = facce[f]
				var mio: int = -1
				var suo: int = -1
				for c: int in 3:
					if punto_di[t[c]] == via:
						mio = t[c]
					elif punto_di[t[c]] == resta:
						suo = t[c]
				if suo >= 0:
					mappa[mio] = suo
					spare = suo
				else:
					var p: Array[Vector3] = [dove[punto_di[t[0]]], dove[punto_di[t[1]]], dove[punto_di[t[2]]]]
					var prima: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
					for c: int in 3:
						if punto_di[t[c]] == via:
							p[c] = dove[resta]
					var dopo: Vector3 = (p[1] - p[0]).cross(p[2] - p[0])
					if prima.dot(dopo) < 0.15 * prima.length() * dopo.length():
						rovescia = true
						break
			if rovescia or spare < 0:
				continue
			for f: int in attorno[via]:
				var t: PackedInt32Array = facce[f]
				var ha: bool = false
				for c: int in 3:
					ha = ha or punto_di[t[c]] == resta
				if ha:
					tolte[f] = true
					restano -= 1
				else:
					for c: int in 3:
						if punto_di[t[c]] == via:
							t[c] = mappa.get(t[c], spare)
					facce[f] = t
				for c: int in 3:
					fermi[punto_di[t[c]]] = true
			fermi[via] = true
			fermi[resta] = true
			for i: int in 10:
				q[resta][i] += q[via][i]
		if tolte.is_empty():
			break
		var nuove: Array[PackedInt32Array] = []
		for f: int in facce.size():
			if not tolte.has(f):
				nuove.append(facce[f])
		facce = nuove
	var fuori := PackedInt32Array()
	for t: PackedInt32Array in facce:
		fuori.append_array(t)
	return fuori


func _piano(q: PackedFloat64Array, n: Vector3, d: float, peso: float) -> void:
	var v: Array[float] = [n.x, n.y, n.z, d]
	var k: int = 0
	for i: int in 4:
		for j: int in range(i, 4):
			q[k] += v[i] * v[j] * peso
			k += 1


func _errore(a: PackedFloat64Array, b: PackedFloat64Array, p: Vector3) -> float:
	var v: Array[float] = [p.x, p.y, p.z, 1.0]
	var k: int = 0
	var e: float = 0.0
	for i: int in 4:
		for j: int in range(i, 4):
			e += (a[k] + b[k]) * v[i] * v[j] * (1.0 if i == j else 2.0)
			k += 1
	return e


## tiene solo i vertici usati
func _compatta(punti: PackedVector3Array, normali: PackedVector3Array, uv: PackedVector2Array, indici: PackedInt32Array) -> ArrayMesh:
	var nuovo: Dictionary = {}
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var ii := PackedInt32Array()
	for i: int in indici:
		if not nuovo.has(i):
			nuovo[i] = v.size()
			v.append(punti[i])
			n.append(normali[i])
			u.append(uv[i])
		ii.append(nuovo[i])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = u
	a[Mesh.ARRAY_INDEX] = ii
	var maglia := ArrayMesh.new()
	maglia.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return maglia
