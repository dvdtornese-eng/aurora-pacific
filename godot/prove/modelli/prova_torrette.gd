extends Prova
## Torrette e canne vere (strumenti/modelli/torrette.py): ogni postazione che il volo monta ha le sue nel modello, e girano verso dove
## sparano, sia i mitraglieri da soli sia chi gioca. Prima restavano ferme dove le aveva lasciate il modello.

const CARTELLA: String = "res://mezzi/aerei/"

var _armi: Armi = Armi.new()
var _sagome: Sagome = Sagome.new()


## le versioni di un aereo del volo ("" = quella di base) che hanno torrette
func _versioni(id: String) -> Array[StringName]:
	var fuori: Array[StringName] = []
	if not FileAccess.file_exists("res://dati/aerei/%s.json" % id):
		return fuori
	var d: Dictionary = DatiAerei.parte(StringName(id), "armamento")
	if not (d.get("torrette", []) as Array).is_empty():
		fuori.append(&"")
	var versioni: Dictionary = d.get("versioni", {})
	for v: String in versioni:
		if not ((versioni[v] as Dictionary).get("torrette", []) as Array).is_empty():
			fuori.append(StringName(v))
	return fuori


func _aereo(id: String, versione: StringName) -> Aereo:
	var a: Aereo = Aereo.new()
	a.tipo = StringName(id)
	a.versione = versione
	a.metti(Vector3(100.0, 900.0, -200.0), Vector3(60.0, 0.0, -60.0), 85.0)
	a.assetto = Quaternion.from_euler(Vector3(0.05, -0.8, 0.35))      # in virata: la mira è nel mondo, i modelli no
	a.danni = Danni.prepara(a, _sagome, _armi)
	return a


func _vista(a: Aereo) -> VistaAereo:
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	v.disegna(1.0, 0.016)
	return v


func _ferma(v: VistaAereo) -> void:
	for i: int in 3:
		v.disegna(1.0, 1.0)


## la bocca delle canne (il loro punto più lontano dal perno), nell'aereo
func _bocca(v: VistaAereo, canne: MeshInstance3D) -> Vector3:
	var lontano: Vector3 = Vector3.ZERO
	for p: Vector3 in canne.mesh.get_faces():
		if p.length_squared() > lontano.length_squared():
			lontano = p
	return v.global_transform.affine_inverse() * canne.global_transform * lontano


func prova_ogni_postazione_ha_le_sue_canne() -> void:
	var contate: int = 0
	for id: String in DirAccess.get_directories_at(CARTELLA):
		var mobili: Array = SchedaMezzo.di(StringName(id)).grezza.get("torrette_mobili", [])
		for versione: StringName in _versioni(id):
			for t: Armi.Torretta in _armi.armamento(StringName(id), versione).torrette:
				verifica(t.nome in mobili, "%s %s: «%s» non ha canne che girano nel modello (strumenti/modelli/torrette.json)" % [id, versione, t.nome])
				contate += 1
	verifica(contate > 30, "solo %d postazioni trovate" % contate)


func prova_le_canne_vanno_dove_si_spara() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		for versione: StringName in _versioni(id):
			var a: Aereo = _aereo(id, versione)
			var v: VistaAereo = _vista(a)
			var armamento: Armi.Armamento = (a.danni as Danni).armamento
			var mobili: Array = v.scheda.grezza.get("torrette_mobili", [])
			for t: Armi.Torretta in armamento.torrette:
				var n: int = mobili.find(t.nome) + 1
				var canne: MeshInstance3D = v.find_child("Canne_%d" % n, true, false) as MeshInstance3D
				verifica(canne != null, "%s: manca Canne_%d" % [id, n])
				if canne == null:
					continue
				var riposo: Vector3 = _bocca(v, canne)
				# verso il bordo del suo settore, da un lato
				var lato: Vector3 = t.asse.cross(Vector3.UP if absf(t.asse.y) < 0.9 else Vector3.RIGHT).normalized()
				var ora: Vector3 = a.assetto.inverse() * (-canne.global_basis.z.normalized())
				var voluto: Vector3 = (t.asse + lato * 0.6 + Vector3.UP * 0.15 * signf(t.asse.y + 0.01)).normalized()
				var altro: Vector3 = (t.asse - lato * 0.6 + Vector3.UP * 0.15 * signf(t.asse.y + 0.01)).normalized()
				if altro.angle_to(ora) > voluto.angle_to(ora):
					voluto = altro
				voluto.y = clampf(voluto.y, -0.9, 0.9)
				voluto = voluto.normalized()
				t.verso = a.assetto * voluto
				_ferma(v)
				var punta: Vector3 = -canne.global_basis.z.normalized()
				verifica(punta.angle_to(t.verso) < 0.02, "%s «%s»: le canne puntano a %.1f° dal bersaglio" % [id, t.nome, rad_to_deg(punta.angle_to(t.verso))])
				verifica(_bocca(v, canne).distance_to(riposo) > 0.15, "%s «%s»: le canne non si muovono" % [id, t.nome])
				var occhio: Vector3 = v.occhio_alle_canne(t.nome, t.verso)
				var perno: Vector3 = canne.global_position
				verifica(occhio.is_finite() and occhio.distance_to(perno) < 1.2, "%s «%s»: chi ci sta non guarda da dietro le canne" % [id, t.nome])
				t.verso = Vector3.ZERO
				_ferma(v)
				verifica(_bocca(v, canne).distance_to(riposo) < 0.03, "%s «%s»: senza bersaglio non tornano a riposo" % [id, t.nome])
			v.queue_free()


