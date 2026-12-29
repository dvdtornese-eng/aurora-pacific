extends Prova
## 29/12, chi gioca: in cabina del B-29, voltandosi, quasi tutto nero; in quella del C-47 una fessura di cielo attorno al cupolino; il muso a
## vetri del B-17 quasi invisibile; dalla torretta di ventre del B-29, guardando avanti, la mira coperta dalla pancia. Foto: foto_visuali.gd
## e foto_postazioni.gd (--versi)


func _vista(id: String) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.tipo = StringName(id)
	a.metti(Vector3(100.0, 900.0, -200.0), Vector3(0.0, 0.0, -85.0), 85.0)
	a.danni = Danni.prepara(a, Sagome.new(), Armi.new())
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	v.disegna(1.0, 0.016)
	return v


func _verso(giro: int, su: int) -> Vector3:
	return Basis(Vector3.UP, deg_to_rad(-giro)) * (Basis(Vector3.RIGHT, deg_to_rad(su)) * Vector3.FORWARD)


## il colore della vernice che si vede dagli occhi verso `dir` (la prima faccia dal verso buono); alfa 0 = niente vernice davanti
func _colore(pezzi: Array[Dictionary], img: Image, da: Vector3, dir: Vector3) -> Color:
	var vicino_a: float = INF
	var colore: Color = Color(0, 0, 0, 0)
	for q: Dictionary in pezzi:
		var dentro: Transform3D = (q["posa"] as Transform3D).affine_inverse()
		var facce: PackedVector3Array = q["facce"]
		var a: Vector3 = dentro * da
		var b: Vector3 = dentro * (da + dir * 4.0)
		var passo: Vector3 = (b - a).normalized()
		for volta: int in 12:
			var u: Dictionary = (q["rete"] as TriangleMesh).intersect_segment(a, b)
			if u.is_empty():
				break
			var qui: Vector3 = u["position"]
			var k: int = int(u["face_index"]) * 3
			if (facce[k + 2] - facce[k]).cross(facce[k + 1] - facce[k]).dot(passo) >= 0.0:
				a = qui + passo * 0.0005            # di spalle: non si disegna
				continue
			var d: float = da.distance_to(q["posa"] * qui)
			if d < vicino_a:
				vicino_a = d
				var tre: PackedInt32Array = q["dati"][Mesh.ARRAY_INDEX]
				var uv: PackedVector2Array = q["dati"][Mesh.ARRAY_TEX_UV]
				var w: Vector3 = Geometry3D.get_triangle_barycentric_coords(qui, facce[k], facce[k + 1], facce[k + 2])
				var c: Vector2 = uv[tre[k]] * w.x + uv[tre[k + 1]] * w.y + uv[tre[k + 2]] * w.z
				colore = img.get_pixel(clampi(int(fposmod(c.x, 1.0) * img.get_width()), 0, img.get_width() - 1), clampi(int(fposmod(c.y, 1.0) * img.get_height()), 0, img.get_height() - 1))
			break
	return colore


func prova_b29_voltandosi_non_e_tutto_nero() -> void:
	var v: VistaAereo = _vista("b29")
	var img: Image = (load("res://mezzi/aerei/b29/b29_colore.webp") as Texture2D).get_image()
	if img.is_compressed():
		img.decompress()
	var pezzi: Array[Dictionary] = []
	for n: MeshInstance3D in v.find_children("*", "MeshInstance3D", true, false):
		for i: int in n.mesh.get_surface_count():
			var m: Material = n.mesh.surface_get_material(i)
			if n.is_visible_in_tree() and m != null and m.resource_name == "vernice":
				var sola: ArrayMesh = ArrayMesh.new()
				var dati: Array = n.mesh.surface_get_arrays(i)
				sola.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
				pezzi.append({"rete": sola.generate_triangle_mesh(), "facce": sola.get_faces(), "dati": dati,
					"posa": v.global_transform.affine_inverse() * n.global_transform})
	var neri: int = 0
	var visti: int = 0
	for giro: int in range(160, 201, 4):
		for su: int in range(-4, 17, 4):
			var c: Color = _colore(pezzi, img, v.punto(&"occhi"), _verso(giro, su))
			if c.a > 0.0:
				visti += 1
				neri += int(c.get_luminance() < 0.2)
	nota("b29 voltandosi: neri %d/%d" % [neri, visti])
	verifica(visti > 40 and neri <= visti * 0.15, "b29, cabina: guardando indietro è quasi tutto nero (%d raggi su %d): ritocca.py, paratia" % [neri, visti])
	v.free()


