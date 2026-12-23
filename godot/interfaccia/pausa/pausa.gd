class_name PausaVolo
extends Control
## La pausa: riprendi, ricomincia, opzioni, menu (con conferma). Si percorre col dito, coi tasti o col controller.

signal riprendi
signal ricomincia
signal menu_principale
signal basta                        ## la battaglia infinita finisce qui, coi suoi punti
signal fotografa(si: bool)          ## il modo foto si apre e si chiude: intanto l'HUD non si vede

const IMPOSTAZIONI: String = "res://interfaccia/impostazioni/impostazioni.tscn"

var k: float = 1.0                  ## unità per punto
var area: Rect2 = Rect2()           ## area sicura in punti; vuota = tutto lo schermo
var con_inclinazione: bool = false
var senza_fine: bool = false        ## battaglia infinita: non si ricomincia e non si butta via, si finisce e si contano i punti
var scena: ScenaVolo = null         ## con la scena c'è il modo foto; senza (prove, HUD da solo) il tasto non compare
var missione: Dictionary = {}       ## nelle missioni di campagna: accanto ai tasti c'è il taccuino, con le spunte di adesso
var stati: Dictionary = {}
var pagina: Taccuino = null
var bottoni: Dictionary[StringName, Button] = {}
var targa: PanelContainer
var _scelte: Control
var _conferma: Control
var _impostazioni: Node = null
var _foto: ModoFoto = null
var _velo: ColorRect


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	theme = TemaUI.tema()
	_azioni_controller()
	_costruisci()


## di serie Godot non dà A e B del controller a «conferma» e «annulla»
static func _azioni_controller() -> void:
	for voce: Array in [[&"ui_accept", JOY_BUTTON_A], [&"ui_cancel", JOY_BUTTON_B]]:
		var b: InputEventJoypadButton = InputEventJoypadButton.new()
		b.button_index = voce[1]
		b.device = -1
		if not InputMap.action_has_event(voce[0], b):
			InputMap.action_add_event(voce[0], b)


func _scritta(testo: String, corpo: int, font: Font, colore: Color, largo: float) -> Label:
	var l: Label = Label.new()
	l.text = testo
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = largo * k
	l.add_theme_font_override(&"font", font)
	l.add_theme_font_size_override(&"font_size", roundi(corpo * k))
	l.add_theme_color_override(&"font_color", colore)
	return l


func _bottone(nome: StringName, chiave: String, largo: float, dentro: Control, fai: Callable, check: bool = false) -> Button:
	var b: Button = CheckButton.new() if check else Button.new()
	b.name = String(nome)
	b.text = Traduzioni.t(chiave)
	b.custom_minimum_size = Vector2(largo, 46.0) * k
	b.clip_text = true
	var f: Font = TemaUI.titoli()
	b.add_theme_font_override(&"font", f)
	var corpo: int = TemaUI.corpo_adatto(b.text, f, roundi(18 * k), roundi(11 * k), (largo - (70.0 if check else 24.0)) * k)
	b.add_theme_font_size_override(&"font_size", corpo if corpo > 0 else roundi(11 * k))
	if check:
		var s: StyleBoxFlat = TemaUI.targa()
		b.add_theme_stylebox_override(&"normal", s)
		b.add_theme_stylebox_override(&"pressed", s)
		b.button_pressed = ComandiGiocatore.inclinazione_scelta
		b.toggled.connect(fai)
	else:
		b.pressed.connect(fai)
	dentro.add_child(b)
	bottoni[nome] = b
	return b


