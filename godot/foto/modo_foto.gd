class_name ModoFoto
extends Control
## Il modo foto, dalla pausa: il volo resta fermo e la camera gira attorno all'aereo. Un dito (o il mouse) gira, due dita (o la rotella)
## avvicinano, un tasto cambia l'aspetto, uno scatta; poi si salva o si condivide. A schermo non c'è altro.
##   var f := ModoFoto.new(); f.apri(scena, k, area); f.chiuso.connect(…)
## Solo grafica: la simulazione non si muove. Il mondo segue la camera anche in pausa, perché da qui si guarda altrove.

signal chiuso

## i filtri nell'ordine di filtro.gdshader (chiavi di traduzione)
const FILTRI: Array[String] = ["NONE", "COLOR", "KODACHROME", "SEPIA", "B&W", "NEWSREEL"]
const VICINO: float = 0.75           ## la camera sta fra queste distanze, in lunghezze dell'aereo
const LONTANO: float = 7.0
const GIRO_PUNTO: float = 0.0065     ## rad per ogni punto di schermo trascinato
const ROTELLA: float = 0.88
const TASTI_GIRO: float = 1.6        ## rad/s con le frecce
const MORBIDO: float = 14.0          ## quanto svelta la camera raggiunge il dito
const TASTO: float = 48.0            ## punti
const SCATTO: float = 72.0
const QUALITA: float = 0.92

var regia: Regia = null
var scena: ScenaVolo = null
var k: float = 1.0                   ## pixel per punto
var area: Rect2                      ## area sicura, in punti
var filtro: int = 0
var scatto: Image = null             ## l'ultima foto, finché l'anteprima è aperta
var foto: PackedByteArray = []       ## la stessa, in JPEG: quella che si salva
var bottoni: Dictionary[StringName, Button] = {}

var _dita: Dictionary[int, Vector2] = {}
var _trascina: bool = false
var _voluto: Vector2 = Vector2.ZERO
var _distanza: float = 25.0
var _lungo: float = 10.0
var _vista_prima: Regia.Vista = Regia.Vista.INSEGUI
var _fermi: Dictionary[Node, Node.ProcessMode] = {}      ## i pezzi del mondo svegliati, e com'erano
var _velo: ColorRect = ColorRect.new()                   ## il filtro
var _comandi: Control = Control.new()
var _anteprima: Control = Control.new()
var _foto: TextureRect = TextureRect.new()
var _lampo: ColorRect = ColorRect.new()
var _detto: Label = KitMenu.etichetta()
var _scatta_ora: bool = false


func _init() -> void:
	name = "ModoFoto"
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = TemaUI.tema()
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://foto/filtro.gdshader")
	_velo.material = m
	_velo.visible = false
	for c: Control in [_velo, _comandi, _anteprima, _lampo]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_anteprima.visible = false
	_anteprima.mouse_filter = Control.MOUSE_FILTER_STOP
	_lampo.color = Color(1, 1, 1, 0)
	var fondo: ColorRect = ColorRect.new()
	fondo.color = Color(TemaUI.NOTTE, 0.88)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anteprima.add_child(fondo)
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_foto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_anteprima.add_child(_foto)
	_detto.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_anteprima.add_child(_detto)
	_tasto(&"chiudi", _comandi, chiudi)
	_tasto(&"filtro", _comandi, func() -> void: metti_filtro((filtro + 1) % FILTRI.size()))
	_tasto(&"scatta", _comandi, scatta)
	_tasto(&"torna", _anteprima, lascia_foto)
	_tasto(&"salva", _anteprima, salva)


func _tasto(nome: StringName, dentro: Control, fai: Callable) -> void:
	var b: Button = KitMenu.pulsante("via" if nome in [&"scatta", &"salva"] else "targa")
	b.name = String(nome).capitalize()
	b.pressed.connect(fai)
	dentro.add_child(b)
	bottoni[nome] = b


