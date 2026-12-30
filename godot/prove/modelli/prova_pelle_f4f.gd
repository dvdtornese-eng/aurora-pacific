extends Prova
## Il Wildcat si guarda da vicino: sull'ala devono restare i chiodi e i giunti dell'originale, non una tinta liscia a piastrelle.
## Si campiona il dorso dell'ala (i triangoli che guardano in su) nelle mappe delle normali e del colore.

const CARTELLA: String = "res://mezzi/aerei/f4f/"


func prova_chiodi_sull_ala() -> void:
	var n: Node3D = (load(CARTELLA + "f4f.tscn") as PackedScene).instantiate() as Node3D
	radice.add_child(n)
	var corpo: MeshInstance3D = n.get_node("Vicino").find_child("Corpo", true, false) as MeshInstance3D
	for coda: String in ["", "_telefono"]:
		var rilievo: Image = _immagine("f4f_normali%s.webp" % coda)
		var colore: Image = _immagine("f4f_colore%s.webp" % coda)
		var mossi: int = 0
		var macchiati: int = 0
		var tutti: int = 0
		for uv: PackedVector2Array in _ala(corpo):
			var passo: Vector2 = Vector2(3.0 / rilievo.get_width(), 0.0)                  # tre punti più in là sulla mappa
			for i: int in 24:
				var a: float = fposmod(i * 0.618, 1.0)
				var b: float = fposmod(i * 0.381 + 0.17, 1.0)
				if a + b > 1.0:
					a = 1.0 - a
					b = 1.0 - b
				var q: Vector2 = uv[0] + (uv[1] - uv[0]) * a + (uv[2] - uv[0]) * b
				var k: Color = _punto(rilievo, q)
				tutti += 1
				mossi += int(Vector2(k.r - 0.5, k.g - 0.5).length() > 0.06)
				macchiati += int(absf(_punto(colore, q).get_luminance() - _punto(colore, q + passo).get_luminance()) > 0.02)
		var parte_mossa: float = float(mossi) / maxi(1, tutti)
		var parte_macchiata: float = float(macchiati) / maxi(1, tutti)
		nota("f4f ala%s: rilievo %.3f, dettaglio del colore %.3f (%d punti)" % [coda, parte_mossa, parte_macchiata, tutti])
		verifica(parte_mossa > 0.12, "f4f: sull'ala%s non ci sono più chiodi e giunti (%.3f)" % [coda, parte_mossa])
		verifica(parte_macchiata > 0.1, "f4f: l'ala%s è una tinta liscia (%.3f)" % [coda, parte_macchiata])


func _immagine(nome: String) -> Image:
	var i: Image = Image.load_from_file(ProjectSettings.globalize_path(CARTELLA + nome))
	i.convert(Image.FORMAT_RGB8)
	return i


func _punto(i: Image, uv: Vector2) -> Color:
	return i.get_pixel(clampi(int(uv.x * i.get_width()), 0, i.get_width() - 1), clampi(int(uv.y * i.get_height()), 0, i.get_height() - 1))


## le UV dei triangoli del dorso dell'ala: fra la radice e l'estremità, facce che guardano in su
func _ala(corpo: MeshInstance3D) -> Array[PackedVector2Array]:
	var fuori: Array[PackedVector2Array] = []
	for s: int in corpo.mesh.get_surface_count():
		var dati: Array = corpo.mesh.surface_get_arrays(s)
		var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
		var normali: PackedVector3Array = dati[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = dati[Mesh.ARRAY_TEX_UV]
		var indici: PackedInt32Array = dati[Mesh.ARRAY_INDEX]
		for t: int in range(0, indici.size(), 3):
			var a: int = indici[t]
			var b: int = indici[t + 1]
			var c: int = indici[t + 2]
			var mezzo: Vector3 = (punti[a] + punti[b] + punti[c]) / 3.0
			if absf(mezzo.x) > 1.2 and absf(mezzo.x) < 4.8 and normali[a].y > 0.9 and mezzo.y < 0.6:
				fuori.append(PackedVector2Array([uv[a], uv[b], uv[c]]))
	return fuori


## le viti della cabina stanno in fila lungo il bordo: a griglia, da vicino, erano pois su tettuccio e poggiatesta
func prova_cabina_senza_pois() -> void:
	var testo: String = FileAccess.get_file_as_string("res://mezzi/materiali/abitacolo.gdshaderinc")
	verifica(testo.contains("una sola fila di viti") and not testo.contains("fract(p * 17.0)"), "cabina: le viti sono tornate a griglia su tutta la superficie")