func _costruisci() -> void:
	for c: Node in get_children():
		if c != _impostazioni and c != _foto:
			c.queue_free()
	bottoni.clear()
	_velo = ColorRect.new()
	_velo.color = Color(TemaUI.NOTTE, 0.6)
	add_child(_velo)
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var centro: CenterContainer = CenterContainer.new()
	add_child(centro)
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	if area.size != Vector2.ZERO:
		centro.offset_left = area.position.x * k
		centro.offset_top = area.position.y * k
		centro.offset_right = area.end.x * k - get_viewport_rect().size.x
		centro.offset_bottom = area.end.y * k - get_viewport_rect().size.y
	targa = PanelContainer.new()
	var s: StyleBoxFlat = TemaUI.targa(roundi(10 * k), 0.9)
	s.set_content_margin_all(16.0 * k)
	s.border_color = Color(TemaUI.OTTONE, 0.8)
	s.set_border_width_all(maxi(1, roundi(1.5 * k)))
	targa.add_theme_stylebox_override(&"panel", s)
	var spazio: Vector2 = area.size if area.size != Vector2.ZERO else get_viewport_rect().size / k
	var insieme: BoxContainer = BoxContainer.new()      # taccuino e tasti: di lato affiancati, in piedi uno sopra l'altro
	insieme.vertical = spazio.y > spazio.x
	insieme.alignment = BoxContainer.ALIGNMENT_CENTER
	insieme.add_theme_constant_override(&"separation", roundi(14 * k))
	centro.add_child(insieme)
	insieme.add_child(targa)
	var pila: VBoxContainer = VBoxContainer.new()
	targa.add_child(pila)

	# col telefono di lato i pulsanti stanno su due colonne
	var basso: bool = get_viewport_rect().size.y / k < 500.0
	_scelte = VBoxContainer.new()
	_scelte.add_theme_constant_override(&"separation", roundi(8 * k))
	pila.add_child(_scelte)
	var largo: float = 220.0 if basso else 260.0
	_scelte.add_child(_scritta(Traduzioni.t("Pause"), 26, TemaUI.titoli(), TemaUI.AMBRA, largo))
	var griglia: GridContainer = GridContainer.new()
	griglia.columns = 2 if basso else 1
	griglia.size_flags_horizontal = Control.SIZE_SHRINK_CENTER      # in piedi il taccuino è più largo dei tasti: restano in mezzo
	griglia.add_theme_constant_override(&"h_separation", roundi(8 * k))
	griglia.add_theme_constant_override(&"v_separation", roundi(8 * k))
	_scelte.add_child(griglia)
	_bottone(&"riprendi", "RESUME", largo, griglia, func() -> void: riprendi.emit())
	if not senza_fine:
		_bottone(&"ricomincia", "RESTART", largo, griglia, func() -> void: ricomincia.emit())
	if ResourceLoader.exists(IMPOSTAZIONI):
		_bottone(&"impostazioni", "SETTINGS", largo, griglia, apri_impostazioni)
	if PaginaWeb.misure_visibili():
		_bottone(&"misure", "MEASUREMENTS", largo, griglia, PaginaWeb.apri_misure)
	if scena != null:
		_bottone(&"foto", "PHOTO MODE", largo, griglia, apri_foto)
	if con_inclinazione:
		_bottone(&"inclinazione", "Tilt steering", largo, griglia, func(si: bool) -> void: ComandiGiocatore.inclinazione_scelta = si, true)
	_bottone(&"menu", "END BATTLE" if senza_fine else "MAIN MENU", largo, griglia, chiedi_conferma.bind(true))

	_conferma = VBoxContainer.new()
	_conferma.add_theme_constant_override(&"separation", roundi(10 * k))
	_conferma.visible = false
	pila.add_child(_conferma)
	_conferma.add_child(_scritta(Traduzioni.t("End the battle?" if senza_fine else "Leave this flight?"), 22, TemaUI.titoli(), TemaUI.AMBRA, 280.0))
	_conferma.add_child(_scritta(Traduzioni.t("Your score is saved." if senza_fine else "Progress in this mission will be lost."), 14, TemaUI.testo(), TemaUI.CREMA, 280.0))
	_bottone(&"resta", "STAY", 280.0, _conferma, chiedi_conferma.bind(false))
	_bottone(&"esci", "END BATTLE" if senza_fine else "MAIN MENU", 280.0, _conferma, func() -> void: (basta if senza_fine else menu_principale).emit())
	pagina = null
	if not missione.is_empty():
		pagina = Taccuino.new()
		pagina.metti(missione, stati, true, false)
		var tasti: Vector2 = targa.get_combined_minimum_size() / k
		var largo_p: float = clampf(spazio.x - 32.0 if insieme.vertical else spazio.x - tasti.x - 30.0, 230.0, 340.0)
		pagina.disponi(largo_p, k, spazio.y - tasti.y - 30.0 if insieme.vertical else spazio.y - 20.0)
		pagina.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pagina.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		insieme.add_child(pagina)
		insieme.move_child(pagina, 0)
	bottoni[&"riprendi"].grab_focus.call_deferred()


func ridisponi(nuovo_k: float, nuova_area: Rect2) -> void:
	k = nuovo_k
	area = nuova_area
	if _foto != null:
		_foto.ridisponi(k, area)
	elif _impostazioni == null:
		_costruisci()


func chiedi_conferma(si: bool) -> void:
	_scelte.visible = not si
	_conferma.visible = si
	targa.reset_size()
	# il fuoco parte da «resta»: un A di troppo non butta via il volo
	bottoni[&"resta" if si else &"menu"].grab_focus()


func apri_impostazioni() -> void:
	if _impostazioni != null:
		return
	_impostazioni = (load(IMPOSTAZIONI) as PackedScene).instantiate()
	targa.visible = false
	if pagina != null:
		pagina.visible = false
	add_child(_impostazioni)
	# si chiude togliendosi da sola oppure col segnale `chiuso`
	if _impostazioni.has_signal(&"chiuso"):
		_impostazioni.connect(&"chiuso", _impostazioni.queue_free)
	_impostazioni.tree_exited.connect(_impostazioni_chiuse)


func _impostazioni_chiuse() -> void:
	_impostazioni = null
	if is_inside_tree() and not is_queued_for_deletion():
		_costruisci()   # lingua e disposizione possono essere cambiate


## fermi in pausa, la camera gira attorno all'aereo (foto/modo_foto.gd)
func apri_foto() -> void:
	if _foto != null or scena == null or scena.regia.soggetto == null:
		return
	targa.visible = false
	_velo.visible = false
	if pagina != null:
		pagina.visible = false
	fotografa.emit(true)
	_foto = ModoFoto.new()
	add_child(_foto)
	_foto.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_foto.apri(scena, k, area)
	_foto.chiuso.connect(_foto_chiusa)


func _foto_chiusa() -> void:
	_foto = null
	fotografa.emit(false)
	_costruisci()        # il telefono può essere stato girato nel frattempo


func _unhandled_input(e: InputEvent) -> void:
	if _impostazioni != null or _foto != null or not (e.is_action_pressed(&"vola_pausa") or e.is_action_pressed(&"ui_cancel")):
		return
	get_viewport().set_input_as_handled()
	if _conferma.visible:
		chiedi_conferma(false)
	else:
		riprendi.emit()


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready() and _foto == null:
		_costruisci()
