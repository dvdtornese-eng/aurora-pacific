extends AiutoMenu
## L'hangar vero con aerei di scatole: elenco, carrello, camera sempre dentro la sala, cambio senza doppioni.


func prova_catalogo_legge_solo_gli_aerei_buoni() -> void:
	var v: Dictionary = prima()
	var trovati: Array[StringName] = CatalogoHangar.aerei()
	uguale(trovati, [&"f4u", &"f6f", &"a6m"] as Array[StringName], "elenco e ordine (niente navi, non giocabili, schede rotte)")
	CatalogoHangar.cartella_aerei = BASE + "/cartella_che_non_ce/"
	uguale(CatalogoHangar.aerei().size(), 0, "cartella che non c'è: elenco vuoto e nessun errore")
	dopo(v)


## 22/12: il menu si apriva sul Corsair, che nel modello non ha le ruote: sdraiato sulla pancia, con le ali e l'elica nel pavimento
func prova_il_primo_aereo_sta_sulle_ruote() -> void:
	var trovati: Array[StringName] = CatalogoHangar.tutti()   # quelli veri del gioco
	var primo: SchedaMezzo = CatalogoHangar.scheda(trovati[0])
	var modello: Node = (load(primo.scena) as PackedScene).instantiate()
	var con_ruote: bool = modello.find_children("*", "AnimationPlayer", true, false).any(
		func(n: Node) -> bool: return (n as AnimationPlayer).has_animation(&"carrello"))
	modello.free()
	verifica(con_ruote, "%s apre il menu e il suo modello ha il carrello da abbassare" % primo.id)
	var senza: bool = false
	for id: StringName in trovati:
		var ruote: bool = CatalogoHangar.ha_ruote(CatalogoHangar.scheda(id))
		verifica(not (senza and ruote), "%s ha le ruote e viene prima di chi non le ha" % id)
		senza = senza or not ruote


func _hangar(vista: SubViewport) -> HangarScena:
	var h: HangarScena = (load("res://interfaccia/hangar/hangar.tscn") as PackedScene).instantiate() as HangarScena
	vista.add_child(h)
	h.imposta_profilo(load("res://profili/high.tres") as ProfiloGrafico)
	return h


func prova_la_scena_hangar_si_apre_sull_aereo() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = (load("res://interfaccia/hangar.tscn") as PackedScene).instantiate() as MenuPrincipale
	schermo("844x390").add_child(m)
	await fotogrammi(3)
	uguale(m.pagina, &"hangar", "si apre sulla scelta di aereo e vernice")
	verifica(m.vista.visible and not m.casa.visible and m.hangar.vicinanza == 1.0, "vista vicina, subito")
	verifica(not m.vista.campioni.is_empty(), "le vernici sono lì")
	m.indietro()
	uguale(m.pagina, &"casa", "indietro torna alla prima schermata")
	dopo(v)


func prova_sala_vuota() -> void:
	var v: Dictionary = prima()
	CatalogoHangar.cartella_aerei = BASE + "/cartella_che_non_ce/"
	var h: HangarScena = _hangar(schermo("844x390"))
	h.mostra(&"")
	h.cambia(1)
	h.avanza(0.5)
	verifica(h.vuoto() and h.id_aereo() == &"", "sala vuota")
	verifica(h._dentro(h.camera.position), "camera nella sala anche senza aerei")
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	m.apri_hangar()
	await fotogrammi(2)
	verifica(m.vista._vuoto.visible, "lo dice con un messaggio")
	verifica(not m.vista.successivo.visible and not m.vista.tasto_dati.visible and m.vista.campioni.is_empty(), "niente comandi senza aereo")
	m.vola()
	uguale((m.get_parent() as Padre).chiamate, [&"gioca"] as Array[StringName], "VOLA funziona anche a sala vuota")
	uguale(SceltaVolo.aereo, &"", "nessun aereo inventato")
	dopo(v)


