extends Prova
## 23/12, Davide: «le visuali interne della carlinga ad ora molto grezze». La cabina si veste solo quando ci si siede, con copie dei
## materiali; uscendo tornano quelli di tutti. Le foto per giudicarla: foto_visuali.gd --solo=cabina,cabina-giu

const CARTELLA: String = "res://mezzi/aerei/"


func prova_cabina_accesa_e_spenta() -> void:
	for id: String in DirAccess.get_directories_at(CARTELLA):
		if not SchedaMezzo.di(StringName(id)).punti.has(&"occhi"):
			continue
		var v: VistaAereo = _monta(id)
		var prima: Array[Material] = _materiali(v)
		v.abitacolo(true)
		var pareti: int = 0
		var vetri: int = 0
		for m: ShaderMaterial in _materiali(v):
			if m == null:
				continue
			if _accesa(m) > 0.5:
				pareti += 1
				verifica(is_equal_approx(_accesa(m), Abitacolo.GRANDE if Abitacolo.LARGHE.has(id) else 1.0), "%s: la cabina ha la misura sbagliata" % id)
			if m.get_shader_parameter(&"dentro") == 1.0:
				vetri += 1
		verifica(pareti > 0, "%s: seduti dentro la cabina resta grezza" % id)
		verifica(vetri > 0, "%s: seduti dentro il tettuccio non si vede" % id)
		v.abitacolo(false)
		verifica(_materiali(v) == prima, "%s: uscendo dalla cabina i materiali non tornano quelli di prima" % id)
		v.free()


## colpiti mentre si è seduti dentro, la pelle nuova si veste anche lei; fuori dalla cabina nessuno resta dipinto
func prova_colpito_la_cabina_resta() -> void:
	var v: VistaAereo = _monta("a6m")
	var a: Aereo = v.mezzo as Aereo
	v.abitacolo(true)
	var strumenti: Abitacolo = v.get(&"_abitacolo")
	var cambiate: int = 0
	var ferite: Array[ShaderMaterial] = []
	for n: Node in v.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		for i: int in m.get_surface_override_material_count():
			var suo: ShaderMaterial = m.get_surface_override_material(i) as ShaderMaterial
			if suo == null or suo.shader != Vestito.VERNICE or _accesa(suo) < 0.5:
				continue
			var ferita: ShaderMaterial = ShaderMaterial.new()      # come fanno i danni: un materiale nuovo al posto suo
			ferita.shader = DanniVisibili.FERITA
			Rottami.copia_vernice(suo, ferita)
			uguale(ferita.get_shader_parameter(&"strumenti"), suo.get_shader_parameter(&"strumenti"), "le lancette passano alla pelle ferita")
			m.set_surface_override_material(i, ferita)
			ferite.append(ferita)
			cambiate += 1
	verifica(cambiate > 0, "non c'era niente da colpire")
	strumenti.aggiorna(a, Abitacolo.OGNI + 0.01)
	var accese: int = 0
	for m: ShaderMaterial in _materiali(v):
		if m != null and m.shader == DanniVisibili.FERITA:
			accese += int(_accesa(m) > 0.5)
	uguale(accese, cambiate, "la pelle ferita ha la cabina")
	v.abitacolo(false)
	var rimaste: int = 0
	for m: ShaderMaterial in _materiali(v):
		if m != null:
			rimaste += int(_accesa(m) > 0.5)
	uguale(rimaste, 0, "uscendo nessun pezzo resta dipinto")
	v.free()


## dal posto di tiro le canne sono di ferro e attorno al mitragliere la cabina si veste; cambiando posto si rifà, uscendo torna tutto
func prova_dal_posto_le_canne_sono_di_ferro() -> void:
	var v: VistaAereo = _monta("tbf")
	var prima: Array[Material] = _materiali(v)
	for posto: Vector3 in [Vector3(0.0, 1.75, 2.6), Vector3(0.0, -0.35, 4.6)]:
		v.abitacolo(true, posto)
		var canne: int = 0
		for n: MeshInstance3D in v.find_children("Canne_*", "MeshInstance3D", true, false):
			for i: int in n.get_surface_override_material_count():
				var m: ShaderMaterial = n.get_surface_override_material(i) as ShaderMaterial
				var x: Variant = m.get_shader_parameter(&"canna") if m != null else null
				canne += int(x is Vector4 and (x as Vector4).w > 0.5 and (x as Vector4).y > 0.05)
		verifica(canne >= 2, "tbf al posto %s: le canne non sono di ferro (%d)" % [posto, canne])
	v.abitacolo(false)
	verifica(_materiali(v) == prima, "tbf: lasciato il posto i materiali non tornano quelli di prima")
	v.free()


