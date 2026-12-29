extends Node
## Foto del menu nei cinque formati (per guardarle, non per confrontarle). Serve uno schermo vero o xvfb:
##   godot --path godot res://strumenti/interfaccia/foto_menu.tscn -- --uscita=/tmp/foto-menu [--formati=844x390,390x844]
##         [--casi=casa,hangar,...] [--lingua=it] [--aerei=res://uscite/aerei_prova/] [--profilo=mobile]
## Stampa anche triangoli e chiamate di disegno di ogni foto.

## formato -> margini dell'area sicura in punti (sinistra, sopra, destra, sotto): valori tipici
const FORMATI: Dictionary = {"375x667": Vector4(0, 20, 0, 0), "667x375": Vector4(0, 0, 0, 0), "390x844": Vector4(0, 47, 0, 34), "844x390": Vector4(47, 0, 47, 21), "820x1180": Vector4(0, 24, 0, 20),
	"1180x820": Vector4(0, 24, 0, 20), "1440x900": Vector4(0, 0, 0, 0), "800x1120": Vector4(0, 0, 0, 0), "1120x800": Vector4(0, 0, 0, 0)}

var _o: Dictionary = {"uscita": "/tmp/foto-menu", "formati": ",".join(FORMATI.keys()), "casi": "casa,hangar,impostazioni", "lingua": "it",
	"aerei": "res://uscite/aerei_prova/", "profilo": "auto"}
var _menu: MenuPrincipale


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1)
	Impostazioni.salva_su_disco = false
	MosseUI.attive = false              # le foto sono dei posti d'arrivo
	Impostazioni.scrivi("gioco/lingua", _o["lingua"])
	Impostazioni.scrivi("grafica/profilo", _o["profilo"])
	CatalogoHangar.cartella_aerei = _o["aerei"]
	DirAccess.make_dir_recursive_absolute(_o["uscita"])
	for formato: String in String(_o["formati"]).split(","):
		await _formato(formato)
	get_tree().quit()


