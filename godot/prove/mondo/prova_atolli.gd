extends Prova
## Wake (11 dicembre 1941) e Roi-Namur (1° febbraio 1942) senza scheda grafica: il contratto della mappa, i punti e i
## bersagli delle missioni su terra spianata, le piste di corallo piatte, il mare fondo fuori, le piante solo dove possono
## stare, e i pesi. Le posizioni dei bersagli si leggono dalle missioni vere (dati/campagna/missioni).

const MAPPE := "res://dati/mappe/"
const MISSIONI: Dictionary[String, String] = {"wake": "res://dati/campagna/missioni/op1-m2.json",
		"roi": "res://dati/campagna/missioni/op1-m3.json"}


func _monta(id: String, profilo: String = "mobile") -> Isole:
	var n := (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
	n.imposta_mappa(id)
	radice.add_child(n)
	n.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	return n


func _json(via: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(via))


## la quota come la legge la simulazione (MondoSim), mare compreso
func _sim(id: String) -> GrigliaQuote:
	var m: Dictionary = _json(MAPPE + id + ".json")
	var r: Array = m["rettangolo"]
	return GrigliaQuote.new(r[0], r[1], m["passo"], int(m["lati"][0]), int(m["lati"][1]), m["quota_min"], m["quota_max"],
			FileAccess.get_file_as_bytes(MAPPE + String(m["file"])))


func prova_le_mappe_rispettano_il_contratto() -> void:
	for id: String in MISSIONI:
		var m: Dictionary = _json(MAPPE + id + ".json")
		for campo: String in ["id", "rettangolo", "passo", "quota_min", "quota_max", "file", "piste", "punti", "lati", "piazzale", "origine_geografica"]:
			verifica(m.has(campo), "in %s.json manca «%s»" % [id, campo])
		uguale(m["id"], id, "nome della mappa")
		uguale(FileAccess.get_file_as_bytes(MAPPE + String(m["file"])).size(), int(m["lati"][0]) * int(m["lati"][1]) * 2, "%s.bin: due byte per campione" % id)
		vicino(float(m["lati"][0]) * float(m["passo"]), m["rettangolo"][2], 0.01, "%s: passo e lati coprono il rettangolo" % id)
		for p: Dictionary in m["piste"]:
			vicino(Vector2(p["direzione"][0], p["direzione"][1]).length(), 1.0, 0.001, "%s: direzione della pista «%s»" % [id, p["nome"]])
			uguale(p.get("tipo"), "corallo", "%s: la pista «%s» nel 1941-42 è di corallo" % [id, p["nome"]])
	var wake: Dictionary = _json(MAPPE + "wake.json")
	uguale((wake["piste"] as Array).size(), 1, "Wake aveva una sola pista")
	vicino(wake["piste"][0]["lunghezza"], 1500.0, 100.0, "lunghezza della pista di Wake")
	vicino(wake["piste"][0]["larghezza"], 60.0, 1.0, "larghezza della pista di Wake")
	uguale((_json(MAPPE + "roi.json")["piste"] as Array).size(), 3, "Roi aveva tre piste")


func prova_le_piste_sono_piatte_e_dipinte() -> void:
	for id: String in MISSIONI:
		var isole: Isole = _monta(id)
		var sim: GrigliaQuote = _sim(id)
		var info: Dictionary = _json("res://isole/dati/%s/isole.json" % id)
		for p: Dictionary in isole.mappa["piste"]:
			var c := Vector2(p["centro"][0], p["centro"][1])
			var d := Vector2(p["direzione"][0], p["direzione"][1])
			var t := Vector2(-d.y, d.x)
			var mezzo: float = float(p["lunghezza"]) / 2.0 - 12.0
			var peggio: float = 0.0
			var scoperta: int = 0
			var u: float = -mezzo
			while u <= mezzo:
				for v: float in [-22.0, 0.0, 22.0]:
					var q: Vector2 = c + d * u + t * v
					peggio = maxf(peggio, maxf(absf(isole.quota(q.x, q.y) - float(p["quota"])), absf(sim.quota(q.x, q.y) - float(p["quota"]))))
				# in mezzo, fuori dai solchi, il corallo battuto è dipinto pieno (B della maschera: metri dentro la strada)
				var b: int = _maschera_b(id, info, c + d * u)
				scoperta += 1 if b < 128 + 24 else 0
				u += 20.0
			verifica(peggio < 0.12, "%s: pista «%s» piatta, per la simulazione e per il disegno (scarto %.2f m)" % [id, p["nome"], peggio])
			uguale(scoperta, 0, "%s: pista «%s» dipinta di corallo per tutta la lunghezza" % [id, p["nome"]])
		isole.queue_free()


var _maschere: Dictionary[String, PackedByteArray] = {}


func _maschera_b(id: String, info: Dictionary, q: Vector2) -> int:
	for nome: String in info["isole"]:
		var a: Dictionary = info["isole"][nome]
		var i: int = int((q.x - float(a["x0"])) / float(a["passo"]))
		var j: int = int((q.y - float(a["z0"])) / float(a["passo"]))
		if i < 0 or j < 0 or i >= int(a["lati"][0]) or j >= int(a["lati"][1]):
			continue
		var chiave: String = id + nome
		if not _maschere.has(chiave):
			_maschere[chiave] = GrigliaQuote.apri_gz("res://isole/dati/%s/%s_maschere.bin" % [id, nome])
		return _maschere[chiave][(j * int(a["lati"][0]) + i) * 4 + 2]
	return 0


## Lo shader dell'asfalto ha tre posti: le piste di corallo non ci devono andare, e i posti vuoti devono stare lontano
## (un posto tutto a zero vale «asfalto dappertutto»). Il rimedio sta in isole/isole.gd, _asfalto_e_cemento.
func prova_il_disegno_non_stende_asfalto_sul_corallo() -> void:
	for id: String in MISSIONI:
		var isole: Isole = _monta(id)
		var m := isole._materiali[0] as ShaderMaterial
		var piste: PackedVector4Array = m.get_shader_parameter(&"piste")
		var misure: PackedVector2Array = m.get_shader_parameter(&"piste_misure")
		var su_corallo: int = 0
		var vuoti_qui: int = 0
		for i: int in piste.size():
			var direzione := Vector2(piste[i].z, piste[i].w)
			if direzione.length() < 0.5 and Vector2(piste[i].x, piste[i].y).length() < 20000.0:
				vuoti_qui += 1
			for p: Dictionary in isole.mappa["piste"]:
				if misure[i].x > 1.0 and Vector2(piste[i].x, piste[i].y).distance_to(Vector2(p["centro"][0], p["centro"][1])) < 1.0:
					su_corallo += 1
		uguale(vuoti_qui, 0, "%s: posti d'asfalto vuoti sopra l'isola (isole.gd deve riempirli lontano: piste.resize(3) non basta)" % id)
		uguale(su_corallo, 0, "%s: piste di corallo disegnate come asfalto (isole.gd deve saltare «tipo» diverso da «asfalto»)" % id)
		isole.queue_free()


func prova_punti_e_bersagli_delle_missioni_su_terra_spianata() -> void:
	for id: String in MISSIONI:
		var isole: Isole = _monta(id)
		var sim: GrigliaQuote = _sim(id)
		var missione: Dictionary = _json(MISSIONI[id])
		uguale(missione["ambiente"]["mappa"], id, "la missione usa la mappa")
		var bersagli: Array[Array] = []      # [nome, x, z, raggio]
		for b: Dictionary in missione.get("bersagli", []):
			bersagli.append([b["id"], b["pos"][0], b["pos"][1], b.get("raggio_m", 30.0)])
		for b: Dictionary in missione.get("contraerea", []):
			if b.has("pos"):
				bersagli.append([b["id"], b["pos"][0], b["pos"][1], 5.0])      # dentro l'anello di sacchi
		var punti: Dictionary = missione["punti"]
		bersagli.append(["pista", punti["pista"][0], punti["pista"][2], 25.0])
		if punti.has("isolotto"):
			bersagli.append(["isolotto", punti["isolotto"][0], punti["isolotto"][2], 40.0])
		for b: Array in bersagli:
			var x: float = b[1]
			var z: float = b[2]
			var q: float = sim.quota(x, z)
			var scarto: float = 0.0
			for k: int in 8:
				var v: Vector2 = Vector2.from_angle(k * TAU / 8.0) * float(b[3]) * 0.6
				scarto = maxf(scarto, absf(isole.quota(x + v.x, z + v.y) - isole.quota(x, z)))
			verifica(q > 1.0, "%s: «%s» sta sulla terra (%.2f m)" % [id, b[0], q])
			verifica(scarto < 0.35, "%s: «%s» spianato (scarto %.2f m)" % [id, b[0], scarto])
		# i punti scritti nella mappa (tranne lo scivolo e il pontile, che vanno in acqua) sono terra, con la loro quota
		for nome: String in isole.mappa["punti"]:
			var v: Array = isole.mappa["punti"][nome]
			if nome in ["pontile", "scivolo_acqua"]:
				continue
			verifica(isole.quota(v[0], v[2]) > 1.0, "%s: il punto «%s» della mappa sta sulla terra (%.2f m)" % [id, nome, isole.quota(v[0], v[2])])
			vicino(isole.quota(v[0], v[2]), v[1], 0.2, "%s: quota scritta del punto «%s»" % [id, nome])
		for n: Dictionary in missione.get("navi", []):
			verifica(sim.quota(n["pos"][0], n["pos"][2]) < -30.0, "%s: la nave «%s» parte in mare aperto" % [id, n["id"]])
		isole.queue_free()


func prova_wake_e_fatta_come_wake() -> void:
	var isole: Isole = _monta("wake")
	var alta: float = 0.0
	var x: float = -4300.0
	while x < 2400.0:
		var z: float = -4200.0
		while z < 1700.0:
			alta = maxf(alta, isole.quota(x, z))
			z += 12.0
		x += 12.0
	verifica(alta > 3.5 and alta <= 6.3, "Wake è bassa, al massimo 6 m (%.1f m)" % alta)
	# laguna bassa e chiara
	for p: Vector2 in [Vector2(-1500, -1900), Vector2(-500, -1200), Vector2(200, -1600), Vector2(-2200, -2600)]:
		var q: float = isole.quota(p.x, p.y)
		verifica(q < -0.4 and q > -6.0, "laguna di Wake bassa in %s (%.1f m)" % [p, q])
	# tre isole: fra Wake e Wilkes, fra Wake e Peale passa l'acqua (lungo la riga fra le due rive si trova il mare)
	for canale: Array in [[Vector2(-1760, -1435), Vector2(-2240, -565)], [Vector2(-380, -2780), Vector2(-290, -2200)]]:
		var bagnati: int = 0
		var a: Vector2 = canale[0]
		var b: Vector2 = canale[1]
		var lato: Vector2 = (b - a).normalized().orthogonal()
		for k: int in 41:
			var centro: Vector2 = a.lerp(b, k / 40.0)
			var minimo: float = 9.0
			for s: int in range(-12, 13):
				var q: Vector2 = centro + lato * s * 6.0
				minimo = minf(minimo, isole.quota(q.x, q.y))
			bagnati += 1 if minimo < 0.0 else 0
		uguale(bagnati, 41, "il canale di Wake da %s a %s è aperto" % [a, b])
	# mare profondo subito oltre la barriera
	for p: Vector2 in [Vector2(-300, 1300), Vector2(2700, -500), Vector2(500, -3900), Vector2(-4600, -3900), Vector2(-3000, 800)]:
		verifica(isole.quota(p.x, p.y) < -30.0, "fuori da Wake è subito fondo (%s: %.1f m)" % [p, isole.quota(p.x, p.y)])
	# la spiaggia sud: terra lì, acqua poco più a sud
	var s: Array = isole.mappa["punti"]["spiaggia"]
	verifica(isole.quota(s[0], s[2]) < 3.0 and isole.quota(s[0], float(s[2]) + 45.0) < 0.2, "la spiaggia sud è sulla riva")


func prova_roi_e_namur() -> void:
	var isole: Isole = _monta("roi")
	# misure: Roi circa 1.140 x 1.070, Namur 810 x 730 subito a est
	for caso: Array in [["Roi", Vector2(0, 0), Vector2(1145, 1080)], ["Namur", Vector2(1150, 0), Vector2(815, 750)]]:
		var c: Vector2 = caso[1]
		var largo := Vector2(_riva(isole, c, Vector2.LEFT) + _riva(isole, c, Vector2.RIGHT), _riva(isole, c, Vector2.UP) + _riva(isole, c, Vector2.DOWN))
		var atteso: Vector2 = caso[2]
		verifica(absf(largo.x - atteso.x) < 130.0 and absf(largo.y - atteso.y) < 130.0, "%s misura %s invece di %s" % [caso[0], largo, atteso])
	# laguna grande e profonda a sud, oceano a nord, striscia di sabbia e strada fra le due
	for p: Vector2 in [Vector2(0, 3000), Vector2(500, 5000), Vector2(-1500, 4500), Vector2(1500, 2800)]:
		verifica(isole.quota(p.x, p.y) < -28.0, "la laguna è profonda (%s: %.1f m)" % [p, isole.quota(p.x, p.y)])
	for p: Vector2 in [Vector2(0, -1500), Vector2(1500, -1400), Vector2(-3000, 500), Vector2(4000, 2000)]:
		verifica(isole.quota(p.x, p.y) < -40.0, "oltre la barriera è oceano (%s: %.1f m)" % [p, isole.quota(p.x, p.y)])
	verifica(isole.quota(660.0, 243.0) > 0.4, "la striscia di sabbia fra Roi e Namur")
	verifica(isole.quota(660.0, -93.0) > 1.0, "la strada rialzata fra Roi e Namur")
	verifica(isole.quota(660.0, 50.0) < -0.3, "fra la strada e la sabbia c'è acqua")


func _riva(isole: Isole, da: Vector2, verso: Vector2) -> float:
	var d: float = 0.0
	while d < 900.0 and isole.quota(da.x + verso.x * d, da.y + verso.y * d) > 0.0:
		d += 4.0
	return d


func prova_piante_solo_dove_possono_stare() -> void:
	for id: String in MISSIONI:
		var isole: Isole = _monta(id, "high")
		var piante := isole.find_children("*", "PianteIsole", true, false)[0] as PianteIsole
		var mappa: Dictionary = isole.mappa
		var info: Dictionary = _json("res://isole/dati/%s/isole.json" % id)
		var alte: PackedFloat32Array = []
		for specie: int in 5:
			alte.append(piante.altezza_modello(specie))
		var male: Dictionary[String, int] = {"mare": 0, "pista": 0, "strada": 0, "erba": 0, "casuarina": 0, "cespuglio": 0, "palma": 0}
		# palme: Wake secca; a Roi nessuna, a Namur tante, sull'isolotto tre
		var quante: PackedInt32Array = [0, 0, 0, 0, 0]
		var palme: PackedInt32Array = [0, 0, 0]      # Roi, Namur, isolotto
		piante.ogni_pianta(func(specie: int, p: Vector3, scala: float) -> void:
			quante[specie] += 1
			var alto: float = alte[specie] * scala
			for pista: Dictionary in mappa["piste"]:
				var rel := Vector2(p.x - float(pista["centro"][0]), p.z - float(pista["centro"][1]))
				var d := Vector2(pista["direzione"][0], pista["direzione"][1])
				if absf(rel.dot(d)) < float(pista["lunghezza"]) / 2.0 + 1.0 and absf(rel.dot(Vector2(-d.y, d.x))) < float(pista["larghezza"]) / 2.0 + 1.0:
					male["pista"] += 1
			if specie == PianteIsole.PALMA and id == "roi":
				palme[0] += 1 if Rect2(-700, -700, 1340, 1400).has_point(Vector2(p.x, p.z)) else 0
				palme[1] += 1 if Rect2(700, -450, 950, 900).has_point(Vector2(p.x, p.z)) else 0
				palme[2] += 1 if Rect2(-3000, 2200, 800, 800).has_point(Vector2(p.x, p.z)) else 0
			if specie == PianteIsole.ROCCIA:
				return
			if p.y < 0.35 or isole.quota(p.x, p.z) < 0.55 or alto > 13.5:
				male["mare" if alto <= 13.5 else "palma"] += 1
			if _maschera_b(id, info, Vector2(p.x, p.z)) > 140:
				male["strada"] += 1
			if specie == PianteIsole.ERBA and alto > PianteIsole.ERBA_MASSIMA:
				male["erba"] += 1
			if specie == PianteIsole.CASUARINA:
				male["casuarina"] += 1
			if specie == PianteIsole.CESPUGLIO and alto > 4.2:
				male["cespuglio"] += 1
		)
		for chiave: String in male:
			uguale(male[chiave], 0, "%s, piante fuori posto o fuori misura: %s" % [id, chiave])
		if id == "wake":
			uguale(quante[PianteIsole.PALMA], 0, "Wake è secca: niente palme")
			verifica(quante[PianteIsole.CESPUGLIO] > 30000 and quante[PianteIsole.ROCCIA] > 1000, "Wake: macchia fitta e spiagge di sassi (%d, %d)" % [quante[1], quante[4]])
		else:
			uguale(palme[0], 0, "Roi è spoglia: niente palme")
			uguale(palme[2], 3, "sull'isolotto «sabbia e tre palme»")
			verifica(palme[1] > 500, "Namur coperta di palme (%d)" % palme[1])
		nota("%s: scaevola %d, ciuffi %d, palme %d, sassi %d" % [id, quante[1], quante[2], quante[3], quante[4]])
		isole.queue_free()


## triangoli di terreno e piante che il profilo tiene accesi TUTTO ATTORNO alla camera (il disegno ne vede una parte)
func prova_triangoli_e_pesi() -> void:
	var posti: Dictionary[String, Array] = {
		"wake": [Vector3(-4300, 3660, -5200), Vector3(-1050, 150, -330), Vector3(-640, 130, -2150), Vector3(1500, 60, -200)],
		"roi": [Vector3(6449, 4270, 1070), Vector3(-850, 200, 650), Vector3(2000, 170, 750), Vector3(1150, 60, 0), Vector3(-1900, 220, 1900)],
	}
	# oltre il tetto il telefono soffre
	var tetti: Dictionary[String, int] = {"high": 900000, "mobile": 420000, "web": 400000}
	for id: String in posti:
		var byte: int = FileAccess.get_file_as_bytes(MAPPE + id + ".bin").size() + FileAccess.get_file_as_bytes(MAPPE + id + ".json").size()
		for f: String in DirAccess.get_files_at("res://isole/dati/%s/" % id):
			byte += FileAccess.get_file_as_bytes("res://isole/dati/%s/%s" % [id, f]).size()
		verifica(byte < 8_000_000, "%s: dati della mappa sotto 8 MB (%.1f)" % [id, byte / 1e6])
		nota("%s: dati %.1f MB" % [id, byte / 1e6])
		for profilo: String in tetti:
			var isole: Isole = _monta(id, profilo)
			var terreno := isole.find_children("*", "TerrenoIsole", true, false)[0] as TerrenoIsole
			var piante := isole.find_children("*", "PianteIsole", true, false)[0] as PianteIsole
			var peggio: int = 0
			var righe: PackedStringArray = []
			for vero: Vector3 in posti[id]:
				Mondo.metti_origine(vero)
				terreno.aggiorna(vero)
				var t: int = terreno.conta().y
				var p: int = _triangoli_piante(piante, vero)
				peggio = maxi(peggio, t + p)
				righe.append("%d+%d" % [t / 1000, p / 1000])
			verifica(peggio < tetti[profilo], "%s %s: %d triangoli tutto attorno, tetto %d" % [id, profilo, peggio, tetti[profilo]])
			nota("%s %s, migliaia di triangoli terreno+piante tutto attorno: %s" % [id, profilo, ", ".join(righe)])
			isole.queue_free()
	Mondo.metti_origine(Vector3.ZERO)


func _triangoli_piante(piante: PianteIsole, occhio: Vector3) -> int:
	var tutti: int = 0
	var di_maglia: Dictionary[Mesh, int] = {}
	for f: Node in piante.get_children():
		var n := f as MultiMeshInstance3D
		if n == null or n.is_queued_for_deletion():
			continue
		var d: float = Mondo.in_scena(occhio).distance_to(n.global_position)
		if d < n.visibility_range_begin or (n.visibility_range_end > 0.0 and d > n.visibility_range_end):
			continue
		var maglia: Mesh = n.multimesh.mesh
		if not di_maglia.has(maglia):
			var a: Array = maglia.surface_get_arrays(0) if maglia is ArrayMesh else (maglia as PrimitiveMesh).get_mesh_arrays()
			di_maglia[maglia] = (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
		tutti += di_maglia[maglia] * (n.multimesh.visible_instance_count if n.multimesh.visible_instance_count >= 0 else n.multimesh.instance_count)
	return tutti
