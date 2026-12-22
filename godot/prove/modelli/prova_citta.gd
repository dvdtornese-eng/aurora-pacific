extends Prova
## Gli edifici di una città vista dall'aereo: migliaia di copie, quindi pochi triangoli e un materiale solo per tutti.

const CARTELLA: String = "res://mezzi/citta/"
const TETTO: int = 300


func prova_edifici_leggeri_e_un_materiale_solo() -> void:
	var citta: PackedStringArray = DirAccess.get_directories_at(CARTELLA)
	verifica(citta.has("tokyo"), "c'è Tokyo")
	for id: String in citta:
		var radice_glb: Node = (load(CARTELLA + "%s/%s.glb" % [id, id]) as PackedScene).instantiate()
		var foto: Texture2D = load(CARTELLA + "%s/%s_colore.webp" % [id, id]) as Texture2D
		verifica(foto != null and foto.get_width() <= 1024, "%s: una texture sola, non oltre 1024" % id)
		var materiali: Dictionary = {}
		var riquadri: Dictionary = {}
		for f: Node in radice_glb.find_children("*", "MeshInstance3D", true, false):
			var m: Mesh = (f as MeshInstance3D).mesh
			verifica(m.get_surface_count() == 1, "%s/%s: una superficie sola" % [id, f.name])
			var a: Array = m.surface_get_arrays(0)
			materiali[m.surface_get_material(0).resource_name] = true
			var triangoli: int = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			verifica(triangoli > 60 and triangoli <= TETTO, "%s/%s: %d triangoli" % [id, f.name, triangoli])
			var s: AABB = m.get_aabb()
			verifica(absf(s.position.y) < 0.6, "%s/%s poggia a terra (%.2f)" % [id, f.name, s.position.y])
			verifica(Vector2(s.get_center().x, s.get_center().z).length() < 1.0, "%s/%s: lo zero è al centro della pianta" % [id, f.name])
			# il riquadro di texture è suo: due edifici sullo stesso si vedrebbero con i muri dell'altro
			var uv := Rect2((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[0], Vector2.ZERO)
			for p: Vector2 in a[Mesh.ARRAY_TEX_UV] as PackedVector2Array:
				uv = uv.expand(p)
			for altro: String in riquadri:
				verifica(not uv.intersects(riquadri[altro] as Rect2), "%s/%s non usa la texture di %s" % [id, f.name, altro])
			riquadri[String(f.name)] = uv
		verifica(materiali.size() == 1, "%s: un materiale solo per tutti (%s)" % [id, materiali.keys()])
		verifica(riquadri.size() >= 4, "%s: %d edifici" % [id, riquadri.size()])
		radice_glb.free()