func _formato(formato: String) -> void:
	var misura: Vector2i = Vector2i(int(formato.get_slice("x", 0)), int(formato.get_slice("x", 1)))
	get_window().size = misura
	KitMenu.sicura_finta = FORMATI[formato]
	await _attendi(3)
	for caso: String in String(_o["casi"]).split(","):
		# la prima schermata di partenza mostra la battaglia aperta; «casa_campagna» quella con la missione scelta
		var in_casa: bool = caso.begins_with("casa") and not caso.ends_with("campagna")
		SceltaVolo.scegli(&"libera" if caso.ends_with("carico") else (&"atollo" if in_casa else &"campagna"))
		SceltaVolo.aereo = &""
		SceltaVolo.livrea = &""
		_menu = (load("res://interfaccia/menu.tscn") as PackedScene).instantiate() as MenuPrincipale
		add_child(_menu)
		await _attendi(2)
		await _prepara(caso)
		_menu.hangar.vai_vicino(_menu.pagina == &"hangar", true)
		await _attendi(8)
		await RenderingServer.frame_post_draw
		var nome: String = "%s/%s-%s-%s.png" % [_o["uscita"], RenderingServer.get_current_rendering_method().left(6), formato, caso]
		get_viewport().get_texture().get_image().save_png(nome)
		print("%s  triangoli %d  chiamate %d" % [nome, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		_menu.queue_free()
		await _attendi(3)


func _cambia(dove: int) -> void:
	_menu.hangar.cambia(dove)
	for i: int in 40:
		_menu.hangar.avanza(0.1)


func _prepara(caso: String) -> void:
	match caso.get_slice("_", 0):
		"web":       # la fila in alto com'è nel browser: esci e Regia accanto alle opzioni
			if not _menu.casa.angoli.has(&"esci"):
				_menu.casa.angoli[&"esci"] = _menu.casa._tasto(&"esci", "tondo", "esci")
			_menu.casa.mostra_studio()
			_menu.impagina()
		"hangar":
			_menu.apri_hangar()
			if caso.begins_with("hangar_2"):
				_cambia(1)
			if caso.begins_with("hangar_3"):
				_cambia(2)
			if caso.ends_with("vernice") and _menu.hangar.aereo.livree.size() > 1:
				_menu._vernice(StringName(_menu.hangar.aereo.livree[1]["id"]))
			if caso.ends_with("dati"):
				_menu._apri_dati()
			if caso.contains("giro"):
				_menu.hangar.orbita(float(caso.get_slice("giro", 1)), 0.1)
		"impostazioni":
			_menu.apri_voce(&"impostazioni")
			await _attendi(2)
			var s: SchedaImpostazioni = _menu.sopra as SchedaImpostazioni
			if caso.contains("_"):
				s.apri_scheda(StringName(caso.get_slice("_", 1)))
		"campagna":   # campagna_8 = aperta sull'operazione 8, campagna_8-g1 = su quella missione
			_menu.apri_voce(&"campagna")
			await _attendi(2)
			var c: SchermoCampagna = _menu.sopra as SchermoCampagna
			if caso.contains("_"):
				var quale: String = caso.get_slice("_", 1)
				c.apri_operazione(int(quale))
				if quale.contains("-"):
					c.mostra(StringName("op" + quale))
				c.impagina(true)
		"via":       # un attimo prima di partire: il motore ha preso
			_menu.casa.esce()
			_menu.hangar.metti_in_moto()
			for i: int in 24:
				_menu.hangar.avanza(0.05)
		"sala":       # la sala senza interfaccia (sala_2 = il secondo aereo): da qui si ritaglia la figura della carta HANGAR
			_menu.apri_hangar()
			for i: int in int(caso.get_slice("_", 1)) if caso.contains("_") else 0:
				_cambia(1)
			_menu._ui.visible = false
		"casa":       # l'aereo proposto finisce di entrare; «casa_vivo» con scintille, frecce e figure in moto
			for i: int in 40:
				_menu.hangar.avanza(0.1)
			if caso.ends_with("vivo"):
				MosseUI.attive = true
				_menu.casa.veglia(true)
				await _attendi(20)
				_menu.hangar.set_process(false)
				MosseUI.attive = false
		"volo", "pilota":
			_menu.apri_voce(StringName(caso))
		"passaggio":  # gli aerei amici a metà del cielo del portone (passaggio_3.0 = dopo tanti secondi)
			MosseUI.attive = true
			_menu.hangar.vita._parti()
			for i: int in int(float(caso.get_slice("_", 1) if caso.contains("_") else "3.0") * 20.0):
				_menu.hangar.vita.avanza(0.05, 0.0)
			MosseUI.attive = false
		"regia":      # una ripresa di regia (regia_3)
			_menu.hangar.riprendi(StringName("regia" + caso.get_slice("_", 1)), 0.0)
		"motore":     # il motore acceso col tocco, l'elica in moto
			MosseUI.attive = true
			_menu.hangar.prova_motore(30.0)
			for i: int in 26:
				_menu.hangar.avanza(0.05)
			MosseUI.attive = false
		"lampo":      # la luce che passa cambiando schermata e quella su VOLA, ferme a metà
			for r: Riflesso in [_menu.lampo, _menu.casa.lampo_vola]:
				r.visible = true
				(r.material as ShaderMaterial).set_shader_parameter("misura", r.size)
				(r.material as ShaderMaterial).set_shader_parameter("t", 0.55)
		"stelle":     # una stella presa: la riga dice quella che manca
			Archivio.apri(ServizioLocale.new("user://foto_stelle"))
			Archivio.fine_missione({"missione": String(SceltaVolo.missione_campagna), "vinta": true, "stelle": [true, false, false], "secondi": 200})
			_menu._scrivi_casa()


func _attendi(n: int) -> void:
	for i: int in n:
		await get_tree().process_frame
