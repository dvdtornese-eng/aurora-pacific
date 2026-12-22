extends Prova
## Le ombre degli aerei dove il sole non fa ombre (il browser): dove cadono su mare, terra e ponte, quando spariscono, che
## negli altri renderer non nasce niente e che ogni modello di aereo ha la sua sagoma cotta.
## A occhio si guardano con il gioco vero in --rendering-method gl_compatibility, volando basso.

var _viste: Dictionary[int, VistaMezzo] = {}
var _partita: Battaglia
var _ombre: OmbreAerei
var _prossimo: int = 1


func _prepara() -> void:
	_viste.clear()
	_prossimo = 1
	_partita = Battaglia.new()
	_ombre = OmbreAerei.new()
	radice.add_child(_ombre)
	Mondo.imposta(8.5, 0.0, 0.0, 90.0)          # mattino, sole a est: un sole di lato


func _ripristina() -> void:
	Mondo.tempo = 0.0
	Mondo.imposta(11.0, 0.0)
	SchedaMezzo.ripieghi = {}


func _aereo(pos: Vector3, tipo: StringName = &"f6f", giro: Basis = Basis.IDENTITY) -> VistaAereo:
	var a := Aereo.new()
	a.id = _prossimo
	_prossimo += 1
	a.tipo = tipo
	a.pos = pos
	a.assetto = giro.get_rotation_quaternion()
	var v := VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/web.tres") as ProfiloGrafico)
	v.transform = Transform3D(giro, pos)
	_viste[a.id] = v
	return v


## una portaerei senza il modello in scena: all'ombra bastano dov'è disegnata e la sua scheda
func _portaerei(tipo: StringName, pos: Vector3) -> Nave:
	var n := Nave.new()
	n.id = 100 + _prossimo
	_prossimo += 1
	n.tipo = tipo
	n.classe = &"portaerei"
	n.pos = pos
	_partita.navi.append(n)
	var v := VistaNave.new()
	radice.add_child(v)
	v.mezzo = n
	v.scheda = SchedaMezzo.di(tipo, &"nave")
	v.transform = Transform3D(Basis(n.assetto), pos)
	_viste[n.id] = v
	return n


func _aggiorna(occhio: Vector3) -> int:
	_ombre.aggiorna(_viste, _partita, occhio)
	return _ombre.quante()


## dove sta il cartoncino, in coordinate vere
func _dove(i: int = 0) -> Vector3:
	return _ombre.posa_di(i).origin + Mondo.origine


func _centro(v: VistaAereo) -> Vector3:
	var scheda: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OmbreAerei.SCHEDA))
	var c: Array = scheda["aerei"][String(v.scheda.id)]["centro"]
	return v.position + v.basis * Vector3(c[0], c[1], c[2])


func prova_nessun_nodo_negli_altri_renderer() -> void:
	var cielo := (load("res://cielo/cielo.tscn") as PackedScene).instantiate() as Cielo
	radice.add_child(cielo)
	var quante := func() -> int: return cielo.get_children().filter(func(n: Node) -> bool: return n is OmbreAerei).size()
	for metodo: String in ["forward_plus", "mobile"]:
		cielo.prepara_ombre_aerei(metodo)
		uguale(quante.call(), 0, "%s: il sole fa ombra, niente cartoncini" % metodo)
	cielo.prepara_ombre_aerei("gl_compatibility")
	cielo.prepara_ombre_aerei("gl_compatibility")
	uguale(quante.call(), 1, "nel browser un nodo solo: un ordine di disegno per tutti gli aerei")
	_ripristina()


