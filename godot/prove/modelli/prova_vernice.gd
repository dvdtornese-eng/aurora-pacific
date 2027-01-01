extends Prova
## La vernice nel browser. Lì (renderer Compatibility) il sole con le ombre si somma al resto dopo la curva dello schermo: chi lascia fare
## a Godot esce slavato, quasi bianco. Aerei, navi, edifici, ferite e rottami passano da mezzi/materiali/browser.gdshaderinc.
## Il confronto dei colori fra i due renderer vuole una finestra: strumenti/modelli/tara_browser.sh.

const INCLUSO: String = "res://mezzi/materiali/browser.gdshaderinc"
const CieloMedio = preload("res://mezzi/materiali/cielo_medio.gd")


static func _shader(cartella: String) -> PackedStringArray:
	var tutti: PackedStringArray = []
	for f: String in DirAccess.get_files_at(cartella):
		if f.ends_with(".gdshader"):
			tutti.append(cartella.path_join(f))
	for d: String in DirAccess.get_directories_at(cartella):
		tutti.append_array(_shader(cartella.path_join(d)))
	return tutti


func prova_chi_prende_il_sole_lo_fa_anche_nel_browser() -> void:
	var visti: int = 0
	for f: String in _shader("res://mezzi") + _shader("res://effetti"):
		var testo: String = FileAccess.get_file_as_string(f)
		if not testo.contains("shader_type spatial"):
			continue
		var modi: PackedStringArray = []
		for riga: String in testo.split("\n"):
			if riga.begins_with("render_mode"):
				modi.append(riga)
		if modi.size() > 0 and modi[0].contains("unshaded"):
			continue
		visti += 1
		verifica(modi.size() == 2 and modi[0].contains("ambient_light_disabled") and modi[0].contains("fog_disabled"), "%s: prende la luce, nel browser va fatta con browser.gdshaderinc (render_mode … ambient_light_disabled, fog_disabled)" % f)
		for pezzo: String in [INCLUSO, "BROWSER_VERTICE(", "BROWSER_RIEMPI(", "BROWSER_SOLE"]:
			verifica(testo.contains(pezzo), "%s: manca %s" % [f, pezzo])
	verifica(visti >= 5, "vernice, elica, ferita, monco e rottami si vedono (%d)" % visti)


## Nell'hangar il cielo del mondo non c'è: l'aereo in mostra prende le luci e i riflessi della sala, cioè la strada degli altri renderer
func prova_nell_hangar_la_vernice_prende_la_luce_della_sala() -> void:
	for s: Shader in [Vestito.VERNICE, Vestito.ELICA] as Array[Shader]:
		var c: Shader = Vestito._al_chiuso(s)
		verifica(c != s and c == Vestito._al_chiuso(s), "%s: uno shader suo, fatto una volta sola" % s.resource_path)
		verifica(not c.code.contains("#ifdef NEL_BROWSER") and not c.code.contains("RENDERER_COMPATIBILITY"), "%s: nella sala niente ramo del browser" % s.resource_path)
		verifica(c.code.count("#if 0") == 1 + s.code.count("#ifdef NEL_BROWSER"), "%s: ogni ramo è spento" % s.resource_path)


## La luce d'ambiente rifatta nel browser è la gemella di quella di cielo.gd: qui si leggono le formule dello shader e si confrontano
## con i numeri veri del cielo, a ogni ora e con ogni tempo
func prova_la_luce_d_ambiente_e_quella_del_cielo() -> void:
	var testo: String = FileAccess.get_file_as_string(INCLUSO)
	var cielo: Node = (load("res://cielo/cielo.tscn") as PackedScene).instantiate()
	radice.add_child(cielo)
	cielo.call(&"imposta_profilo", load("res://profili/web.tres"))
	var ambiente: Environment = cielo.get(&"_ambiente")
	for ora: float in [6.6, 8.0, 10.5, 12.0, 17.6, 22.0]:
		for livello: float in [0.0, 1.0, 2.0, 3.0]:
			Mondo.tempo = 0.0
			Mondo.imposta(ora, livello)
			cielo.call(&"aggiorna")
			var alto: float = rad_to_deg(asin(clampf((cielo.call(&"sole_vero") as Vector3).y, -1.0, 1.0)))
			var dati: Array = [1.0 - smoothstep(8.0, 28.0, alto), Mondo.buio(), Mondo.tempesta(), Mondo.tempesta() * (1.0 - Mondo.buio())]
			var dove: String = "ore %.1f, tempo %.0f" % [ora, livello]
			vicino(_conta(testo, "float forza = ", dati), ambiente.ambient_light_energy, 0.03, "%s: forza" % dove)
			vicino(_conta(testo, "float quanto = ", dati), ambiente.ambient_light_sky_contribution, 0.01, "%s: quanto viene dal cielo" % dove)
			var fondo: Vector3 = _conta(testo, "vec3 fondo = ", dati)
			var vero: Color = ambiente.ambient_light_color.srgb_to_linear()
			verifica(fondo.distance_to(Vector3(vero.r, vero.g, vero.b)) < 0.03, "%s: colore del fondo %s, nel cielo %s" % [dove, fondo, vero])
	Mondo.imposta(11.0, 0.0)


