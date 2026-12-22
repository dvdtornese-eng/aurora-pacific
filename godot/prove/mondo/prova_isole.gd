extends Prova
## L'atollo di Midway senza scheda grafica: le quote lette dalla simulazione e quelle disegnate, le piste, il mare, niente
## coni o gradini, niente piante dove non devono stare, erba bassa, e l'origine mobile.

const DATI := "res://isole/dati/midway/"


func _monta(profilo: String = "high") -> Isole:
	var n := (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
	radice.add_child(n)
	n.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	return n


## terrapieni e postazioni alzano il terreno di proposito (li controlla prova_il_campo_sembra_usato)
func _sui_lavori(isole: Isole, x: float, z: float) -> bool:
	for q: Dictionary in isole.mappa["piazzole"]:
		if q["terrapieno"] and Vector2(q["centro"][0], q["centro"][2]).distance_squared_to(Vector2(x, z)) < 34.0 * 34.0:
			return true
	for q: Array in isole.mappa["postazioni"]:
		if Vector2(q[0], q[2]).distance_squared_to(Vector2(x, z)) < 12.0 * 12.0:
			return true
	return false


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
			if not _sui_lavori(isole, x, z):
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
					if interno and h - attorno > 1.2:
						coni += 0 if _sui_lavori(isole, x, z) else 1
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


## erba e sassi stanno a quadrati di più celle (un nodo costa quanto cento piante): pochi nodi, e ogni pianta al suo posto
func prova_piante_in_pochi_nodi() -> void:
	var tetti: Dictionary[String, int] = {"high": 1850, "mobile": 1000}
	for profilo: String in tetti:
		for mappa: StringName in [&"midway", &"wake", &"roi"]:
			var isole: Isole = _monta(profilo)
			isole.imposta_mappa(mappa)
			var delle_isole := isole.find_children("*", "PianteIsole", true, false)[-1] as PianteIsole
			var nodi: int = 0
			for f: Node in delle_isole.get_children():
				nodi += 0 if f.is_queued_for_deletion() else 1
			verifica(nodi > 100 and nodi < tetti[profilo], "%s: le piante di %s stanno in %d nodi (tetto %d)" % [profilo, mappa, nodi, tetti[profilo]])
			nota("%s %s: piante in %d nodi" % [mappa, profilo, nodi])
	# i posti dopo aver unito le celle (senza finestra il MultiMesh non restituisce i suoi dati: si guardano le righe)
	var piante := _monta().find_children("*", "PianteIsole", true, false)[0] as PianteIsole
	for specie: int in PianteIsole.CELLE_UNITE:
		var vere: Dictionary[Vector2i, bool] = {}
		var conta: PackedInt32Array = [0, 0, 0]
		piante.ogni_pianta(func(s: int, p: Vector3, _scala: float) -> void:
			if s == specie:
				vere[Vector2i((Vector2(p.x, p.z) * 10.0).round())] = true
				conta[0] += 1)
		for g: Dictionary in piante._unisci(specie, PianteIsole.CELLE_UNITE[specie], 1.0):
			var righe: PackedFloat32Array = g["righe"]
			uguale(righe.size(), int(g["n"]) * 16, "righe quante le piante")
			for i: int in int(g["n"]):
				var p := Vector2(righe[i * 16 + 3], righe[i * 16 + 11]) + (Vector2(g["cx"], g["cz"]) + Vector2.ONE * 0.5) * piante._cella
				conta[1] += 1
				conta[2] += 1 if _vicina(vere, p) else 0
		uguale(conta[1], conta[0], "specie %d: le piante ci sono tutte anche a quadrati" % specie)
		uguale(conta[2], conta[0], "specie %d: ogni pianta è rimasta al suo posto" % specie)


## c'è una pianta vera entro 20 cm? (le posizioni sono arrotondate a 10 cm)
func _vicina(vere: Dictionary[Vector2i, bool], p: Vector2) -> bool:
	var q := Vector2i((p * 10.0).round())
	for x: int in [-1, 0, 1]:
		for y: int in [-1, 0, 1]:
			if vere.has(q + Vector2i(x, y)):
				return true
	return false


func prova_origine_mobile_e_triangoli() -> void:
	for profilo: String in ["high", "mobile", "web"]:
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


## maschera di un'isola: [rettangolo, byte RGBA, colonne, righe, passo]
func _maschera(nome: String) -> Array:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATI + "isole.json"))
	var a: Dictionary = info["isole"][nome]
	var nx: int = int(a["lati"][0])
	var nz: int = int(a["lati"][1])
	var passo: float = a["passo"]
	return [Rect2(a["x0"], a["z0"], nx * passo, nz * passo), GrigliaQuote.apri_gz(DATI + nome + "_maschere.bin"), nx, nz, passo]


