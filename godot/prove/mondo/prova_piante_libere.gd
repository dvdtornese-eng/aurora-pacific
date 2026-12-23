extends Prova
## «Evitando ovviamente di mettere le palme sulla portaerei» (23/12): su tutte le mappe nessuna pianta in mare (quindi mai su una nave),
## sulle piste, sulle strade, dentro le case o dove la missione posa bersagli e contraerea. E il bosco non è un tappeto.

const CELLE_MASSIME := 60              ## per mappa: attorno a piste, punti, strade e case


func _monta(id: String) -> Isole:
	var n := (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
	radice.add_child(n)
	n.set_process(false)
	n.imposta_mappa(id)
	n.imposta_profilo(load("res://profili/web.tres") as ProfiloGrafico)
	return n


func _veg(isole: Isole) -> VegetazioneAlta:
	var trovate: Array[Node] = isole.find_children("*", "VegetazioneAlta", true, false)
	return null if trovate.is_empty() else trovate[-1] as VegetazioneAlta


func _case(isole: Isole) -> CaseAlte:
	var trovate: Array[Node] = isole.find_children("*", "CaseAlte", true, false)
	return null if trovate.is_empty() else trovate[-1] as CaseAlte


func _mappe() -> PackedStringArray:
	return DirAccess.get_directories_at("res://isole/dati")


func _dati_mappa(id: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string("res://dati/mappe/%s.json" % id))


## le celle da guardare: piste, punti con un nome, strade e case, sempre le stesse
func _celle(m: Dictionary, case: CaseAlte) -> Array[Vector2i]:
	var posti: Array[Vector2] = []
	for p: Dictionary in m.get("piste", []):
		var c := Vector2(p["centro"][0], p["centro"][1])
		var d := Vector2(p["direzione"][0], p["direzione"][1])
		for k: int in range(-2, 3):
			posti.append(c + d * float(p["lunghezza"]) * 0.22 * k)
			posti.append(c + d.orthogonal() * 110.0 + d * float(p["lunghezza"]) * 0.2 * k)
	for nome: String in m.get("punti", {}):
		posti.append(Vector2(m["punti"][nome][0], m["punti"][nome][2]))
	var strade: Dictionary = m.get("strade", {})
	for nome: String in strade:
		var linea: Array = strade[nome]
		for i: int in range(0, linea.size(), maxi(linea.size() / 6, 1)):
			posti.append(Vector2(linea[i][0], linea[i][1]))
	var celle: Dictionary[Vector2i, bool] = {}
	if case != null:
		var quali: Array = case._celle.keys()
		for i: int in range(0, quali.size(), maxi(quali.size() / 20, 1)):
			celle[quali[i]] = true
	for i: int in range(0, posti.size(), maxi(posti.size() / CELLE_MASSIME, 1)):
		celle[Vector2i(floori(posti[i].x / VegetazioneAlta.CELLA), floori(posti[i].y / VegetazioneAlta.CELLA))] = true
	var uscita: Array[Vector2i] = []
	uscita.assign(celle.keys())
	return uscita.slice(0, CELLE_MASSIME + 20)


func _piante_di(veg: VegetazioneAlta, celle: Array[Vector2i]) -> Array[Vector3]:
	var uscita: Array[Vector3] = []
	for c: Vector2i in celle:
		var tutte: Dictionary[StringName, Array] = veg.piante_della_cella(c)
		for nome: StringName in tutte:
			for una: Array in tutte[nome]:
				uscita.append(una[0])
		# anche le fotografie lontane dello stesso posto
		var q := Vector2i((Vector2(c) * VegetazioneAlta.CELLA / VegetazioneAlta.QUARTIERE).floor())
		var mezzo: Vector2 = (Vector2(q) + Vector2(0.5, 0.5)) * VegetazioneAlta.QUARTIERE
		var area: Dictionary = veg._area_del_quartiere(mezzo)
		if area.is_empty() or posmod(c.x + c.y, 3) != 0:
			continue
		var alberi: PackedFloat32Array = []
		var palme: PackedFloat32Array = []
		var ombre: PackedFloat32Array = []
		veg._alberi_lontani(area, mezzo, 0, 64, alberi, palme, ombre)
		for elenco: PackedFloat32Array in [alberi, palme]:
			for i: int in range(0, elenco.size(), 16):
				uscita.append(Vector3(elenco[i + 3] + mezzo.x, elenco[i + 7], elenco[i + 11] + mezzo.y))
	return uscita


func _su_pista(p: Vector2, m: Dictionary) -> bool:
	for una: Dictionary in m.get("piste", []):
		var rel: Vector2 = p - Vector2(una["centro"][0], una["centro"][1])
		var d := Vector2(una["direzione"][0], una["direzione"][1])
		if absf(rel.dot(d)) < float(una["lunghezza"]) / 2.0 and absf(rel.dot(d.orthogonal())) < float(una["larghezza"]) / 2.0 + 2.0:
			return true
	return false


func _su_strada(p: Vector2, m: Dictionary) -> bool:
	var strade: Dictionary = m.get("strade", {})
	for nome: String in strade:
		var linea: Array = strade[nome]
		for i: int in linea.size() - 1:
			var a := Vector2(linea[i][0], linea[i][1])
			var b := Vector2(linea[i + 1][0], linea[i + 1][1])
			if p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < 4.0:
				return true
	return false


## vero se il tronco sta dentro i muri di una casa
func _in_una_casa(p: Vector2, case: CaseAlte, fatte: Dictionary) -> bool:
	var cella := Vector2i(floori(p.x / CaseAlte.CELLA), floori(p.y / CaseAlte.CELLA))
	for v: int in range(cella.y - 1, cella.y + 2):
		for u: int in range(cella.x - 1, cella.x + 2):
			var c := Vector2i(u, v)
			if not fatte.has(c):
				var cerchi := PackedVector3Array()
				var qui: Dictionary[StringName, PackedFloat32Array] = case.case_della_cella(c, Vector2.ZERO)
				for nome: StringName in qui:
					var misura: Vector3 = case.misura(nome)
					for i: int in range(0, qui[nome].size(), 16):
						var r: PackedFloat32Array = qui[nome]
						var largo: float = Vector3(r[i], r[i + 4], r[i + 8]).length() * misura.x
						var lungo: float = Vector3(r[i + 2], r[i + 6], r[i + 10]).length() * misura.z
						cerchi.append(Vector3(r[i + 3], r[i + 11], 0.5 * minf(largo, lungo)))
				fatte[c] = cerchi
			for casa: Vector3 in fatte[c]:
				if Vector2(p.x - casa.x, p.y - casa.y).length() < casa.z:
					return true
	return false


## ciò che le missioni di questa mappa posano a terra: (x, z, raggio), come ScenaVolo.ingombri
func _posate(id: String) -> Array[Vector3]:
	var uscita: Array[Vector3] = []
	for file: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if not file.ends_with(".json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/" + file))
		if (d.get("ambiente", {}) as Dictionary).get("mappa", "") != id:
			continue
		for x: Dictionary in d.get("bersagli", []):
			uscita.append(Vector3(x["pos"][0], x["pos"][-1], float(x["raggio_m"]) * 0.8 + 6.0))
		for x: Dictionary in d.get("contraerea", []):
			if not x.has("nave"):
				uscita.append(Vector3(x["pos"][0], x["pos"][-1], 14.0))
	return uscita


