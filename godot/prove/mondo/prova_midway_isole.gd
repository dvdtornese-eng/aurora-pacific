extends "res://prove/nucleo/base_battaglia.gd"
## Le isole attorno a Midway nella Battaglia aperta (25/12): stanno solo lì, non finiscono sotto navi o rotte, ciò che si vede è
## ciò che si urta, le basi hanno il piano per pista ed edifici, e chi vola da solo non si pianta sul vulcano.

const ID := "midway_isole"
## il mare che serve alle flotte (lavoro delle missioni, 29/12): la flotta giapponese gira lungo questa linea, 800 m per parte
## e 700 oltre i capi; più un tratto a nord-est dove vanno le navi ferite
const ROTTA_DA := Vector2(-8980, -7630)
const ROTTA_A := Vector2(-6830, -10260)
const ACQUE: Array = [[-5500, -12500, 1500]]


func _scenario() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://dati/modi/midway.json"))


func _mondo() -> MondoSim:
	var m := MondoSim.new()
	m.apri("midway", ID)
	return m


func prova_stanno_solo_nella_battaglia_aperta() -> void:
	uguale(_scenario()["ambiente"].get("contorno", ""), ID, "lo scenario della Battaglia aperta le dichiara")
	for f: String in DirAccess.get_files_at("res://dati/campagna/missioni/"):
		if f.ends_with(".json"):
			verifica(not FileAccess.get_file_as_string("res://dati/campagna/missioni/" + f).contains(ID), "%s non le ha: le campagne aspettano" % f)
	var senza := MondoSim.new()
	senza.apri("midway")
	uguale(senza.quota_suolo(-15000, -2000), 0.0, "senza contorno lì c'è mare")
	uguale(senza.mappa["piste"].size(), 3, "e le piste di Midway sono tre")


func prova_nella_battaglia_aperta_ci_sono_meno_piante() -> void:
	var web: ProfiloGrafico = load("res://profili/web.tres") as ProfiloGrafico
	var poche: ProfiloGrafico = AmbienteMissione.per_le_piante(Modi.missione(&"atollo"), web)
	uguale([poche.piante_raggio, poche.nome], [600.0, web.nome], "si disegnano fino a 600 m")
	uguale([roundi(poche.vegetazione * 100.0), roundi(poche.piante_densita * 100.0)], [67, 50], "un terzo in meno, atollo e isole")
	uguale(web.piante_raggio, 900.0, "il profilo di tutti non si tocca")
	uguale(AmbienteMissione.per_le_piante(Campagna.missione(&"op3-m1"), web) == web, true, "la campagna di Midway resta com'era")
	var veg: VegetazioneAlta = VegetazioneAlta.new()
	veg.prepara(func(_x: float, _z: float) -> float: return 0.0)
	var piena: float = 0.0
	var rada: float = 0.0
	for i: int in 200:
		piena += veg.fittezza(i * 37.0, i * -53.0)
	veg.imposta_profilo(poche)
	for i: int in 200:
		rada += veg.fittezza(i * 37.0, i * -53.0)
	verifica(piena > 0.0 and absf(rada / piena - 0.67) < 0.01, "le chiazze restano, con meno piante dentro (%.2f)" % (rada / maxf(piena, 0.01)))
	veg.free()


