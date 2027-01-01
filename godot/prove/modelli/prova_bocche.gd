extends Prova
## Le postazioni sparano dalle canne che si vedono: la bocca dei colpi (Postazioni.punte) sta sulle punte delle canne del modello, per ogni
## aereo, ogni posto e più direzioni di mira. Cambiato un modello, si rimisura: --filtro=prove/modelli/prova_bocche -- --scrivi

const FILE: String = "res://nucleo/volo/bocche.json"
const CABINE: String = "res://regia/cabine.json"
const Torrette := preload("res://prove/modelli/prova_torrette.gd")


## le punte delle canne nei loro assi (mirano lungo -Z): il centro dei vertici più avanti di ogni canna
static func _punte(canne: MeshInstance3D) -> Array[Vector3]:
	var avanti: float = 0.0
	for q: Vector3 in canne.mesh.get_faces():
		avanti = minf(avanti, q.z)
	var somme: Array[Vector3] = []
	var quanti: Array[int] = []
	for q: Vector3 in canne.mesh.get_faces():
		if q.z > avanti + 0.04:
			continue
		var trovata: bool = false
		for i: int in somme.size():
			if Vector2(q.x - somme[i].x / quanti[i], q.y - somme[i].y / quanti[i]).length() < 0.09:
				somme[i] += q
				quanti[i] += 1
				trovata = true
				break
		if not trovata:
			somme.append(q)
			quanti.append(1)
	var punte: Array[Vector3] = []
	for i: int in somme.size():
		punte.append(somme[i] / float(quanti[i]))
	return punte


func _ogni_posto(fai: Callable) -> void:
	var aiuto: Prova = Torrette.new()
	aiuto.radice = radice
	for id: String in DirAccess.get_directories_at("res://mezzi/aerei/"):
		for versione: StringName in aiuto.call("_versioni", id):
			var a: Aereo = aiuto.call("_aereo", id, versione)
			var v: VistaAereo = aiuto.call("_vista", a)
			var mobili: Array = v.scheda.grezza.get("torrette_mobili", [])
			for t: Armi.Torretta in (a.danni as Danni).armamento.torrette:
				var n: int = mobili.find(t.nome) + 1
				var canne: MeshInstance3D = v.find_child("Canne_%d" % n, true, false) as MeshInstance3D
				if canne != null:
					fai.call(id, a, v, t, v.find_child("Torretta_%d" % n, true, false), canne, aiuto)
			v.queue_free()


func _scrivi() -> void:
	var tutte: Dictionary = {"_come": "Dove stanno le canne delle postazioni nei modelli, assi dell'aereo: perno della torretta, delle canne (nella torretta), verso di riposo [x, z] e punte (nelle canne). La scrive prove/modelli/prova_bocche.gd con --scrivi."}
	var tre: Callable = func(p: Vector3) -> Array: return [snappedf(p.x, 0.001), snappedf(p.y, 0.001), snappedf(p.z, 0.001)]
	_ogni_posto(func(id: String, _a: Aereo, v: VistaAereo, t: Armi.Torretta, torretta: Node3D, canne: MeshInstance3D, _h: Prova) -> void:
		var dentro: Transform3D = v.global_transform.affine_inverse()
		var riposo: Vector3 = dentro.basis * -canne.global_basis.z
		var piano: Vector2 = Vector2(riposo.x, riposo.z).normalized()
		if not tutte.has(id):
			tutte[id] = {}
		tutte[id][t.nome] = {"torretta": tre.call(dentro * torretta.global_position), "canne": tre.call(canne.position),
				"riposo": [snappedf(piano.x, 0.0001), snappedf(piano.y, 0.0001)], "punte": _punte(canne).map(tre)})
	var f: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	f.store_string(JSON.stringify(tutte, "\t") + "\n")
	f.close()
	Postazioni._bocche = DatiAerei.leggi_json(FILE)