## una riga dello shader calcolata qui
func _conta(testo: String, riga: String, dati: Array) -> Variant:
	var formula: String = testo.get_slice(riga, 1).get_slice(";", 0).replace(" + 0.9 * aria_fulmine().x", "").replace("mix(", "lerp(").replace("vec3(", "Vector3(")
	var e: Expression = Expression.new()
	uguale(e.parse(formula, ["basso", "buio", "tempesta", "coperto"]), OK, "la formula «%s» si legge" % formula)
	return e.execute(dati)


## 23/12 sera, Davide: «ho sbagliato a dirti del bagliore metallico sulle ali, non va bene, toglilo». Vernice naturale:
## niente lampi, strisce o lamiera a specchio, né in volo né in hangar. Resta il tetto che evita le ali bianche col sole basso
func prova_niente_bagliori_metallici_sugli_aerei() -> void:
	var testo: String = FileAccess.get_file_as_string(INCLUSO)
	for via: String in ["browser_lampi", "LUSTRO_", "asse * dot(h, asse)", "riflessa *= mix"]:
		verifica(not testo.contains(via), "nella vernice del browser è tornato il riflesso metallico (%s)" % via)
	verifica(not FileAccess.get_file_as_string(Vestito.VERNICE.resource_path).contains("SALA_RIFLESSI"), "in hangar è tornato il riflesso sulla lamiera")
	verifica(not DirAccess.dir_exists_absolute("res://mezzi/lampo") and not FileAccess.get_file_as_string("res://mezzi/viste/vista_aereo.gd").contains("LampoSole"), "è tornato il lampo in virata")
	verifica(testo.contains("TETTO_SOLE_VERNICE") and testo.contains("uniform float lustro"), "manca il tetto allo specchio del sole: le ali tornano bianche")
	verifica(FileAccess.get_file_as_string("res://effetti/rottami/rottami.gd").contains("&\"lustro\""), "un aereo colpito perde il tetto allo specchio del sole")
	for tipo: StringName in [&"p51", &"a6m", &"b29"]:
		var a: Aereo = Aereo.new()
		a.tipo = tipo
		var v: VistaAereo = VistaAereo.new()
		radice.add_child(v)
		v.prepara(a, load("res://profili/web.tres") as ProfiloGrafico)
		var quante: int = 0
		for n: Node in v.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n as MeshInstance3D
			for i: int in mi.get_surface_override_material_count():
				var m: ShaderMaterial = mi.get_surface_override_material(i) as ShaderMaterial
				if m != null and m.get_shader_parameter(&"lustro") != null:
					quante += 1
					uguale(float(m.get_shader_parameter(&"lustro")), 1.0, "%s: il tetto allo specchio del sole" % tipo)
		verifica(quante > 0, "%s: nessun materiale di aereo" % tipo)
		v.free()


