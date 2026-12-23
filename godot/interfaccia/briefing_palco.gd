class_name SchermataPalco
extends Node
## Ciò che briefing e debriefing hanno in comune: il pilota in primo piano (PalcoBriefing), lo strato dei testi sopra,
## la recita frase per frase con il tasto SALTA, il cartoncino che scorre. La voce la suona il palco (il personaggio):
## il direttore audio non va chiamato, o le voci sarebbero due.
## Disposizione: in piedi il volto è al centro e il cartoncino sta sotto il mento; di lato il volto è a destra e i testi
## stanno in una colonna a sinistra.

signal chiede(azione: StringName, dati: Dictionary)   ## lo ascolta Principale (avvio/principale.gd)

const PALCO: String = "res://personaggi/palco/palco.tscn"
const MENTO: float = 0.59    ## in piedi: da questa altezza in giù si può scrivere senza coprire il volto né toccare il mento
const SCORRE: float = 520.0  ## punti al secondo: frecce, croce e levette sul cartoncino più lungo dello schermo


## i trattini che dicono a che frase si è
class Tacche:
	extends Control
	var quante: int = 0
	var fatte: int = 0

	func _draw() -> void:
		if quante <= 0:
			return
		var spazio: float = size.y
		var larga: float = (size.x - spazio * (quante - 1)) / quante
		for i: int in quante:
			draw_rect(Rect2(i * (larga + spazio), 0.0, larga, size.y), TemaUI.AMBRA if i < fatte else Color(TemaUI.CARTA, 0.25))


var missione: Dictionary = {}
var palco: PalcoBriefing
var frasi: PackedStringArray = []
var frase_ora: int = 0
var parlando: bool = false
var tasto_salta: Button = KitMenu.pulsante("targa")

var _ui: Control = Control.new()
var _posto: Control = Control.new()   # lo spazio che il cartoncino può prendere: lui è alto quanto il suo contenuto
var _alto: float = 0.0                # l'altezza raggiunta: mentre il capo parla il cartoncino cresce e non si restringe
var _carta: PanelContainer = PanelContainer.new()
var _dentro: VBoxContainer = VBoxContainer.new()   # testa del cartoncino + ciò che scorre
var _testa: HBoxContainer = HBoxContainer.new()
var _tacche: Tacche = Tacche.new()
var _scorri: ScrollContainer = null
var _sfumo: TextureRect = TextureRect.new()   # sotto c'è dell'altro: la riga in fondo sfuma invece di finire tagliata
var _p: float = 1.0
var _levetta: float = 0.0             ## la levetta destra, in verticale


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Traduzioni.prepara()
	KitMenu.azioni_controller()
	BusAudio.prepara()
	palco = (load(PALCO) as PackedScene).instantiate() as PalcoBriefing
	add_child(palco)
	palco.frase.connect(_frase)
	palco.finito.connect(_finito)
	var strato: CanvasLayer = CanvasLayer.new()
	strato.name = "Strato"
	add_child(strato)
	_ui.name = "Interfaccia"
	_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.theme = TemaUI.tema()
	_ui.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	strato.add_child(_ui)
	_carta.name = "Carta"
	_carta.mouse_filter = Control.MOUSE_FILTER_PASS
	_testa.alignment = BoxContainer.ALIGNMENT_END
	_tacche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tacche.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_tacche.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_posto.name = "Posto"
	_posto.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_posto.add_child(_carta)
	_posto.resized.connect(_misura_carta)
	var sfumatura: Gradient = Gradient.new()
	sfumatura.set_color(0, Color(TemaUI.NOTTE, 0.0))
	sfumatura.set_color(1, Color(TemaUI.NOTTE, 0.96))
	var tela: GradientTexture2D = GradientTexture2D.new()
	tela.gradient = sfumatura
	tela.width = 4
	tela.height = 64
	tela.fill_to = Vector2(0.0, 1.0)
	_sfumo.name = "Sfumo"
	_sfumo.texture = tela
	_sfumo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sfumo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sfumo.visible = false
	_posto.add_child(_sfumo)
	_carta.add_child(_dentro)
	_dentro.add_child(_testa)
	tasto_salta.name = "Salta"
	tasto_salta.pressed.connect(salta)
	_costruisci()
	get_viewport().size_changed.connect(impagina)
	impagina()