func prova_i_colpi_partono_dalle_canne() -> void:
	if OS.get_cmdline_user_args().has("--scrivi"):
		_scrivi()
	var contate: Array[int] = [0]
	_ogni_posto(func(id: String, a: Aereo, v: VistaAereo, t: Armi.Torretta, _torretta: Node3D, canne: MeshInstance3D, aiuto: Prova) -> void:
		contate[0] += 1
		var lato: Vector3 = t.asse.cross(Vector3.UP if absf(t.asse.y) < 0.9 else Vector3.RIGHT).normalized()
		for voluto: Vector3 in [t.asse, t.asse + lato * 0.6, t.asse - lato * 0.6, t.asse + Vector3.UP * 0.7]:
			var d: Vector3 = voluto.normalized()
			d.y = clampf(d.y, -0.9, 0.9)
			d = d.normalized()
			t.verso = a.assetto * d
			aiuto.call("_ferma", v)
			var vere: Array[Vector3] = []
			for p: Vector3 in _punte(canne):
				vere.append(v.global_transform.affine_inverse() * canne.global_transform * p)
			var peggio: float = 0.0
			for colpo: Vector3 in Postazioni.punte(StringName(id), t, d):
				var vicina: float = INF
				for p: Vector3 in vere:
					vicina = minf(vicina, p.distance_to(colpo))
				peggio = maxf(peggio, vicina)
			verifica(peggio < 0.06, "%s «%s» mirando %s: i colpi partono a %.2f m dalle canne" % [id, t.nome, d, peggio])
		t.verso = Vector3.ZERO)
	verifica(contate[0] > 30, "solo %d postazioni misurate" % contate[0])


## le canne disegnate vanno nella direzione dei colpi (il -Z del loro perno): lo dicono gli spigoli lunghi che partono dalla bocca
func prova_le_canne_vanno_come_i_colpi() -> void:
	_ogni_posto(func(id: String, _a: Aereo, _v: VistaAereo, t: Armi.Torretta, _torretta: Node3D, canne: MeshInstance3D, _h: Prova) -> void:
		var tri: PackedVector3Array = canne.mesh.get_faces()
		for p: Vector3 in _punte(canne):
			var somma: Vector3 = Vector3.ZERO
			var facce: Dictionary = {}                 # quelle che toccano la bocca: un cartoncino ne ha due, un tubo almeno tre lati
			for i: int in tri.size():
				if tri[i].z - p.z < 0.02 and Vector2(tri[i].x - p.x, tri[i].y - p.y).length() < 0.05:
					facce[floori(i / 3.0)] = true
				if absf(tri[i].z - p.z) > 0.05 or Vector2(tri[i].x - p.x, tri[i].y - p.y).length() > 0.07:
					continue
				for j: int in [1, 2]:
					var lato: Vector3 = tri[i] - tri[i - i % 3 + (i % 3 + j) % 3]
					if lato.length() > 0.12 and -lato.z / lato.length() > 0.7:
						somma += lato
			verifica(facce.size() >= 3, "%s «%s»: la canna è un cartoncino (%d facce alla bocca)" % [id, t.nome, facce.size()])
			if somma != Vector3.ZERO:
				var scarto: float = rad_to_deg(acos(clampf(-somma.normalized().z, -1.0, 1.0)))
				verifica(scarto < 6.0, "%s «%s»: la canna va a %.0f gradi dai colpi" % [id, t.nome, scarto]))