func prova_la_macchia_non_e_a_timbro() -> void:
	# le macchie di Sand, contate a celle di 4 m: ce ne sono di pochi metri e di centinaia, non tutte uguali
	var m: Array = _maschera("sand")
	var b: PackedByteArray = m[1]
	var nx: int = int(m[2]) / 2
	var nz: int = int(m[3]) / 2
	var piena := PackedByteArray()
	piena.resize(nx * nz)
	var coperte: int = 0
	var terra: int = 0
	for j: int in nz:
		for i: int in nx:
			var o: int = (j * 2 * int(m[2]) + i * 2) * 4
			if b[o] > 128:
				terra += 1
				if b[o + 1] > 115:
					piena[j * nx + i] = 1
					coperte += 1
	var aree: PackedInt32Array = []
	var coda: PackedInt32Array = []
	for k: int in piena.size():
		if piena[k] == 0:
			continue
		piena[k] = 0
		coda = [k]
		var area: int = 0
		while not coda.is_empty():
			var c: int = coda[-1]
			coda.resize(coda.size() - 1)
			area += 1
			for d: int in [c - 1, c + 1, c - nx, c + nx]:
				if d >= 0 and d < piena.size() and piena[d] == 1:
					piena[d] = 0
					coda.append(d)
		aree.append(area * 16)
	var piccole: int = 0
	var medie: int = 0
	var grandi: int = 0
	for a: int in aree:
		piccole += 1 if a <= 100 else 0
		medie += 1 if a > 400 and a <= 8000 else 0
		grandi += 1 if a > 20000 else 0
	var quota_macchia: float = float(coperte) / maxf(terra, 1.0)
	verifica(piccole > 300, "cespugli singoli attorno alle macchie (%d sotto 10 m)" % piccole)
	verifica(medie > 60, "macchie di 20-90 m (%d)" % medie)
	verifica(grandi >= 3, "fasce e macchie oltre 150 m (%d)" % grandi)
	verifica(quota_macchia > 0.25 and quota_macchia < 0.6, "Sand coperta di macchia per %.0f%%: ci sono radure e folto" % (quota_macchia * 100.0))
	nota("Sand: %d macchie fino a 10 m, %d medie, %d grandi; copre il %.0f%% della terra" % [piccole, medie, grandi, quota_macchia * 100.0])


func prova_i_cespugli_veri_stanno_nella_macchia_dipinta() -> void:
	var isole: Isole = _monta()
	var piante := isole.find_children("*", "PianteIsole", true, false)[0] as PianteIsole
	var maschere: Array[Array] = [_maschera("sand"), _maschera("eastern"), _maschera("spit")]
	var conta: PackedInt32Array = [0, 0]
	piante.ogni_pianta(func(specie: int, p: Vector3, _scala: float) -> void:
		if specie != PianteIsole.CESPUGLIO:
			return
		for m: Array in maschere:
			var r: Rect2 = m[0]
			if r.has_point(Vector2(p.x, p.z)):
				var o: int = (int((p.z - r.position.y) / float(m[4])) * int(m[2]) + int((p.x - r.position.x) / float(m[4]))) * 4
				conta[0] += 1
				conta[1] += 1 if (m[1] as PackedByteArray)[o + 1] < 110 else 0
	)
	verifica(conta[0] > 10000 and conta[1] < conta[0] / 100, "%d cespugli su %d fuori dalla macchia dipinta" % [conta[1], conta[0]])


