extends Prova
## Le mappe montuose della campagna (Guadalcanal, Luzon…; Oahu ha le sue prove) senza scheda grafica: contratto, quote
## note, punti e piste al loro posto, bersagli delle missioni su terra o in mare vero, aree fitte senza cuciture, piante
## dove possono stare, triangoli, memoria del telefono e pesi. Una prova per mappa: si aggiunge qui quando la mappa entra.

const MISSIONI := "res://dati/campagna/missioni/"
## la memoria video di una mappa montuosa sul telefono (l'isola con i colori, le quote e il fondale), MB
const MEMORIA_TELEFONO := 30.0


## `cime` = [x, z, raggio, quota vera, tolleranza]; `mare` e `porto` = punti d'acqua, aperta o riparata; `occhi` = da dove si guarda
func prova_guadalcanal() -> void:
	await _mappa("guadalcanal", {
		"cime": [[-12620, 23980, 700, 410, 60], [-31000, -14500, 2500, 485, 60], [-6060, 20500, 300, 34, 10], [9420, -16650, 200, 45, 6]],
		"mare": [[0, 0], [-20000, 0], [-9000, 12000]], "porto": [[7600, -18800]], "acqua": ["rada"],
		"piante": {"palma": Vector2(-6400, 16600), "kunai": Vector2(-5800, 19800), "albero": Vector2(-8600, 18300)},
		"occhi": [Vector3(-7600, 330, 19250), Vector3(-9500, 4200, 24500), Vector3(3300, 520, -14900), Vector3(-21800, 170, 14900)],
	})


func prova_luzon() -> void:
	await _mappa("luzon", {
		"cime": [[19728, -2160, 700, 1026, 50], [-22600, 4800, 800, 1745, 50], [0, 0, 100, 148, 1]],
		"mare": [[-75000, 20000], [20000, 60000], [-33000, -105000]], "porto": [], "acqua": ["lingayen", "baia_manila"],
		"piante": {"kunai": Vector2(-1500, -2600), "albero": Vector2(-5000, -4300)},
		"occhi": [Vector3(1500, 560, 2600), Vector3(1500, 5000, -14500), Vector3(9500, 650, 3000), Vector3(-2000, 3000, -9000)],
	})


func prova_truk() -> void:
	await _mappa("truk", {
		"cime": [[-17340, 8740, 500, 443, 30], [7940, -2100, 500, 370, 40], [9940, 5260, 500, 344, 40], [11640, 7020, 40, 3, 1]],
		"mare": [[0, -15000], [15000, 12000], [31000, 0]], "porto": [],
		"acqua": ["rada_eten", "rada_combinata", "rada_moen", "passo_nord", "passo_nordest", "passo_salat", "passo_otta", "passo_sud", "passo_piaanu"],
		"piante": {"palma": Vector2(7040, -4224), "kunai": Vector2(9300, -2100), "albero": Vector2(8000, -3400)},
		"occhi": [Vector3(14300, 420, 9300), Vector3(2500, 4600, 17500), Vector3(4600, 260, -6900), Vector3(29900, 900, 17200)],
	})


func prova_saipan() -> void:
	await _mappa("saipan", {
		"cime": [[1500, -7550, 700, 474, 20], [-10600, 8500, 500, 170, 15], [0, 0, 100, 65, 1], [-9900, 4420, 100, 32, 1], [2200, 1900, 500, 95, 25]],
		"mare": [[-20000, 0], [10000, -5000], [-5500, 3000], [-6200, -3600]], "porto": [],
		"acqua": ["magicienne", "rada_garapan", "rada_tanapag", "rada_tinian", "spiagge_sbarco", "mare_est"],
		"piante": {"canna": Vector2(810, -726), "albero": Vector2(-450, -6018), "palma": Vector2(-3726, -222)},
		"occhi": [Vector3(-2300, 420, 2300), Vector3(-3500, 4500, 9500), Vector3(-5600, 500, -6800), Vector3(-9300, 95, 9300)],
	})


func prova_rabaul() -> void:
	await _mappa("rabaul", {
		"cime": [[3540, -820, 500, 688, 40], [4820, 2060, 500, 490, 40], [-2260, 5020, 400, 230, 20], [3420, 1980, 300, 223, 20], [-5000, 11250, 100, 357, 1]],
		"mare": [[9500, 6500], [0, -20000], [20000, 2500], [-25000, 5000]], "porto": [[-1500, 600], [1850, 1600]], "bosco": Rect2(-10000, 25000, 20000, 9000),
		"acqua": ["simpson", "rada_sud", "matupi_harbor", "blanche", "bocca", "stretto"],
		"piante": {"albero": Vector2(-3712, -3712), "kunai": Vector2(4224, -384), "palma": Vector2(640, 2176)},
		"occhi": [Vector3(2200, 900, 6800), Vector3(9500, 4200, 5200), Vector3(-1800, 350, 900), Vector3(-3300, 800, 13300)],
	})


func prova_buin() -> void:
	await _mappa("buin", {
		"cime": [[-6100, -38260, 500, 2203, 60], [10260, -6860, 400, 205, 20], [25620, -8740, 500, 502, 40], [14670, -4778, 100, 6, 1], [26180, 17800, 40, 5, 1]],
		"mare": [[14000, 8000], [-26000, 8000], [26500, -3000], [27500, 29300]], "porto": [], "bosco": Rect2(-20000, -28000, 30000, 10000),
		"acqua": ["tonolei", "faisi", "rada_buin", "rada_faisi", "canale", "mare_ovest", "imbocco_tonolei"],
		"piante": {"albero": Vector2(10880, -10112), "palma": Vector2(17792, -7040)},
		"occhi": [Vector3(16200, 430, -2500), Vector3(21500, 2600, 3500), Vector3(-13500, 420, -1500), Vector3(25100, 230, 18900)],
	})