func apri(s: ScenaVolo, punto: float, sicura: Rect2) -> void:
	scena = s
	regia = s.regia
	regia.salta()
	_vista_prima = regia.vista
	regia.metti_vista(Regia.Vista.LIBERA)
	var m: Vector3 = regia.soggetto.misure()
	_lungo = maxf(m.x, m.z)
	var schermo: Vector2 = get_viewport().get_visible_rect().size
	_voluto = tre_quarti(-regia.soggetto.global_basis.z, Mondo.direzione_sole())
	_distanza = _lungo * (1.35 if schermo.x > schermo.y else 2.3)
	regia.sguardo = _voluto
	regia.libera_distanza = _distanza
	for nome: StringName in ScenaVolo.PEZZI_MONDO:
		var n: Node = scena.pezzi.get(nome)
		if n != null:
			_fermi[n] = n.process_mode
			n.process_mode = Node.PROCESS_MODE_ALWAYS
	ridisponi(punto, sicura)
	KitMenu.fuoco(bottoni[&"scatta"])


## come si fotografa un aereo: di tre quarti davanti, dalla parte del sole, un poco dall'alto. `avanti` = verso il muso
static func tre_quarti(avanti: Vector3, sole: Vector3) -> Vector2:
	var muso: Vector3 = Vector3(avanti.x, 0.0, avanti.z)
	muso = muso.normalized() if muso.length() > 0.05 else Vector3.FORWARD
	var di_qui: Vector3 = muso.rotated(Vector3.UP, 0.7)
	var di_la: Vector3 = muso.rotated(Vector3.UP, -0.7)
	var dove: Vector3 = di_qui if di_qui.dot(sole) >= di_la.dot(sole) else di_la
	return Vector2(atan2(-dove.x, dove.z), -0.22)


func chiudi() -> void:
	if regia != null:
		for n: Node in _fermi:
			if is_instance_valid(n):
				n.process_mode = _fermi[n]
		_fermi.clear()
		regia.metti_vista(_vista_prima)
		regia.camera_di_gioco(0.0)
		regia = null
	chiuso.emit()
	queue_free()


func metti_filtro(n: int) -> void:
	filtro = n
	_velo.visible = n > 0
	(_velo.material as ShaderMaterial).set_shader_parameter(&"filtro", n)
	_scrivi_filtro()


func _scrivi_filtro() -> void:
	KitMenu.adatta(bottoni[&"filtro"], Traduzioni.t(FILTRI[filtro]), TemaUI.titoli(), 15.0, 104.0 * k, k)


func _process(delta: float) -> void:
	if regia == null or scatto != null:
		return
	var f: Vector2 = Vector2(Input.get_axis(&"ui_left", &"ui_right"), Input.get_axis(&"ui_down", &"ui_up")) if _dita.is_empty() else Vector2.ZERO
	gira(Vector2(f.x, -f.y) * TASTI_GIRO * delta)
	var quanto: float = 1.0 - exp(-MORBIDO * delta)
	regia.sguardo = regia.sguardo.lerp(_voluto, quanto)
	regia.libera_distanza = lerpf(regia.libera_distanza, _distanza, quanto)
	regia.camera_di_gioco(0.0)


## gira attorno all'aereo, in rad: x a destra, y verso l'alto. Non si passa mai sopra la testa
func gira(quanto: Vector2) -> void:
	_voluto.x += quanto.x
	_voluto.y = clampf(_voluto.y + quanto.y, -1.45, 1.2)


func avvicina(per: float) -> void:
	_distanza = clampf(_distanza * per, _lungo * VICINO, _lungo * LONTANO)