func prova_il_campo_sembra_usato() -> void:
	var isole: Isole = _monta()
	var m: Dictionary = isole.mappa
	var piazzole: Array = m["piazzole"]
	var chiuse: int = 0
	verifica(piazzole.size() >= 18, "piazzole di dispersione a Eastern (%d)" % piazzole.size())
	for q: Dictionary in piazzole:
		var c := Vector2(q["centro"][0], q["centro"][2])
		var u := Vector2(q["uscita"][0], q["uscita"][1])
		var base: float = q["centro"][1]
		vicino(isole.quota(c.x, c.y), base, 0.15, "piazzola piana in %s" % c)
		if q["terrapieno"]:
			chiuse += 1
			var dietro: Vector2 = c - u * 25.0
			var davanti: Vector2 = c + u * 25.0
			var alto: float = isole.quota(dietro.x, dietro.y) - base
			verifica(alto > 1.4 and alto < 2.8, "terrapieno a U dietro la piazzola %s: %.1f m" % [c, alto])
			verifica(absf(isole.quota(davanti.x, davanti.y) - base) < 0.4, "la U è aperta verso la pista in %s" % c)
		if errori.size() > 5:
			return
	verifica(chiuse >= 10, "piazzole col terrapieno (%d)" % chiuse)
	verifica((m["postazioni"] as Array).size() >= 20 and (m["trincee"] as Array).size() >= 12,
			"postazioni di sacchi e trincee lungo le rive (%d e %d)" % [(m["postazioni"] as Array).size(), (m["trincee"] as Array).size()])
	var scavate: int = 0
	for t: Array in m["trincee"]:
		var a := Vector2(t[2][0], t[2][1])
		var b := Vector2(t[3][0], t[3][1])
		var mezzo: Vector2 = (a + b) / 2.0
		var lato: Vector2 = (b - a).normalized().orthogonal()
		var attorno: float = (isole.quota(mezzo.x + lato.x * 9.0, mezzo.y + lato.y * 9.0) + isole.quota(mezzo.x - lato.x * 9.0, mezzo.y - lato.y * 9.0)) / 2.0
		scavate += 1 if attorno - isole.quota(mezzo.x, mezzo.y) > 0.4 else 0
	verifica(scavate >= (m["trincee"] as Array).size() - 1, "le trincee sono scavate nel terreno (%d su %d)" % [scavate, (m["trincee"] as Array).size()])


func prova_pesi_e_letture() -> void:
	var byte: int = 0
	var cartelle: PackedStringArray = ["res://isole/dati/midway/", "res://isole/texture/", "res://isole/modelli/", "res://dati/mappe/"]
	for c: String in cartelle:
		for f: String in DirAccess.get_files_at(c):
			# le altre mappe hanno il loro tetto nelle loro prove (prova_oahu, prova_isole_alte, gli atolli)
			var altrui: bool = not f.begins_with("midway") and (c == "res://dati/mappe/" or f.begins_with("oahu"))
			if not altrui and not f.ends_with(".import") and not f.ends_with(".uid"):
				byte += FileAccess.get_file_as_bytes(c + f).size()
	verifica(byte < 16_000_000, "dati di isole e mappa sotto 16 MB (%.1f MB)" % (byte / 1e6))
	# il telefono legge al massimo 7 texture per punto, il computer 8 (con il rilievo fine)
	var testo: String = FileAccess.get_file_as_string("res://isole/terreno.gdshader")
	var frammento: String = testo.substr(testo.find("void fragment"), testo.find("void light") - testo.find("void fragment"))
	verifica(frammento.count("texture(") <= 8, "terreno: %d letture di texture per punto (tetto 8)" % frammento.count("texture("))
	verifica(frammento.contains("if (rilievo_fine)"), "il telefono salta il rilievo fine (7 letture)")
	# terra e piante ricevono la stessa luce sotto le nuvole, nei due renderer
	for via: String in ["res://isole/terreno.gdshader", "res://isole/pianta.gdshader"]:
		var s: String = FileAccess.get_file_as_string(via)
		verifica(s.contains("ombra_chiara(ombra_nubi") and s.contains("OMBRA_SOLE_MINIMO"), "%s usa l'ombra chiara delle nuvole" % via)