func prova_torokina() -> void:
	await _mappa("torokina", {
		"cime": [[17220, -12500, 500, 1867, 60], [18220, -8980, 500, 737, 40], [-2980, -34020, 500, 2510, 60], [-1250, -650, 150, 10, 6]],
		"mare": [[-3300, 1800], [8000, 9000], [-18000, 8000], [-15000, -8000]], "porto": [], "bosco": Rect2(-6000, -30000, 16000, 15000),
		"acqua": ["trasporti", "baia", "mare_aperto", "bocca_nord"],
		"piante": {"albero": Vector2(-7552, -7552), "palma": Vector2(128, -1152), "kunai": Vector2(14782, -6818)},
		"occhi": [Vector3(-3600, 420, 2300), Vector3(1500, 3200, 9500), Vector3(4200, 380, 900), Vector3(-6500, 1300, 2500)],
	})


func prova_wewak() -> void:
	await _mappa("wewak", {
		"cime": [[12300, -19940, 500, 725, 40], [21340, 11060, 500, 480, 60], [24333, 7058, 40, 5, 1], [-11420, 10500, 500, 1179, 60]],
		"mare": [[31000, 2000], [-16000, -20000], [0, -25000]], "porto": [], "bosco": Rect2(-30000, 2000, 30000, 8000),
		"acqua": ["rada_wewak", "mare_boram", "mare_dagua", "mare_nord", "uscita_est"],
		"piante": {"albero": Vector2(27776, 3712), "palma": Vector2(19584, 4224), "kunai": Vector2(23168, 9088)},
		"occhi": [Vector3(26300, 360, 5200), Vector3(14000, 2600, -9000), Vector3(-13800, 420, -14700), Vector3(25700, 90, 7396)],
	})


func prova_buna() -> void:
	await _mappa("buna", {
		"cime": [[-2980, 28660, 600, 1743, 60], [1900, 33980, 500, 1549, 60], [4150, -4380, 40, 5, 1], [-1700, 4980, 20, 41, 1]],
		"mare": [[5000, -20000], [20000, -4000], [14000, -24000]], "porto": [], "bosco": Rect2(-20000, 20000, 24000, 9000),
		"acqua": ["oro_bay", "rada_buna", "mare_nord", "mare_est", "arrivo_nemici", "fuga"],
		"piante": {"albero": Vector2(-9856, 128), "palma": Vector2(3200, -5248), "kunai": Vector2(-1920, 7040)},
		"occhi": [Vector3(7000, 420, -5700), Vector3(-700, 480, 6900), Vector3(9500, 520, -9500), Vector3(2000, 3000, -9000)],
	})


func prova_huon() -> void:
	await _mappa("huon", {
		"cime": [[-71400, -75320, 1500, 2240, 80], [-44120, -41000, 800, 373, 40]],
		"mare": [[7400, -7400], [15000, 4000], [2000, 26000], [-28000, -4000]], "porto": [], "bosco": Rect2(-70000, -70000, 24000, 20000),
		"acqua": ["convoglio", "cacciatorpediniere", "arrivo_bassi", "arrivo_alti", "rotta_lae", "tami", "rientro_rabaul"],
		"piante": {"albero": Vector2(-45955, -48515), "palma": Vector2(-38205, -45015), "kunai": Vector2(-40455, -43765)},
		"occhi": [Vector3(14000, 40, 4000), Vector3(-20000, 560, -22000), Vector3(-37500, 400, -43000)],
	})


func prova_moresby() -> void:
	await _mappa("moresby", {
		"cime": [[-8300, -6220, 500, 404, 30], [19860, 5060, 600, 1084, 60], [2251, 164, 40, 37, 1], [-720, 5620, 40, 18, 1]],
		"mare": [[-8000, 20000], [-25000, 18000], [-6600, 10800]], "porto": [[-7700, 3300], [-8800, 700]], "bosco": Rect2(12000, -32000, 20000, 14000),
		"acqua": ["rada", "fairfax", "bootless", "passo_basilisk", "largo"],
		"piante": {"albero": Vector2(3712, -12672), "palma": Vector2(-3200, 4736), "kunai": Vector2(3712, 3200)},
		"occhi": [Vector3(4700, 420, 3000), Vector3(-3000, 3400, -9500), Vector3(-9800, 480, 7600), Vector3(-4200, 260, 8400)],
	})


func prova_wau() -> void:
	await _mappa("wau", {
		"cime": [[-4380, 1220, 500, 1574, 60], [8980, -11780, 500, 1675, 60], [67, 62, 10, 300, 1.5], [-7500, -14200, 40, 86, 1]],
		"mare": [], "porto": [], "bosco": Rect2(-30000, 10000, 40000, 20000), "acqua": ["salamaua"],
		"piante": {"albero": Vector2(-4736, -4992), "kunai": Vector2(1152, 128)},
		"occhi": [Vector3(2700, 520, -1900), Vector3(1800, 560, -5600), Vector3(-350, 370, 370), Vector3(7500, 1900, 6500)],
	})


