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


## 28/12: il «445» si ripeteva su tutti i caccia di classe Fletcher. Tolto dalle immagini (due riquadri dipinti); se la nave si
## ricuoce torna, e vanno ricoperti
func prova_nessun_cacciatorpediniere_porta_il_445() -> void:
	for id: StringName in [&"fletcher", &"sims", &"porter"]:
		var quanti: int = _bianco_a_prua(id)
		nota("%s: %d punti bianchi a prua" % [id, quanti])
		verifica(quanti < 5, "%s: a prua si vede ancora il numero (%d punti bianchi)" % [id, quanti])
	var img: Image = (load(NAVI + "fletcher/fletcher_colore.webp") as Texture2D).get_image()
	img.decompress()
	var k: float = img.get_width() / 2048.0
	for centro: Vector2i in [Vector2i(864, 1879), Vector2i(99, 1038)]:
		var chiaro: float = 0.0
		for y: int in range(-16, 16):
			for x: int in range(-16, 16):
				chiaro = maxf(chiaro, img.get_pixel(int((centro.x + x) * k), int((centro.y + y) * k)).get_luminance())
		verifica(chiaro < 0.5, "il numero del Fletcher è tornato nel riquadro %s" % centro)


func prova_torri_di_ogni_classe() -> void:
	# [a prua, a poppa]: Atlanta otto binate (le due di lato contano a poppa), le giapponesi secondo la classe
	var vere: Dictionary[StringName, Array] = {&"atlanta": [3, 5], &"pensacola": [2, 2], &"takao": [3, 2], &"aoba": [2, 1],
			&"agano": [2, 1], &"oyodo": [2, 0], &"porter": [2, 2], &"sims": [2, 2]}
	for id: StringName in vere:
		var torri: Array = SchedaMezzo.di(id, &"nave").grezza["torri"]
		var prua: int = torri.filter(func(t: Dictionary) -> bool: return t["guarda"] == "prua").size()
		uguale(prua, vere[id][0], "%s: torri di prua" % id)
		uguale(torri.size() - prua, vere[id][1], "%s: torri di poppa" % id)