func prova_niente_piante_dove_non_si_deve() -> void:
	var guardate_tutte: int = 0
	for id: String in _mappe():
		var isole: Isole = _monta(id)
		var veg: VegetazioneAlta = _veg(isole)
		if veg == null:
			isole.free()
			continue
		var m: Dictionary = _dati_mappa(id)
		var case: CaseAlte = _case(isole)
		var posate: Array[Vector3] = _posate(id)
		isole.lascia_liberi(posate)
		var celle: Array[Vector2i] = _celle(m, case)
		for c: Vector3 in posate:
			celle.append(Vector2i(floori(c.x / VegetazioneAlta.CELLA), floori(c.y / VegetazioneAlta.CELLA)))
		var male: Dictionary[String, int] = {"in mare": 0, "su una pista": 0, "su una strada": 0, "in una casa": 0, "sopra un bersaglio": 0}
		var fatte: Dictionary = {}
		var quante: int = 0
		for p: Vector3 in _piante_di(veg, celle):
			var qui := Vector2(p.x, p.z)
			quante += 1
			male["in mare"] += 1 if isole.quota(p.x, p.z) < 0.15 else 0
			male["su una pista"] += 1 if _su_pista(qui, m) else 0
			male["su una strada"] += 1 if _su_strada(qui, m) else 0
			if case != null:
				male["in una casa"] += 1 if _in_una_casa(qui, case, fatte) else 0
			for c: Vector3 in posate:
				if Vector2(p.x - c.x, p.z - c.y).length_squared() < c.z * c.z * 0.9:
					male["sopra un bersaglio"] += 1
					break
		guardate_tutte += quante
		for che: String in male:
			uguale(male[che], 0, "%s: piante %s (su %d guardate)" % [id, che, quante])
		isole.free()
	verifica(guardate_tutte > 20000, "piante guardate in tutto: %d" % guardate_tutte)