## la memoria delle texture di un'isola: quelle dei materiali del terreno e delle piante più il fondale del mare
func _somma_texture(n: Node, viste: Dictionary) -> void:
	var materiali: Array = []
	if n is GeometryInstance3D and (n as GeometryInstance3D).material_override != null:
		materiali.append((n as GeometryInstance3D).material_override)
	elif n is MultiMeshInstance3D or n is MeshInstance3D:
		var mesh: Mesh = (n as MultiMeshInstance3D).multimesh.mesh if n is MultiMeshInstance3D else (n as MeshInstance3D).mesh
		for i: int in mesh.get_surface_count():
			materiali.append(mesh.surface_get_material(i))
	if n is Isole:
		materiali.append_array((n as Isole)._materiali)
	for m: Variant in materiali:
		if m is ShaderMaterial:
			for u: Dictionary in (m as ShaderMaterial).shader.get_shader_uniform_list():
				_una_texture((m as ShaderMaterial).get_shader_parameter(u.name), viste)
		elif m is BaseMaterial3D:
			_una_texture((m as BaseMaterial3D).albedo_texture, viste)
	for f: Node in n.get_children():
		_somma_texture(f, viste)


func _una_texture(t: Variant, viste: Dictionary) -> void:
	if t is Texture2D and not viste.has(t):
		var img: Image = (t as Texture2D).get_image()
		viste[t] = img.get_data().size() if img != null else 0


func prova_la_memoria_sul_telefono() -> void:
	# il tetto vale per gli atolli (Oahu ha quote a 32 m su 65 km: ha il suo, più alto, qui sotto)
	var tetti: Dictionary[String, float] = {"midway": 24.0, "wake": 24.0, "roi": 24.0, "oahu": 28.0}
	var isole: Isole = _monta("mobile")
	await fotogrammi(2)
	for id: String in tetti:
		if id != "midway":
			isole.imposta_mappa(id)
		await fotogrammi(3)
		var viste: Dictionary = {}
		_somma_texture(isole, viste)
		_una_texture(Mondo._mappe[&"fondale_mappa"], viste)
		var byte: int = 0
		for t: Variant in viste:
			byte += int(viste[t])
		var mb: float = byte / 1048576.0
		verifica(mb > 5.0 and mb < tetti[id], "%s sul telefono: %.1f MB di texture (tetto %.0f)" % [id, mb, tetti[id]])
		nota("%s, texture di isole e fondale sul telefono: %.1f MB" % [id, mb])
	isole.queue_free()
	await fotogrammi(2)


## all'alba su Roi le piste erano indistinguibili: dove la mappa le dice di corallo, il terreno le riceve come rettangoli
## (dall'alto restano righe bianche); e con il sole basso la macchia prende più luce del cielo, non è un buco nero
func prova_piste_di_corallo_e_macchia_all_alba() -> void:
	var isole: Isole = _monta("mobile")
	for id: String in ["midway", "roi", "wake"]:
		if id != "midway":
			isole.imposta_mappa(id)
		var corallo: bool = id != "midway"
		for m: ShaderMaterial in isole._materiali:
			uguale(m.get_shader_parameter(&"piste_di_corallo"), corallo, "%s: piste di corallo" % id)
		var misure: PackedVector2Array = isole._materiali[0].get_shader_parameter(&"righe_misure" if corallo else &"piste_misure")
		vicino(misure[0].x * 2.0, isole.mappa["piste"][0]["lunghezza"], 0.5, "%s: la prima pista arriva allo shader" % id)
	for via: String in ["res://isole/terreno.gdshader", "res://isole/pianta.gdshader"]:
		verifica(FileAccess.get_file_as_string(via).contains("schiarita_fogliame(aria_sole_vero().y"), "%s schiarisce il fogliame all'alba" % via)
	isole.queue_free()


## con l'antialias dei telefoni i valori interpolati si leggono anche fuori dal triangolo: un'isola lontana si riempiva di
## buchi e puntini chiari. Posto, quota e luce del terreno passano sempre da isole/centro.gdshaderinc
func prova_le_isole_lontane_non_hanno_buchi() -> void:
	for nome: String in ["terreno", "oahu"]:
		var testo: String = FileAccess.get_file_as_string("res://isole/%s.gdshader" % nome)
		var punti: String = testo.get_slice("void fragment()", 1)
		verifica(testo.contains("v_cella = cella_di(") and punti.contains("punto_a_terra(mondo, CAMERA_POSITION_WORLD)"), "%s: il punto si riporta a terra" % nome)
		uguale(punti.count("mondo.xz"), 1, "%s: nessun'altra lettura del posto interpolato" % nome)
		uguale(punti.count("mondo.y"), 1, "%s: né della quota" % nome)
		verifica(punti.contains("v_cielo_fermo.w > sommersa"), "%s: la riva lontana la taglia il mare, non lo scarto a punti interi" % nome)
		verifica(not punti.contains(", ombra_nubi)"), "%s: l'ombra delle nuvole resta fra 0 e 1" % nome)