## dal posto si vede il mirino, sgombro per un metro e mezzo, e si vedono le canne da cui partono i colpi, in più direzioni di mira,
## anche con l'arma vera in mano (dappertutto, tranne ai cannoni e a due canne corte del Ki-21)
func prova_dal_posto_mirino_e_canne_si_vedono() -> void:
	var armati: Array[int] = [0]
	_ogni_posto(func(id: String, a: Aereo, v: VistaAereo, t: Armi.Torretta, _torretta: Node3D, _canne: MeshInstance3D, aiuto: Prova) -> void:
		var lato: Vector3 = t.asse.cross(Vector3.UP if absf(t.asse.y) < 0.9 else Vector3.RIGHT).normalized()
		var mire: Array[Vector3] = [t.asse, t.asse + lato * 0.5, t.asse - lato * 0.5, t.asse + Vector3.UP * 0.5, t.asse - Vector3.UP * 0.25]
		if absf(t.asse.y) > 0.8:
			mire = [Vector3(0.0, t.asse.y * 0.6, 0.8), Vector3(0.0, t.asse.y * 0.6, -0.8), Vector3(0.8, t.asse.y * 0.6, 0.0), Vector3(-0.8, t.asse.y * 0.6, 0.0)]
		for voluto: Vector3 in mire:
			var d: Vector3 = voluto.normalized()
			d.y = clampf(d.y, -0.9, 0.9)
			d = d.normalized()
			t.verso = a.assetto * d
			aiuto.call("_ferma", v)
			var dentro: Transform3D = v.global_transform.affine_inverse()
			var occhio: Vector3 = dentro * v.occhio_alle_canne(t.nome, t.verso)
			if voluto == mire[0]:                   # l'arma si monta sedendosi, e poi gira con le canne
				v.arma_in_mano(t.nome, v.global_transform * occhio)
				armati[0] += int(not (v.get(&"_armi_mano") as Array).is_empty())
			var campo: CampoVisivo = CampoVisivo.new(v, false)
			var destra: Vector3 = d.cross(Vector3.UP).normalized()
			var su: Vector3 = destra.cross(d).normalized()
			var coperti: int = 0
			for r: Vector3 in [d, d + su * 0.08, d - su * 0.08, d + destra * 0.08, d - destra * 0.08]:
				coperti += 0 if campo.nel_vuoto(occhio, r.normalized(), 1.5) else 1
			verifica(coperti == 0, "%s «%s» mirando %s: il mirino è coperto (%d raggi su 5)" % [id, t.nome, d, coperti])
			var bocche: PackedVector3Array = Postazioni.punte(StringName(id), t, d)
			if voluto == mire[0] and bocche.size() == 1:      # una canna sola sta al centro: di lato l'arma usciva dal quadro
				var fuori: float = absf((bocche[0] - occhio).dot(destra)) / maxf(0.1, (bocche[0] - occhio).dot(d))
				verifica(fuori < 0.25, "%s «%s»: l'arma sta di lato (%.2f), non davanti agli occhi" % [id, t.nome, fuori])
			var viste: bool = false
			for punta: Vector3 in bocche:      # nel quadro della torretta (58 gradi di campo)
				var q: Vector3 = punta - occhio
				var avanti: float = q.dot(d)
				viste = viste or (avanti > 0.1 and absf(q.dot(destra)) < avanti * 1.1 and absf(q.dot(su)) < avanti * 0.53)
			verifica(viste, "%s «%s» mirando %s: le canne non si vedono" % [id, t.nome, d])
		t.verso = Vector3.ZERO)
	verifica(armati[0] >= 40, "solo %d postazioni con l'arma in mano" % armati[0])


## dove vanno i colpi delle armi fisse visti dalla cabina: il punto dove si incrociano e, per ogni bocca, il colpo a cento metri
static func _mete(id: String) -> PackedVector3Array:
	var lontano: Vector3 = Vector3(0.0, 0.0, -250.0)
	var mete: PackedVector3Array = PackedVector3Array([lontano])
	for g: Dictionary in DatiAerei.parte(StringName(id), "armamento").get("gruppi", []):
		for b: Array in g.get("bocche", []):
			mete.append(Sagome._v(b).lerp(lontano, 0.4))
	return mete