func prova_terra_piste_e_punti() -> void:
	var m: MondoSim = _mondo()
	verifica(m.quota_suolo(-15000, -2750) > 600.0 or m.quota_suolo(-15300, -2000) > 600.0, "il vulcano è alto")
	verifica(m.quota_suolo(11800, -2320) > 300.0, "il cono a est è un monte")
	verifica(m.quota_suolo(3900, 9700) > 350.0, "l'isola a sud ha le sue cime")
	uguale(m.mappa["piste"].size(), 6, "si aggiungono la pista «ovest» e le due incrociate del campo nemico")
	for x: int in range(-8780, -7620, 40):
		vicino(m.quota_suolo(x, -3500), 3.0, 0.6, "pista ovest in piano a x %d" % x)
	for x: int in range(0, 900, 60):
		verifica(m.quota_suolo(-8820 - x, -3500) < 12.0 and m.quota_suolo(-7580 + x, -3500) < 12.0, "ai capi della pista niente rilievi (%d m)" % x)
	for p: Dictionary in m.mappa["piste"].slice(4):                 # le due piste nemiche, da un capo all'altro e oltre
		var c := Vector2(p["centro"][0], p["centro"][1])
		var v := Vector2(p["direzione"][0], p["direzione"][1])
		var mezza: float = p["lunghezza"] / 2.0
		for t: int in range(-int(mezza), int(mezza) + 1, 50):
			var q: Vector2 = c + v * t
			vicino(m.quota_suolo(q.x, q.y), 4.0, 0.6, "pista %s in piano a %d" % [p["nome"], t])
		for t: int in range(0, 500, 50):
			for q: Vector2 in [c + v * (mezza + t), c - v * (mezza + t)]:
				verifica(m.quota_suolo(q.x, q.y) < 8.0, "ai capi di %s niente rilievi (%s)" % [p["nome"], q])
	for posto: Array in [["base_ovest", -220.0, 3.0], ["base_est", 0.0, 4.0]]:
		var c: Array = m.mappa["punti"][posto[0]]
		for dx: int in range(-100, 101, 50):
			for dz: int in range(-70, 71, 35):
				var q: float = m.quota_suolo(c[0] + dx, c[2] + posto[1] + dz)
				vicino(q, posto[2], 1.0, "%s: piano per gli edifici (a %d, %d)" % [posto[0], dx, dz])
	for x: int in range(-10950, -9499, 75):                        # il campo nemico: edifici a nord e a sud della pista
		for z: int in [-10960, -10870, -10640, -10560]:
			vicino(m.quota_suolo(x, z), 4.0, 0.6, "campo nemico in piano a (%d, %d)" % [x, z])
	for p: String in ["base_nord", "base_ovest", "base_est"]:
		var s: Array = m.mappa["punti"][p + "_spiaggia"]
		var l: Array = m.mappa["punti"][p + "_largo"]
		verifica(m.quota_suolo(s[0], s[2]) >= 0.0 and m.quota_suolo(s[0], s[2]) < 4.0, p + ": spiaggia bassa")
		for i: int in range(2, 11):
			var q: Vector3 = Vector3(s[0], 0, s[2]).lerp(Vector3(l[0], 0, l[2]), i / 10.0)
			uguale(m.quota_suolo(q.x, q.z), 0.0, "%s: acqua libera davanti (%d)" % [p, i])


func prova_navi_e_sbarchi_restano_in_acqua() -> void:
	var m: MondoSim = _mondo()
	var isole: GrigliaQuote = m._attorno
	var lungo: Vector2 = (ROTTA_A - ROTTA_DA).normalized()
	for t: int in range(-700, int(ROTTA_DA.distance_to(ROTTA_A)) + 701, 125):
		for di_lato: int in range(-800, 801, 100):
			var q: Vector2 = ROTTA_DA + lungo * t + lungo.orthogonal() * di_lato
			verifica(isole.quota(q.x, q.y) <= 0.0, "la flotta giapponese ha mare libero: terra a %s" % q)
	for a: Array in ACQUE:
		var x: float = -a[2]
		while x <= a[2]:
			var z: float = -a[2]
			while z <= a[2]:
				if Vector2(x, z).length() <= a[2]:
					verifica(isole.quota(a[0] + x, a[1] + z) <= 0.0, "acqua attorno a (%d, %d): terra a (%d, %d)" % [a[0], a[1], a[0] + x, a[1] + z])
				z += 125.0
			x += 125.0
	# dentro il rettangolo di Midway le isole nuove non aggiungono niente: l'atollo resta quello
	for x: int in range(-7300, 5501, 100):
		for z: int in range(-9500, 3301, 100):
			verifica(isole.quota(x, z) <= 0.0, "niente isole nuove sopra l'atollo (%d, %d)" % [x, z])
	for f: Dictionary in _scenario()["flotte"]:
		for c: String in ["inizio", "punto", "largo", "base"]:
			if f.has(c):
				uguale(m.quota_suolo(f[c][0], f[c][1]), 0.0, "%s, %s: in acqua" % [f["id"], c])


