class_name PannelloMenu
extends Control
## Un cartoncino sopra la scena: titolo, chiusura e una colonna di righe che scorre. Il contenuto lo dà chi lo apre,
## con una funzione che riempie la colonna: si rifà quando cambia la lingua o la disposizione.

signal chiuso
signal misurato          ## il cartoncino ha preso l'altezza del suo contenuto

enum Dove { SU, CENTRO, GIU }   ## dove resta nel posto che gli si dà

var _titolo_chiave: String
var _riempi: Callable          # func(colonna: VBoxContainer, p: float)
var _fondo: Panel = Panel.new()
var _titolo: Label = KitMenu.etichetta()
var _chiudi: Button = KitMenu.pulsante("nudo")
var _scorri: ScrollContainer = null
var rettangolo: Rect2       ## quello occupato davvero
var _rett: Rect2            # il posto dato: il cartoncino è alto quanto serve, mai di più
var _dove: Dove = Dove.SU
var _p: float = 1.0


func _init(titolo_chiave: String = "", riempi: Callable = Callable()) -> void:
	_titolo_chiave = titolo_chiave
	_riempi = riempi
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo)
	add_child(_titolo)
	add_child(_chiudi)
	_chiudi.name = "Chiudi"
	_chiudi.text = "×"
	_chiudi.pressed.connect(func() -> void: chiuso.emit())


func impagina(r: Rect2, p: float, dove: Dove = Dove.SU) -> void:
	_rett = r
	_p = p
	_dove = dove
	var s: StyleBoxFlat = KitMenu.stile(Color(TemaUI.NOTTE, 0.93), Color(TemaUI.OTTONE, 0.65), p, 0.0, 14.0 * p)
	s.border_width_top = int(3.0 * p)
	_fondo.add_theme_stylebox_override("panel", s)
	var alto: float = 48.0 * p
	KitMenu.carattere(_chiudi, TemaUI.testo(), 20.0 * p)
	KitMenu.vesti(_chiudi, p)
	_chiudi.size = Vector2(alto, alto)   # dopo lo stile: prima avrebbe i margini larghi del tema
	var largo: float = r.size.x - alto - 28.0 * p
	KitMenu.adatta(_titolo, Traduzioni.t(_titolo_chiave), TemaUI.titoli(), 22.0, largo, p)
	_titolo.size = Vector2(largo, alto)
	aggiorna()


## rifà le righe tenendo il fuoco sulla stessa posizione
func aggiorna() -> void:
	var dove: int = -1
	var vista: Viewport = get_viewport()
	var con_fuoco: Control = vista.gui_get_focus_owner() if vista != null else null
	if _scorri != null:
		dove = _fuocabili().find(con_fuoco)
		remove_child(_scorri)
		_scorri.queue_free()
	_scorri = RigheMenu.scorrevole(_p)
	add_child(_scorri)
	if _riempi.is_valid():
		_riempi.call(RigheMenu.colonna(_scorri), _p)
	_posa(rettangolo if rettangolo.size.x == _rett.size.x and rettangolo.size.y <= _rett.size.y and rettangolo.size.y > 0.0 else _rett)
	(_scorri.get_child(0) as Control).minimum_size_changed.connect(_stringi)
	_stringi.call_deferred()
	_titolo.text = Traduzioni.t(_titolo_chiave)
	if dove >= 0:
		var t: Array[Control] = _fuocabili()
		if not t.is_empty():
			KitMenu.fuoco.call_deferred(t[mini(dove, t.size() - 1)])


func _posa(r: Rect2) -> void:
	rettangolo = r
	_fondo.position = r.position
	_fondo.size = r.size
	_chiudi.position = Vector2(r.end.x - 52.0 * _p, r.position.y + 4.0 * _p)
	_titolo.position = r.position + Vector2(16.0, 4.0) * _p
	_scorri.position = r.position + Vector2(10.0, 56.0) * _p
	_scorri.size = r.size - Vector2(20.0, 66.0) * _p


## l'altezza segue il contenuto (le righe a capo si conoscono solo dopo che hanno preso la larghezza)
func _stringi() -> void:
	if _scorri == null or not is_inside_tree():
		return
	var serve: float = (_scorri.get_child(0) as Control).get_combined_minimum_size().y + 66.0 * _p
	var r: Rect2 = _rett
	r.size.y = minf(_rett.size.y, serve)
	if _dove == Dove.CENTRO:
		r.position.y += (_rett.size.y - r.size.y) * 0.5
	elif _dove == Dove.GIU:
		r.position.y = _rett.end.y - r.size.y
	if not r.is_equal_approx(rettangolo):
		_posa(r)
		misurato.emit()


func _fuocabili() -> Array[Control]:
	var r: Array[Control] = []
	if _scorri != null:
		for n: Node in _scorri.find_children("*", "Control", true, false):
			if (n as Control).focus_mode == Control.FOCUS_ALL:
				r.append(n as Control)
	return r


## all'apertura il fuoco va sulla voce scelta, altrimenti sulla prima
func primo_fuoco() -> void:
	var tutti: Array[Control] = _fuocabili()
	for c: Control in tutti:
		if c.get_meta(&"scelta", false) or (c is Button and (c as Button).button_pressed):
			KitMenu.fuoco(c)
			return
	KitMenu.fuoco(tutti[0] if not tutti.is_empty() else _chiudi as Control)