## unendo due rami git può copiare due volte la stessa funzione senza segnare conflitti: lo shader non si compila più, e le
## prove senza finestra non se ne accorgono (l'isola resta bianca nel gioco)
func prova_nessuna_funzione_doppia_negli_shader() -> void:
	var cerca := RegEx.create_from_string("(?m)^\\w+ \\w+\\([^)]*\\) *\\{")
	var visti: int = 0
	for cartella: String in ["cielo", "isole", "nuvole", "nuvole/volume", "oceano"]:
		for f: String in DirAccess.get_files_at("res://%s/" % cartella):
			if not f.get_extension() in ["gdshader", "gdshaderinc", "comp", "glsl"]:
				continue
			visti += 1
			var firme: Dictionary = {}
			for r: RegExMatch in cerca.search_all(FileAccess.get_file_as_string("res://%s/%s" % [cartella, f])):
				verifica(not firme.has(r.get_string()), "%s/%s: «%s» scritta due volte" % [cartella, f, r.get_string()])
				firme[r.get_string()] = true
	verifica(visti >= 10, "shader guardati: %d" % visti)
	# lo stesso vale per le inquadrature delle foto
	var nomi: Dictionary = {}
	for q: Dictionary in JSON.parse_string(FileAccess.get_file_as_string("res://prove/mondo/inquadrature.json")):
		verifica(not nomi.has(q["nome"]), "inquadratura «%s» scritta due volte" % q["nome"])
		nomi[q["nome"]] = true


## un rumore corto letto fitto faceva una griglia di macchie sul fondale ai lati del canale: si vedeva da mille metri. La
## pendenza del fondo non deve somigliare a sé stessa spostata di qualche centinaio di metri (prima: 1,0 a 210 m)
func prova_il_fondale_non_si_ripete() -> void:
	var isole: Isole = _monta()
	for x: float in [-950.0, -450.0]:
		var pendenze := PackedFloat32Array()
		for i: int in 320:
			var z: float = -900.0 + i * 8.0
			pendenze.append(isole.quota(x, z + 16.0) - isole.quota(x, z - 16.0))
		var peggio := Vector2.ZERO
		for salto: int in range(10, 90):
			var insieme: float = 0.0
			var prima: float = 1e-6
			var dopo: float = 1e-6
			for i: int in 320 - salto:
				insieme += pendenze[i] * pendenze[i + salto]
				prima += pendenze[i] * pendenze[i]
				dopo += pendenze[i + salto] * pendenze[i + salto]
			var quanto: float = insieme / sqrt(prima * dopo)
			if quanto > peggio.y:
				peggio = Vector2(salto * 8.0, quanto)
		verifica(peggio.y < 0.5, "x %d: il fondale si ripete ogni %d m (somiglianza %.2f)" % [x, peggio.x, peggio.y])
	isole.queue_free()


