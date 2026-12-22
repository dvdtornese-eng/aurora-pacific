extends Prova
## L'atollo di Midway senza scheda grafica: le quote lette dalla simulazione e quelle disegnate, le piste, il mare, niente
## coni o gradini, niente piante dove non devono stare, erba bassa, e l'origine mobile.

const DATI := "res://isole/dati/midway/"


func _monta(profilo: String = "high") -> Isole:
	var n := (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
	radice.add_child(n)
	n.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	return n


## punti di una pista ogni 25 m per il lungo e 15 di traverso, fino al bordo dell'asfalto
func _sulla_pista(p: Dictionary) -> PackedVector2Array:
	var c := Vector2(p["centro"][0], p["centro"][1])
	var d := Vector2(p["direzione"][0], p["direzione"][1])
	var t := Vector2(-d.y, d.x)
	var punti := PackedVector2Array()
	var u: float = -float(p["lunghezza"]) / 2.0
	while u <= float(p["lunghezza"]) / 2.0:
		var v: float = -float(p["larghezza"]) / 2.0
		while v <= float(p["larghezza"]) / 2.0:
			punti.append(c + d * u + t * v)
			v += 15.0
		u += 25.0
	return punti


## la mappa come la legge la simulazione: interi a 16 bit, righe da nord a sud, byte basso prima
func _quota_del_contratto(m: Dictionary, byte: PackedByteArray, x: float, z: float) -> float:
	var i: int = int((x - float(m["rettangolo"][0])) / float(m["passo"]))
	var j: int = int((z - float(m["rettangolo"][1])) / float(m["passo"]))
	return lerpf(m["quota_min"], m["quota_max"], byte.decode_u16((j * int(m["lati"][0]) + i) * 2) / 65535.0)


func prova_la_mappa_rispetta_il_contratto() -> void:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/mappe/midway.json"))
	for campo: String in ["rettangolo", "passo", "quota_min", "quota_max", "file", "piste", "punti", "lati"]:
		verifica(m.has(campo), "in midway.json manca «%s»" % campo)
	var byte: PackedByteArray = FileAccess.get_file_as_bytes("res://dati/mappe/" + String(m["file"]))
	uguale(byte.size(), int(m["lati"][0]) * int(m["lati"][1]) * 2, "midway.bin ha due byte per campione")
	vicino(float(m["lati"][0]) * float(m["passo"]), m["rettangolo"][2], 0.01, "passo e lati coprono il rettangolo")
	uguale((m["piste"] as Array).size(), 3, "Eastern Island ha tre piste")
	var lunghe: Array[float] = []
	for p: Dictionary in m["piste"]:
		lunghe.append(p["lunghezza"])
		vicino(p["larghezza"], 91.0, 1.0, "pista «%s» larga 300 piedi" % p["nome"])
	lunghe.sort()
	uguale(lunghe, [990.0, 1372.0, 1615.0] as Array[float], "piste di 3.250, 4.500 e 5.300 piedi")
	# la simulazione e il disegno vedono la stessa terra
	var isole: Isole = _monta()
	var peggio: float = 0.0
	for p: Dictionary in m["piste"]:
		for q: Vector2 in _sulla_pista(p):
			var sim: float = _quota_del_contratto(m, byte, q.x, q.y)
			peggio = maxf(peggio, absf(sim - isole.quota(q.x, q.y)))
			vicino(isole.quota(q.x, q.y), p["quota"], 0.08, "pista «%s» piana in %s" % [p["nome"], q])
			if errori.size() > 5:
				return
	verifica(peggio < 0.1, "sulle piste la mappa della simulazione e il disegno coincidono (%.3f m)" % peggio)
	for nome: String in m["punti"]:
		var v: Array = m["punti"][nome]
		if nome != "scivolo_acqua":
			verifica(isole.quota(v[0], v[2]) > 1.0, "il punto «%s» sta sulla terra (%.2f m)" % [nome, isole.quota(v[0], v[2])])
			vicino(isole.quota(v[0], v[2]), v[1], 0.2, "quota scritta del punto «%s»" % nome)


func prova_terra_e_mare_come_a_midway() -> void:
	var isole: Isole = _monta()
	var alta: float = 0.0
	var x: float = -3650.0
	while x < -1400.0:
		var z: float = -950.0
		while z < 1100.0:
			alta = maxf(alta, isole.quota(x, z))
			z += 10.0
		x += 10.0
	verifica(alta > 11.5 and alta < 13.8, "la collinetta di Sand è di circa 42 piedi (%.1f m)" % alta)
	var piatta: float = 0.0
	x = 950.0
	while x < 2700.0:
		var z: float = -1050.0
		while z < 350.0:
			piatta = maxf(piatta, isole.quota(x, z))
			z += 10.0
		x += 10.0
	verifica(piatta >= 2.5 and piatta <= 4.1, "Eastern è piatta, 2-4 m (%.1f m)" % piatta)
	# il mare: laguna bassa, fuori dalla corona cade in fretta, canale dragato a 9 m
	for p: Vector2 in [Vector2(-900, -3200), Vector2(1200, -4200), Vector2(-3000, -3000), Vector2(500, -1800)]:
		var q: float = isole.quota(p.x, p.y)
		verifica(q < -1.2 and q > -15.5, "in laguna il fondo sta fra 2 e 15 m (%s: %.1f)" % [p, q])
	for p: Vector2 in [Vector2(-900, -9150), Vector2(5200, -3200), Vector2(-7000, -3200), Vector2(-900, 2900)]:
		verifica(isole.quota(p.x, p.y) < -40.0, "fuori dall'atollo è fondo (%s: %.1f)" % [p, isole.quota(p.x, p.y)])
	for p: Vector2 in [Vector2(-624, 1000), Vector2(-645, 300), Vector2(-706, -500)]:
		vicino(isole.quota(p.x, p.y), -9.0, 0.8, "il canale dragato in %s" % p)
	verifica(isole.quota(20000.0, 0.0) <= -59.0, "fuori mappa è mare aperto")
	# la corona emersa a nord e a est, sommersa a ovest
	for lato: Array in [[270.0, true], [0.0, true], [190.0, false]]:
		var cima: float = -60.0
		for passo: int in 90:
			var a: float = deg_to_rad(float(lato[0]) - 8.0 + passo % 9 * 2.0)
			var r: float = 4900.0 + (passo / 9) * 80.0
			for k: int in 8:
				var rr: float = r + k * 10.0
				cima = maxf(cima, isole.quota(-900.0 + rr * cos(a), -3200.0 + rr * sin(a)))
		verifica((cima > -0.1) == bool(lato[1]), "corona a %.0f gradi: cima %.2f m" % [lato[0], cima])


func prova_niente_coni_ne_gradini() -> void:
	var isole: Isole = _monta("mobile")
	var coni: int = 0
	var gradino: float = 0.0
	for riquadro: Rect2 in [Rect2(-3700, -1000, 2350, 2150), Rect2(870, -1110, 1880, 1500), Rect2(-180, -90, 450, 520)]:
		var x: float = riquadro.position.x
		while x < riquadro.end.x:
			var z: float = riquadro.position.y
			while z < riquadro.end.y:
				var h: float = isole.quota(x, z)
				if h > 0.3:
					var attorno: float = 0.0
					var interno: bool = true      # sulla riva il terreno scende al mare: un cono è dentro l'isola
					for d: Vector2 in [Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12), Vector2(8.5, 8.5), Vector2(-8.5, -8.5), Vector2(8.5, -8.5), Vector2(-8.5, 8.5)]:
						var vicina: float = isole.quota(x + d.x, z + d.y)
						attorno += vicina / 8.0
						interno = interno and vicina > 0.3
					coni += 1 if interno and h - attorno > 1.2 else 0
					gradino = maxf(gradino, maxf(absf(h - isole.quota(x + 2.0, z)), absf(h - isole.quota(x, z + 2.0))))
				z += 6.0
			x += 6.0
	uguale(coni, 0, "nessuna punta isolata sulle isole")
	verifica(gradino < 1.2, "nessun gradino: in 2 m la quota cambia al massimo di %.2f m" % gradino)