func prova_leyte() -> void:
	await _mappa("leyte", {
		"cime": [[-42440, -1480, 800, 1302, 60], [15080, -39000, 800, 716, 50], [-18930, -25050, 40, 3, 1], [-32521, 919, 40, 57, 1]],
		"mare": [[10000, 14000], [20000, 30000], [60000, 50000]], "porto": [], "bosco": Rect2(-50000, -6000, 10000, 10000),
		"acqua": ["rada", "golfo", "golfo_sud", "convoglio", "arrivo_sud"],
		"piante": {"albero": Vector2(-36995, -4995), "palma": Vector2(-22745, -4995), "kunai": Vector2(-36245, -1995)},
		"occhi": [Vector3(-16500, 330, -22800), Vector3(-17600, 480, 6800), Vector3(-30000, 260, 1000), Vector3(38000, 2600, 36000)],
	})


func prova_munda() -> void:
	await _mappa("munda", {
		"cime": [[-24580, -41820, 600, 1768, 60], [5780, 15340, 600, 1045, 50], [-3300, -1500, 300, 84, 10], [-4100, -220, 40, 4.5, 1]],
		"mare": [[-6000, 5500], [-14000, 12000], [-30000, -8000]], "porto": [], "bosco": Rect2(-4000, -22000, 12000, 12000),
		"acqua": ["porto_rendova", "largo_munda", "arrivo_mare", "arrivo_nemici", "uscita"],
		"piante": {"albero": Vector2(-6272, -3712), "palma": Vector2(-5248, -640)},
		"occhi": [Vector3(-8800, 520, 2600), Vector3(-3500, 430, 350), Vector3(2500, 2900, 6500), Vector3(-2750, 120, -900)],
	})


func prova_kanoya() -> void:
	await _mappa("kanoya", {
		"cime": [[-17780, -24660, 700, 1092, 50], [-30140, 20740, 500, 917, 50], [-2420, -13260, 600, 1216, 60], [-560, -10, 40, 62, 1]],
		"mare": [[14000, 38000], [30000, 16000], [34000, 9000], [-12000, 4000]], "porto": [], "bosco": Rect2(-4160, -14240, 5000, 5000),
		"acqua": ["baia", "arrivo_est", "largo_sud", "uscita", "shibushi"],
		"piante": {"albero": Vector2(-6275, -8835)},
		"occhi": [Vector3(2100, 430, 900), Vector3(23500, 560, 1500), Vector3(-9500, 600, -9500), Vector3(5000, 200, -2500)],
	})


func prova_tokyo() -> void:
	await _mappa("tokyo", {
		"cime": [[-74520, 5240, 1200, 3756, 80], [-5720, 48360, 800, 378, 40], [-25750, -620, 60, 2.6, 1], [23600, 11300, 60, 9, 1]],
		"mare": [[50000, 20000], [60000, 2000], [-26000, 60000]], "porto": [[-15000, 3000], [-10000, -4000], [-20000, 12000]], "bosco": Rect2(-82400, -58560, 5000, 5000),
		"acqua": ["baia", "uraga", "sagami", "largo_chiba", "arrivo_est", "largo_choshi", "uscita_sud"],
		"piante": {"albero": Vector2(22355, 5245)},
		"occhi": [Vector3(-26000, 330, -7000), Vector3(-30000, 520, -12500), Vector3(24500, 300, 9500), Vector3(-40000, 5200, -15000)],
	})


func prova_iwo() -> void:
	await _mappa("iwo", {
		"cime": [[-3015, 3215, 300, 167, 8], [915, -325, 60, 116, 5], [-1500, 1430, 30, 80, 1], [-250, -1350, 30, 108, 1]],
		"mare": [[-300, 5200], [-7000, 0], [4000, 3000]], "porto": [],
		"acqua": ["linea_di_partenza", "mezzi_da_sbarco", "navi", "largo_ovest", "arrivo"],
		"piante": {"albero": Vector2(-3462, -2442)},
		"occhi": [Vector3(-1700, 300, 4300), Vector3(-3100, 260, 2400), Vector3(700, 330, 900), Vector3(3500, 2600, 5200)],
	})


func prova_tarawa() -> void:
	await _mappa("tarawa", {
		"cime": [[-100, 70, 30, 3, 0.5], [24600, -1600, 60, 2.9, 1.5]],
		"mare": [[-9800, 2500], [-9000, -9500], [1000, 6000]], "porto": [],
		"acqua": ["laguna", "passo", "trasporti", "largo_ovest", "largo_sud"],
		"piante": {"palma": Vector2(-900, 64)},
		"occhi": [Vector3(-1500, 220, -900), Vector3(300, 160, 500), Vector3(1700, 420, 1800), Vector3(9000, 2800, -4000)],
	})


func prova_kwajalein() -> void:
	await _mappa("kwajalein", {
		"cime": [[520, -6950, 60, 3, 1], [-5200, -3190, 60, 3, 1]],
		"mare": [[-1800, -3200], [900, 2200], [4000, -3000]], "porto": [],
		"acqua": ["laguna", "oceano"],
		"piante": {"palma": Vector2(-1200, -60)},
		"occhi": [Vector3(-1500, 400, -1900), Vector3(300, 350, 1300), Vector3(2100, 400, -900), Vector3(0, 600, -700)],
	})