## il profilo «web» non era in nessuna tabella: nel browser dell'iPhone le isole giravano con le misure del Mac (420 ordini di
## disegno guardando Midway dalla riva, contro 90). Ogni profilo deve avere la sua riga, e il telefono si riconosce con p.leggero()
func prova_il_browser_usa_le_misure_del_telefono() -> void:
	for f: String in DirAccess.get_files_at("res://profili/"):
		if f.get_extension() != "tres":
			continue
		var nome := StringName(f.get_basename())
		verifica(TerrenoIsole.VICINANZA.has(nome), "terreno: misure per «%s»" % nome)
		verifica(TerrenoAlto.SCELTE.has(nome), "terreno alto: misure per «%s»" % nome)
		verifica(VegetazioneAlta.SCELTE.has(nome), "vegetazione: misure per «%s»" % nome)
	for cartella: String in ["cielo", "isole", "nuvole", "oceano"]:
		for f: String in DirAccess.get_files_at("res://%s/" % cartella):
			if f.get_extension() == "gd":
				verifica(not FileAccess.get_file_as_string("res://%s/%s" % [cartella, f]).contains('renderer == &"mobile"'),
						"%s/%s: il telefono si riconosce con p.leggero()" % [cartella, f])
	var isole: Isole = _monta("web")
	var lontani: int = 0
	var alberi: int = 0
	for n: Node in isole.find_children("*", "MultiMeshInstance3D", true, false):
		var m := n as MultiMeshInstance3D
		if (m.material_override as ShaderMaterial).get_shader_parameter(&"cartoncino"):
			lontani += 1
			alberi += m.multimesh.instance_count
	uguale(lontani, 2, "gli alberi lontani sono un ordine solo per specie: casuarine e palme")
	verifica(alberi > 1000, "e ci sono tutti (%d)" % alberi)
	isole.queue_free()


## nel browser le quote arrivano col pacchetto della mappa: prima di allora il menu fa già una partita di prova per contare i mezzi, e
## ogni aereo che chiedeva la quota del suolo leggeva fuori da un elenco vuoto
func prova_senza_quote_e_mare_aperto() -> void:
	verifica(GrigliaQuote.di_mappa({"file": "non-ancora-arrivata.bin"}) == null, "una mappa non ancora scaricata non dà una griglia vuota")
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/mappe/midway.json"))
	var una: GrigliaQuote = GrigliaQuote.di_mappa(m)
	uguale(GrigliaQuote.di_mappa(m), una, "la seconda richiesta riceve la stessa griglia, non un'altra copia")
	uguale(una.byte.size(), una.nx * una.nz * 2, "due byte per campione")


## le piante lontane sono fotografie che si ripetono: se in cima c'è qualcosa, o le due foto si toccano, nel cielo sopra le chiome
## compaiono puntini (è il piede del tronco che si affaccia)
func prova_le_fotografie_delle_piante_hanno_il_bordo_vuoto() -> void:
	for nome: String in ["casuarina_lontana", "palma_lontana", "albero_lontano"]:
		var foto: Image = (load("res://isole/texture/%s.png" % nome) as Texture2D).get_image()
		if foto.is_compressed():
			foto.decompress()
		var lato: int = foto.get_height()
		uguale(foto.get_width(), lato * 2, "%s: due foto quadrate affiancate, di lato e dall'alto" % nome)
		var sporchi: int = 0
		for x: int in lato * 2:
			for y: int in int(lato * (0.01 if nome == "casuarina_lontana" else 0.05)):
				sporchi += int(foto.get_pixel(x, y).a > 0.3)
		for y: int in lato:
			for x: int in [0, 1, lato - 2, lato - 1, lato, lato + 1, lato * 2 - 2, lato * 2 - 1]:
				sporchi += int(foto.get_pixel(x, y).a > 0.3)
		uguale(sporchi, 0, "%s: bordi vuoti" % nome)
	verifica(FileAccess.get_file_as_string("res://isole/pianta.gdshader").contains("t.a *= step(casuarina ? 0.02 : 0.04, UV.y)"), "pianta.gdshader taglia la prima riga della foto")


## nel browser le quote viaggiano in un WebP senza perdita: rilette devono essere gli stessi byte, altrimenti si vola su un'altra isola
func prova_le_quote_strette_sono_le_stesse() -> void:
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/mappe/roi.json"))
	var intere: PackedByteArray = GrigliaQuote.leggi("res://dati/mappe/" + String(m["file"]))
	var strette: GDScript = load("res://strumenti/pacchetti/quote_strette.gd")
	var via: String = "user://prova_quote_strette.bin"
	var f: FileAccess = FileAccess.open(via, FileAccess.WRITE)
	f.store_buffer(strette.stretta(intere, int(m["lati"][0]), int(m["lati"][1])))
	f.close()
	verifica(FileAccess.get_file_as_bytes(via).size() < intere.size() / 3, "strette pesano meno di un terzo")
	verifica(GrigliaQuote.leggi(via) == intere, "rilette sono le stesse")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(via))
