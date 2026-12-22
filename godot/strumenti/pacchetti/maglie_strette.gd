@tool
extends EditorScenePostImport
## Le maglie dei modelli nel formato stretto di Godot: 16 byte a punto invece di 28, senza differenze che si vedano (un punto si sposta al
## massimo di 1/65535 della lunghezza del pezzo: 4 mm su una portaerei, un quinto di millimetro su un caccia).
## L'importatore di Godot lo farebbe da solo, ma rinuncia per la maglia intera se anche un solo punto ha la tangente non ad angolo retto con la
## normale, e nei modelli di Meshy ce n'è sempre qualcuno: qui quelle tangenti si raddrizzano. Lo mette `esporta.mjs` nella copia per il browser.

const STRETTO: int = Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES


func _post_import(scena: Node) -> Object:
	var fatte: Dictionary[Mesh, Mesh] = {}
	for m: MeshInstance3D in scena.find_children("*", "MeshInstance3D", true, false):
		var maglia: ArrayMesh = m.mesh as ArrayMesh
		if maglia == null:
			continue
		if not fatte.has(maglia):
			fatte[maglia] = stretta(maglia)
		m.mesh = fatte[maglia]
	return scena


## la stessa maglia nel formato stretto; quella di prima se ha ossa o forme (il formato stretto non le ammette) o se è già stretta
static func stretta(m: ArrayMesh) -> ArrayMesh:
	if m.get_blend_shape_count() > 0:
		return m
	var larghe: int = 0
	for i: int in m.get_surface_count():
		var formato: int = m.surface_get_format(i)
		if formato & (Mesh.ARRAY_FORMAT_BONES | Mesh.ARRAY_FORMAT_WEIGHTS) or m.surface_get_primitive_type(i) != Mesh.PRIMITIVE_TRIANGLES:
			return m
		larghe += int(formato & STRETTO == 0)
	if larghe == 0:
		return m
	var nuova: ArrayMesh = ArrayMesh.new()
	nuova.resource_name = m.resource_name
	for i: int in m.get_surface_count():
		var dati: Array = m.surface_get_arrays(i)
		raddrizza(dati)
		var formato: int = m.surface_get_format(i)
		# solo i canali su misura e il modo di aggiornarli: il resto lo deduce Godot dai dati
		var altri: int = formato & ((Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM_BASE) | Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)
		nuova.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati, [], _livelli(m, i), altri | STRETTO)
		nuova.surface_set_name(i, m.surface_get_name(i))
		nuova.surface_set_material(i, m.surface_get_material(i))
	nuova.custom_aabb = m.custom_aabb
	nuova.lightmap_size_hint = m.lightmap_size_hint
	if m.shadow_mesh != null:
		nuova.shadow_mesh = stretta(m.shadow_mesh)
	for nome: StringName in m.get_meta_list():
		nuova.set_meta(nome, m.get_meta(nome))
	return nuova


## porta ogni tangente ad angolo retto con la sua normale; a chi non ce l'ha (coordinate della texture tutte uguali) ne dà una qualunque
static func raddrizza(dati: Array) -> void:
	if dati[Mesh.ARRAY_TANGENT] == null or dati[Mesh.ARRAY_NORMAL] == null:
		return
	var t: PackedFloat32Array = dati[Mesh.ARRAY_TANGENT]
	var n: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
	for i: int in n.size():
		var su: Vector3 = n[i].normalized() if n[i].length_squared() > 0.0 else Vector3.UP
		var v: Vector3 = Vector3(t[i * 4], t[i * 4 + 1], t[i * 4 + 2])
		v -= su * v.dot(su)
		if v.length_squared() < 1e-6:
			v = su.cross(Vector3.RIGHT if absf(su.x) < 0.9 else Vector3.UP)
		v = v.normalized()
		n[i] = su
		t[i * 4] = v.x
		t[i * 4 + 1] = v.y
		t[i * 4 + 2] = v.z
	dati[Mesh.ARRAY_TANGENT] = t
	dati[Mesh.ARRAY_NORMAL] = n


## le versioni con meno triangoli che Godot ha preparato per quando il pezzo è lontano: distanza -> indici
static func _livelli(m: ArrayMesh, i: int) -> Dictionary:
	var fuori: Dictionary = {}
	var s: Dictionary = RenderingServer.mesh_get_surface(m.get_rid(), i)
	for l: Dictionary in s.get("lods", []):
		var byte: PackedByteArray = l["index_data"]
		var indici: PackedInt32Array = PackedInt32Array()
		if int(s["vertex_count"]) > 65536:
			indici = byte.to_int32_array()
		else:
			indici.resize(byte.size() / 2)
			for k: int in indici.size():
				indici[k] = byte.decode_u16(k * 2)
		fuori[l["edge_length"]] = indici
	return fuori