## quante di quelle mete non si vedono da `e` (un montante sottile non basta a coprirle: contano tre raggi su cinque)
static func _coperte(campo: CampoVisivo, e: Vector3, mete: PackedVector3Array) -> int:
	var coperte: int = 0
	for m: Vector3 in mete:
		var r: Vector3 = (m - e).normalized()
		var liberi: int = 0
		for o: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			liberi += int(campo.nel_vuoto(e, Vector3(r.x + o.x * 0.01, r.y + o.y * 0.01, r.z).normalized(), 30.0))
		coperte += int(liberi < 3)
	return coperte


## la testa ha posto: niente addosso e il tettuccio resta sopra
static func _ci_sta(campo: CampoVisivo, vetri: CampoVisivo, e: Vector3) -> bool:
	return campo.libero(e) >= 0.12 and vetri.distanza(e, Vector3.UP, 3.0) >= 0.07


## il collimatore montato sedendosi (anche il modello dell'aereo ha un nodo «Vetro»: si riconosce dal corpo, «Mirino»)
static func _collimatore(v: VistaAereo) -> Node3D:
	for n: Node3D in v._davanti:
		if n.find_child("Mirino", true, false) != null:
			return n
	return null


func _ogni_cabina(fai: Callable) -> void:
	var aiuto: Prova = Torrette.new()
	aiuto.radice = radice
	for id: String in DirAccess.get_directories_at("res://mezzi/aerei/"):
		var s: SchedaMezzo = SchedaMezzo.di(StringName(id))
		if s == null or not s.punti.has(&"occhi") or not FileAccess.file_exists("res://dati/aerei/%s.json" % id):
			continue
		var v: VistaAereo = aiuto.call("_vista", aiuto.call("_aereo", id, &""))
		aiuto.call("_ferma", v)
		v.abitacolo(true)                             # coi pezzi che si montano sedendosi
		if StringName(id) in VistaAereo.COL_MIRINO and ResourceLoader.exists(VistaAereo.MIRINI["Giappone"]):
			verifica(_collimatore(v) != null, "%s, cabina: manca il collimatore" % id)
		if StringName(id) in VistaAereo.COL_COFANO:
			verifica(v._davanti.size() > 0, "%s, cabina: mancano le mitragliatrici sul cofano" % id)
		fai.call(id, v, CampoVisivo.new(v, false))
		v.queue_free()


## si cerca lo spostamento più piccolo dell'occhio (in alto conta meno che di lato) che scopre tutto
func _scrivi_cabine() -> void:
	var spostamenti: Array[Vector2] = []
	for su: int in 26:
		for lato: int in range(-6, 7):
			spostamenti.append(Vector2(lato * 0.01, su * 0.01))
	spostamenti.sort_custom(func(x: Vector2, y: Vector2) -> bool: return x.y + absf(x.x) * 1.5 < y.y + absf(y.x) * 1.5)
	var tutte: Dictionary = {"_come": "Di quanto si sposta l'occhio in cabina [destra, alto] dagli occhi del pilota, dove cruscotto o collimatore coprono i colpi. La scrive prove/modelli/prova_bocche.gd con --scrivi."}
	_ogni_cabina(func(id: String, v: VistaAereo, campo: CampoVisivo) -> void:
		var vetri: CampoVisivo = CampoVisivo.new(v, true)
		var mete: PackedVector3Array = _mete(id)
		for c: Vector2 in spostamenti:
			var e: Vector3 = v.punto(&"occhi") + Vector3(c.x, c.y, 0.0)
			if c == Vector2.ZERO and _coperte(campo, e, mete) == 0:
				return
			if c != Vector2.ZERO and _coperte(campo, e, mete) == 0 and _ci_sta(campo, vetri, e):
				tutte[id] = [snappedf(c.x, 0.01), snappedf(c.y, 0.01)]
				return)
	var f: FileAccess = FileAccess.open(CABINE, FileAccess.WRITE)
	f.store_string(JSON.stringify(tutte, "\t") + "\n")
	f.close()
	Regia._cabine = DatiAerei.leggi_json(CABINE)