func prova_carrello_giu_e_ruote_a_terra() -> void:
	var v: Dictionary = prima()
	var h: HangarScena = _hangar(schermo("844x390"))
	h.mostra(&"f4u")
	var a: AereoHangar = h.aereo
	uguale(a.id, &"f4u", "l'aereo chiesto")
	var ruota: Node3D = a.find_child("RuotaSx", true, false) as Node3D
	vicino(ruota.position.y, 0.35, 0.001, "carrello estratto")
	vicino(a.ingombro.position.y, 0.0, 0.03, "poggia sul pavimento")
	var elica: Node3D = a.find_child("Elica", true, false) as Node3D
	var coda: Node3D = a.find_child("Ruotino", true, false) as Node3D
	verifica(a.assetto > 0.05 and elica.global_position.y > 1.9 and coda.global_position.y < 0.3, "carrello a ruotino: muso alto, coda giù")
	# il muso (−z nel file) guarda verso il fondo della sala e la camera, di tre quarti: non si vede la coda
	verifica(elica.global_position.distance_to(h.camera.position) < coda.global_position.distance_to(h.camera.position), "la prima vista mostra il muso")
	for n: Node in a.find_children("*", "AnimationPlayer", true, false):
		verifica(not (n as AnimationPlayer).is_playing(), "niente animazioni in moto (eliche ferme)")
	uguale(a.livree.size(), 2, "le vernici dichiarate dalla scheda")
	h.mostra(&"a6m")
	uguale(h.aereo.livree.size(), 0, "senza vernici dichiarate non ce ne sono")
	dopo(v)


## i .glb non portano immagini: l'hangar deve vestirli come il volo, se no l'aereo è bianco e il modello da lontano resta acceso
func prova_l_aereo_dell_hangar_e_vestito() -> void:
	var radice: Node3D = Node3D.new()
	for quale: String in ["Vicino", "Lontano"]:
		var gruppo: Node3D = Node3D.new()
		gruppo.name = quale
		radice.add_child(gruppo)
		gruppo.owner = radice
		var m: MeshInstance3D = MeshInstance3D.new()
		var scatola: BoxMesh = BoxMesh.new()
		var vetro: StandardMaterial3D = StandardMaterial3D.new()
		vetro.resource_name = "vetro"   # l'unico materiale che non cerca immagini su disco
		scatola.material = vetro
		m.mesh = scatola
		gruppo.add_child(m)
		m.owner = radice
	var scena: PackedScene = PackedScene.new()
	scena.pack(radice)
	radice.free()
	var a: AereoHangar = AereoHangar.new()
	a.prepara(SchedaMezzo.da_dizionario({"id": "finto", "categoria": "aereo", "nome": "Finto", "misure": [1.0, 1.0, 1.0],
		"scena": "res://finto/finto.tscn", "lontano_da": 100.0}), scena, 0.0)
	var vicina: MeshInstance3D = a.find_child("Vicino", true, false).get_child(0) as MeshInstance3D
	var lontana: MeshInstance3D = a.find_child("Lontano", true, false).get_child(0) as MeshInstance3D
	verifica(vicina.get_surface_override_material(0) is ShaderMaterial, "ha il materiale del gioco")
	verifica(vicina.visible and not lontana.visible, "il modello da lontano non si disegna sopra quello vicino")
	a.free()