func prova_ogni_aereo_ha_la_sua_sagoma_cotta() -> void:
	var scheda: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OmbreAerei.SCHEDA))
	var foto: Image = (load(OmbreAerei.SAGOME) as Texture2D).get_image()
	foto.decompress()
	var punti: int = scheda["punti"]
	uguale(foto.get_size(), Vector2i(int(scheda["colonne"]), int(scheda["righe"])) * punti, "l'immagine è grande quanto i riquadri")
	var usati: Dictionary = {}
	for tipo: String in DirAccess.get_directories_at("res://mezzi/aerei/"):
		verifica(scheda["aerei"].has(tipo), "%s: manca la sagoma, si rilancia cielo/cuoci/ombre_aerei.gd" % tipo)
		if not scheda["aerei"].has(tipo):
			continue
		var a: Dictionary = scheda["aerei"][tipo]
		var cella: int = a["cella"]
		verifica(not usati.has(cella), "%s: un riquadro tutto suo" % tipo)
		usati[cella] = true
		var misure: Vector3 = SchedaMezzo.di(StringName(tipo)).misure
		verifica(a["lato"] > maxf(misure.x, misure.z), "%s: il riquadro (%.1f m) tiene tutto l'aereo" % [tipo, a["lato"]])
		var angolo := Vector2i(cella % int(scheda["colonne"]), cella / int(scheda["colonne"])) * punti
		var coperti: int = 0
		var sul_bordo: int = 0
		for y: int in range(0, punti, 2):
			for x: int in range(0, punti, 2):
				if foto.get_pixel(angolo.x + x, angolo.y + y).r > 0.5:
					coperti += 1
					if mini(x, y) < punti / 10 or maxi(x, y) > punti - punti / 10:
						sul_bordo += 1
		var parte: float = coperti * 4.0 / (punti * punti)
		verifica(parte > 0.05 and parte < 0.5, "%s: la sagoma copre il %.0f%% del riquadro" % [tipo, parte * 100.0])
		uguale(sul_bordo, 0, "%s: attorno resta il vuoto per la penombra, niente bordo di quadrato" % tipo)


func prova_sul_mare_cade_dalla_parte_opposta_al_sole() -> void:
	_prepara()
	var v: VistaAereo = _aereo(Vector3(5000.0, 60.0, -7000.0))
	uguale(_aggiorna(v.position), 1, "un aereo basso ha la sua ombra")
	var sole: Vector3 = Mondo.direzione_sole()
	var c: Vector3 = _centro(v)
	var atteso: Vector3 = c - sole * (c.y / sole.y)
	verifica(_dove().distance_to(atteso) < 0.05, "sta dove il raggio del sole tocca l'acqua: %s invece di %s" % [_dove(), atteso])
	verifica(_dove().x < c.x - 20.0 and absf(_dove().y) < 0.01, "con il sole a est l'ombra è a ovest, sul mare")
	var posa: Transform3D = _ombre.posa_di(0)
	verifica(absf(posa.basis.x.y) < 0.001 and absf(posa.basis.z.y) < 0.001, "il cartoncino è piatto sull'acqua")
	# un'ala inclinata accorcia la sagoma: a mezzogiorno il sole è alto e conta quasi solo l'inclinazione
	Mondo.imposta(12.0, 0.0, 0.0, 180.0)
	_aggiorna(v.position)
	var larga: float = _ombre.posa_di(0).basis.x.length()
	v.transform.basis = Basis(Vector3.BACK, deg_to_rad(-60.0))
	_aggiorna(v.position)
	var stretta: float = _ombre.posa_di(0).basis.x.length()
	verifica(stretta < larga * 0.75, "a 60 gradi di bancata la sagoma si stringe: %.1f m invece di %.1f" % [stretta, larga])
	_ripristina()


func prova_sulla_terra_si_appoggia_al_pendio() -> void:
	_prepara()
	var suolo := func(x: float, _z: float) -> float: return 80.0 + (x - 2000.0) * 0.2 if x < 2300.0 else -5.0
	_ombre.quota_suolo = suolo
	var v: VistaAereo = _aereo(Vector3(2100.0, 150.0, 300.0))
	uguale(_aggiorna(v.position), 1, "l'ombra c'è")
	var d: Vector3 = _dove()
	verifica(absf(d.y - float(suolo.call(d.x, d.z))) < 0.3, "tocca il terreno: %.1f m, il suolo lì è a %.1f" % [d.y, suolo.call(d.x, d.z)])
	var sole: Vector3 = Mondo.direzione_sole()
	var c: Vector3 = _centro(v)
	verifica((c - d).normalized().dot(sole) > 0.999, "aereo, ombra e sole sono in fila")
	var normale: Vector3 = _ombre.posa_di(0).basis.y
	verifica(normale.distance_to(Vector3(-0.2, 1.0, 0.0).normalized()) < 0.01, "coricata sul pendio: normale %s" % normale)
	verifica(absf(_ombre.posa_di(0).basis.x.dot(normale)) < 0.01 and absf(_ombre.posa_di(0).basis.z.dot(normale)) < 0.01,
			"il cartoncino sta nel piano del pendio")
	_ripristina()