## il disegno serve solo in volo: non pesa su chi apre il gioco
func prova_disegno_nel_pacchetto_del_volo() -> void:
	verifica(ResourceLoader.exists(Abitacolo.DISEGNO), "manca il disegno della cabina")
	uguale(Taglio.di(Abitacolo.DISEGNO), Taglio.VOLO, "il disegno della cabina viaggia col volo")


## gli strumenti segnano quello che fa l'aereo
func prova_strumenti_veri() -> void:
	var a: Aereo = Aereo.new()
	a.tipo = &"a6m"
	a.pos = Vector3(0.0, 1200.0, 0.0)
	a.vel = Vector3(100.0, 5.0, 0.0)
	a.assetto = Quaternion(Vector3.UP, -PI / 2.0)                # muso a est
	a.comandi.manetta = 0.7
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	var strumenti: Abitacolo = Abitacolo.new(v)
	var x: Dictionary[StringName, Vector4] = strumenti.valori(a, 0.1)
	verifica(absf(x[&"volo_a"].x - a.vel.length() * Abitacolo.NODI) < 0.5, "anemometro: %.0f" % x[&"volo_a"].x)
	verifica(is_equal_approx(x[&"volo_a"].y, 1200.0), "altimetro: %.0f" % x[&"volo_a"].y)
	verifica(absf(x[&"volo_a"].z - PI / 2.0) < 0.01, "bussola a est: %.2f" % x[&"volo_a"].z)
	verifica(is_equal_approx(x[&"volo_a"].w, 5.0), "variometro: %.1f" % x[&"volo_a"].w)
	verifica(is_equal_approx(x[&"volo_b"].y, 0.7), "manetta: %.2f" % x[&"volo_b"].y)
	v.free()