func prova_piante_solo_dove_possono_stare() -> void:
	var isole: Isole = _monta()
	var piante := isole.find_children("*", "PianteIsole", true, false)[0] as PianteIsole
	var mappa: Dictionary = isole.mappa
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATI + "isole.json"))
	var maschere: Array[Array] = []
	for nome: String in info["isole"]:
		var a: Dictionary = info["isole"][nome]
		maschere.append([Rect2(a["x0"], a["z0"], float(a["lati"][0]) * float(a["passo"]), float(a["lati"][1]) * float(a["passo"])),
				GrigliaQuote.apri_gz(DATI + nome + "_maschere.bin"), int(a["lati"][0]), float(a["passo"])])
	var alte: PackedFloat32Array = []
	for specie: int in 5:
		alte.append(piante.altezza_modello(specie))
	# conteggi: in mare, su pista, su strada, erba alta, casuarine fuori da Sand o fuori misura, cespugli alti
	var male: Dictionary[String, int] = {"mare": 0, "pista": 0, "strada": 0, "erba": 0, "casuarina": 0, "cespuglio": 0}
	var quante: PackedInt32Array = [0, 0, 0, 0, 0]
	piante.ogni_pianta(func(specie: int, p: Vector3, scala: float) -> void:
		quante[specie] += 1
		var alto: float = alte[specie] * scala
		for pista: Dictionary in mappa["piste"]:
			var rel := Vector2(p.x - float(pista["centro"][0]), p.z - float(pista["centro"][1]))
			var d := Vector2(pista["direzione"][0], pista["direzione"][1])
			if absf(rel.dot(d)) < float(pista["lunghezza"]) / 2.0 + 1.0 and absf(rel.dot(Vector2(-d.y, d.x))) < float(pista["larghezza"]) / 2.0 + 1.0:
				male["pista"] += 1
		if specie == PianteIsole.ROCCIA:
			return
		if p.y < 0.4 or isole.quota(p.x, p.z) < 0.55:
			male["mare"] += 1
		for m: Array in maschere:
			var r: Rect2 = m[0]
			if r.has_point(Vector2(p.x, p.z)):
				var o: int = (int((p.z - r.position.y) / float(m[3])) * int(m[2]) + int((p.x - r.position.x) / float(m[3]))) * 4
				if (m[1] as PackedByteArray)[o + 2] > 140:       # sopra strade, spiazzi, piazzale
					male["strada"] += 1
		if specie == PianteIsole.ERBA and alto > PianteIsole.ERBA_MASSIMA:
			male["erba"] += 1
		if specie == PianteIsole.CASUARINA and (p.x > -900.0 or alto < 11.0 or alto > 19.0):
			male["casuarina"] += 1
		if specie == PianteIsole.CESPUGLIO and alto > 3.0:
			male["cespuglio"] += 1
	)
	for chiave: String in male:
		uguale(male[chiave], 0, "piante fuori posto o fuori misura: %s" % chiave)
	verifica(quante[PianteIsole.CASUARINA] > 500 and quante[PianteIsole.PALMA] < 40, "casuarine a gruppi e pochissime palme (%d e %d)" % [quante[0], quante[3]])
	nota("casuarine %d, scaevola %d, ciuffi %d, palme %d, blocchi %d" % Array(quante))


