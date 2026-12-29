extends SceneTree
## Le copie leggere degli aerei fermi sul campo (mezzi/parcheggio/): dalla sagoma lontana vera di ognuno, meno triangoli e un livello
## ancora più povero per quando è lontano. La vernice è quella della sagoma. Uso, dalla cartella godot/:
##   godot --headless --path . -s strumenti/mondo/cuoci_fermi.gd

const AEREI: Array[String] = ["f4f", "sbd", "tbf", "pby", "c47", "a6m", "d3a", "b5n"]
const VICINI: int = 900            ## triangoli da vicino (sotto i 300 non è più un aereo)
const LONTANI: int = 350           ## oltre i seicento metri, dove è largo pochi pixel
const CAMBIO: float = 0.6          ## la «misura dell'errore» del livello lontano: decide a che distanza Godot lo prende


func _init() -> void:
	for a: String in AEREI:
		var scena: Node = (load("res://mezzi/aerei/%s/%s_lontano.glb" % [a, a]) as PackedScene).instantiate()
		var maglia: MeshInstance3D = (scena if scena is MeshInstance3D else scena.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D
		var sposta: Transform3D = Transform3D.IDENTITY
		var n: Node = maglia
		while n != null:
			sposta = (n as Node3D).transform * sposta
			n = n.get_parent()
		var m: ArrayMesh = _leggera((maglia.mesh as ArrayMesh).surface_get_arrays(0), sposta)
		var via: String = "res://effetti/agenti/modelli/fermo_%s.res" % a
		ResourceSaver.save(m, via, ResourceSaver.FLAG_COMPRESS)
		print(a, ": ", m.surface_get_array_index_len(0) / 3, " triangoli, ", m.surface_get_array_len(0), " vertici, ", FileAccess.get_file_as_bytes(via).size(), " byte")
		scena.free()
	quit()


## prima si saldano i vertici per posizione (in F4F e D3A le facce non li condividono): la vernice scivola un poco, a quelle misure non
## si vede. Poi restano solo i vertici usati
func _leggera(arr: Array, sposta: Transform3D) -> ArrayMesh:
	var posti: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var tutti: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var primo: Dictionary[Vector3, int] = {}
	var saldati: PackedInt32Array = []
	for i: int in tutti:
		var k: Vector3 = posti[i].snappedf(0.002)
		if not primo.has(k):
			primo[k] = i
		saldati.append(primo[k])
	var vicini: PackedInt32Array = _meno(arr, saldati, VICINI, 300)
	if vicini.is_empty():
		vicini = _meno(arr, tutti, VICINI, 300)
	var lontani: PackedInt32Array = _meno(arr, saldati, LONTANI, 60)
	if lontani.is_empty():
		lontani = _meno(arr, tutti, LONTANI, 60)
	var normali: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
	var nuovo: Dictionary[int, int] = {}
	var p: PackedVector3Array = []
	var nn: PackedVector3Array = []
	var t: PackedVector2Array = []
	var liste: Array[PackedInt32Array] = []
	for lista: PackedInt32Array in [vicini, lontani]:
		var rifatta: PackedInt32Array = []
		for i: int in lista:
			if not nuovo.has(i):
				nuovo[i] = p.size()
				p.append(sposta * posti[i])
				nn.append((sposta.basis * normali[i]).normalized())
				t.append(uv[i])
			rifatta.append(nuovo[i])
		liste.append(rifatta)
	var b: Array = []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = p
	b[Mesh.ARRAY_NORMAL] = nn
	b[Mesh.ARRAY_TEX_UV] = t
	b[Mesh.ARRAY_INDEX] = liste[0]
	var st: SurfaceTool = SurfaceTool.new()              # le tangenti, per la vernice
	st.create_from_arrays(b)
	st.generate_tangents()
	var finale: Array = st.commit_to_arrays()
	b[Mesh.ARRAY_TANGENT] = finale[Mesh.ARRAY_TANGENT] if (finale[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() == p.size() else null
	var m: ArrayMesh = ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, [], {CAMBIO: liste[1]} if not liste[1].is_empty() else {})
	return m


## il livello di dettaglio più ricco fra `almeno` e `al_massimo` triangoli, o vuoto
func _meno(arr: Array, indici: PackedInt32Array, al_massimo: int, almeno: int) -> PackedInt32Array:
	var prova: Array = arr.duplicate()
	prova[Mesh.ARRAY_INDEX] = indici
	var im: ImporterMesh = ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, prova)
	im.generate_lods(60.0, 25.0, [])
	for i: int in im.get_surface_lod_count(0):
		var meno: PackedInt32Array = im.get_surface_lod_indices(0, i)
		if meno.size() <= al_massimo * 3 and meno.size() >= almeno * 3:
			return meno
	return PackedInt32Array()