## dal posto si deve vedere fuori: nel Ki-21 il mitragliere di ventre guardava da dentro la pancia e vedeva solo lamiera, e le
## torrette dorsali che puntavano in alto scendevano con l'occhio nella fusoliera, a schermo nero (29/12)
func prova_dal_posto_si_vede_fuori() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		for versione: StringName in _versioni(id):
			var a: Aereo = _aereo(id, versione)
			a.assetto = Quaternion.IDENTITY
			var armamento: Armi.Armamento = (a.danni as Danni).armamento
			if armamento.torrette.is_empty():
				continue
			var v: VistaAereo = _vista(a)
			var campo: CampoVisivo = null
			for t: Armi.Torretta in armamento.torrette:
				# al centro del settore, ma mai a picco: la camera tiene l'alto in su. Le dorsali anche a 45° verso l'alto
				var mire: Array[Vector3] = [t.asse.normalized()]
				if absf(t.asse.y) > 0.8:
					mire = [Vector3(0.0, signf(t.asse.y) * 0.6, 0.8).normalized()]
				if t.asse.y > 0.8:
					mire.append(Vector3(0.0, 0.7, 0.7).normalized())
				if absf(t.asse.x) > 0.5:                                     # dai finestrini si vedeva nero mirando in alto
					mire.append((Vector3(signf(t.asse.x), 0.0, 0.0) + Vector3.UP).normalized())
				if t.asse.y < -0.3 and t.asse.z > 0.5:                       # il ventrale del Ki-21 mirando in basso
					mire.append(Vector3(0.0, -0.7, 0.7).normalized())
				for dove: Vector3 in mire:
					t.verso = dove
					_ferma(v)
					var occhio: Vector3 = v.global_transform.affine_inverse() * v.occhio_alle_canne(t.nome, dove)
					if campo == null:
						campo = CampoVisivo.new(v, false)
					var lato: Vector3 = dove.cross(Vector3.UP).normalized()
					var su: Vector3 = lato.cross(dove).normalized()
					var coperti: int = 0
					for i: int in 35:
						var raggio: Vector3 = (dove + lato * (i % 7 - 3) * 0.12 + su * (i / 7 - 2) * 0.12).normalized()
						coperti += 0 if campo.nel_vuoto(occhio, raggio, 2.5) else 1
					verifica(coperti <= 26, "%s «%s»: puntando %s la lamiera copre la mira (%d raggi su 35)" % [id, t.nome, dove, coperti])
				t.verso = Vector3.ZERO
			v.queue_free()


## la mitragliatrice di prua del PBY stava per aria davanti al parabrezza: il calcio deve stare dentro il muso (29/12)
func prova_prua_del_pby_appoggiata() -> void:
	var v: VistaAereo = _vista(_aereo("pby", &""))
	var canne: MeshInstance3D = v.find_child("Canne_1", true, false) as MeshInstance3D
	var corpo: MeshInstance3D = v.find_child("Corpo", true, false) as MeshInstance3D
	var calcio: Vector3 = Vector3(0.0, 0.0, -1e9)
	for p: Vector3 in canne.mesh.get_faces():
		var q: Vector3 = canne.global_transform * p
		if q.z > calcio.z:
			calcio = q
	var f: PackedVector3Array = corpo.mesh.get_faces()
	var coperto: bool = false
	for i: int in range(0, f.size(), 3):
		var su: Variant = Geometry3D.ray_intersects_triangle(calcio, Vector3.UP, corpo.global_transform * f[i], corpo.global_transform * f[i + 1], corpo.global_transform * f[i + 2])
		if su == null:
			su = Geometry3D.ray_intersects_triangle(calcio, Vector3.UP, corpo.global_transform * f[i], corpo.global_transform * f[i + 2], corpo.global_transform * f[i + 1])
		coperto = coperto or su != null
	verifica(coperto, "PBY: il calcio della mitragliatrice di prua sporge sopra il muso, a %s" % calcio)
	v.queue_free()