func prova_sul_ponte_vince_il_ponte() -> void:
	_prepara()
	Mondo.imposta(12.0, 0.0, 0.0, 180.0)
	for tipo: StringName in [&"akagi", &"yorktown", &"hiryu"]:
		var quota: float = SchedaMezzo.di(tipo, &"nave").grezza["ponte"]["quota"]
		var n: Nave = _portaerei(tipo, Vector3(1000.0 * _prossimo, 0.0, 500.0))
		var v: VistaAereo = _aereo(n.pos + Vector3(0.0, quota + 8.0, 20.0))
		uguale(_aggiorna(v.position), 1, "%s: l'ombra c'è" % tipo)
		vicino(_dove().y, quota, 0.05, "%s: cade sul ponte che si vede, non sul mare" % tipo)
		verifica(_ombre.dati_di(0).w < 0.2, "%s: sul ponte passa appena sopra, per non coprire le ruote" % tipo)
		v.transform.origin = n.pos + Vector3(40.0, quota + 8.0, 20.0)
		_aggiorna(v.position)
		vicino(_dove().y, 0.0, 0.05, "%s: fuori dalla pianta del ponte cade in mare" % tipo)
		_viste.erase(v.mezzo.id)
	# con il sole di lato l'aereo è fuori dal ponte ma il suo raggio ci finisce sopra
	Mondo.imposta(8.5, 0.0, 0.0, 90.0)
	var nave: Nave = _portaerei(&"yorktown", Vector3(-3000.0, 0.0, 0.0))
	var quota_y: float = 17.18
	var sole: Vector3 = Mondo.direzione_sole()
	var accanto: VistaAereo = _aereo(nave.pos + Vector3(0.0, quota_y, 0.0) + sole * 30.0)
	_aggiorna(accanto.position)
	verifica(accanto.position.x > nave.pos.x + 14.0, "l'aereo è di lato, fuori dal ponte")
	vicino(_dove().y, quota_y, 0.05, "e l'ombra è sul ponte")
	_ripristina()


func prova_sfuma_con_la_quota_la_distanza_e_il_sole_basso() -> void:
	_prepara()
	var v: VistaAereo = _aereo(Vector3(0.0, 40.0, 0.0))
	var forza := func(quota: float, lontano: float) -> float:
		v.transform.origin = Vector3(0.0, quota, 0.0)
		return _ombre.dati_di(0).y if _aggiorna(Vector3(lontano, quota, 0.0)) == 1 else 0.0
	var bassa: float = forza.call(20.0, 30.0)
	verifica(bassa > 0.3, "bassa e vicina si vede bene (%.2f)" % bassa)
	var sfumo_basso: float = _ombre.dati_di(0).z
	var alta: float = forza.call(200.0, 30.0)
	verifica(alta > 0.0 and alta < bassa * 0.6, "a 200 m è quasi sparita (%.2f)" % alta)
	verifica(_ombre.dati_di(0).z > sfumo_basso, "salendo il bordo si fa più morbido")
	uguale(forza.call(270.0, 30.0), 0.0, "sopra i 250 m non c'è")
	var lontana: float = forza.call(20.0, 2200.0)
	verifica(lontana > 0.0 and lontana < bassa, "da 2,2 km sbiadisce (%.2f)" % lontana)
	uguale(forza.call(20.0, 2700.0), 0.0, "oltre 2,5 km non c'è")
	Mondo.imposta(5.8, 0.0, 0.0, 90.0)          # sole a 6 gradi
	uguale(forza.call(20.0, 30.0), 0.0, "con il sole sotto gli 8 gradi non c'è")
	Mondo.imposta(8.5, 0.0, 0.0, 90.0)
	var sereno: float = forza.call(20.0, 30.0)
	Mondo.imposta(8.5, 2.0, 0.0, 90.0)
	var coperto: float = forza.call(20.0, 30.0)
	verifica(coperto < sereno * 0.6, "col tempo coperto è più tenue (%.2f invece di %.2f)" % [coperto, sereno])
	Mondo.imposta(23.0, 0.0, 0.0, 90.0)
	var luna: float = forza.call(20.0, 30.0)
	verifica(luna > 0.0 and luna < sereno * 0.4, "di notte la luna ne fa una tenue (%.2f)" % luna)
	_ripristina()


