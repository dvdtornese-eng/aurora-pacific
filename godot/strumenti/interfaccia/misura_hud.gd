extends Node
## L'HUD misurato e fotografato in una finestra vera (headless non conta le chiamate di disegno e non disegna).
##   xvfb-run -a -s "-screen 0 3600x3600x24" godot --path godot --rendering-method gl_compatibility --audio-driver Dummy \
##       res://strumenti/interfaccia/misura_hud.tscn -- --prova            esce 0 se l'HUD sta sotto il tetto, altrimenti 1
##   … -- --misura                        da dove vengono le chiamate, pezzo per pezzo, e quanto costa al processore
##   … -- --foto=CARTELLA [--scala=3]     le schermate nei cinque formati (N pixel per punto; senza, 3 iPhone, 2 iPad, 1 Mac),
##                                        e quanta memoria prende l'immagine unica dell'HUD
## `--formati=a,b` limita i formati, `--guasto` rompe apposta l'unione dei disegni (la prova deve diventare rossa).

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const Scene := preload("res://strumenti/interfaccia/scene_hud.gd")

const TETTO_CHIAMATE: int = 50
const TETTO_MS: float = 1.0
const SCALE: Dictionary[String, float] = {"iphone-in-piedi": 3.0, "iphone-di-lato": 3.0, "ipad-in-piedi": 2.0, "ipad-di-lato": 2.0, "mac": 1.0}

var _opzioni: Dictionary[String, String] = {}
var _inizio: int = 0
var _speso: int = 0


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if DisplayServer.get_name() == "headless":
		printerr("serve una finestra vera (xvfb-run)")
		get_tree().quit(2)
		return
	Impostazioni.salva_su_disco = false
	Impostazioni.scrivi("gioco/lingua", _opzioni.get("lingua", "it"))
	Traduzioni.imposta(_opzioni.get("lingua", "it"))
	var formati: PackedStringArray = _opzioni.get("formati", ",".join(Banco.FORMATI.keys())).split(",", false)
	var esito: int = 0
	if _opzioni.has("foto"):
		for f: String in formati:
			await _foto(f)
	else:
		esito = await _misura(formati, _opzioni.has("misura"))
	get_tree().quit(esito)


func _finestra(b: Banco, formato: String, scala: float) -> void:
	var f: Array = Banco.FORMATI[formato]
	b.finestra.size = Vector2i(Vector2(f[0] as Vector2i) * scala)
	await get_tree().process_frame
	await get_tree().process_frame


func _disegnato() -> void:
	for i: int in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _chiamate() -> int:
	return get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)


func _misura(formati: PackedStringArray, a_pezzi: bool) -> int:
	var male: int = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	print("renderer %s" % RenderingServer.get_current_rendering_method())
	for formato: String in formati:
		for nome: String in Scene.MISURATE:
			var s: Scene = Scene.new(self, formato, nome)
			await _finestra(s.banco, formato, float(_opzioni.get("scala", "1")))
			s.accendi()
			if _opzioni.has("guasto"):
				s.guasta()
			# la peggiore su un mezzo secondo di volo: i segni si muovono e i numeri cambiano
			var peggiore: int = 0
			var costo: float = 0.0
			var disegno: float = 0.0
			const GIRI: int = 120
			for i: int in GIRI:
				await get_tree().process_frame
				s.passo()
				_inizio = Time.get_ticks_usec()
				s.fotogramma()
				_ferma.call_deferred()      # dopo i ridisegni, che Godot ha messo in coda prima
				await RenderingServer.frame_post_draw
				costo += _speso / 1000.0
				disegno += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid())
				if i > 2:
					peggiore = maxi(peggiore, _chiamate())
			print("HUD %-16s %-9s chiamate %3d · processore: aggiorna+ridisegni %.2f ms, motore grafico %.2f ms · %d segni" % [formato, nome, peggiore, costo / GIRI, disegno / GIRI, s.banco.hud.segni.quanti])
			if nome in Scene.COL_TETTO and peggiore >= TETTO_CHIAMATE:
				print("  NO: %d chiamate, il tetto è %d" % [peggiore, TETTO_CHIAMATE])
				male = 1
			if a_pezzi:
				await _pezzi(s)
			s.smonta()
	if not a_pezzi:
		print("PROVA HUD: %s" % ("PASS" if male == 0 else "FAIL"))
	return male


func _ferma() -> void:
	_speso = Time.get_ticks_usec() - _inizio


## le chiamate di ogni pezzo acceso da solo
func _pezzi(s: Scene) -> void:
	var tutti: Array[Node] = s.banco.hud.get_children()
	var visti: Array[bool] = []
	for c: Node in tutti:
		visti.append(c is CanvasItem and (c as CanvasItem).visible)
		if c is CanvasItem:
			(c as CanvasItem).visible = false
	await _disegnato()
	var vuoto: int = _chiamate()
	var righe: PackedStringArray = []
	for i: int in tutti.size():
		if not visti[i]:
			continue
		(tutti[i] as CanvasItem).visible = true
		await _disegnato()
		righe.append("%s %d" % [tutti[i].name, _chiamate() - vuoto])
		(tutti[i] as CanvasItem).visible = false
	for i: int in tutti.size():
		if tutti[i] is CanvasItem:
			(tutti[i] as CanvasItem).visible = visti[i]
	print("    da soli: %s (senza HUD: %d)" % [", ".join(righe), vuoto])


func _foto(formato: String) -> void:
	var cartella: String = _opzioni["foto"]
	DirAccess.make_dir_recursive_absolute(cartella)
	for nome: String in _opzioni.get("scene", ",".join(Scene.FOTOGRAFATE)).split(",", false):
		var s: Scene = Scene.new(self, formato, nome)
		await _finestra(s.banco, formato, float(_opzioni.get("scala", str(SCALE[formato]))))
		s.sfondo()
		s.accendi()
		for i: int in 40:
			s.passo()
			s.fotogramma()
		await _disegnato()
		var via: String = cartella.path_join("%s-%s.png" % [formato, nome])
		get_viewport().get_texture().get_image().save_png(via)
		var t: Vector2i = s.banco.hud.tela.size
		print("FOTO %s · immagine dell'HUD %d×%d, %.1f MB" % [via, t.x, t.y, t.x * t.y * 4 / 1048576.0])
		s.smonta()