## Kwajalein il 4 dicembre 1943: una pista sola, corallo chiaro da ovest fino a `pista_pronta`, poi terra smossa più scura. La missione
## la fotografa di fianco: la differenza si deve leggere nei colori della mappa, e le palme devono arrivare fino a dove gira l'aereo
func prova_kwajalein_pista_a_meta() -> void:
	var info: Dictionary = _json("res://isole/dati/kwajalein/isole.json")
	var m: Dictionary = _json("res://dati/mappe/kwajalein.json")
	var punti: Dictionary = m["punti"]
	var capo: Vector2 = _xz(punti["pista_ovest"])
	var pronta: Vector2 = _xz(punti["pista_pronta"])
	var fine: Vector2 = _xz(punti["pista_est"])
	verifica(absf(capo.distance_to(fine) - 1524.0) < 5.0, "la pista è lunga %.0f m e non 1524" % capo.distance_to(fine))
	var fatta: float = capo.distance_to(pronta) / capo.distance_to(fine)
	verifica(fatta > 0.5 and fatta < 0.62, "la parte di corallo è il %.0f%% della pista" % (fatta * 100.0))
	var area: Dictionary = info["aree"]["isola"]
	var colori: Image = (load("res://isole/dati/kwajalein/albedo_isola.webp") as Texture2D).get_image()
	if colori.is_compressed():
		colori.decompress()
	var chiaro: float = _luce_media(colori, area, capo.lerp(pronta, 0.1), capo.lerp(pronta, 0.9))
	var scuro: float = _luce_media(colori, area, pronta.lerp(fine, 0.15), pronta.lerp(fine, 0.9))
	verifica(chiaro > scuro * 1.35, "il corallo (%.2f) non si distingue dalla terra smossa (%.2f)" % [chiaro, scuro])
	verifica(float(info.get("alberi_almeno", 0.0)) >= 4000.0, "le palme devono vedersi oltre i 2 km a cui gira l'Avenger")


func _xz(p: Array) -> Vector2:
	return Vector2(float(p[0]), float(p[2]))


func _luce_media(colori: Image, area: Dictionary, da: Vector2, a: Vector2) -> float:
	var somma: float = 0.0
	for i: int in 60:
		var p: Vector2 = da.lerp(a, i / 59.0)
		var lati: Array = area["lati"]
		var u := (p - Vector2(float(area["x0"]), float(area["z0"]))) / float(area["passo"]) / Vector2(float(lati[0]), float(lati[1]))
		somma += colori.get_pixelv(Vector2i(u * Vector2(colori.get_size()))).get_luminance()
	return somma / 60.0


func _json(via: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(via))