func prova_dalla_cabina_si_vede_dove_vanno_i_colpi() -> void:
	if OS.get_cmdline_user_args().has("--scrivi"):
		_scrivi_cabine()
	var contate: Array[int] = [0]
	_ogni_cabina(func(id: String, v: VistaAereo, campo: CampoVisivo) -> void:
		contate[0] += 1
		var e: Vector3 = Regia.occhio_cabina(v)
		var coperte: int = _coperte(campo, e, _mete(id))
		verifica(coperte == 0, "%s, cabina: i colpi non si vedono (%d punti coperti)" % [id, coperte])
		verifica(campo.libero(e) >= 0.12, "%s, cabina: qualcosa addosso agli occhi" % id))
	verifica(contate[0] > 20, "solo %d cabine misurate" % contate[0])


## il vetro del collimatore resta sgombro: fra l'occhio e la lastra non c'è niente del modello (un mirino di prima, un tubo)
func prova_davanti_al_collimatore_non_c_e_niente() -> void:
	_ogni_cabina(func(id: String, v: VistaAereo, _campo: CampoVisivo) -> void:
		if not StringName(id) in VistaAereo.COL_MIRINO:
			return
		var e: Vector3 = Regia.occhio_cabina(v)
		var vetro: Vector3 = _collimatore(v).position
		v.abitacolo(false)                            # il collimatore se ne va: resta il modello
		v.abitacolo(true, v.punto(&"occhi"))
		var campo: CampoVisivo = CampoVisivo.new(v, false)
		var coperti: int = 0                          # il mezzo del vetro: in basso e ai lati ci stanno i montanti del parabrezza
		for y: int in 4:
			for x: int in 3:
				var m: Vector3 = vetro + Vector3((x - 1) * 0.006, (y - 1) * 0.013, 0.0)
				coperti += int(campo.distanza(e, (m - e).normalized(), 1.3) < INF)
		verifica(coperti == 0, "%s, cabina: qualcosa del modello davanti al vetro del collimatore (%d punti su 12)" % [id, coperti]))


## le armi fisse sparano dalla pelle dell'aereo che si vede: subito dietro la bocca c'è la canna o il bordo dell'ala, davanti niente (l'elica
## a parte). Più di venti nascevano a mezz'aria o dentro il cofano
func prova_le_armi_fisse_sparano_dalla_pelle() -> void:
	var quante: int = 0
	for id: String in DirAccess.get_directories_at("res://mezzi/aerei"):
		var scheda: SchedaMezzo = SchedaMezzo.di(StringName(id))
		var m: Node3D = (load(scheda.scena) as PackedScene).instantiate() as Node3D
		var facce: PackedVector3Array = PackedVector3Array()
		for n: Node in m.get_node("Vicino").find_children("*", "MeshInstance3D", true, false):
			if not String(n.name).begins_with("Elica"):
				facce.append_array((n as Node3D).transform * (n as MeshInstance3D).mesh.get_faces())
		m.free()
		var pelle: TriangleMesh = TriangleMesh.new()
		pelle.create_from_faces(facce)
		for b: Vector3 in scheda.punti.get(&"bocche", []):
			if b.z > 0.0:
				continue                                          # l'arma del mitragliere, che guarda indietro
			quante += 1
			verifica(pelle.intersect_segment(b + Vector3.FORWARD * 0.03, b + Vector3.FORWARD * 5.0).is_empty(), "%s: davanti alla bocca %s c'è l'aereo" % [id, b])
			verifica(not pelle.intersect_segment(b + Vector3.FORWARD * 0.03, b + Vector3.BACK * 0.5).is_empty(), "%s: la bocca %s è a mezz'aria" % [id, b])
	verifica(quante > 50, "le bocche delle armi fisse non si leggono più (%d)" % quante)