## nel browser il punto cambia tra in piedi e di lato: i riquadri della prima schermata devono rimpicciolirsi, non solo crescere
func prova_girando_il_telefono_la_prima_schermata_torna_in_misura() -> void:
	var v: Dictionary = prima()
	KitMenu.punto_finto = 3.0
	var vista: SubViewport = schermo("390x844")
	vista.size = Vector2i(1170, 2532)
	var m: MenuPrincipale = await menu_in(vista)
	await fotogrammi(2)
	KitMenu.punto_finto = 1.5
	vista.size = Vector2i(1266, 585)   # una disposizione sola, come nel browser: rifarla a mano nasconderebbe il difetto
	await fotogrammi(3)
	# come se il menu fosse nato già di lato
	var altra: SubViewport = schermo("390x844")
	altra.size = vista.size
	var nuovo: MenuPrincipale = await menu_in(altra)
	await fotogrammi(3)
	for coppia: Array in [[m.casa.tasti[&"hangar"], nuovo.casa.tasti[&"hangar"], "le voci"], [m.casa.tasto_vola, nuovo.casa.tasto_vola, "VOLA"],
			[m.casa._riga_volo, nuovo.casa._riga_volo, "il nome del volo"], [m.casa._sotto, nuovo.casa._sotto, "la riga sotto"]]:
		var girato: Rect2 = (coppia[0] as Control).get_global_rect()
		var atteso: Rect2 = (coppia[1] as Control).get_global_rect()
		vicino(girato.position.distance_to(atteso.position) + girato.size.distance_to(atteso.size), 0.0, 1.5, "%s come appena aperto: %s, atteso %s" % [coppia[2], girato, atteso])
	dopo(v)


## quante volte, girando ovunque, la camera esce dalla sala o entra nell'aereo
func _fuori(h: HangarScena) -> Array:
	var fuori: int = 0
	var dentro_aereo: int = 0
	var giri: int = 0
	for gradi: int in range(-180, 181, 10):
		for passo: int in 5:
			h.giro = deg_to_rad(gradi)
			h.beccheggio = lerpf(HangarScena.BECCHEGGIO_MIN, HangarScena.BECCHEGGIO_MAX, passo / 4.0)
			h.inquadra()
			giri += 1
			fuori += 0 if h._dentro(h.camera.position) else 1
			dentro_aereo += 1 if h.aereo.ingombro.grow(0.4).has_point(h.camera.position) else 0
	return [fuori, dentro_aereo, giri]


func prova_camera_mai_fuori_dalla_sala() -> void:
	var v: Dictionary = prima()
	for formato: String in FORMATI:
		var h: HangarScena = _hangar(schermo(formato))
		for id: StringName in h.elenco:
			h.mostra(id)
			h.vai_vicino(true, true)
			var r: Array = _fuori(h)
			uguale(r[0], 0, "%s %s: camera fuori dalla sala (%d pose)" % [formato, id, r[2]])
			uguale(r[1], 0, "%s %s: camera dentro l'aereo" % [formato, id])
			# la prima schermata, per tutto il suo dondolio
			h.vai_vicino(false, true)
			var fuori: int = 0
			for i: int in 80:
				h.avanza(0.5)
				fuori += 0 if h._dentro(h.camera.position) else 1
			uguale(fuori, 0, "%s %s: vista larga fuori dalla sala" % [formato, id])
		# anche con un riquadro minuscolo, che chiederebbe di andare lontanissimo
		h.imposta_riquadri(Rect2(0.4, 0.4, 0.12, 0.1), Rect2(0.4, 0.4, 0.12, 0.1), true)
		h.vai_vicino(true, true)
		uguale(_fuori(h)[0], 0, formato + ": riquadro minuscolo")
	# guasto voluto: un punto oltre la parete deve risultare fuori
	var ultimo: HangarScena = _hangar(schermo("844x390"))
	var l: Vector4 = ultimo.sala.limiti()
	verifica(not ultimo._dentro(Vector3(l.x + 0.5, 2.0, l.z)), "guasto voluto: oltre la parete")
	verifica(not ultimo._dentro(Vector3(0.0, l.w + 0.5, l.z)), "guasto voluto: oltre il tetto")
	verifica(not ultimo._dentro(Vector3(0.0, 0.1, l.z)), "guasto voluto: sotto il pavimento")
	dopo(v)


func prova_aereo_tutto_in_vista_dal_punto_di_partenza() -> void:
	var v: Dictionary = prima()
	for formato: String in FORMATI:
		var vista: SubViewport = schermo(formato)
		var m: MenuPrincipale = await menu_in(vista)
		for quale: String in ["casa", "hangar"]:
			if quale == "hangar":
				m.apri_hangar()
			await fotogrammi(2)
			m.hangar.vai_vicino(quale == "hangar", true)
			var fuori: int = 0
			var schermata: Rect2 = Rect2(Vector2.ZERO, Vector2(vista.size)).grow(2.0)
			for q: Vector3 in m.hangar.aereo.punti:
				fuori += 0 if schermata.has_point(m.hangar.camera.unproject_position(q)) else 1
			uguale(fuori, 0, "%s %s: punti dell'aereo fuori dallo schermo" % [formato, quale])
	dopo(v)


