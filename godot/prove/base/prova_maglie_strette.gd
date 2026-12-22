extends Prova
## Nel browser i modelli viaggiano nel formato stretto (strumenti/pacchetti/maglie_strette.gd): devono restare gli stessi a vedersi.

const Strette = preload("res://strumenti/pacchetti/maglie_strette.gd")


## una cupola come quelle dei modelli: due superfici, i livelli per la distanza, una tangente storta e una mancante
func _cupola(forma: PrimitiveMesh, larga: bool) -> ArrayMesh:
	var m: ImporterMesh = ImporterMesh.new()
	for i: int in 2:
		var dati: Array = forma.get_mesh_arrays()
		if larga:
			var t: PackedFloat32Array = dati[Mesh.ARRAY_TANGENT]
			for k: int in 4:
				t[400 + k] = 0.6
				t[800 + k] = 0.0
			dati[Mesh.ARRAY_TANGENT] = t
		m.add_surface(Mesh.PRIMITIVE_TRIANGLES, dati, [], {}, null, "pezzo%d" % i)
	m.generate_lods(60.0, 60.0, [])
	return m.get_mesh()


func prova_la_maglia_stretta_e_la_stessa() -> void:
	var forma: SphereMesh = SphereMesh.new()
	forma.radius = 6.0
	forma.height = 12.0
	forma.radial_segments = 96
	forma.rings = 48
	var prima: ArrayMesh = _cupola(forma, true)
	var dopo: ArrayMesh = Strette.stretta(prima)
	verifica(dopo != prima and dopo.get_surface_count() == 2, "le due superfici ci sono ancora")
	for i: int in dopo.get_surface_count():
		verifica(dopo.surface_get_format(i) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES != 0, "la superficie %d è stretta" % i)
		uguale(dopo.surface_get_name(i), "pezzo%d" % i, "il nome della superficie, che Vestito cerca")
		var a: Array = prima.surface_get_arrays(i)
		var b: Array = dopo.surface_get_arrays(i)
		uguale(b[Mesh.ARRAY_INDEX], a[Mesh.ARRAY_INDEX], "gli stessi triangoli")
		var lontano: float = 0.0
		var girata: float = 1.0
		var scarto_uv: float = 0.0
		for k: int in (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size():
			lontano = maxf(lontano, (a[Mesh.ARRAY_VERTEX][k] as Vector3).distance_to(b[Mesh.ARRAY_VERTEX][k]))
			girata = minf(girata, (a[Mesh.ARRAY_NORMAL][k] as Vector3).normalized().dot(b[Mesh.ARRAY_NORMAL][k]))
			scarto_uv = maxf(scarto_uv, (a[Mesh.ARRAY_TEX_UV][k] as Vector2).distance_to(b[Mesh.ARRAY_TEX_UV][k]))
		verifica(lontano < 0.0005, "su 12 metri nessun punto si sposta di mezzo millimetro (%.5f m)" % lontano)
		verifica(girata > 0.9998, "le normali restano dov'erano, entro un grado (%.6f)" % girata)
		verifica(scarto_uv < 0.0001, "la vernice non scivola (%.6f)" % scarto_uv)
		var livelli: Array = RenderingServer.mesh_get_surface(prima.get_rid(), i).get("lods", [])
		var livelli_dopo: Array = RenderingServer.mesh_get_surface(dopo.get_rid(), i).get("lods", [])
		verifica(not livelli.is_empty(), "la prova ha davvero i livelli per la distanza")
		uguale(livelli_dopo, livelli, "gli stessi livelli per la distanza")


func prova_chi_ha_ossa_o_forme_resta_com_e() -> void:
	var forma: BoxMesh = BoxMesh.new()
	var dati: Array = forma.get_mesh_arrays()
	var quanti: int = (dati[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()
	var ossa: PackedInt32Array = PackedInt32Array()
	var pesi: PackedFloat32Array = PackedFloat32Array()
	ossa.resize(quanti * 4)
	pesi.resize(quanti * 4)
	for k: int in quanti:
		pesi[k * 4] = 1.0
	dati[Mesh.ARRAY_BONES] = ossa
	dati[Mesh.ARRAY_WEIGHTS] = pesi
	var pilota: ArrayMesh = ArrayMesh.new()
	pilota.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	verifica(Strette.stretta(pilota) == pilota, "il pilota, che ha le ossa, non si tocca")
	var gia: ArrayMesh = ArrayMesh.new()
	gia.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, forma.get_mesh_arrays(), [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
	verifica(Strette.stretta(gia) == gia, "chi è già stretto nemmeno")