func prova_un_aereo_esploso_o_tolto_non_lascia_ombra() -> void:
	_prepara()
	var v: VistaAereo = _aereo(Vector3(0.0, 30.0, 0.0))
	var danni := Danni.new()
	(v.mezzo as Aereo).danni = danni
	uguale(_aggiorna(v.position), 1, "intero")
	v.mezzo.vivo = false
	danni.stato = Danni.Stato.CADUTA_FUMO
	uguale(_aggiorna(v.position), 1, "abbattuto ma ancora in aria: l'ombra c'è")
	danni.stato = Danni.Stato.ESPLOSO
	uguale(_aggiorna(v.position), 0, "esploso: niente")
	verifica(not _ombre.visible, "senza ombre non si disegna niente")
	danni.stato = Danni.Stato.SCHIANTATO
	uguale(_aggiorna(v.position), 0, "schiantato: niente")
	danni.stato = Danni.Stato.VOLA
	_viste.erase(v.mezzo.id)
	uguale(_aggiorna(v.position), 0, "tolto dalla partita: niente")
	_ripristina()


func prova_al_massimo_otto_e_sono_i_piu_vicini() -> void:
	_prepara()
	for i: int in 11:
		_aereo(Vector3(100.0 * (10 - i), 30.0, 0.0))          # il più lontano nasce per primo
	uguale(_aggiorna(Vector3(0.0, 30.0, 0.0)), OmbreAerei.MASSIMO, "non più di otto")
	for i: int in OmbreAerei.MASSIMO:
		verifica(_dove(i).x < 100.0 * OmbreAerei.MASSIMO, "fra le otto c'è solo chi è vicino (%.0f m)" % _dove(i).x)
	uguale(_ombre.multimesh.instance_count, OmbreAerei.MASSIMO, "un solo MultiMesh per tutti")
	_ripristina()


func prova_un_tipo_senza_modello_usa_la_sagoma_di_chi_lo_sostituisce() -> void:
	# il difetto visto nelle foto: in op3-m1 si vola sull'f4f, che si vede col modello dell'f6f, e restava senza ombra
	_prepara()
	SchedaMezzo.ripieghi = {"f4f": "f6f"}
	var v: VistaAereo = _aereo(Vector3(0.0, 30.0, 0.0), &"f4f")
	uguale(_aggiorna(v.position), 1, "l'ombra è quella del modello che si vede")
	_ripristina()


func prova_le_isole_montate_dopo_il_cielo_si_trovano() -> void:
	# il difetto visto nelle foto: la scena monta il cielo prima delle isole, e l'ombra finiva sul mare sotto la pista
	_prepara()
	var scena := ScenaVolo.new()
	_ombre.imposta_scena(scena)
	var camera := Camera3D.new()
	radice.add_child(camera)
	_ombre.fotogramma(camera)
	verifica(not _ombre.quota_suolo.is_valid(), "senza isole è tutto mare")
	var isole := Isole.new()          # fuori dall'albero: non legge nessuna mappa, risponde «fondo del mare»
	scena.pezzi[&"isole"] = isole
	_ombre.fotogramma(camera)
	verifica(_ombre.quota_suolo.is_valid() and _ombre.quota_suolo.get_object() == isole, "appena ci sono, le usa")
	isole.free()
	scena.free()
	_ripristina()