func _monta(id: String, profilo: String) -> Isole:
	var n := (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
	n.imposta_mappa(id)
	radice.add_child(n)
	n.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	return n


func _mappa(id: String, attese: Dictionary) -> void:
	var dati: String = "res://isole/dati/%s/" % id
	var m: Dictionary = _json("res://dati/mappe/%s.json" % id)
	var info: Dictionary = _json(dati + "isole.json")
	var isole: Isole = _monta(id, "mobile")
	_contratto(id, m, isole)
	_quote(id, m, attese, isole)
	_piste(id, isole)
	_guglie(id, m)
	_albero(id, dati, info, attese)
	_missioni(id, isole)
	_aree(id, dati, m, info)
	if attese.has("bosco"):
		_bosco(id, dati, m, attese["bosco"])
	_fondale(id, dati, m, info, attese)
	_piante(id, isole, attese["piante"])
	_triangoli_piante(id, isole, attese["piante"])
	_pesi(id, dati, m, info)
	await _triangoli(id, isole, attese["occhi"])
	isole.free()
	Mondo.metti_origine(Vector3.ZERO)
	await fotogrammi(2)


func _contratto(id: String, m: Dictionary, isole: Isole) -> void:
	for campo: String in ["id", "nome", "tipo", "rettangolo", "passo", "quota_min", "quota_max", "file", "piste", "punti", "lati", "origine", "da_verificare"]:
		verifica(m.has(campo), "%s.json: manca «%s»" % [id, campo])
	uguale(m["id"], id, "%s.json: id" % id)
	uguale(GrigliaQuote.leggi("res://dati/mappe/" + String(m["file"])).size(), int(m["lati"][0]) * int(m["lati"][1]) * 2,
			"%s.bin: due byte per campione" % id)
	verifica(FileAccess.get_file_as_bytes("res://dati/mappe/" + String(m["file"])).slice(0, 2) == PackedByteArray([0x1f, 0x8b]),
			"%s.bin è compresso: nel browser il pacchetto resta tutto in memoria" % id)
	vicino(float(m["lati"][0]) * float(m["passo"]), m["rettangolo"][2], 0.01, "%s: passo e lati coprono il rettangolo" % id)
	uguale(m["rettangolo"][2], m["rettangolo"][3], "%s: il rettangolo è quadrato (lo vuole la mappa dei frangenti)" % id)
	var sim := MondoSim.new()
	sim.apri(id)
	uguale(sim._terra, isole._globale, "%s: simulazione e disegno tengono una copia sola delle quote" % id)
	for nome: String in m["punti"]:
		var p: Array = m["punti"][nome]
		vicino(sim.quota_suolo(p[0], p[2]), maxf(isole.quota(p[0], p[2]), 0.0), 0.05, "%s: simulazione e disegno in «%s»" % [id, nome])


func _quote(id: String, m: Dictionary, attese: Dictionary, isole: Isole) -> void:
	for c: Array in attese["cime"]:
		var alta: float = -100.0
		var passo: float = minf(float(c[2]) / 4.0, float(m["passo"]) / 2.0)
		var n: int = ceili(float(c[2]) / passo)
		for i: int in range(-n, n + 1):
			for j: int in range(-n, n + 1):
				alta = maxf(alta, isole.quota(float(c[0]) + i * passo, float(c[1]) + j * passo))
		vicino(alta, c[3], c[4], "%s: la cima in (%d, %d)" % [id, c[0], c[1]])
	for nome: String in m["punti"]:
		var p: Array = m["punti"][nome]
		var q: float = isole.quota(p[0], p[2])
		if nome in attese["acqua"]:
			verifica(q < -5.0, "%s: «%s» è acqua fonda (%.1f m)" % [id, nome, q])
		else:
			verifica(q > 0.5, "%s: «%s» sta sulla terra (%.1f m)" % [id, nome, q])
	for p: Array in attese["mare"]:
		verifica(isole.quota(p[0], p[1]) < -20.0, "%s: in %s c'è mare fondo (%.1f m)" % [id, p, isole.quota(p[0], p[1])])
	var r: Array = m["rettangolo"]
	# la terra non arriva mai al bordo: lì finirebbe con una parete d'acqua
	var tagliata: int = 0
	for k: int in range(0, 400):
		var t: float = (k + 0.5) / 400.0 * float(r[2])
		for p: Vector2 in [Vector2(r[0] + t, r[1] + 60.0), Vector2(r[0] + t, r[1] + r[3] - 60.0), Vector2(r[0] + 60.0, r[1] + t), Vector2(r[0] + r[2] - 60.0, r[1] + t)]:
			tagliata += 1 if isole.quota(p.x, p.y) > 0.0 else 0
	uguale(tagliata, 0, "%s: nessuna terra tagliata dal bordo della mappa" % id)


func _piste(id: String, isole: Isole) -> void:
	var piste: Array = isole.mappa["piste"]
	verifica(piste.size() <= Isole.PISTE_ALTE, "%s: lo shader disegna al massimo %d piste (%d)" % [id, Isole.PISTE_ALTE, piste.size()])
	for p: Dictionary in piste:
		var c := Vector2(p["centro"][0], p["centro"][1])
		var d := Vector2(p["direzione"][0], p["direzione"][1])
		var peggio: float = 0.0
		var u: float = -float(p["lunghezza"]) / 2.0
		while u <= float(p["lunghezza"]) / 2.0:
			for v: float in [-0.5, 0.0, 0.5]:
				var q: Vector2 = c + d * u + Vector2(-d.y, d.x) * v * float(p["larghezza"])
				peggio = maxf(peggio, absf(isole.quota(q.x, q.y) - float(p["quota"]) - float(p.get("pendenza", 0.0)) * u))
			u += 20.0
		verifica(peggio < 0.8, "%s: «%s» è spianata a %.0f m (scarto massimo %.2f m)" % [id, p["nome"], p["quota"], peggio])
	# il difetto: con meno di dieci piste i posti vuoti valevano zero e lo shader vedeva terra battuta in tutto il rettangolo attorno
	for mat: ShaderMaterial in isole._materiali:
		var dove: PackedVector4Array = mat.get_shader_parameter(&"piste")
		uguale(dove.size(), Isole.PISTE_ALTE, "%s: posti per le piste" % id)
		for v: Vector4 in dove:
			vicino(Vector2(v.z, v.w).length(), 1.0, 0.01, "%s: ogni posto ha un verso, anche se è vuoto" % id)
		# l'erba consumata viaggia nella parte decimale del tipo: senza, da lontano una pista d'erba non si trova
		var misure: PackedVector3Array = mat.get_shader_parameter(&"piste_misure")
		for i: int in piste.size():
			vicino(fposmod(misure[i].z, 1.0), piste[i].get("usura", 0.0), 0.01, "%s: usura di «%s»" % [id, piste[i]["nome"]])


## il difetto: il Fuji è più alto di 3.276 metri, il numero più grande che stava nell'albero delle piastrelle. Diventava negativo
## e tutto il terreno spariva sotto il mare. La radice deve contenere tutte le cime
func _albero(id: String, dati: String, info: Dictionary, attese: Dictionary) -> void:
	var albero: PackedByteArray = GrigliaQuote.apri_gz(dati + "albero.bin")
	var unita: float = info["albero"].get("unita", 0.1)
	var fondo: float = albero.decode_s16(0) * unita
	var cima: float = albero.decode_s16(2) * unita
	verifica(fondo < -50.0, "%s: la radice dell'albero arriva al fondo del mare (%.0f m)" % [id, fondo])
	for c: Array in attese["cime"]:
		verifica(cima >= float(c[3]) - float(c[4]), "%s: la radice dell'albero (%.0f m) contiene la cima di %s m" % [id, cima, c[3]])


## il difetto: a Wewak una torre falsa di 200 metri (un buco del radar riempito male) spuntava dietro la pista. Nessuna cima sta
## più di 110 metri sopra tutto ciò che la circonda a 160 metri
func _guglie(id: String, m: Dictionary) -> void:
	var n: int = int(m["lati"][0])
	var valori: PackedByteArray = GrigliaQuote.leggi("res://dati/mappe/" + String(m["file"]))
	var scala: float = (float(m["quota_max"]) - float(m["quota_min"])) / 65535.0
	var k: int = maxi(1, roundi(160.0 / float(m["passo"])))
	var salto: int = roundi(110.0 / scala)
	var terra: int = ceili((110.0 - float(m["quota_min"])) / scala)
	var trovate: int = 0
	for j: int in range(k, n - k):
		for i: int in range(k, n - k):
			var c: int = (j * n + i) * 2
			var q: int = valori.decode_u16(c)
			if q < terra or valori.decode_u16(c - k * 2) > q - salto or valori.decode_u16(c + k * 2) > q - salto:
				continue
			var piu_alto: int = 0
			for v: Vector2i in [Vector2i(-k, -k), Vector2i(0, -k), Vector2i(k, -k), Vector2i(-k, k), Vector2i(0, k), Vector2i(k, k)]:
				piu_alto = maxi(piu_alto, valori.decode_u16(c + (v.y * n + v.x) * 2))
			trovate += 1 if piu_alto <= q - salto else 0
	uguale(trovate, 0, "%s: nessuna torre falsa fra i monti" % id)


## ciò che le missioni mettono a terra o in mare sta davvero a terra o in mare
func _missioni(id: String, isole: Isole) -> void:
	for f: String in DirAccess.get_files_at(MISSIONI):
		if not f.ends_with(".json"):
			continue
		var g: Dictionary = _json(MISSIONI + f)
		if (g.get("ambiente", {}) as Dictionary).get("mappa", "") != id:
			continue
		for b: Dictionary in g.get("bersagli", []):
			if b.has("pos"):
				var q: float = isole.quota(b["pos"][0], b["pos"][1])
				verifica(q > 0.6 or q < -3.0, "%s: «%s» sta a cavallo della riva (%.1f m)" % [g["id"], b["id"], q])
		for c: Dictionary in g.get("contraerea", []):
			if c.has("pos"):
				verifica(isole.quota(c["pos"][0], c["pos"][1]) > 0.6, "%s: la batteria «%s» sta sulla terra" % [g["id"], c["id"]])
		for n: Dictionary in g.get("navi", []):
			if n.has("pos"):
				verifica(isole.quota(n["pos"][0], n["pos"][2]) < -5.0, "%s: la nave «%s» sta in acqua" % [g["id"], n["id"]])
		var suolo: float = (g["ambiente"] as Dictionary).get("suolo_m", NAN)
		if not is_nan(suolo):
			# il campo della missione sta allo zero della mappa; a Tokyo lo zero è mare e il campo è dove stanno i suoi bersagli
			var campo: Vector2 = Vector2.ZERO
			if isole.quota(0.0, 0.0) < 0.0 and not (g.get("bersagli", []) as Array).is_empty():
				campo = Vector2(g["bersagli"][0]["pos"][0], g["bersagli"][0]["pos"][1])
			vicino(isole.quota(campo.x, campo.y), suolo, 1.5, "%s: il suolo della missione è quello della mappa" % g["id"])


func _aree(id: String, dati: String, m: Dictionary, info: Dictionary) -> void:
	var largo := Image.new()
	largo.load_webp_from_buffer(FileAccess.get_file_as_bytes(dati + "albedo_largo.webp"))
	# le piastrelle vicine alle aree si spezzano fino a questa misura: un confine a metà piastrella si vedrebbe
	var maglia: float = float(m["rettangolo"][2])
	while maglia > TerrenoAlto.LATO_AREE:
		maglia /= 2.0
	for nome: String in info["aree"]:
		var a: Dictionary = info["aree"][nome]
		vicino(fposmod(float(a["x0"]) - float(m["rettangolo"][0]), maglia), 0.0, 0.1, "%s: «%s» allineata in x" % [id, nome])
		vicino(fposmod(float(a["z0"]) - float(m["rettangolo"][1]), maglia), 0.0, 0.1, "%s: «%s» allineata in z" % [id, nome])
		vicino(fposmod(float(a["lati"][0]) * float(a["passo"]), maglia), 0.0, 0.1, "%s: «%s» larga un numero intero di piastrelle" % [id, nome])
		var area := Image.new()
		area.load_webp_from_buffer(FileAccess.get_file_as_bytes(dati + "albedo_%s.webp" % nome))
		var orlo_e_dentro: Vector2 = _dettaglio(area)
		verifica(orlo_e_dentro.y < 4.5 or orlo_e_dentro.x < orlo_e_dentro.y * 0.85,
				"%s: «%s» sfuma verso l'orlo, senza un taglio dritto (dettaglio %.1f all'orlo, %.1f dentro)" % [id, nome, orlo_e_dentro.x, orlo_e_dentro.y])
		var lato: int = roundi(float(a["lati"][0]) * float(a["passo"]) / float(m["passo"]))
		area.resize(lato, lato, Image.INTERPOLATE_LANCZOS)
		var i0: int = roundi((float(a["x0"]) - float(m["rettangolo"][0])) / float(m["passo"]))
		var j0: int = roundi((float(a["z0"]) - float(m["rettangolo"][1])) / float(m["passo"]))
		var somma: float = 0.0
		var conta: int = 0
		for k: int in range(2, lato - 2):
			# appena dentro contro appena fuori: è la cucitura che si vedrebbe in volo
			for q: Array in [[Vector2i(k, 0), Vector2i(0, -1)], [Vector2i(k, lato - 1), Vector2i(0, 1)], [Vector2i(0, k), Vector2i(-1, 0)], [Vector2i(lato - 1, k), Vector2i(1, 0)]]:
				var c: Color = area.get_pixelv(q[0])
				var g: Color = largo.get_pixelv(Vector2i(i0, j0) + q[0] + q[1])
				somma += c.get_luminance() - g.get_luminance()
				conta += 1
		var scarto: float = absf(somma / conta) * 255.0
		verifica(scarto < 5.0, "%s: ai bordi di «%s» la luce è quella della mappa larga (scarto %.1f su 255)" % [id, nome, scarto])


## Quanto cambia la luce da un punto al vicino, su 255: all'orlo (x) e in mezzo (y). La città e i campi fitti di Tokyo finivano
## tutti insieme contro la mappa larga, che è sfocata: in volo si vedeva una riga dritta
func _dettaglio(area: Image) -> Vector2:
	var n: int = area.get_width()
	var salto := func(p: Vector2i) -> float: return absf(area.get_pixelv(p).get_luminance() - area.get_pixelv(p + Vector2i.ONE).get_luminance()) * 255.0
	var orlo: float = 0.0
	var dentro: float = 0.0
	for k: int in n - 1:
		var i: int = 1 + k % 4
		orlo += salto.call(Vector2i(k, i)) + salto.call(Vector2i(k, n - 2 - i)) + salto.call(Vector2i(i, k)) + salto.call(Vector2i(n - 2 - i, k))
		for riga: int in [3, 4, 5, 6]:
			dentro += salto.call(Vector2i(k, n * riga / 10)) * 0.5 + salto.call(Vector2i(n * riga / 10, k)) * 0.5
	return Vector2(orlo, dentro) / (4.0 * (n - 1))


## Dove nessuna zona dice altro è quasi tutta foresta: dal 23/12 ci sono radure piccole (cuocitore, `strato_varieta`), mai una piana vuota.
func _bosco(id: String, dati: String, m: Dictionary, dove: Rect2) -> void:
	var maschera := Image.new()
	maschera.load_webp_from_buffer(FileAccess.get_file_as_bytes(dati + "maschera_largo.webp"))
	var passo: float = float(m["rettangolo"][2]) / maschera.get_width()
	var pieni: int = 0
	var conta: int = 0
	for j: int in int(dove.size.y / passo):
		for i: int in int(dove.size.x / passo):
			var x: int = int((dove.position.x - float(m["rettangolo"][0])) / passo) + i
			var y: int = int((dove.position.y - float(m["rettangolo"][1])) / passo) + j
			pieni += int(maschera.get_pixel(x, y).g > 0.4)
			conta += 1
	verifica(pieni > 0.93 * conta, "%s: la foresta lontana dai campi è intera, salvo poche radure (%.3f)" % [id, float(pieni) / conta])


func _fondale(id: String, dati: String, m: Dictionary, info: Dictionary, attese: Dictionary) -> void:
	var lati: Array = info["fondale"]["lati"]
	var r: Array = m["rettangolo"]
	var byte: PackedByteArray = GrigliaQuote.apri_gz(dati + "fondale.bin")
	uguale(byte.size(), int(lati[0]) * int(lati[1]) * 4, "%s: fondale, quattro byte per punto" % id)
	var leggi := func(p: Array, canale: int) -> float:
		var i: int = int((float(p[0]) - float(r[0])) / float(r[2]) * int(lati[0]))
		var j: int = int((float(p[1]) - float(r[1])) / float(r[3]) * int(lati[1]))
		return byte[(j * int(lati[0]) + i) * 4 + canale] / 255.0
	for p: Array in attese["mare"]:
		verifica(leggi.call(p, 3) > 0.45 and leggi.call(p, 1) > 0.5, "%s: in %s il mare è aperto (%.2f)" % [id, p, leggi.call(p, 3)])
	for p: Array in attese["porto"]:
		verifica(leggi.call(p, 3) < 0.05 and leggi.call(p, 1) > 0.5, "%s: in %s l'acqua è riparata (%.2f)" % [id, p, leggi.call(p, 3)])


func _piante(id: String, isole: Isole, dove: Dictionary) -> void:
	var veg := isole.find_children("*", "VegetazioneAlta", true, false)[0] as VegetazioneAlta
	for nome: String in dove:
		var posto: Vector2 = dove[nome]
		var mezzo := Vector2i(floori(posto.x / VegetazioneAlta.CELLA), floori(posto.y / VegetazioneAlta.CELLA))
		var quante: int = 0
		for dz: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var cella: Dictionary[StringName, Array] = veg.piante_della_cella(mezzo + Vector2i(dx, dz))
				quante += cella[StringName(nome)].size()
				for specie: StringName in cella:
					for pianta: Array in cella[specie]:
						var p: Vector3 = pianta[0]
						if isole.quota(p.x, p.z) < 0.4:
							verifica(false, "%s: una pianta in mare in %s" % [id, p])
							return
						for pista: Dictionary in isole.mappa["piste"]:
							var rel := Vector2(p.x - float(pista["centro"][0]), p.z - float(pista["centro"][1]))
							var d := Vector2(pista["direzione"][0], pista["direzione"][1])
							if absf(rel.dot(d)) < float(pista["lunghezza"]) / 2.0 + 8.0 and absf(rel.dot(d.orthogonal())) < float(pista["larghezza"]) / 2.0 + 8.0:
								verifica(false, "%s: una pianta sulla pista «%s»" % [id, pista["nome"]])
								return
		verifica(quante > 150, "%s: attorno a %s cresce «%s» (%d)" % [id, posto, nome, quante])
		# il difetto: lontano se ne disegna solo una parte e, in ordine di riga, il fondo di ogni cella restava vuoto (strisce)
		if nome == "albero":
			var elenco: Array = veg.piante_della_cella(mezzo)[&"albero"]
			var a_sud: int = 0
			var sud_in_tutto: int = 0
			var parte: int = int(elenco.size() * 0.6)
			for i: int in elenco.size():
				if (elenco[i][0] as Vector3).z > (mezzo.y + 0.6) * VegetazioneAlta.CELLA:
					sud_in_tutto += 1
					a_sud += int(i < parte)
			# confronto con quanti ce ne sono davvero in fondo: dove c'è una radura sono pochi anche con tutti gli alberi
			verifica(parte < 20 or a_sud * elenco.size() > sud_in_tutto * parte * 0.5,
					"%s: gli alberi disegnati da lontano riempiono tutta la cella (%d in fondo, %d in tutto)" % [id, a_sud, sud_in_tutto])


## il difetto: nel browser i palmeti di Guadalcanal erano 1,9 milioni di triangoli, perché ogni palma fino a 450 m era un modello.
## Qui si contano le piante accese TUTTO ATTORNO a chi passa basso sul posto più fitto (il disegno ne vede circa un terzo)
func _triangoli_piante(id: String, isole: Isole, dove: Dictionary) -> void:
	var veg := isole.find_children("*", "VegetazioneAlta", true, false)[0] as VegetazioneAlta
	for profilo: String in ["mobile", "web"]:
		veg.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
		for nome: String in dove:
			var posto: Vector2 = dove[nome]
			var occhio := Vector3(posto.x, isole.quota(posto.x, posto.y) + 40.0, posto.y)
			veg.aggiorna(occhio)
			var tutti: int = 0
			var lontane: int = 0
			var foto: bool = false
			for n: MultiMeshInstance3D in veg.find_children("*", "MultiMeshInstance3D", true, false):
				foto = foto or n.multimesh.mesh is QuadMesh
				var cella := n.get_parent() as Node3D
				var d: float = occhio.distance_to(cella.position)
				if cella.is_queued_for_deletion() or d < n.visibility_range_begin or d >= n.visibility_range_end:
					continue
				var facce: int = 2 if n.multimesh.mesh is QuadMesh else n.multimesh.mesh.get_faces().size() / 3
				tutti += facce * n.multimesh.instance_count
				lontane += n.multimesh.instance_count if n.multimesh.mesh is QuadMesh else 0
			verifica(tutti < 420000, "%s, %s: %d triangoli di piante attorno a «%s» (tetto 420000)" % [id, profilo, tutti, nome])
			verifica(nome == "canna" or nome == "kunai" or foto, "%s, %s: attorno a «%s» le piante lontane sono fotografie" % [id, profilo, nome])
			nota("%s, %s: «%s» %d triangoli, %d piante lontane" % [id, profilo, nome, tutti, lontane])
	veg.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)