func prova_c47_niente_cielo_attorno_al_cupolino() -> void:
	var v: VistaAereo = _vista("c47")
	var campo: CampoVisivo = CampoVisivo.new(v, false)
	var cielo: int = 0
	var raggi: int = 0
	for giro: int in range(140, 201, 3):
		for su: int in range(18, 49, 3):
			raggi += 1
			cielo += int(campo.nel_vuoto(v.punto(&"occhi"), _verso(giro, su)))
	nota("c47 attorno al cupolino: cielo %d/%d" % [cielo, raggi])
	verifica(cielo == 0, "c47, cabina: indietro in alto si vede il cielo attorno al cupolino (%d raggi su %d)" % [cielo, raggi])
	v.free()


## il B-17E aveva il muso a vetri coi telai: senza, da fuori e da dentro pareva non ci fosse niente
func prova_b17_muso_a_vetri_si_vede() -> void:
	var v: VistaAereo = _vista("b17")
	var vetro: MeshInstance3D = v.find_child("Vetro", true, false) as MeshInstance3D
	verifica(vetro != null, "b17: manca il Vetro")
	if vetro != null:
		var m: ShaderMaterial = vetro.get_surface_override_material(0) as ShaderMaterial
		var messo: Variant = m.get_shader_parameter(&"muso_z")
		var fino: float = -1e9 if messo == null else messo
		var davanti: int = 0
		for p: Vector3 in vetro.mesh.get_faces():
			davanti += int((v.global_transform.affine_inverse() * vetro.global_transform * p).z < fino)
		verifica(davanti > 1000, "b17: il vetro del muso non ha i suoi telai (scheda «vetro_muso»), punti presi %d" % davanti)
		if messo != null:
			verifica(m.get_shader_parameter(&"muso_spicchi") >= 6.0 and m.get_shader_parameter(&"muso_velo") >= 0.15, "b17: muso a vetri troppo trasparente")
	var altro: VistaAereo = _vista("b29")
	var m29: ShaderMaterial = (altro.find_child("Vetro", true, false) as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
	verifica(m29.get_shader_parameter(&"muso_z") == null, "i telai del B-17 sono finiti sui vetri di un altro aereo")
	v.free()
	altro.free()


## si guarda da sotto le canne: la mira (un grado e mezzo attorno al centro) è libera e le canne restano sullo schermo
func prova_b29_dal_ventre_la_mira_e_libera() -> void:
	var v: VistaAereo = _vista("b29")
	var a: Aereo = v.mezzo as Aereo
	var n: int = (v.scheda.grezza["torrette_mobili"] as Array).find("LOWER AFT TURRET") + 1
	var canne: MeshInstance3D = v.find_child("Canne_%d" % n, true, false) as MeshInstance3D
	for dove: Vector3 in [Vector3(0, -0.04, -1), Vector3(0, -0.3, -1), Vector3(0.7, -0.04, -0.7), Vector3(-0.7, -0.04, -0.7), Vector3(1, -0.04, 0),
			Vector3(-1, -0.04, 0), Vector3(0, -0.35, 1), Vector3(0, -0.7, 0.7)]:
		dove = dove.normalized()
		for t: Armi.Torretta in (a.danni as Danni).armamento.torrette:
			if t.nome == "LOWER AFT TURRET":
				t.verso = a.assetto * dove
		for i: int in 3:
			v.disegna(1.0, 1.0)
		var qui: Transform3D = v.global_transform.affine_inverse()
		var occhio: Vector3 = qui * v.occhio_alle_canne("LOWER AFT TURRET", v.global_basis * dove)
		var campo: CampoVisivo = CampoVisivo.new(v, false)
		var lato: Vector3 = dove.cross(Vector3.UP).normalized()
		var su: Vector3 = lato.cross(dove).normalized()
		var coperti: int = 0
		for x: int in range(-2, 3):
			for y: int in range(-2, 3):
				coperti += int(not campo.nel_vuoto(occhio, (dove + lato * x * 0.012 + su * y * 0.012).normalized()))
		var avanti: bool = dove.z < -0.5
		nota("b29 ventre verso %s: coperti %d/25" % [dove, coperti])
		verifica(coperti == 0, "b29, ventre: guardando %s la lamiera copre la mira (%d raggi su 25)" % [dove, coperti])
		if avanti:                              # davanti l'occhio è chino sotto la pancia: le canne restano appena sopra lo schermo
			continue
		var sole: TriangleMesh = canne.mesh.generate_triangle_mesh()
		var dentro: Transform3D = (qui * canne.global_transform).affine_inverse()
		var in_vista: int = 0
		for x: int in range(-40, 41):
			for y: int in range(34, 58):        # la fascia alta dello schermo, di mezzo grado in mezzo grado
				var raggio: Vector3 = Basis(lato, deg_to_rad(y * 0.5)) * (Basis(su, deg_to_rad(x * 0.25)) * dove)
				in_vista += int(not sole.intersect_segment(dentro * occhio, dentro * (occhio + raggio * 4.0)).is_empty())
		nota("b29 ventre verso %s: canne in vista %d raggi" % [dove, in_vista])
		verifica(in_vista >= 3, "b29, ventre: guardando %s le mitragliatrici escono dallo schermo" % dove)
	v.free()
