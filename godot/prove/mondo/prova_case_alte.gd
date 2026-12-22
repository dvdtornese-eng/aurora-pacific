extends Prova
## Le case vere di Tokyo, Kanoya, Oahu, Clark e delle isole: stanno a terra, fuori da mare, piste e strade, sono sempre le stesse, e su un telefono non sono mai
## troppe. Dove si vedono non resta mai un quartiere vuoto mentre si costruisce.

const CASE: Dictionary[String, String] = {"tokyo": "res://mezzi/citta/tokyo/tokyo.glb", "kanoya": "res://mezzi/citta/tokyo/tokyo.glb",
	"oahu": "res://mezzi/citta/pacifico/pacifico.glb", "luzon": "res://mezzi/citta/pacifico/pacifico.glb",
	"saipan": "res://mezzi/citta/pacifico/pacifico.glb", "rabaul": "res://mezzi/citta/pacifico/pacifico.glb",
	"leyte": "res://mezzi/citta/pacifico/pacifico.glb", "buin": "res://mezzi/citta/pacifico/pacifico.glb",
	"kwajalein": "res://mezzi/citta/pacifico/pacifico.glb"}
## dove le case sono poche si guardano tutte, altrimenti una cella ogni nove
const POCHE: Array[String] = ["oahu", "luzon", "saipan", "rabaul", "leyte", "buin", "kwajalein"]
## fra i palazzi di Marunouchi, in mezzo alla città bassa, sulle officine di Shiba, sul paese accanto al campo di Mobara; Wahiawa e le caserme Schofield; Angeles
const POSTI: Dictionary[String, Array] = {
	"tokyo": [Vector3(-25750, 150, -13900), Vector3(-27900, 130, -13300), Vector3(-22300, 150, -11400), Vector3(22300, 180, 12300)],
	"kanoya": [Vector3(900, 150, -1950)],
	"oahu": [Vector3(1750, 420, -2250), Vector3(-1900, 420, 350)],
	"luzon": [Vector3(3000, 300, 4540)],
	"saipan": [Vector3(-1000, 200, -9250), Vector3(-2900, 200, -3050)],
	"rabaul": [Vector3(450, 200, -1500), Vector3(9900, 250, 13850)],
	"leyte": [Vector3(-21000, 200, -27000), Vector3(-22950, 200, -17480)],
	"buin": [Vector3(3500, 260, -10800)],
	"kwajalein": [Vector3(760, 250, -1150)],
}
## triangoli di case in tutto il giro attorno alla camera (sullo schermo ne sta circa un terzo) e ordini di disegno: il più è fra i
## palazzi di Marunouchi, che hanno quattro forme
const TETTI: Dictionary[StringName, Vector2i] = {&"web": Vector2i(600000, 150), &"mobile": Vector2i(720000, 170)}


func _monta(id: String, profilo: String) -> Isole:
	var n := (load("res://isole/isole.tscn") as PackedScene).instantiate() as Isole
	radice.add_child(n)
	n.set_process(false)
	n.imposta_mappa(id)
	n.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	return n


func _case(isole: Isole) -> CaseAlte:
	return isole.find_children("*", "CaseAlte", true, false)[-1] as CaseAlte


func prova_stanno_a_terra() -> void:
	for id: String in POSTI:
		var isole: Isole = _monta(id, "web")
		var case: CaseAlte = _case(isole)
		uguale((isole.mappa["case"] as Array)[0], CASE[id], "%s: la mappa dice quali case far arrivare nel browser" % id)
		var male: Dictionary[String, int] = {"in mare": 0, "su una pista": 0, "non a terra": 0}
		var quante: int = 0
		var n: int = 0
		for c: Vector2i in case._celle:
			n += 1
			if n % 9 != 0 and id not in POCHE:
				continue
			var mezzo: Vector2 = (Vector2(c) + Vector2(0.5, 0.5)) * CaseAlte.CELLA
			var qui: Dictionary[StringName, PackedFloat32Array] = case.case_della_cella(c, mezzo)
			for nome: StringName in qui:
				for i: int in range(0, qui[nome].size(), 16):
					var p := Vector2(qui[nome][i + 3], qui[nome][i + 11]) + mezzo
					var suolo: float = isole.quota(p.x, p.y)
					quante += 1
					male["in mare"] += 1 if suolo < 0.4 else 0
					male["non a terra"] += 1 if absf(qui[nome][i + 7] - suolo + 0.35) > 0.02 else 0
					for pista: Dictionary in isole.mappa["piste"]:
						var rel: Vector2 = p - Vector2(pista["centro"][0], pista["centro"][1])
						var d := Vector2(pista["direzione"][0], pista["direzione"][1])
						if absf(rel.dot(d)) < float(pista["lunghezza"]) / 2.0 + 40.0 and absf(rel.dot(d.orthogonal())) < float(pista["larghezza"]) / 2.0 + 30.0:
							male["su una pista"] += 1
		verifica(quante > (200 if id == "kwajalein" else 400 if id == "buin" else 2200 if id in POCHE else 5000), "%s: case guardate %d" % [id, quante])
		for che: String in ["in mare", "su una pista", "non a terra"]:
			uguale(male[che], 0, "%s: case %s" % [id, che])
		isole.free()


