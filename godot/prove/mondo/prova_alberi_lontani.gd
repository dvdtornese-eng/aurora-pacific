extends Prova
## Gli alberi delle isole alte da vicino e da lontano: fra i modelli veri e le fotografie dei quartieri non resta un anello vuoto,
## un albero isolato è lo stesso da vicino e da lontano, niente alberi su piste e strade, e il telefono non ne riceve troppi.

## in mezzo alle piantagioni di Wheeler, sopra la savana di Clark, sulla giungla di Munda; poi lontano dalle basi, dove non ci sono aree
## fitte: Garapan, la città di Rabaul, l'interno di Bougainville e di Guadalcanal
const POSTI: Dictionary[String, Array] = {
	"oahu": [Vector3(300, 60, -2600), Vector3(-2600, 420, 1400), Vector3(1900, 160, 9500)],
	"luzon": [Vector3(500, 80, 700), Vector3(-900, 600, 0)],
	"munda": [Vector3(600, 120, -300)],
	"saipan": [Vector3(-1700, 170, -8500), Vector3(1400, 300, -9000)],
	"rabaul": [Vector3(1300, 280, -600), Vector3(8900, 250, 12700)],
	"buin": [Vector3(4500, 300, -9900)],
	"guadalcanal": [Vector3(-18000, 300, 24000)],
}
## le mappe che hanno alberi anche fuori dalle aree fitte
const LARGHE: Array[String] = ["oahu", "luzon", "saipan", "rabaul", "buin", "leyte", "buna", "guadalcanal", "truk", "huon", "moresby", "wau", "wewak", "munda", "torokina"]
## alberi lontani in tutto il giro attorno alla camera, e ordini di disegno dei quartieri
const TETTO_ALBERI: Dictionary[String, int] = {"web": 32000, "mobile": 38000}      ## due triangoli l'uno, un terzo sullo schermo; giungla fitta tutto attorno
const TETTO_ORDINI := 110