func _vivi() -> int:
	var n: int = 0
	for a: Node in radice.get_tree().get_nodes_in_group(&"aereo_hangar"):
		n += 0 if a.is_queued_for_deletion() else 1
	return n


func prova_cambio_rapido_senza_doppioni() -> void:
	var v: Dictionary = prima()
	var h: HangarScena = _hangar(schermo("844x390"))
	h.mostra(&"")
	# raffiche in avanti e indietro, con passi di tempo diversi: a metà uscita, a metà entrata, subito
	var passi: Array[float] = [0.0, 0.05, 0.2, 0.4, 0.01]
	for i: int in 41:
		h.cambia(1 if i % 7 < 5 else -1)
		var dt: float = passi[i % passi.size()]
		if dt > 0.0:
			h.avanza(dt)
		verifica(_vivi() == 1, "un solo aereo in scena (giro %d)" % i)
	for i: int in 40:
		h.avanza(0.1)
	uguale(h.fase, 0, "l'animazione finisce")
	uguale(h.id_aereo(), h.elenco[h.voluto], "vince l'ultima richiesta")
	vicino(h.aereo.position.length(), 0.0, 0.001, "l'aereo torna al centro")
	await fotogrammi(3)
	uguale(radice.get_tree().get_nodes_in_group(&"aereo_hangar").size(), 1, "nessun doppione rimasto")
	dopo(v)


## Mostrare un aereo la prima volta fermava tutto per 0,6-0,75 secondi. Qui il tempo si misura sul processore, senza scheda grafica;
## il tetto è largo perché le macchine delle prove sono lente e fanno altro: conta il migliore di cinque.
func prova_montare_un_aereo_non_ferma_il_gioco() -> void:
	var tempi: Dictionary[StringName, int] = {}
	for id: StringName in CatalogoHangar.aerei():
		var s: SchedaMezzo = CatalogoHangar.scheda(id)
		var scena: PackedScene = load(s.scena) as PackedScene
		var chiave: String = AereoHangar._chiave(s, HangarScena.MUSO)
		var meglio: float = INF
		var a: AereoHangar = null
		for i: int in 5:
			AereoHangar._pose.erase(chiave)
			if a != null:
				a.free()
			a = AereoHangar.new()
			radice.add_child(a)
			var t: int = Time.get_ticks_usec()
			a.prepara(s, scena, HangarScena.MUSO)
			meglio = minf(meglio, (Time.get_ticks_usec() - t) / 1000.0)
		verifica(meglio < 300.0, "%s si monta in %.0f ms (tetto 300)" % [id, meglio])
		tempi[id] = roundi(meglio)
		# gli estremi toccano davvero i bordi dell'ingombro
		var scatola: AABB = AABB(a.punti[0], Vector3.ZERO)
		for q: Vector3 in a.punti:
			scatola = scatola.expand(q)
		vicino(scatola.position.distance_to(a.ingombro.position) + scatola.end.distance_to(a.ingombro.end), 0.0, 0.02, "%s: i punti estremi arrivano ai bordi" % id)
		a.free()
	nota("millisecondi per montarli: %s" % str(tempi))