## i bersagli e i cannoni a terra delle missioni non finiscono in mezzo alle case (hangar e file di aerei sono larghi 30-40 m)
func prova_bersagli_liberi() -> void:
	var guardati: int = 0
	for file: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/" + file))
		var id: String = str((m.get("ambiente", {}) as Dictionary).get("mappa", ""))
		if not FileAccess.file_exists("res://isole/dati/%s/case.bin" % id):
			continue
		var isole: Isole = _monta(id, "web")
		var case: CaseAlte = _case(isole)
		for b: Dictionary in (m.get("bersagli", []) as Array) + (m.get("contraerea", []) as Array):
			if not b.get("pos") is Array:
				continue
			var p := Vector2(b["pos"][0], b["pos"][-1])
			var minimo: float = 1e9
			for z: int in range(-1, 2):
				for x: int in range(-1, 2):
					var c := Vector2i(floori(p.x / CaseAlte.CELLA) + x, floori(p.y / CaseAlte.CELLA) + z)
					var qui: Dictionary[StringName, PackedFloat32Array] = case.case_della_cella(c, Vector2.ZERO)
					for nome: StringName in qui:
						for i: int in range(0, qui[nome].size(), 16):
							minimo = minf(minimo, p.distance_to(Vector2(qui[nome][i + 3], qui[nome][i + 11])))
			guardati += 1
			verifica(minimo > 40.0, "%s: «%s» ha una casa a %.0f m (rifare: isole/cuoci/case.py %s)" % [file, b.get("id", "?"), minimo, id])
		isole.free()
	verifica(guardati > 0, "bersagli guardati %d" % guardati)


## una casa non entra in quella accanto, e a ripassarci sono le stesse
func prova_una_accanto_all_altra() -> void:
	for id: String in POSTI:
		_una_accanto_all_altra(id)


func _una_accanto_all_altra(id: String) -> void:
	var isole: Isole = _monta(id, "web")
	var case: CaseAlte = _case(isole)
	var guardate: int = 0
	for posto: Vector3 in POSTI[id]:
		var c := Vector2i(floori(posto.x / CaseAlte.CELLA), floori(posto.z / CaseAlte.CELLA))
		for z: int in range(-2, 3):
			for x: int in range(-2, 3):
				var qui: Dictionary[StringName, PackedFloat32Array] = case.case_della_cella(c + Vector2i(x, z), Vector2.ZERO)
				uguale(case.case_della_cella(c + Vector2i(x, z), Vector2.ZERO), qui, "la cella rifatta è la stessa")
				var centri: Array[Vector3] = []           # x, z, mezza misura corta
				for nome: StringName in qui:
					var misura: Vector3 = case._maglie[nome].get_aabb().size
					var mezza: float = minf(misura.x, misura.z) * 0.495
					for i: int in range(0, qui[nome].size(), 16):
						centri.append(Vector3(qui[nome][i + 3], qui[nome][i + 11], mezza))
				guardate += centri.size()
				var dentro: int = 0
				for a: int in centri.size():
					for b: int in range(a + 1, centri.size()):
						var d: float = Vector2(centri[a].x - centri[b].x, centri[a].y - centri[b].y).length()
						dentro += 1 if d < centri[a].z + centri[b].z else 0
				uguale(dentro, 0, "%s cella %s: case una dentro l'altra (su %d)" % [id, c + Vector2i(x, z), centri.size()])
	verifica(guardate > (80 if id == "kwajalein" else 200 if id == "kanoya" else 400), "%s: case guardate: %d" % [id, guardate])
	isole.free()