func prova_si_urta_cio_che_si_vede() -> void:
	var isole := Isole.new()
	isole.imposta_mappa("midway")
	isole.imposta_contorno(ID)
	verifica(isole.fondale_largo != null and isole.fondale_largo_rettangolo.z > 30000.0, "il mare sa dov'è il bassofondo delle isole")
	var m: MondoSim = _mondo()
	for p: Vector2 in [Vector2(-15300, -2000), Vector2(3900, 9700), Vector2(-8200, -3500), Vector2(-10100, -10750), Vector2(-11350, -11350), Vector2(1500, -11500), Vector2(-2900, -430)]:
		vicino(maxf(isole.quota(p.x, p.y), 0.0), m.quota_suolo(p.x, p.y), 0.5, "vista e urti d'accordo a %s" % p)
	# presso le isole dove si vola basso il mare legge un fondale fitto, così schiuma e bassofondo stanno sulla riva vera
	verifica(isole.fondale_vicino != null and isole.fondale_vicino.get_size() == Vector2(768, 768), "c'è il fondale fitto per la riva")
	uguale(isole.fondale_vicino_rettangoli.size(), 4, "quattro riquadri")
	isole.free()
	verifica(FumoVulcano.di(Vector3.ZERO).multimesh.instance_count <= 32, "il fumo è leggero")


## fino al 29/12 la costa era un setaccio: migliaia di pozzette in una fascia di 250 m, quindi sabbia nuda e acqua a macchie. E gli
## ovali erano perfetti. La terra delle basi non ha buchi, e la costa è più lunga di quella di un ovale con la stessa area
func prova_le_coste_non_sono_un_setaccio() -> void:
	var m: MondoSim = _mondo()
	for a: Array in [[-10100.0, -10750.0, 2400.0], [-8600.0, -3480.0, 1290.0], [1500.0, -11500.0, 700.0]]:
		var lato: int = int(a[2] * 2.0 / 20.0)
		var terra: PackedByteArray = []
		for j: int in lato:
			for i: int in lato:
				terra.append(int(m._attorno.quota(a[0] - a[2] + i * 20.0, a[1] - a[2] + j * 20.0) > 0.0))
		# dal centro, a macchia d'olio: quanta terra è unita e quanta riva ha
		var viste: Dictionary[int, bool] = {}
		var coda: PackedInt32Array = [lato / 2 * lato + lato / 2]
		viste[coda[0]] = true
		var riva: int = 0
		while not coda.is_empty():
			var q: int = coda[coda.size() - 1]
			coda.remove_at(coda.size() - 1)
			for d: int in [1, -1, lato, -lato]:
				var p: int = q + d
				if p < 0 or p >= terra.size() or terra[p] == 0:
					riva += 1
				elif not viste.has(p):
					viste[p] = true
					coda.append(p)
		var tonda: float = 4.0 * sqrt(viste.size() * 4.0 / PI)      # i lati a scalini di un cerchio con la stessa area
		verifica(riva > tonda * 1.02 and riva < tonda * 1.9, "costa di (%d, %d): %d lati contro %d di un cerchio" % [a[0], a[1], riva, tonda])


## Davide, 29/12: «si vede lo scatto dove l'acqua tocca l'isola». La riva entrava in mare con un muretto di 8 metri: ogni punto
## di terra accanto al mare (a 40 m) resta basso, tranne sotto le pietre dei faraglioni. E anche l'isolotto davanti al vulcano ha le
## quote fitte, se no la linea dell'acqua era fatta di spezzoni dritti di 40 m
func prova_la_riva_entra_in_acqua_senza_muretti() -> void:
	var m: MondoSim = _mondo()
	var g: GrigliaQuote = m._attorno
	var faraglioni: Array = m.mappa.get("scogli", _scogli()).filter(func(r: Array) -> bool: return int(r[7]) == 0)
	var riva: int = 0
	var alta: float = 0.0
	var dove := Vector2.ZERO
	for j: int in range(1, g.nz - 1):
		for i: int in range(1, g.nx - 1):
			var x: float = g.x0 + (i + 0.5) * g.passo
			var z: float = g.z0 + (j + 0.5) * g.passo
			var q: float = g.quota(x, z)
			if q <= 0.0 or (g.quota(x - 40.0, z) > 0.0 and g.quota(x + 40.0, z) > 0.0 and g.quota(x, z - 40.0) > 0.0 and g.quota(x, z + 40.0) > 0.0):
				continue
			if faraglioni.any(func(r: Array) -> bool: return Vector2(x - r[0], z - r[2]).length() < 200.0):
				continue
			riva += 1
			if q > alta:
				alta = q
				dove = Vector2(x, z)
	verifica(riva > 3000 and alta < 4.0, "%d punti di riva, il più alto %.1f m a %s" % [riva, alta, dove])
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://isole/dati/%s/isole.json" % ID))
	var v: Dictionary = info["aree"]["vulcano"]
	var area := Rect2(v["x0"], v["z0"], v["lati"][0] * v["passo"], v["lati"][1] * v["passo"])
	verifica(v.get("quote", false) and area.encloses(Rect2(-12320, -1660, 660, 400)), "quote fitte fin oltre l'isolotto del vulcano")


