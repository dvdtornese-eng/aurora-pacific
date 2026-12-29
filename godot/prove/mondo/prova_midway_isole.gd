extends "res://prove/nucleo/base_battaglia.gd"
## Le isole attorno a Midway nella Battaglia aperta (25/12): stanno solo lì, non finiscono sotto navi o rotte, ciò che si vede è
## ciò che si urta, le basi hanno il piano per pista ed edifici, e chi vola da solo non si pianta sul vulcano.

const ID := "midway_isole"
## attorno a questi punti delle flotte dev'esserci acqua: dove girano entro 4 km, dove rientrano entro 1,5 km (thread delle missioni)
const ACQUE: Array = [[-9800, -10500, 5000], [1900, -9700, 3000], [5200, -11800, 4200], [-7400, 3500, 3000], [-12600, -13600, 1500],
		[5500, -7200, 1500], [9900, -13800, 1500], [-10300, 5400, 1500], [-13600, -14200, 1500], [-14300, -11200, 1500], [-10800, -15800, 1500],
		[6800, -7000, 1500], [6300, -4700, 1500], [8100, -8400, 1500], [10900, -14100, 1500], [8400, -15400, 1500], [12400, -11800, 1500],
		[-10500, 5800, 1500], [-11100, 3400, 1500]]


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
	uguale(m.mappa["piste"].size(), 4, "la pista «ovest» si aggiunge")
	for x: int in range(-8780, -7620, 40):
		vicino(m.quota_suolo(x, -3500), 3.0, 0.6, "pista ovest in piano a x %d" % x)
	for x: int in range(0, 900, 60):
		verifica(m.quota_suolo(-8820 - x, -3500) < 12.0 and m.quota_suolo(-7580 + x, -3500) < 12.0, "ai capi della pista niente rilievi (%d m)" % x)
	for p: String in ["base_ovest", "base_sud", "base_est"]:
		var c: Array = m.mappa["punti"][p]
		for dx: int in range(-100, 101, 50):
			for dz: int in range(-70, 71, 35):
				var q: float = m.quota_suolo(c[0] + dx, c[2] - (220.0 if p == "base_ovest" else 0.0) + dz - (50.0 if p == "base_sud" else 0.0) - (0.0 if p != "base_sud" else 0.0))
				verifica(q > 1.0 and q < 7.0, "%s: piano per gli edifici (%.1f m a %d, %d)" % [p, q, dx, dz])
	for p: String in ["base_sud", "base_est"]:
		var s: Array = m.mappa["punti"][p + "_spiaggia"]
		var l: Array = m.mappa["punti"][p + "_largo"]
		verifica(m.quota_suolo(s[0], s[2]) > 0.2 and m.quota_suolo(s[0], s[2]) < 4.0, p + ": spiaggia bassa")
		for i: int in range(3, 11):
			var q: Vector3 = Vector3(s[0], 0, s[2]).lerp(Vector3(l[0], 0, l[2]), i / 10.0)
			uguale(m.quota_suolo(q.x, q.z), 0.0, "%s: acqua libera davanti (%d)" % [p, i])


func prova_navi_e_sbarchi_restano_in_acqua() -> void:
	var m: MondoSim = _mondo()
	var isole: GrigliaQuote = m._attorno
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
	for p: Vector2 in [Vector2(-15300, -2000), Vector2(3900, 9700), Vector2(-8200, -3500), Vector2(2130, 6880), Vector2(7600, -1400), Vector2(-2900, -430)]:
		vicino(maxf(isole.quota(p.x, p.y), 0.0), m.quota_suolo(p.x, p.y), 0.5, "vista e urti d'accordo a %s" % p)
	isole.free()
	verifica(FumoVulcano.di(Vector3.ZERO).multimesh.instance_count <= 32, "il fumo è leggero")


func prova_pesano_poco() -> void:
	var byte: int = FileAccess.get_file_as_bytes("res://dati/mappe/%s.bin" % ID).size()
	for f: String in DirAccess.get_files_at("res://isole/dati/" + ID):
		if not f.ends_with(".import"):
			byte += FileAccess.get_file_as_bytes("res://isole/dati/%s/%s" % [ID, f]).size()
	verifica(byte < 3 * 1024 * 1024, "le isole stanno sotto 3 MB (%.1f)" % (byte / 1048576.0))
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