## quante se ne disegnano, e che nessun quartiere sparisca mentre si aprono le sue celle
func prova_mai_troppe_e_mai_un_buco() -> void:
	for profilo: StringName in TETTI:
		for id: String in POSTI:
			var isole: Isole = _monta(id, profilo)
			var case: CaseAlte = _case(isole)
			for posto: Vector3 in POSTI[id]:
				case._primo_giro = true
				case._ultima = Vector3(1e9, 0, 0)
				case.aggiorna(posto)
				var conto: Vector2i = _conta(case, posto)
				verifica(conto.x > (4000 if id in POCHE else 20000), "%s %s %s: le case si vedono (%d triangoli)" % [profilo, id, posto, conto.x])
				verifica(conto.x < TETTI[profilo].x and conto.y < TETTI[profilo].y, "%s %s %s: %d triangoli e %d ordini nel giro (tetti %s)"
						% [profilo, id, posto, conto.x, conto.y, TETTI[profilo]])
				nota("%s %s %s: case nel giro, %d triangoli, %d ordini" % [profilo, id, posto, conto.x, conto.y])
			# in volo a 150 m/s, un fotogramma ogni sessantesimo
			var da: Vector3 = POSTI[id][0]
			case._primo_giro = true
			case._ultima = Vector3(1e9, 0, 0)
			var buchi: int = 0
			for i: int in 500:
				case.aggiorna(da + Vector3(i * 2.5, 0.0, i * 1.1))
				for q: Vector2i in case._vivi:
					var v: CaseAlte.Quartiere = case._vivi[q]
					var intero: bool = v.celle.size() == (case._per_quartiere[q] as Array).size() and v.celle.values().all(func(n: Node3D) -> bool: return n.visible)
					if v.lontano == null and not intero and CaseAlte._distanza(da + Vector3(i * 2.5, 0.0, i * 1.1), da.y, q, CaseAlte.LATO) < case._fin_dove * 0.7:
						buchi += 1
					elif v.lontano != null and v.lontano.visible == intero:
						buchi += 1
			uguale(buchi, 0, "%s %s: quartieri vuoti o doppi durante il volo" % [profilo, id])
			# chi se ne va non lascia niente acceso
			case.aggiorna(Vector3(0.0, 9000.0, 0.0))
			verifica(case._vivi.is_empty(), "%s %s: da 9.000 m non resta nessuna casa (%d quartieri)" % [profilo, id, case._vivi.size()])
			isole.free()


## nel browser il sole non fa ombre: quelle a terra degli alberi isolati e delle case ci sono, una per ciascuno e al posto giusto
func prova_ombre_a_terra() -> void:
	var isole: Isole = _monta("oahu", "web")
	var case: CaseAlte = _case(isole)
	case.aggiorna(POSTI["oahu"][0])
	var ordini: int = 0
	for q: Vector2i in case._vivi:
		var v: CaseAlte.Quartiere = case._vivi[q]
		verifica(v.ombre != null, "quartiere %s: le case fanno ombra" % q)
		var mm: MultiMesh = (v.ombre.get_child(0) as MultiMeshInstance3D).multimesh
		var quante: int = 0
		for f: Node in v.lontano.get_children():
			quante += (f as MultiMeshInstance3D).multimesh.instance_count
		uguale(mm.instance_count, quante, "quartiere %s: un'ombra per casa" % q)
		ordini += 1
	verifica(ordini > 0 and ordini < 16, "ordini di disegno in più per le ombre delle case: %d" % ordini)
	# in città i tetti a file si toccano: niente ombre fra l'uno e l'altro, solo palazzi e case sparse
	isole.free()
	isole = _monta("tokyo", "web")
	case = _case(isole)
	case.aggiorna(POSTI["tokyo"][0])
	var tutte: int = 0
	for q: Vector2i in case._vivi:
		if case._vivi[q].ombre != null:
			tutte += (case._vivi[q].ombre.get_child(0) as MultiMeshInstance3D).multimesh.instance_count
	verifica(tutte > 500 and tutte < 9000, "Tokyo: ombre a terra %d" % tutte)
	isole.free()


func _conta(case: CaseAlte, occhio: Vector3) -> Vector2i:
	var conto := Vector2i.ZERO
	for f: Node in case.find_children("*", "MultiMeshInstance3D", true, false):
		var m := f as MultiMeshInstance3D
		var nodo := m.get_parent() as Node3D
		if f.is_queued_for_deletion() or nodo.is_queued_for_deletion() or not nodo.visible:
			continue
		var centro: Vector3 = nodo.position + (m.get_aabb() if m.custom_aabb.size == Vector3.ZERO else m.custom_aabb).get_center()
		var d: float = centro.distance_to(occhio)
		if d < m.visibility_range_begin or (m.visibility_range_end > 0.0 and d > m.visibility_range_end):
			continue
		var maglia: Mesh = m.multimesh.mesh
		conto += Vector2i((maglia.surface_get_arrays(0)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3 * m.multimesh.instance_count, 1)
	return conto