func _unhandled_input(e: InputEvent) -> void:
	if scatto != null:
		if e.is_action_pressed(&"ui_cancel") or e.is_action_pressed(&"vola_pausa"):
			lascia_foto()
		get_viewport().set_input_as_handled()
		return
	if e is InputEventScreenTouch:
		var t: InputEventScreenTouch = e
		if t.pressed:
			_dita[t.index] = t.position
		else:
			_dita.erase(t.index)
	elif e is InputEventScreenDrag:
		_dito_mosso(e as InputEventScreenDrag)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION:
		match (e as InputEventMouseButton).button_index:
			MOUSE_BUTTON_LEFT: _trascina = e.pressed
			MOUSE_BUTTON_WHEEL_UP: avvicina(ROTELLA if e.pressed else 1.0)
			MOUSE_BUTTON_WHEEL_DOWN: avvicina(1.0 / ROTELLA if e.pressed else 1.0)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION:
		if _trascina:
			gira(_da_punti((e as InputEventMouseMotion).relative))
	elif e is InputEventMagnifyGesture:
		avvicina(1.0 / maxf(0.1, (e as InputEventMagnifyGesture).factor))
	elif e is InputEventJoypadButton and e.pressed and (e as InputEventJoypadButton).button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		avvicina(ROTELLA if (e as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_SHOULDER else 1.0 / ROTELLA)     # L1 lontano, R1 vicino
	elif e.is_action_pressed(&"vola_manetta_su", true):
		avvicina(ROTELLA)                                # + e - della tastiera
	elif e.is_action_pressed(&"vola_manetta_giu", true):
		avvicina(1.0 / ROTELLA)
	elif e.is_action_pressed(&"ui_cancel") or e.is_action_pressed(&"vola_pausa"):
		chiudi()
	get_viewport().set_input_as_handled()                # niente arriva alla pausa o ai comandi di volo


## un dito gira; con due conta solo quanto si allargano
func _dito_mosso(e: InputEventScreenDrag) -> void:
	if not _dita.has(e.index):
		return
	if _dita.size() == 1:
		gira(_da_punti(e.relative))
	elif _dita.size() == 2:
		var altro: Vector2 = _dita[_dita.keys().filter(func(i: int) -> bool: return i != e.index)[0]]
		var prima: float = maxf(20.0, _dita[e.index].distance_to(altro))
		avvicina(prima / maxf(20.0, e.position.distance_to(altro)))
	_dita[e.index] = e.position


## si trascina l'aereo, non la camera
func _da_punti(d: Vector2) -> Vector2:
	return Vector2(-d.x, -d.y) / k * GIRO_PUNTO


## la foto è lo schermo senza i tasti, alla risoluzione piena
func scatta() -> void:
	if _scatta_ora or scatto != null:
		return
	_scatta_ora = true
	_comandi.visible = false
	var vista: Viewport = get_viewport()
	var scala: float = vista.scaling_3d_scale
	vista.scaling_3d_scale = maxf(scala, 1.0)
	for i: int in 2:
		await RenderingServer.frame_post_draw
	var testo: ViewportTexture = vista.get_texture()
	var i: Image = testo.get_image() if testo != null else null
	vista.scaling_3d_scale = scala
	_scatta_ora = false
	if not is_inside_tree():
		return
	_comandi.visible = true
	if i != null and not i.is_empty():
		mostra(i)


func mostra(i: Image) -> void:
	i.convert(Image.FORMAT_RGB8)
	scatto = i
	foto = i.save_jpg_to_buffer(QUALITA)
	_foto.texture = ImageTexture.create_from_image(i)
	_detto.text = ""
	_comandi.visible = false
	_anteprima.visible = true
	_disponi_anteprima()
	KitMenu.suono(&"conferma")
	KitMenu.fuoco(bottoni[&"salva"])
	_lampo.color.a = 0.6
	create_tween().tween_property(_lampo, "color:a", 0.0, 0.35)


func lascia_foto() -> void:
	scatto = null
	foto = []
	_foto.texture = null
	_anteprima.visible = false
	_comandi.visible = true
	KitMenu.fuoco(bottoni[&"scatta"])


## nel browser la pagina apre il foglio di condivisione (iPhone, iPad) o scarica il file; altrove va fra le immagini di chi gioca
func salva() -> void:
	if foto.is_empty():
		return
	var nome: String = "aurora-pacific-%s.jpg" % Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")
	if PaginaWeb.web:
		PaginaWeb.salva_foto(foto, nome)     # la foto resta a schermo: chi chiude il foglio senza salvare può riprovare
		return
	var dove: String = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	var f: FileAccess = FileAccess.open((dove if dove != "" else "user://").path_join(nome), FileAccess.WRITE)
	if f == null:
		_detto.text = error_string(FileAccess.get_open_error())
		return
	f.store_buffer(foto)
	f.close()
	lascia_foto()


func ridisponi(punto: float, sicura: Rect2) -> void:
	k = punto
	area = sicura
	var schermo: Vector2 = get_viewport().get_visible_rect().size
	if area.size == Vector2.ZERO:
		area = Rect2(Vector2.ZERO, schermo / k)
	(_velo.material as ShaderMaterial).set_shader_parameter(&"proporzione", schermo.x / maxf(1.0, schermo.y))
	for b: Button in bottoni.values():
		KitMenu.vesti(b, k)
	var tondo: float = SCATTO * 0.5 * k
	for stato: String in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		var s: StyleBoxFlat = bottoni[&"scatta"].get_theme_stylebox(stato) as StyleBoxFlat
		s.set_corner_radius_all(roundi(tondo))
		if stato != "focus":
			s.border_width_bottom = 0
			s.border_color = TemaUI.CREMA
			s.set_border_width_all(roundi(5.0 * k))
	bottoni[&"scatta"].tooltip_text = Traduzioni.t("TAKE PHOTO")
	var a: Rect2 = Rect2(area.position + Vector2(12, 12), area.size - Vector2(24, 24))
	var di_lato: bool = area.size.x > area.size.y
	# di lato lo scatto sta sotto il pollice destro, in piedi in basso al centro
	var centro: Vector2 = Vector2(a.end.x - SCATTO * 0.5, a.get_center().y) if di_lato else Vector2(a.get_center().x, a.end.y - SCATTO * 0.5)
	_metti(&"scatta", Rect2(centro - Vector2.ONE * SCATTO * 0.5, Vector2.ONE * SCATTO))
	_metti(&"filtro", Rect2(Vector2(a.end.x - 120.0, a.end.y - TASTO) if di_lato else Vector2(a.position.x, a.end.y - SCATTO * 0.5 - TASTO * 0.5), Vector2(120.0, TASTO)))
	for nome: StringName in [&"chiudi", &"torna"]:
		bottoni[nome].text = "×"
		KitMenu.carattere(bottoni[nome], TemaUI.testo(), 24.0 * k)
		_metti(nome, Rect2(a.end.x - TASTO, a.position.y, TASTO, TASTO))
	_scrivi_filtro()
	KitMenu.adatta(bottoni[&"salva"], Traduzioni.t("SAVE PHOTO"), TemaUI.titoli(), 18.0, 200.0 * k, k)
	_disponi_anteprima()


func _metti(nome: StringName, r: Rect2) -> void:
	bottoni[nome].position = r.position * k
	bottoni[nome].size = r.size * k


func _disponi_anteprima() -> void:
	var a: Rect2 = Rect2(area.position + Vector2(12, 12), area.size - Vector2(24, 24))
	var largo: float = minf(a.size.x, 220.0)
	_metti(&"salva", Rect2(a.get_center().x - largo * 0.5, a.end.y - TASTO, largo, TASTO))
	_foto.position = a.position * k
	_foto.size = Vector2(a.size.x - (TASTO + 10.0) * 2.0 * float(area.size.x > area.size.y), a.size.y - TASTO - 14.0) * k
	if area.size.x > area.size.y:
		_foto.position.x += (TASTO + 10.0) * k
	else:
		_foto.position.y += (TASTO + 10.0) * k
		_foto.size.y -= (TASTO + 10.0) * k
	KitMenu.carattere(_detto, TemaUI.testo(), 14.0 * k)
	_detto.position = Vector2(a.position.x, a.end.y - TASTO - 34.0) * k
	_detto.size = Vector2(a.size.x, 20.0) * k


func _exit_tree() -> void:
	if regia != null:                    # la scena di volo se ne va col modo foto aperto
		regia = null
		_fermi.clear()