func prova_sui_telefoni_la_scena_si_ferma() -> void:
	var v: Dictionary = prima()
	var h: HangarScena = _hangar(schermo("390x844"))
	h.mostra(&"")
	for i: int in 120:
		h.avanza(0.1)
	verifica(h.in_moto(), "sul computer la scena resta viva")
	h.imposta_profilo(load("res://profili/mobile.tres") as ProfiloGrafico)
	var ritmo: int = Engine.max_fps
	for i: int in int((HangarScena.CALMA + 1.0) * 10.0):
		h.avanza(0.1)
	verifica(h.in_moto(), "sul telefono la scena resta viva anche se nessuno tocca")
	uguale(Engine.max_fps, 30, "ma dopo qualche secondo lavora la metà")
	for i: int in int(HangarScena.RIPOSO * 10.0):
		if h.in_moto():
			h.avanza(0.1)
	verifica(not h.in_moto(), "sul telefono, a menu fermo, smette di lavorare")
	h.orbita(0.2, 0.0)
	h.avanza(0.1)
	verifica(h.in_moto(), "un tocco la risveglia")
	uguale(Engine.max_fps, ritmo, "e torna al ritmo pieno")
	h.free()
	uguale(Engine.max_fps, ritmo, "andando in volo il ritmo resta quello pieno")
	dopo(v)


func prova_peso_della_scena() -> void:
	var v: Dictionary = prima()
	var h: HangarScena = _hangar(schermo("844x390"))
	h.mostra(&"")
	var triangoli: int = 0
	var superfici: int = 0
	for n: Node in h.sala.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (n as MeshInstance3D).mesh
		if m == null:
			continue
		for i: int in m.get_surface_count():
			var arrays: Array = m.surface_get_arrays(i)
			var indici: Variant = arrays[Mesh.ARRAY_INDEX]
			triangoli += ((indici as PackedInt32Array).size() if indici != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
			superfici += 1
	nota("sala: %d triangoli, %d superfici (senza aereo); in più al massimo ombra, fasci di luce e pulviscolo" % [triangoli, superfici])
	# in headless il motore non conta le chiamate: si contano maglie e superfici. Con gli aerei di prova, se ci sono
	CatalogoHangar.cartella_aerei = "res://uscite/aerei_prova/" if DirAccess.dir_exists_absolute("res://uscite/aerei_prova/") else BASE + "/aerei/"
	var con_aerei: HangarScena = _hangar(schermo("844x390"))
	for id: StringName in con_aerei.elenco:
		con_aerei.mostra(id)
		nota("con %s: %d triangoli, %d chiamate di disegno (circa)" % [id, triangoli + con_aerei.aereo.triangoli, superfici + con_aerei.aereo.superfici])
	verifica(triangoli < 80000, "la sala resta leggera (%d triangoli)" % triangoli)
	verifica(superfici < 40, "poche chiamate di disegno (%d superfici)" % superfici)
	dopo(v)


func _dito(v: Viewport, giu: bool, dove: Vector2) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = giu
	e.position = dove
	e.global_position = dove
	v.push_input(e)


func _trascina(v: Viewport, da: Vector2, di_quanto: Vector2) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.position = da + di_quanto
	e.global_position = e.position
	e.relative = di_quanto
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	v.push_input(e)


func prova_col_dito_si_gira_e_si_cambia() -> void:
	var v: Dictionary = prima()
	var vista: SubViewport = schermo("390x844")
	var m: MenuPrincipale = await menu_in(vista)
	m.apri_hangar()
	await fotogrammi(2)
	var centro: Vector2 = Vector2(195.0, 420.0)
	# strisciata secca: cambia aereo e la camera torna dov'era
	var giro: float = m.hangar.giro
	_dito(vista, true, centro)
	_trascina(vista, centro, Vector2(-120.0, 4.0))
	_dito(vista, false, centro + Vector2(-120.0, 4.0))
	uguale(m.hangar.voluto, 1, "strisciata a sinistra: l'aereo dopo")
	vicino(m.hangar.giro, giro, 0.001, "la strisciata non gira la camera")
	# trascinamento lento: gira e non cambia
	_dito(vista, true, centro)
	_trascina(vista, centro, Vector2(80.0, 0.0))
	await radice.get_tree().create_timer(0.4).timeout
	_dito(vista, false, centro + Vector2(80.0, 0.0))
	uguale(m.hangar.voluto, 1, "trascinando piano non si cambia aereo")
	verifica(absf(m.hangar.giro - giro) > 0.4, "ma la camera gira")
	dopo(v)
