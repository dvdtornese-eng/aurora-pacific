extends Prova
## 23/12 «ogni nave il suo modello»: le navi ricavate dal Fletcher non portano il suo numero «445» a prua, e le classi che
## si riconoscono dalle torri ne hanno quante ne avevano le vere (strumenti/modelli/parente.py, ricette/parenti.json).

const NAVI: String = "res://mezzi/navi/"


## quanti punti bianchi (le cifre dipinte) si vedono sui fianchi di prua, fra un metro e tre e mezzo sul mare
func _bianco_a_prua(id: StringName) -> int:
	var immagine: Image = Image.load_from_file(ProjectSettings.globalize_path(NAVI + "fletcher/fletcher_colore.webp"))
	var s: SchedaMezzo = SchedaMezzo.di(id, &"nave")
	var n: Node3D = (load(s.scena) as PackedScene).instantiate() as Node3D
	radice.add_child(n)
	var quanti: int = 0
	var pesi: PackedVector3Array = PackedVector3Array()
	for a: int in 8:
		for b: int in 8 - a:
			pesi.append(Vector3(a + 0.33, b + 0.33, 7.34 - a - b) / 8.0)
	var lungo: float = s.misure.z / 114.84                               # la prua è verso z negativa
	for m: MeshInstance3D in n.get_node("Vicino").find_children("*", "MeshInstance3D", true, false):
		if m.name.begins_with("Torre_"):
			continue
		for i: int in m.mesh.get_surface_count():
			var dati: Array = m.mesh.surface_get_arrays(i)
			var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
			var uv: PackedVector2Array = dati[Mesh.ARRAY_TEX_UV]
			var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
			for t: int in range(0, indici.size(), 3):
				for peso: Vector3 in pesi:                                       # una griglia sul triangolo: le cifre sono sottili
					var p: Vector3 = punti[indici[t]] * peso.x + punti[indici[t + 1]] * peso.y + punti[indici[t + 2]] * peso.z
					p = m.global_transform * p
					if absf(p.x) < 0.5 or p.y < 1.3 or p.y > 3.1 or -p.z < 47.0 * lungo or -p.z > 52.3 * lungo:
						continue
					var u: Vector2 = uv[indici[t]] * peso.x + uv[indici[t + 1]] * peso.y + uv[indici[t + 2]] * peso.z
					var c: Color = immagine.get_pixel(int(fposmod(u.x, 1.0) * (immagine.get_width() - 1)), int(fposmod(u.y, 1.0) * (immagine.get_height() - 1)))
					if c.get_luminance() > 0.7:
						quanti += 1
	n.queue_free()
	return quanti


func prova_il_numero_del_fletcher_resta_solo_a_lui() -> void:
	var suo: int = _bianco_a_prua(&"fletcher")
	nota("punti bianchi a prua del fletcher: %d" % suo)
	verifica(suo > 40, "fletcher: il «445» non si trova più dove la prova lo cerca (%d punti bianchi)" % suo)
	for id: StringName in [&"sims", &"porter"]:
		var quanti: int = _bianco_a_prua(id)
		nota("%s: %d" % [id, quanti])
		verifica(quanti < 5, "%s: a prua si vede ancora il numero di un'altra nave (%d punti bianchi)" % [id, quanti])


func prova_torri_di_ogni_classe() -> void:
	# [a prua, a poppa]: Atlanta otto binate (le due di lato contano a poppa), le giapponesi secondo la classe
	var vere: Dictionary[StringName, Array] = {&"atlanta": [3, 5], &"pensacola": [2, 2], &"takao": [3, 2], &"aoba": [2, 1],
			&"agano": [2, 1], &"oyodo": [2, 0], &"porter": [2, 2], &"sims": [2, 2]}
	for id: StringName in vere:
		var torri: Array = SchedaMezzo.di(id, &"nave").grezza["torri"]
		var prua: int = torri.filter(func(t: Dictionary) -> bool: return t["guarda"] == "prua").size()
		uguale(prua, vere[id][0], "%s: torri di prua" % id)
		uguale(torri.size() - prua, vere[id][1], "%s: torri di poppa" % id)
