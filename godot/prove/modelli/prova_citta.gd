extends Prova
## Gli edifici di una città vista dall'aereo: migliaia di copie, quindi pochi triangoli, un materiale solo per tutti e per ognuno una
## copia ancora più semplice da lontano (<nome>_lontana o _lontano), grande uguale perché al cambio non si veda il salto.

const CARTELLA: String = "res://mezzi/citta/"
const TETTO: int = 300
const TETTO_LONTANO: int = 60


func prova_edifici_leggeri_e_un_materiale_solo() -> void:
	verifica(DirAccess.get_directories_at(CARTELLA).has("tokyo"), "c'è Tokyo")
	for id: String in DirAccess.get_directories_at(CARTELLA):
		var foto: Texture2D = load(CARTELLA + "%s/%s_colore.webp" % [id, id]) as Texture2D
		verifica(foto != null and foto.get_width() <= 1024, "%s: una texture sola, non oltre 1024" % id)
		var maglie: Dictionary[String, Mesh] = _maglie(id)
		var materiali: Dictionary = {}
		var riquadri: Dictionary[String, Rect2] = {}
		for nome: String in maglie:
			var m: Mesh = maglie[nome]
			var che: String = "%s/%s" % [id, nome]
			var a: Array = m.surface_get_arrays(0)
			materiali[m.surface_get_material(0).resource_name] = true
			verifica(m.get_surface_count() == 1, "%s: una superficie sola" % che)
			var triangoli: int = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
			var s: AABB = m.get_aabb()
			if _da_vicino(nome) == nome:
				verifica(triangoli > 100 and triangoli <= TETTO, "%s: %d triangoli" % [che, triangoli])
				verifica(absf(s.position.y) < 0.1, "%s poggia a terra (%.2f)" % [che, s.position.y])
				verifica(Vector2(s.get_center().x, s.get_center().z).length() < 0.1, "%s: lo zero è al centro della pianta" % che)
				verifica(maglie.keys().any(func(k: String) -> bool: return k != nome and _da_vicino(k) == nome), "%s ha la copia da lontano" % che)
			else:
				verifica(triangoli <= TETTO_LONTANO, "%s: %d triangoli" % [che, triangoli])
				var v: AABB = maglie[_da_vicino(nome)].get_aabb()
				verifica(s.position.distance_to(v.position) < 0.1 and s.end.distance_to(v.end) < 0.1, "%s è grande come quella vicina" % che)
			verifica(_buchi_dall_alto(a) == 0, "%s: dall'alto si vede dentro in %d punti" % [che, _buchi_dall_alto(a)])
			# il riquadro di texture è dell'edificio: due sullo stesso si vedrebbero con i muri dell'altro
			var uv := Rect2((a[Mesh.ARRAY_TEX_UV] as PackedVector2Array)[0], Vector2.ZERO)
			for p: Vector2 in a[Mesh.ARRAY_TEX_UV] as PackedVector2Array:
				uv = uv.expand(p)
			for altro: String in riquadri:
				verifica(_da_vicino(altro) == _da_vicino(nome) or not uv.intersects(riquadri[altro]), "%s non usa la texture di %s" % [che, altro])
			riquadri[nome] = uv
		verifica(materiali.size() == 1, "%s: un materiale solo per tutti (%s)" % [id, materiali.keys()])
		verifica(maglie.size() >= 8, "%s: %d maglie" % [id, maglie.size()])


func _maglie(id: String) -> Dictionary[String, Mesh]:
	var tutte: Dictionary[String, Mesh] = {}
	var radice_glb: Node = (load(CARTELLA + "%s/%s.glb" % [id, id]) as PackedScene).instantiate()
	for f: Node in radice_glb.find_children("*", "MeshInstance3D", true, false):
		tutte[String(f.name)] = (f as MeshInstance3D).mesh
	radice_glb.free()
	return tutte


func _da_vicino(nome: String) -> String:
	return nome.trim_suffix("_lontana").trim_suffix("_lontano")


## guarda giù da una griglia di punti: se il primo triangolo che si incontra dà la schiena, lì c'è un buco e si vede l'interno
func _buchi_dall_alto(a: Array) -> int:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var fascia := AABB(v[0], Vector3.ZERO)
	for p: Vector3 in v:
		fascia = fascia.expand(p)
	var buchi: int = 0
	for i: int in 24:
		for j: int in 24:
			var da := Vector3(fascia.position.x + fascia.size.x * (i + 0.5) / 24.0, fascia.end.y + 1.0, fascia.position.z + fascia.size.z * (j + 0.5) / 24.0)
			var alto: float = -INF
			var schiena: bool = false
			for k: int in range(0, t.size(), 3):
				var urto: Variant = Geometry3D.ray_intersects_triangle(da, Vector3.DOWN, v[t[k]], v[t[k + 1]], v[t[k + 2]])
				if urto != null and (urto as Vector3).y > alto:
					alto = (urto as Vector3).y
					# in Godot la faccia davanti gira in senso orario
					schiena = (v[t[k + 2]] - v[t[k]]).cross(v[t[k + 1]] - v[t[k]]).y < 0.0
			buchi += int(schiena)
	return buchi