## chi ha una mitragliera di coda che gira ci si può mettere: al Ki-21 il posto mancava (29/12)
func prova_dove_c_e_la_coda_c_e_il_posto() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		var s: SchedaMezzo = SchedaMezzo.di(StringName(id))
		for nome: Variant in s.grezza.get("torrette_mobili", []) if s != null else []:
			if String(nome).begins_with("TAIL"):
				verifica(DatiAerei.di(StringName(id)).get("postazioni", []).any(func(p: Dictionary) -> bool: return p.get("torretta", "") == nome),
					"%s: «%s» gira ma chi gioca non ci si può mettere" % [id, nome])


## i mitraglieri che sparano da soli dicono dove stanno puntando
func prova_chi_spara_da_solo_dice_dove() -> void:
	var a: Aereo = _aereo("b25", &"")
	a.id = 1
	a.squadra = Mezzo.USA
	var z: Aereo = _aereo("a6m", &"")
	z.id = 2
	z.squadra = Mezzo.GIAPPONE
	var armamento: Armi.Armamento = (a.danni as Danni).armamento
	var t: Armi.Torretta = armamento.torrette[0]
	z.pos = a.pos + a.assetto * t.asse * 200.0
	var bal: Balistica = Balistica.new(_armi)
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(7)
	var aerei: Array[Aereo] = [a, z]
	for i: int in 200:
		_armi.difesa(a, aerei, bal, eventi, Partita.DT, caso)
	verifica(t.verso != Vector3.ZERO and t.verso.angle_to((z.pos - a.pos).normalized()) < 0.2, "la torretta non dice che sta puntando il nemico")
	z.vivo = false
	for i: int in 200:
		_armi.difesa(a, aerei, bal, eventi, Partita.DT, caso)
	uguale(t.verso, Vector3.ZERO, "senza nemici le canne tornano a riposo")


## la torretta inferiore di poppa del B-29: mirando avanti a filo si vedeva la pancia e le canne erano fuori schermo. Per ogni mira che il
## posto concede il centro è libero, l'occhio sta sotto la torretta e le canne sono sullo schermo (non in salita di prua: c'è l'aereo)
func prova_pancia_del_b29_mira_libera() -> void:
	var a: Aereo = _aereo("b29", &"")
	a.assetto = Quaternion.IDENTITY
	var v: VistaAereo = _vista(a)
	var canne: MeshInstance3D = v.find_child("Canne_4", true, false) as MeshInstance3D
	var mezzo_alto: float = tan(deg_to_rad(Regia.FOV_TORRETTA) * 0.5)
	var coperte: PackedStringArray = []
	var sopra: PackedStringArray = []
	var senza: PackedStringArray = []
	for t: Armi.Torretta in (a.danni as Danni).armamento.torrette:
		if t.nome != "LOWER AFT TURRET":
			continue
		for alzo: float in [5.7, 3.0, 0.0, -3.0, -5.0, -8.0, -15.0, -30.0, -45.0, -60.0, -75.0, -88.0]:
			for lato: float in [0.0, 6.0, 15.0, 30.0, 45.0, 90.0, 135.0, 180.0, -20.0, -90.0]:      # 0 = di prua
				var dove: Vector3 = Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(alzo)).rotated(Vector3.UP, deg_to_rad(lato))
				t.verso = dove
				_ferma(v)
				var occhio: Vector3 = v.global_transform.affine_inverse() * v.occhio_alle_canne(t.nome, dove)
				var campo: CampoVisivo = CampoVisivo.new(v, false)        # ogni volta: le canne si sono girate
				var mira: String = "%d/%d" % [int(alzo), int(lato)]
				if not campo.nel_vuoto(occhio, dove, 40.0):
					coperte.append(mira)
				var qui: Transform3D = v.global_transform.affine_inverse() * canne.global_transform
				if occhio.y > qui.origin.y - 0.1:
					sopra.append(mira)
				if alzo > 4.0 and absf(lato) < 40.0:
					continue
				var camera: Transform3D = Transform3D(Basis.looking_at(dove, Vector3.UP), occhio).affine_inverse()
				var viste: bool = false
				for p: Vector3 in canne.mesh.get_faces():
					var q: Vector3 = qui * p
					var l: Vector3 = camera * q
					if l.z < -0.05 and absf(l.x / l.z) < mezzo_alto * CampoVisivo.FORMATO and absf(l.y / l.z) < mezzo_alto \
							and campo.distanza(occhio, occhio.direction_to(q), occhio.distance_to(q) - 0.03) == INF:
						viste = true
						break
				if not viste:
					senza.append(mira)
	verifica(coperte.is_empty(), "B-29, torretta inferiore di poppa: mira coperta a alzo/lato %s" % ", ".join(coperte))
	verifica(sopra.is_empty(), "B-29, torretta inferiore di poppa: l'occhio sale nella torretta a %s" % ", ".join(sopra))
	verifica(senza.is_empty(), "B-29, torretta inferiore di poppa: canne fuori vista a %s" % ", ".join(senza))
	v.queue_free()