func _pesi(id: String, dati: String, m: Dictionary, info: Dictionary) -> void:
	var peso: int = FileAccess.get_file_as_bytes("res://dati/mappe/%s.bin" % id).size()
	var memoria: float = float(m["lati"][0]) * float(m["lati"][1]) * 2.0 + float(info["fondale"]["lati"][0]) * float(info["fondale"]["lati"][1]) * 4.0
	for f: String in DirAccess.get_files_at(dati):
		var n: int = FileAccess.get_file_as_bytes(dati + f).size()
		peso += n
		if f.ends_with(".webp"):
			var img := Image.new()
			img.load_webp_from_buffer(FileAccess.get_file_as_bytes(dati + f))
			# i colori sono compressi a mezzo byte per punto, normali e maschere a uno; più un terzo di copie piccole
			memoria += img.get_width() * img.get_height() * (0.5 if f.begins_with("albedo") else 1.0) * 4.0 / 3.0
	verifica(peso < 20 * 1048576, "%s: %.1f MB di dati, tetto 20" % [id, peso / 1048576.0])
	verifica(memoria < MEMORIA_TELEFONO * 1048576, "%s: %.1f MB di memoria video sul telefono, tetto %.0f" % [id, memoria / 1048576.0, MEMORIA_TELEFONO])
	nota("%s: %.1f MB di dati in git, %.1f MB di memoria video" % [id, peso / 1048576.0, memoria / 1048576.0])