## 23/12, «almeno 30 fotogrammi su iPhone»: zenit e orizzonte sono uguali per tutti i vertici. Li calcola il processore, una volta;
## a ogni vertice restano due letture del cielo (l'aria e il fianco) invece di cinque
func prova_il_cielo_uguale_per_tutti_non_si_rifa_a_ogni_vertice() -> void:
	var testo: String = FileAccess.get_file_as_string(INCLUSO)
	var vertice: String = testo.get_slice("#define BROWSER_VERTICE", 1).get_slice("#define BROWSER_RIEMPI", 0)
	verifica(vertice.contains("v_cielo_su = browser_zenit();") and vertice.contains("v_cielo_giu = browser_orizzonte();"), "a ogni vertice zenit e orizzonte si leggono già fatti")
	verifica(not vertice.contains("cielo_colore(") and not vertice.contains("browser_intorno("), "nel vertice è tornata una lettura del cielo uguale per tutti")
	# il gemello sul processore guarda nelle stesse direzioni e le mescola allo stesso modo
	for pezzo: String in ["vec3(-sole.z, 0.0, sole.x) + vec3(1e-5, 0.3, 0.0)", "vec3(sole.x, 0.0, sole.z) + vec3(1e-5, 0.3, 0.0)", "0.33)"]:
		verifica(testo.get_slice("vec3 browser_intorno()", 1).get_slice("}", 0).contains(pezzo), "browser_intorno() è cambiato (%s): va cambiato anche Cielo.cielo_medio()" % pezzo)

	var cielo: Cielo = (load("res://cielo/cielo.tscn") as PackedScene).instantiate() as Cielo
	radice.add_child(cielo)
	var dati: DatiCielo = DatiCielo.new()
	var visti: Array[Vector3] = []
	for mondo: Array in [[12.0, 0.0], [6.6, 0.0], [22.0, 0.0], [12.0, 3.0]]:
		Mondo.tempo = 0.0
		Mondo.imposta(mondo[0], mondo[1])
		var dove: String = "ore %.1f, tempo %.0f" % mondo
		var c: PackedVector3Array = cielo.cielo_medio()
		for i: int in 2:
			var p: Color = CieloMedio.immagine.get_pixel(i, 0)
			verifica(Vector3(p.r, p.g, p.b).distance_to(c[i]) < 0.002 + c[i].length() * 0.002, "%s: il puntino %d è %s, il cielo %s" % [dove, i, p, c[i]])
		for s: Shader in [Vestito.VERNICE, Vestito.ELICA] as Array[Shader]:
			verifica(s.get_default_texture_parameter(&"cielo_medio") != null, "%s: %s non riceve il cielo" % [dove, s.resource_path.get_file()])
		visti.append(c[0])
	verifica(visti[0].z > visti[0].x and visti[2].length() < visti[0].length() * 0.3 and visti[0].distance_to(visti[3]) > 0.02, "lo zenit segue ora e tempo: %s" % str(visti))
	# a mezzogiorno sereno lo zenit è la riga più alta della tabella, letta verso +x come fa lo shader
	Mondo.imposta(12.0, 0.0)
	var sole: Vector3 = Cielo.sole_vero()
	verifica(cielo.cielo_medio()[0].distance_to(dati.colore_cielo(sole.y, Vector2(sole.x, sole.z).normalized().x, 1.0)) < 0.002, "lo zenit non è quello della tabella")
	cielo.free()
	verifica(Vestito.VERNICE.get_default_texture_parameter(&"cielo_medio") == null, "senza cielo lo shader deve tornare a calcolare da sé")
	Mondo.imposta(11.0, 0.0)


## scena campione (30/12): da dietro l'aereo si perdeva nel mare. Il cielo si specchia largo sul taglio della vernice: non
## dipende dal sole (niente lampo stretto) e sulle navi è molto meno. Il 1/1 le ali blu viste da dietro avevano ancora la
## luminosità del mare accanto (119 contro 113 su 255): il velo sul dorso degli aerei è salito
func prova_il_bordo_prende_il_cielo_e_non_il_sole() -> void:
	var testo: String = FileAccess.get_file_as_string(INCLUSO)
	var velo: String = testo.get_slice("vec3 velo =", 1).get_slice("return", 0)
	verifica(velo.contains("cielo_su") and velo.contains("BORDO_CIELO") and velo.contains("lustro"), "il bordo prende il cielo")
	verifica(not velo.contains("sole") and not velo.contains("arriva"), "e non dipende dal sole")
	verifica(_costante(testo, "DORSO_CIELO") >= 0.08, "il dorso degli aerei si stacca dal mare")
	verifica(_costante(testo, "DORSO_NAVI") <= 0.02 and _costante(testo, "BORDO_NAVI") <= 0.13, "e i ponti delle navi non si lavano")


func _costante(testo: String, nome: String) -> float:
	return testo.get_slice("const float %s = " % nome, 1).get_slice(";", 0).to_float()