## 0 = spenta, se no quanto è grande la cabina accesa
## dove ci sono sedile e mobili veri (InterniAereo) quelli vecchi del modello e quelli dipinti spariscono, cloche e manetta seguono le mani,
## e chi si siede dentro trova la forma piena
func prova_interni_veri() -> void:
	for id: String in ["p40", "f4f", "sbd", "a6m", "g3m"]:
		var suo: VistaAereo = _monta(id)
		var dentro: InterniAereo = suo.find_child("Interni", false, false) as InterniAereo
		verifica(dentro != null, "%s ha perso sedile e interni" % id)
		if dentro != null:
			var tela: ShaderMaterial = (dentro.find_child("Sedile", true, false) as MeshInstance3D).get_surface_override_material(0) as ShaderMaterial
			for quale: StringName in [&"colore", &"orm", &"normali"]:
				verifica(tela.get_shader_parameter(quale) is Texture2D, "%s: agli interni manca l'immagine «%s»" % [id, quale])
			# gli occhi stanno un busto sopra il cuscino: nel G3M erano 20 cm più giù e il pilota affondava nel pavimento
			var cuscino: float = (dentro.find_child("Sedile", true, false) as MeshInstance3D).mesh.get_aabb().position.y
			verifica(suo.punto(&"occhi").y - cuscino > 0.72, "%s: gli occhi sono solo %.2f m sopra i piedi del sedile" % [id, suo.punto(&"occhi").y - cuscino])
		suo.free()
	var v: VistaAereo = _monta("p51")
	var interni: InterniAereo = v.find_child("Interni", false, false) as InterniAereo
	verifica(interni != null, "il P-51D ha perso sedile e interni")
	if interni == null:
		return
	var sedile: MeshInstance3D = interni.find_child("Sedile", true, false) as MeshInstance3D
	var leggero: int = sedile.mesh.get_faces().size()
	uguale((sedile.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter(&"interni"), 1.0, "il sedile ha la sua vernice")
	var corpo: MeshInstance3D = v.find_child("Corpo", true, false) as MeshInstance3D
	uguale((corpo.get_surface_override_material(0) as ShaderMaterial).get_shader_parameter(&"interni"), 2.0, "sull'aereo non si dipingono altri mobili")
	var vecchi: int = 0
	var sta: AABB = AABB(Vector3(-0.2, 0.0, 0.64), Vector3(0.4, 0.5, 0.4))
	for p: Vector3 in corpo.mesh.get_faces():
		vecchi += int(sta.has_point(p))
	uguale(vecchi, 0, "nel posto del sedile c'è ancora quello vecchio")
	v.abitacolo(true)
	verifica(sedile.mesh.get_faces().size() > leggero, "chi si siede dentro vede ancora la forma leggera")
	var cloche: Node3D = interni.find_child("Cloche", true, false) as Node3D
	interni.segui(Vector3(0.05, 0.0, 0.0))
	verifica((cloche.basis * Vector3.UP).x > 0.1, "la cloche non segue la mano verso destra")
	interni.segui(Vector3(0.0, 0.05, 0.0))
	verifica((cloche.basis * Vector3.UP).z > 0.1, "la cloche non segue la mano tirando")
	v.free()


func _accesa(m: ShaderMaterial) -> float:
	var x: Variant = m.get_shader_parameter(&"abitacolo")
	return (x as Vector4).w if x is Vector4 else 0.0


func _materiali(v: VistaAereo) -> Array[Material]:
	var tutti: Array[Material] = []
	for n: Node in v.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		for i: int in m.get_surface_override_material_count():
			tutti.append(m.get_surface_override_material(i))
	return tutti


func _monta(id: String) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.tipo = StringName(id)
	a.giri = 0.8
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/mobile.tres") as ProfiloGrafico)
	return v


## visto nel browser il 24/12: una variabile con lo stesso nome di un valore «instance» o «global» in Godot passa le prove, ma nello
## shader per WebGL il motore ci mette il valore al posto del nome e la pelle ferita non compila più (era «riga»)
func prova_nessuna_variabile_copre_un_valore_del_motore() -> void:
	var dichiara: RegEx = RegEx.create_from_string("(?m)^(?:instance|global)\\s+uniform\\s+\\w+\\s+(\\w+)")
	var quanti: int = 0
	for percorso: String in _shader("res://"):
		var testo: String = _con_i_pezzi(percorso, {})
		for m: RegExMatch in dichiara.search_all(testo):
			var nome: String = m.get_string(1)
			var locale: RegEx = RegEx.create_from_string("(?m)^(?![^\\n]*uniform)[^\\n/]*\\b(?:float|int|uint|bool|[iub]?vec[234]|mat[234])\\s+%s\\b" % nome)
			var trovata: RegExMatch = locale.search(testo)
			quanti += 1
			verifica(trovata == null, "%s: «%s» è anche una variabile (%s)" % [percorso, nome, trovata.get_string().strip_edges() if trovata != null else ""])
	verifica(quanti > 20, "gli shader da guardare non ci sono più")


func _shader(cartella: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for f: String in DirAccess.get_files_at(cartella):
		if f.get_extension() == "gdshader":
			out.append(cartella.path_join(f))
	for d: String in DirAccess.get_directories_at(cartella):
		if not d.begins_with("."):
			out.append_array(_shader(cartella.path_join(d)))
	return out


func _con_i_pezzi(percorso: String, visti: Dictionary) -> String:
	if visti.has(percorso):
		return ""
	visti[percorso] = true
	var testo: String = FileAccess.get_file_as_string(percorso)
	for m: RegExMatch in RegEx.create_from_string("#include\\s+\"([^\"]+)\"").search_all(testo):
		var pezzo: String = m.get_string(1)
		testo += "\n" + _con_i_pezzi(pezzo if pezzo.begins_with("res://") else percorso.get_base_dir().path_join(pezzo), visti)
	return testo


## viti e chiodi della cabina li disegna una funzione sola, sul piano della faccia: con due assi fissi erano ovali grandi come bottoni
func prova_chiodi_della_cabina_piccoli() -> void:
	var t: String = FileAccess.get_file_as_string("res://mezzi/materiali/abitacolo.gdshaderinc")
	verifica(not RegEx.create_from_string("fract\\(p(\\.\\w+)? \\* [0-9.]+\\)").search(t), "un disegno a quadretti fissi nella cabina: si usa ab_viti")
	var usi: Array[RegExMatch] = RegEx.create_from_string("ab_viti\\(p, n, [0-9.]+, [0-9.]+, ([0-9.]+), punto\\)").search_all(t)
	verifica(usi.size() >= 4, "ab_viti non si usa più (%d volte)" % usi.size())
	for u: RegExMatch in usi:
		verifica(float(u.get_string(1)) <= 0.0035, "chiodi della cabina larghi %s m di raggio" % u.get_string(1))