## ogni schermata aggiunge qui i suoi pezzi
func _costruisci() -> void:
	pass


func imposta_missione(dati: Dictionary) -> void:
	missione = dati


func id_missione() -> String:
	return str(missione.get("id", ""))


## fa dire la prima battuta che ha la voce; senza voce il pilota sta zitto in scena e il testo si legge
func recita(battute: Array[StringName], chiave: String) -> void:
	var quale: StringName = &""
	for b: StringName in battute:
		if TestiMissione.recitata(b):
			quale = b
			break
	frasi = TestiMissione.frasi(quale if quale != &"" else battute[0], chiave)
	frase_ora = 0
	parlando = quale != &"" and not frasi.is_empty()
	palco.imposta_profilo(Impostazioni.profilo_grafico())
	if parlando:
		palco.presenta(quale)
	else:
		palco.accogli(missione)


func salta() -> void:
	palco.salta()


func _frase(chiave: StringName) -> void:
	var s: String = String(chiave)
	frase_ora = clampi(s.get_slice("_", s.get_slice_count("_") - 1).to_int() - 1, 0, maxi(0, frasi.size() - 1))
	_tacche.fatte = frase_ora + 1
	_tacche.queue_redraw()
	_alto = _carta.size.y
	_aggiorna_testi()


func _finito() -> void:
	if not parlando:
		return
	parlando = false
	var aveva: bool = tasto_salta.has_focus()
	_alto = _carta.size.y
	_aggiorna_testi()
	if aveva:
		KitMenu.fuoco(_principale())


## rifà ciò che cambia con la recita
func _aggiorna_testi() -> void:
	pass


## il tasto che prende il fuoco
func _principale() -> Button:
	return null


func impagina() -> void:
	pass


func indietro() -> void:
	chiede.emit(&"menu", {})


func _unhandled_input(e: InputEvent) -> void:
	var pad: InputEventJoypadButton = e as InputEventJoypadButton
	if e.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		indietro()
	elif pad != null and pad.pressed and pad.button_index == JOY_BUTTON_START:
		var b: Button = _tasto_di_start()
		if b != null and b.is_visible_in_tree():
			get_viewport().set_input_as_handled()
			b.pressed.emit()               # come nel menu: Options parte, dovunque sia il fuoco


func _input(e: InputEvent) -> void:
	var m: InputEventJoypadMotion = e as InputEventJoypadMotion
	if m != null and m.axis == JOY_AXIS_RIGHT_Y:
		_levetta = m.axis_value if absf(m.axis_value) > 0.2 else 0.0


func _tasto_di_start() -> Button:
	return _principale()


## chi non ha un dito né una rotella scorre il testo lungo con le frecce, la croce o le levette
func _process(delta: float) -> void:
	var s: ScrollContainer = _da_scorrere()
	if s == null or not s.is_visible_in_tree():
		return
	var verso: float = clampf(Input.get_axis(&"ui_up", &"ui_down") + _levetta, -1.0, 1.0)
	if verso != 0.0:
		s.scroll_vertical += roundi(verso * SCORRE * _p * delta)


func _da_scorrere() -> ScrollContainer:
	return _scorri


# ---------------------------------------------------------------- pezzi

## un testo che va a capo, prima di sapere quanto è largo, chiede un'altezza enorme: con gli scarti (e non con `size`)
## il rettangolo voluto torna da solo appena le misure si assestano
static func _posa(c: Control, r: Rect2) -> void:
	c.offset_left = r.position.x
	c.offset_top = r.position.y
	c.offset_right = r.end.x
	c.offset_bottom = r.end.y

## lo schermo è in piedi?
func _in_piedi(area: Rect2) -> bool:
	return area.size.x < area.size.y


## tablet e computer hanno scritte un poco più grandi
func _grande(area: Rect2) -> float:
	return (1.35 if area.size.x / _p >= 1100.0 else 1.2) if minf(area.size.x, area.size.y) / _p >= 640.0 else 1.0