func _monta(id: String, profilo: String) -> Isole:
	var n := (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
	radice.add_child(n)
	n.set_process(false)
	n.imposta_mappa(id)
	n.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	return n


func _piante(isole: Isole) -> VegetazioneAlta:
	return isole.find_children("*", "VegetazioneAlta", true, false)[-1] as VegetazioneAlta


## i posti (x, z) di un MultiMesh, in coordinate vere
func _posti(m: MultiMeshInstance3D) -> PackedVector3Array:
	var uscita: PackedVector3Array = []
	if not m.multimesh.use_colors:          # le ombre a terra: vedi l'ultima prova
		return uscita
	var nodo := m.get_parent() as Node3D
	var numeri: PackedFloat32Array = m.multimesh.buffer
	for i: int in range(0, numeri.size(), 16):
		uscita.append(Vector3(numeri[i + 3], numeri[i + 7], numeri[i + 11]) + nodo.position)
	return uscita


func prova_nessun_anello_vuoto() -> void:
	for id: String in POSTI:
		var isole: Isole = _monta(id, "web")
		var veg: VegetazioneAlta = _piante(isole)
		var da: float = veg._materiali[&"albero-quartiere"].get_shader_parameter(&"celle_da")
		for posto: Vector3 in POSTI[id]:
			var occhio := Vector3(posto.x, isole.quota(posto.x, posto.z) + posto.y, posto.z)
			# due passi: arrivando di volo le celle nascono prima che le fotografie si chiudano
			veg._primo_giro = true
			veg.aggiorna(occhio + Vector3(47.0, 0.0, 0.0))
			veg._primo_giro = true
			veg.aggiorna(occhio)
			var soli: int = 0
			var lontani: int = 0
			for q: Vector2i in veg._quartieri:
				for m: MultiMeshInstance3D in veg._quartieri[q].get_children():
					for p: Vector3 in _posti(m):
						lontani += 1
						var c := Vector2i(floori(p.x / VegetazioneAlta.CELLA), floori(p.z / VegetazioneAlta.CELLA))
						var centro := Vector3((c.x + 0.5) * VegetazioneAlta.CELLA, p.y, (c.y + 0.5) * VegetazioneAlta.CELLA)
						# la fotografia è chiusa (il conto di pianta.gdshader): il modello vero deve esserci già
						if occhio.distance_to(centro) < da and not veg._celle.has(c):
							soli += 1
			uguale(soli, 0, "%s da %s: alberi spariti fra il vero e la fotografia" % [id, posto])
			verifica(lontani > 200, "%s da %s: alberi lontani %d" % [id, posto, lontani])
			for x: float in range(-1500, 1501, 250):
				for z: float in range(-1500, 1501, 250):
					var p := Vector2(occhio.x + x, occhio.z + z)
					var q := Vector2i((p / VegetazioneAlta.QUARTIERE).floor())
					if Vector2(x, z).length() < 1400.0 and posto.y < 500.0 and not veg._area_del_quartiere((Vector2(q) + Vector2(0.5, 0.5)) * VegetazioneAlta.QUARTIERE).is_empty():
						verifica(veg._quartieri.has(q), "%s da %s: manca il quartiere %s" % [id, posto, q])
			nota("%s da %s: %d alberi lontani" % [id, posto, lontani])
		isole.queue_free()


## le distanze di una cella partono dal suo centro: con gli alberi in un angolo il modello si spegneva 60 m prima della fotografia
func prova_centro_della_cella() -> void:
	var isole: Isole = _monta("oahu", "web")
	var veg: VegetazioneAlta = _piante(isole)
	veg.aggiorna(Vector3(300, isole.quota(300, -2600) + 60.0, -2600))
	var visti: int = 0
	for c: Vector2i in veg._celle:
		for m: MultiMeshInstance3D in veg._celle[c].get_children():
			visti += 1
			var mezzo: Vector3 = m.custom_aabb.get_center()
			verifica(absf(mezzo.x) < 1.0 and absf(mezzo.z) < 1.0 and m.custom_aabb.size.x > VegetazioneAlta.CELLA,
					"cella %s: si misura da %s" % [c, mezzo])
			if m.visibility_range_end > 500.0:
				verifica(m.visibility_range_end > float(veg._materiali[&"albero-quartiere"].get_shader_parameter(&"celle_da")) or m.multimesh.mesh == veg._maglie[&"cesp-media"],
						"cella %s: il modello arriva più in là di dove comincia la fotografia" % c)
	verifica(visti > 60, "gruppi di piante guardati: %d" % visti)
	isole.queue_free()


func prova_lo_stesso_albero() -> void:
	var isole: Isole = _monta("oahu", "web")
	var veg: VegetazioneAlta = _piante(isole)
	var occhio := Vector3(1750, isole.quota(1750, -2250) + 60.0, -2250)
	veg.aggiorna(occhio)
	# solo le celle dove crescono soltanto alberi isolati
	var guardati: int = 0
	var diversi: int = 0
	for q: Vector2i in veg._quartieri:
		var foto: Dictionary[Vector2i, bool] = {}
		for m: MultiMeshInstance3D in veg._quartieri[q].get_children():
			for p: Vector3 in _posti(m):
				foto[Vector2i(roundi(p.x * 2.0), roundi(p.z * 2.0))] = true
		for c: Vector2i in veg._celle:
			if Vector2i(floori(c.x / 4.0), floori(c.y / 4.0)) != q:
				continue
			for uno: Array in veg.piante_della_cella(c)[&"albero"]:
				var p: Vector3 = uno[0]
				if not VegetazioneAlta.ISOLATI.has(veg.cosa(p.x, p.z)) or not VegetazioneAlta.ISOLATI.has(veg.cosa(floorf(p.x / 8.0) * 8.0 + 4.0, floorf(p.z / 8.0) * 8.0 + 4.0)):
					continue
				guardati += 1
				var trovato: bool = false
				for dx: int in [-1, 0, 1]:
					for dz: int in [-1, 0, 1]:
						trovato = trovato or foto.has(Vector2i(roundi(p.x * 2.0) + dx, roundi(p.z * 2.0) + dz))
				diversi += 0 if trovato else 1
	verifica(guardati > 80, "alberi isolati guardati: %d" % guardati)
	verifica(diversi <= guardati / 50, "alberi che da lontano stanno in un altro posto: %d su %d" % [diversi, guardati])
	isole.queue_free()


func prova_mai_troppi() -> void:
	for id: String in POSTI:
		for profilo: String in ["web", "mobile"]:
			var isole: Isole = _monta(id, profilo)
			var veg: VegetazioneAlta = _piante(isole)
			for posto: Vector3 in POSTI[id]:
				var occhio := Vector3(posto.x, isole.quota(posto.x, posto.z) + posto.y, posto.z)
				veg._primo_giro = true
				veg.aggiorna(occhio)
				var alberi: int = 0
				var ordini: int = 0
				for q: Vector2i in veg._quartieri:
					for m: MultiMeshInstance3D in veg._quartieri[q].get_children():
						var fin_dove: float = m.visibility_range_end
						if fin_dove > 0.0 and occhio.distance_to(veg._quartieri[q].position + m.get_aabb().get_center()) > fin_dove:
							continue
						alberi += m.multimesh.instance_count if m.multimesh.use_colors else 0
						ordini += 1
				verifica(alberi < TETTO_ALBERI[profilo], "%s, %s da %s: %d alberi lontani (tetto %d)" % [id, profilo, posto, alberi, TETTO_ALBERI[profilo]])
				verifica(ordini < TETTO_ORDINI, "%s, %s da %s: %d ordini di disegno (tetto %d)" % [id, profilo, posto, ordini, TETTO_ORDINI])
				nota("%s, %s da %s: %d alberi lontani, %d ordini" % [id, profilo, posto, alberi, ordini])
			isole.queue_free()


## i filari stanno lungo le strade, mai sopra; attorno alle piste resta libero
func prova_filari_di_oahu() -> void:
	var mappa: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/mappe/oahu.json"))
	var isole: Isole = _monta("oahu", "web")
	var veg: VegetazioneAlta = _piante(isole)
	var filari: int = 0
	var male: int = 0
	for a: Dictionary in veg._aree:
		var r: Rect2 = a["r"]
		var codici: PackedByteArray = a["codici"]
		for k: int in codici.size():
			if codici[k] != VegetazioneAlta.Cosa.FILARE:
				continue
			filari += 1
			var p: Vector2 = r.position + (Vector2(k % int(a["n"]), k / int(a["n"])) + Vector2(0.5, 0.5)) * float(a["passo"])
			for pista: Dictionary in mappa["piste"]:
				var rel: Vector2 = p - Vector2(pista["centro"][0], pista["centro"][1])
				var d := Vector2(pista["direzione"][0], pista["direzione"][1])
				if absf(rel.dot(d)) < float(pista["lunghezza"]) / 2.0 + 850.0 and absf(rel.dot(d.orthogonal())) < float(pista["larghezza"]) / 2.0 + 130.0:
					male += 1
	verifica(filari > 30000, "punti di filare: %d" % filari)
	uguale(male, 0, "filari attorno alle piste")
	isole.queue_free()


## nel browser ogni albero isolato ha la sua ombra a terra, al suo posto; nel bosco, che è già scuro, nessuna
func prova_ombre_degli_isolati() -> void:
	var isole: Isole = _monta("oahu", "web")
	var veg: VegetazioneAlta = _piante(isole)
	var posto: Vector3 = POSTI["oahu"][0]
	veg.aggiorna(Vector3(posto.x, isole.quota(posto.x, posto.z) + posto.y, posto.z))
	var ombre: int = 0
	var alberi: int = 0
	var sole: int = 0
	for q: Vector2i in veg._quartieri:
		var dove: Dictionary[Vector3, bool] = {}
		for m: MultiMeshInstance3D in veg._quartieri[q].get_children():
			for p: Vector3 in _posti(m):
				dove[p] = true
		alberi += dove.size()
		for m: MultiMeshInstance3D in veg._quartieri[q].get_children():
			if m.multimesh.use_colors:
				continue
			var numeri: PackedFloat32Array = m.multimesh.buffer
			for i: int in range(0, numeri.size(), 12):
				ombre += 1
				sole += 0 if dove.has(Vector3(numeri[i + 3], numeri[i + 7], numeri[i + 11]) + veg._quartieri[q].position) else 1
	verifica(ombre > 300 and ombre < alberi, "ombre a terra %d su %d alberi" % [ombre, alberi])
	uguale(sole, 0, "ombre senza il loro albero")
	isole.queue_free()


## il difetto visto a Garapan e nell'interno di Bougainville: fuori dalle aree fitte la giungla era un tappeto liscio. Ora ogni quartiere di
## terra ha i suoi alberi, mai in mare, e il bosco non è una scacchiera
func prova_alberi_su_tutta_la_mappa() -> void:
	for id: String in LARGHE:
		var isole: Isole = _monta(id, "web")
		var veg: VegetazioneAlta = _piante(isole)
		var larga: Dictionary = veg._aree[-1]
		verifica(larga["maglia"] > 0.0 and larga["r"].size.x >= isole._globale.rettangolo().z, "%s: la mappa intera ha i suoi alberi" % id)
		if larga["maglia"] == 0.0:
			isole.queue_free()
			continue
		var codici: PackedByteArray = larga["codici"]
		uguale(codici.size(), int(larga["lato"]) * int(larga["lato"]), "%s: un codice per punto della mappa" % id)
		# sei boschi presi a caso, sempre gli stessi, lontano dalle basi
		var caso := RandomNumberGenerator.new()
		caso.seed = 1942
		var visti: int = 0
		var in_mare: int = 0
		var resti: Array[int] = [0, 0, 0, 0]
		for prova: int in 4000:
			if visti >= 6:
				break
			var u: int = caso.randi_range(20, int(larga["lato"]) - 20)
			var v: int = caso.randi_range(20, int(larga["lato"]) - 20)
			if codici[v * int(larga["lato"]) + u] != VegetazioneAlta.Cosa.FORESTA:
				continue
			var p: Vector2 = (larga["r"] as Rect2).position + (Vector2(u, v) + Vector2(0.5, 0.5)) * float(larga["maglia"])
			var q := Vector2i((p / VegetazioneAlta.QUARTIERE).floor())
			var mezzo: Vector2 = (Vector2(q) + Vector2(0.5, 0.5)) * VegetazioneAlta.QUARTIERE
			if veg._area_del_quartiere(mezzo) != larga:
				continue
			visti += 1
			var alberi: PackedFloat32Array = []
			var palme: PackedFloat32Array = []
			var ombre: PackedFloat32Array = []
			veg._alberi_lontani(larga, mezzo, 0, 64, alberi, palme, ombre)
			verifica(alberi.size() > 0, "%s: nel bosco di %s ci sono alberi" % [id, p])
			for i: int in range(0, alberi.size(), 16):
				in_mare += 1 if isole.quota(alberi[i + 3] + mezzo.x, alberi[i + 11] + mezzo.y) < 0.5 else 0
				resti[int(fposmod(alberi[i + 3], 16.0) / 4.0)] += 1
		uguale(visti, 6, "%s: boschi guardati" % id)
		uguale(in_mare, 0, "%s: alberi in mare" % id)
		verifica(resti.min() * 2 > resti.max(), "%s: gli alberi del bosco stanno in fila (%s)" % [id, resti])
		isole.queue_free()