## il bosco e le piantagioni non sono un tappeto: ci sono chiazze rade e fitte, piante basse e alte, e il palmeto non sta in fila
func prova_non_e_un_tappeto() -> void:
	var isole: Isole = _monta("guadalcanal")
	var veg: VegetazioneAlta = _veg(isole)
	var minimo: float = 9.0
	var massimo: float = 0.0
	for i: int in 400:
		var f: float = veg.fittezza(i * 37.0 - 7000.0, i * 23.0)
		minimo = minf(minimo, f)
		massimo = maxf(massimo, f)
	verifica(minimo < 0.4 and massimo > 1.4, "fittezza fra %.2f e %.2f: servono radure e macchie" % [minimo, massimo])
	uguale(veg.fittezza(1234.0, -567.0), veg.fittezza(1234.0, -567.0), "lo stesso posto ha sempre la stessa fittezza")
	# nelle piantagioni di Lunga le palme non stanno sulla griglia del cotto (una a casella, quasi al centro)
	var passo: float = 8.0
	var al_centro: int = 0
	var palme: int = 0
	var alte: Array[float] = []
	var celle: Dictionary[Vector2i, bool] = {}
	for k: int in 40:
		var p := Vector2(-8400.0 + (k % 8) * 290.0, 16100.0 + (k / 8) * 190.0)
		if veg.cosa(p.x, p.y) == VegetazioneAlta.Cosa.PALMETO:
			celle[Vector2i(floori(p.x / VegetazioneAlta.CELLA), floori(p.y / VegetazioneAlta.CELLA))] = true
	verifica(not celle.is_empty(), "nessuna piantagione dove ci si aspetta Lunga")
	for c: Vector2i in celle:
		for una: Array in veg.piante_della_cella(c)[&"palma"]:
			var p: Vector3 = una[0]
			var dx: float = absf(fposmod(p.x, passo) - passo * 0.5) / passo
			var dz: float = absf(fposmod(p.z, passo) - passo * 0.5) / passo
			al_centro += 1 if dx < 0.15 and dz < 0.15 else 0
			palme += 1
			alte.append(float(una[3]))
	verifica(palme > 200, "palme guardate: %d" % palme)
	verifica(al_centro < palme / 4, "%d palme su %d stanno al centro della casella: sembrano filari" % [al_centro, palme])
	alte.sort()
	verifica(alte.size() > 10 and alte[alte.size() * 9 / 10] > alte[alte.size() / 10] * 1.35, "le palme sono tutte della stessa altezza")
	isole.free()