func _vesti_carta() -> void:
	var s: StyleBoxFlat = KitMenu.carta(_p, 0.86)
	KitMenu.luce(_carta, 0.07, 0.16, 0.30)
	s.content_margin_left = 14.0 * _p
	s.content_margin_right = 8.0 * _p
	s.content_margin_top = 8.0 * _p
	s.content_margin_bottom = 6.0 * _p
	_carta.add_theme_stylebox_override("panel", s)
	_dentro.add_theme_constant_override("separation", int(4.0 * _p))
	_testa.add_theme_constant_override("separation", int(10.0 * _p))
	_tacche.custom_minimum_size = Vector2(0.0, 4.0 * _p)


## il contenuto del cartoncino, rifatto da capo
func _colonna_nuova() -> VBoxContainer:
	if _scorri != null:
		_dentro.remove_child(_scorri)
		_scorri.queue_free()
	_scorri = RigheMenu.scorrevole(_p)
	_scorri.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_dentro.add_child(_scorri)
	var colonna: VBoxContainer = RigheMenu.colonna(_scorri)
	# una barra sottile dice che sotto c'è dell'altro
	var barra: VScrollBar = _scorri.get_v_scroll_bar()
	var presa: StyleBoxFlat = KitMenu.stile(Color(TemaUI.OTTONE, 0.85), Color.TRANSPARENT, 0.0)
	var binario: StyleBoxEmpty = StyleBoxEmpty.new()   # è lui a dare la larghezza alla barra
	binario.content_margin_left = 1.5 * _p
	binario.content_margin_right = 1.5 * _p
	barra.add_theme_stylebox_override("scroll", binario)
	for stato: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		barra.add_theme_stylebox_override(stato, presa)
	(_scorri.get_child(0) as Control).minimum_size_changed.connect(_misura_carta)
	barra.value_changed.connect(func(_v: float) -> void: _sfuma())
	barra.changed.connect(_sfuma)
	_carta.item_rect_changed.connect(_sfuma.call_deferred, CONNECT_REFERENCE_COUNTED)
	_sfuma.call_deferred()
	_misura_carta.call_deferred()
	return colonna


func _misura_carta() -> void:
	if _scorri == null or _posto.size.y <= 0.0:
		return
	var s: StyleBox = _carta.get_theme_stylebox("panel")
	var vuole: float = maxf((_scorri.get_child(0) as Control).get_combined_minimum_size().y, 72.0 * _p) \
		+ s.get_margin(SIDE_TOP) + s.get_margin(SIDE_BOTTOM)
	if _testa.visible:
		vuole += _testa.get_combined_minimum_size().y + _dentro.get_theme_constant("separation")
	_posa(_carta, Rect2(0.0, 0.0, _posto.size.x, minf(_posto.size.y, maxf(_alto, vuole))))


func _sfuma() -> void:
	if _scorri == null or not _scorri.is_inside_tree():
		_sfumo.visible = false
		return
	var barra: VScrollBar = _scorri.get_v_scroll_bar()
	_sfumo.visible = barra.max_value - barra.page - barra.value > 2.0 * _p
	var alto: float = 30.0 * _p
	_sfumo.size = Vector2(_scorri.size.x - barra.size.x, alto)
	_sfumo.global_position = _scorri.global_position + Vector2(0.0, _scorri.size.y - alto)


## la frase che si sta dicendo, grande; compare sfumando
func _sottotitolo(corpo: float) -> Label:
	var l: Label = RigheMenu.testo(frasi[frase_ora] if frase_ora < frasi.size() else "", _p, corpo, TemaUI.CREMA)
	l.name = "Frase"
	l.modulate.a = 0.0
	l.ready.connect(func() -> void: l.create_tween().tween_property(l, "modulate:a", 1.0, 0.18))
	return l


## il corpo più grande, fino a `corpo`, con cui il titolo sta in una riga; sotto i due terzi va a capo
func _titolo_adatto(l: Label, testo: String, corpo: float, largo: float, font: Font = null) -> void:
	KitMenu.adatta(l, testo, TemaUI.voci() if font == null else font, corpo, largo - 6.0 * _p, _p, corpo * 0.66)


func _vesti_tasto(b: Button, scritta: String, corpo: float, misura: Vector2) -> void:
	KitMenu.vesti(b, _p)
	b.clip_text = true
	b.custom_minimum_size = misura
	b.size = misura
	KitMenu.adatta(b, scritta, TemaUI.voci(), corpo, misura.x - 20.0 * _p, _p)