func _scogli() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string("res://dati/mappe/%s.json" % ID))["scogli"]


## i faraglioni erano coni lisci: ora sono blocchi di pietra veri, con gli scogli attorno. Ciò che ferma un aereo sta dentro un
## blocco, la cima principale si urta, e sopra non restano alberi a mezz'aria
func prova_i_faraglioni_sono_di_roccia() -> void:
	var righe: Array = _scogli()
	var grandi: Array = righe.filter(func(r: Array) -> bool: return int(r[7]) == 0)
	verifica(grandi.size() >= 19 * 8 and righe.size() - grandi.size() >= 19 * 8, "%d blocchi e %d scogli" % [grandi.size(), righe.size() - grandi.size()])
	var nodo: ScogliIsole = ScogliIsole.di(righe)
	var posti: int = 0
	var maglia: AABB = AABB()
	for n: Node in nodo.get_children():
		var mm: MultiMesh = (n as MultiMeshInstance3D).multimesh
		posti += mm.instance_count
		if mm.instance_count > 0 and maglia.size == Vector3.ZERO and mm.mesh.get_aabb().size.y > 3.0:
			maglia = mm.mesh.get_aabb()
	uguale(posti, righe.size(), "tutti posati")
	verifica(nodo.get_child_count() <= 40 and maglia.size.y > 3.0, "pochi ordini di disegno (%d)" % nodo.get_child_count())
	nodo.free()
	var scatole: Array = grandi.map(func(r: Array) -> AABB: return ScogliIsole.posa(r) * maglia)
	var m: MondoSim = _mondo()
	for centro: Vector2 in [Vector2(7600, -1400), Vector2(-12350, -500), Vector2(2000, 10950)]:
		var cima: float = 0.0
		for dx: int in range(-200, 201, 20):
			for dz: int in range(-200, 201, 20):
				var p := Vector2(centro.x + dx, centro.y + dz)
				var q: float = m.quota_suolo(p.x, p.y)
				cima = maxf(cima, q)
				if q > 15.0:
					verifica(scatole.any(func(s: AABB) -> bool: return s.grow(20.0).has_point(Vector3(p.x, q, p.y))), "%s: quota %.0f dove non c'è pietra (%s)" % [centro, q, p])
		verifica(cima > 90.0, "%s: la torre si urta (%.0f m)" % [centro, cima])
	var piante: PackedByteArray = GrigliaQuote.apri_gz("res://isole/dati/%s/piante_largo.bin" % ID)
	for r: Array in [[7600.0, -1400.0], [-12350.0, -500.0], [2000.0, 10950.0], [6500.0, 2600.0]]:
		uguale(piante[int((r[1] + 24576.0) / 40.0) * 1024 + int((r[0] + 20480.0) / 40.0)], 0, "niente alberi sopra le pietre (%s)" % [r])
	var isole := Isole.new()
	isole.imposta_mappa("midway")
	isole.imposta_contorno(ID)
	verifica(isole.find_child("Scogli", true, false) != null, "nel gioco ci sono")
	isole.free()


## il confine fra la giungla e l'erba dell'isola nemica era una riga dritta di centinaia di metri
func prova_il_bosco_non_finisce_col_righello() -> void:
	var codici: PackedByteArray = GrigliaQuote.apri_gz("res://isole/dati/%s/piante_nord.bin" % ID)
	var bosco: Callable = func(i: int, j: int) -> bool: return codici[j * 640 + i] == VegetazioneAlta.Cosa.FORESTA
	for r: Rect2i in [Rect2i(446, 399, 29, 25), Rect2i(471, 399, 21, 20)]:      # a 8 m: x -9230..-9000 e -9030..-8860
		var lati: int = 0
		for j: int in range(r.position.y, r.end.y):
			for i: int in range(r.position.x, r.end.x):
				lati += int(bosco.call(i, j) != bosco.call(i + 1, j)) + int(bosco.call(i, j) != bosco.call(i, j + 1))
		verifica(lati > r.size.x * 3, "orlo frastagliato: %d lati su %d colonne (una riga dritta ne ha una e mezza per colonna)" % [lati, r.size.x])


