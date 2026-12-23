extends Prova
## La vernice nel browser. Lì (renderer Compatibility) il sole con le ombre si somma al resto dopo la curva dello schermo: chi lascia fare
## a Godot esce slavato, quasi bianco. Aerei, navi, edifici, ferite e rottami passano da mezzi/materiali/browser.gdshaderinc.
## Il confronto dei colori fra i due renderer vuole una finestra: strumenti/modelli/tara_browser.sh.

const INCLUSO: String = "res://mezzi/materiali/browser.gdshaderinc"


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


## 22/12 e 23/12, Davide: «maggiore lucentezza degli aerei con dei piccoli segni di riflesso del sole sulle carlinghe»
func prova_gli_aerei_hanno_il_lampo_del_sole() -> void:
	var testo: String = FileAccess.get_file_as_string(INCLUSO)
	# visto da dietro il punto a specchio vero non cade sulla fusoliera: serve la striscia lungo l'asse, coi suoi lampi
	verifica(testo.contains("uniform float lustro") and testo.contains("h - asse * dot(h, asse)"), "nel browser manca il riflesso che scorre sulla carlinga")
	# 23/12: la parte larga sbiancava ali e coda. Schiarisce in proporzione e poco; il resto lo guarda controlla_insegne.tscn (serve lo schermo)
	var tetto: float = RegEx.create_from_string("TETTO_VELO = ([0-9.]+)").search(testo).get_string(1).to_float()
	verifica(tetto <= 0.2 and testo.contains("luce *= 1.0 + lampi.x * quanto"), "il velo largo deve restare leggero, sennò le insegne spariscono (%.2f)" % tetto)
	verifica(testo.contains("smoothstep(0.0, 0.25, nl)") and testo.contains("(1.0 - buio)"), "in ombra e di notte la carlinga non deve luccicare")
	verifica(FileAccess.get_file_as_string("res://mezzi/materiali/vetro.gdshader").contains("pow(verso_sole, 60.0)"), "sul vetro manca l'alone del sole")
	verifica(Vestito._al_chiuso(Vestito.VERNICE).code.contains("#if 1\n	SALA_RIFLESSI"), "in hangar il riflesso della sala non si accende")
	verifica(FileAccess.get_file_as_string("res://effetti/rottami/rottami.gd").contains("&\"lustro\""), "un aereo colpito o fatto a pezzi perde il lampo (e una nave lo prende)")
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
					uguale(float(m.get_shader_parameter(&"lustro")), 1.0, "%s: il lampo sulla lamiera" % tipo)
		verifica(quante > 0, "%s: nessun materiale con il lampo" % tipo)
		v.free()