func prova_origine_mobile_e_triangoli() -> void:
	for profilo: String in ["high", "mobile"]:
		var isole: Isole = _monta(profilo)
		var terreno := isole.find_children("*", "TerrenoIsole", true, false)[0] as TerrenoIsole
		var camera := Camera3D.new()
		radice.add_child(camera)
		isole.imposta_camera(camera)
		var peggio: int = 0
		for vero: Vector3 in [Vector3(-3500, 1500, 5200), Vector3(3050, 260, 720), Vector3(2560, 21, 40), Vector3(-2330, 32, 110), Vector3(-900, 90, -8150)]:
			Mondo.metti_origine(vero)
			camera.position = Mondo.in_scena(vero)
			terreno.aggiorna(vero)
			peggio = maxi(peggio, terreno.conta().y)
			# ogni piastrella, riportata in coordinate vere, sta dentro il rettangolo della mappa
			for p: Node in terreno.get_children():
				if p.is_queued_for_deletion():
					continue
				var q: Vector3 = Mondo.in_simulazione((p as Node3D).global_position)
				verifica(q.x >= -7301.0 and q.x <= 5500.0 and q.z >= -9501.0 and q.z <= 3300.0, "piastrella fuori posto: %s" % q)
				if errori.size() > 3:
					break
			vicino(isole.quota(1872.0, 75.0), 3.0, 0.08, "la quota non dipende dall'origine")
		# il terreno da solo, tutto attorno (la camera ne vede una parte)
		var tetto: int = 450000 if profilo == "high" else 160000
		verifica(peggio < tetto, "terreno %s: %d triangoli in tutto, tetto %d" % [profilo, peggio, tetto])
		nota("terreno %s: al massimo %d triangoli tutto attorno alla camera" % [profilo, peggio])
		isole.queue_free()
		camera.queue_free()
	Mondo.metti_origine(Vector3.ZERO)


func prova_il_mare_sa_dove_sono_le_isole() -> void:
	var isole: Isole = _monta("mobile")
	var r: Vector4 = isole.fondale_rettangolo
	uguale(r, Vector4(-7300, -9500, 12800, 12800), "rettangolo del fondale")
	var t := Mondo._mappe[&"fondale_mappa"] as Texture2D
	verifica(t != null and t.get_width() >= 1024, "fondale_mappa pubblicata")
	var img: Image = t.get_image()
	if img == null:      # senza scheda grafica l'immagine può non tornare
		return
	for prova: Array in [[Vector2(-2600, 100), true], [Vector2(1900, -300), true], [Vector2(-900, -3200), false]]:
		var p: Vector2 = prova[0]
		var c: Color = img.get_pixel(int((p.x - r.x) / r.z * img.get_width()), int((p.y - r.y) / r.w * img.get_height()))
		var q: float = lerpf(isole.fondale_quote.x, isole.fondale_quote.y, c.r)
		verifica((q > 0.0) == bool(prova[1]) and (c.g < 0.502) == bool(prova[1]), "in %s il mare deve vedere %s (quota %.1f, g %.3f)" % [p, "terra" if prova[1] else "acqua", q, c.g])