## creste e solchi veri (29/12: «ridged fractal terrain ed erosione»): in giro sui fianchi dei coni la quota va su e giù il
## doppio di prima (26 e 15 metri di scarto); le piste, gli edifici e la riva restano com'erano (le prove qui sopra)
func prova_i_fianchi_sono_incisi() -> void:
	var m: MondoSim = _mondo()
	for giro: Array in [["vulcano", -15000.0, -2000.0, 900.0, 38.0], ["cono", 11800.0, -2600.0, 900.0, 21.0]]:
		var quote: PackedFloat32Array = []
		for i: int in 280:
			quote.append(m.quota_suolo(giro[1] + giro[3] * cos(i * TAU / 280), giro[2] + giro[3] * sin(i * TAU / 280)))
		var media: float = 0.0
		for q: float in quote:
			media += q / quote.size()
		var scarto: float = 0.0
		for q: float in quote:
			scarto += (q - media) * (q - media) / quote.size()
		verifica(sqrt(scarto) > giro[4], "%s: scarto di quota in giro %.0f m" % [giro[0], sqrt(scarto)])


## fuori dal rettangolo di Midway la mappa della barriera non dice niente: letta sul bordo diceva «ciglio» e metteva schiuma a
## macchie su tutto il bassofondo delle isole nuove
func prova_la_schiuma_del_ciglio_solo_a_midway() -> void:
	var mare: String = FileAccess.get_file_as_string("res://oceano/mare.gdshader")
	verifica(mare.contains("all(greaterThan(uv_b, vec2(0.0))) && all(lessThan(uv_b, vec2(1.0)))"), "il mare guarda la barriera solo dove c'è")


func prova_pesano_poco() -> void:
	var byte: int = FileAccess.get_file_as_bytes("res://dati/mappe/%s.bin" % ID).size()
	for f: String in DirAccess.get_files_at("res://isole/dati/" + ID):
		if not f.ends_with(".import"):
			byte += FileAccess.get_file_as_bytes("res://isole/dati/%s/%s" % [ID, f]).size()
	byte += FileAccess.get_file_as_bytes("res://dati/mappe/%s.json" % ID).size()
	verifica(byte <= 2377365, "le isole non pesano più di prima di faraglioni e solchi (%d byte)" % byte)
	var missione: Dictionary = {"id": "atollo", "ambiente": _scenario()["ambiente"], "giocatore": {"tipo": "sbd"}, "gruppi": []}
	uguale(Taglio.di("res://dati/mappe/%s.bin" % ID), &"mappa-midway_isole", "nel browser hanno un pacchetto loro")
	verifica(&"mappa-midway_isole" in Pacchetti.della_missione(missione), "e la Battaglia aperta lo chiede")


## chi vola da solo verso il vulcano, più basso della cima, gli passa attorno o sopra: vicino a chi gioca e lontano
func prova_chi_vola_da_solo_non_si_pianta() -> void:
	for dove: Array in [[0.0, 3000.0, 0.0], [-11500.0, 2500.0, -2000.0]]:
		for caso: Array in [["f4f", 500.0, -2000.0], ["b5n", 560.0, -2600.0], ["a6m", 350.0, -1300.0]]:
			var g: Dictionary = _gruppo("g", caso[0], "usa", 3, [-10500, caso[1], caso[2]], 270.0, {"tipo": "pattuglia", "centro": "oltre", "raggio_m": 400, "ingaggia_m": 0})
			var mis: Dictionary = _missione([g], {"punti": {"oltre": [-18500, caso[1], caso[2]]}, "senza_danni": true})
			mis["ambiente"] = TERRA.merged({"mappa": "midway", "contorno": ID}, true)
			mis["giocatore"]["pos"] = dove
			var b: Battaglia = _apri(mis)
			var caduti: int = 0
			for i: int in 100:
				_vola(b, 1.0)
				for a: Aereo in b.aerei:
					if a != b.giocatore and a.vivo and a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z) < 3.0:
						caduti += 1
			var vivi: int = b.aerei.filter(func(a: Aereo) -> bool: return a != b.giocatore and a.vivo).size()
			uguale([vivi, caduti], [3, 0], "%s a %d m verso il vulcano, chi gioca a %s" % [caso[0], caso[1], dove])
