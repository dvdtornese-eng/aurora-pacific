extends RefCounted
## Attrezzi sulle maglie dei modelli veri, usati all'importazione (frantuma_normali.gd) e dallo spaccapezzi (frantuma.gd).
## Non costruisce modelli: calcola quello che al file manca (normali e tangenti) senza spostare un solo vertice.

## sopra questo angolo tra due facce lo spigolo resta vivo
const PIEGA_GRADI := 62.0


## Ritorna gli array della superficie con le normali (con gli spigoli vivi) e le tangenti. I vertici si sdoppiano solo
## dove le normali delle facce sono troppo diverse.
static func con_normali(a: Array) -> Array:
	var pos: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
	var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	if idx.is_empty():
		idx.resize(pos.size())
		for i: int in pos.size():
			idx[i] = i
	# vertici nello stesso punto (cuciture delle UV) contano come uno
	var saldati: Dictionary[Vector3i, int] = {}
	var punto: PackedInt32Array = []
	punto.resize(pos.size())
	for i: int in pos.size():
		var k := Vector3i((pos[i] * 20000.0).round())
		if not saldati.has(k):
			saldati[k] = saldati.size()
		punto[i] = saldati[k]
	var facce: PackedVector3Array = []
	facce.resize(idx.size() / 3)
	var attorno: Array[PackedInt32Array] = []
	attorno.resize(saldati.size())
	for f: int in facce.size():
		var p0: Vector3 = pos[idx[f * 3]]
		# in Godot la faccia davanti gira in senso orario
		facce[f] = (pos[idx[f * 3 + 2]] - p0).cross(pos[idx[f * 3 + 1]] - p0)
		for c: int in 3:
			attorno[punto[idx[f * 3 + c]]].append(f)
	var soglia: float = cos(deg_to_rad(PIEGA_GRADI))
	var nuovi_pos: PackedVector3Array = []
	var nuovi_uv: PackedVector2Array = []
	var nuovi_n: PackedVector3Array = []
	var nuovi_idx: PackedInt32Array = []
	var fatti: Dictionary[Vector4i, int] = {}
	for f: int in facce.size():
		var mia: Vector3 = facce[f].normalized()
		for c: int in 3:
			var v: int = idx[f * 3 + c]
			var somma := Vector3.ZERO
			for g: int in attorno[punto[v]]:
				if facce[g].normalized().dot(mia) > soglia:
					somma += facce[g]
			var n: Vector3 = somma.normalized() if somma.length_squared() > 1e-20 else mia
			var k := Vector4i(v, roundi(n.x * 500.0), roundi(n.y * 500.0), roundi(n.z * 500.0))
			if not fatti.has(k):
				fatti[k] = nuovi_pos.size()
				nuovi_pos.append(pos[v])
				nuovi_uv.append(uv[v])
				nuovi_n.append(n)
			nuovi_idx.append(fatti[k])
	var fuori: Array = []
	fuori.resize(Mesh.ARRAY_MAX)
	fuori[Mesh.ARRAY_VERTEX] = nuovi_pos
	fuori[Mesh.ARRAY_TEX_UV] = nuovi_uv
	fuori[Mesh.ARRAY_NORMAL] = nuovi_n
	fuori[Mesh.ARRAY_INDEX] = nuovi_idx
	var st := SurfaceTool.new()
	st.create_from_arrays(fuori)
	st.generate_tangents()
	return st.commit_to_arrays()