func _triangoli(id: String, isole: Isole, occhi: Array) -> void:
	var camera := Camera3D.new()
	radice.add_child(camera)
	isole.imposta_camera(camera)
	for profilo: String in ["mobile", "web", "high"]:
		isole.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
		var terreno := isole.find_children("*", "TerrenoAlto", true, false)[0] as TerrenoAlto
		var peggio: int = 0
		var piastrelle: int = 0
		for vero: Vector3 in occhi:
			Mondo.metti_origine(vero)
			camera.position = Mondo.in_scena(vero)
			terreno.aggiorna(vero)
			var c: Vector2i = terreno.conta()
			peggio = maxi(peggio, c.y)
			piastrelle = maxi(piastrelle, c.x)
			verifica(isole.quota(vero.x, vero.z) < vero.y - 20.0, "%s: l'occhio in %s sta sopra il terreno" % [id, vero])
		var tetto: int = 800000 if profilo == "high" else 300000
		verifica(peggio < tetto and piastrelle < 700, "%s, terreno %s: %d triangoli (tetto %d) e %d piastrelle" % [id, profilo, peggio, tetto, piastrelle])
		nota("%s, terreno %s: al massimo %d triangoli e %d piastrelle tutto attorno" % [id, profilo, peggio, piastrelle])
		await fotogrammi(1)
	camera.queue_free()


## da una missione all'altra l'isola di prima se ne va tutta: sull'iPhone due mappe insieme non ci stanno
func prova_cambiare_isola_libera_la_memoria() -> void:
	var restano: PackedFloat32Array = []
	for id: String in ["rabaul", "saipan", "oahu", "luzon", "rabaul"]:
		var isole := (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
		var camera := Camera3D.new()
		radice.add_child(isole)
		radice.add_child(camera)
		camera.position = Vector3(2000.0, 400.0, -3000.0)
		isole.imposta_mappa(id)
		isole.imposta_profilo(load("res://profili/web.tres") as ProfiloGrafico)
		isole.imposta_camera(camera)
		for i: int in 10:
			await radice.get_tree().process_frame
		isole.queue_free()
		camera.queue_free()
		for i: int in 3:
			await radice.get_tree().process_frame
		restano.append(OS.get_static_memory_usage() / 1048576.0)
	verifica(restano[0] > 1.0, "la memoria si misura")
	verifica(restano[4] - restano[0] < 4.0, "dopo cinque isole restano occupati %.0f MB, dopo la prima %.0f" % [restano[4], restano[0]])
