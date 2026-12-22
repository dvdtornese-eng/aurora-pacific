extends Control
## Comandi a schermo del banco: leva a sinistra, fuoco a destra, dentro l'area sicura di ogni telefono e in ogni verso.

const MARGINE: float = 16.0

var _dito: int = -1

@onready var _volo: Node3D = $"../.."
@onready var _leva: Panel = $Leva
@onready var _fuoco: Button = $Fuoco
@onready var _pausa: Button = $Pausa


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fuoco.button_down.connect(_volo.spara)
	_leva.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_disponi)
	_disponi()


func _disponi() -> void:
	var k: float = _punti()
	var s: Rect2 = Rect2(_sicura()).grow(-MARGINE * k)
	var leva: float = 132.0 * k
	var fuoco: float = 92.0 * k
	_metti(_leva, Rect2(s.position.x, s.end.y - leva, leva, leva))
	_metti(_fuoco, Rect2(s.end.x - fuoco, s.end.y - fuoco, fuoco, fuoco))
	_metti(_pausa, Rect2(s.end.x - 48.0 * k, s.position.y, 48.0 * k, 48.0 * k))
	for l: Label in [$Velocita as Label, $Quota as Label]:
		l.add_theme_font_size_override(&"font_size", int(18.0 * k))
	_fuoco.add_theme_font_size_override(&"font_size", int(20.0 * k))
	_pausa.add_theme_font_size_override(&"font_size", int(18.0 * k))
	_metti($Velocita as Label, Rect2(s.position, Vector2(130.0, 26.0) * k))
	_metti($Quota as Label, Rect2(s.position + Vector2(0.0, 28.0 * k), Vector2(130.0, 26.0) * k))


func _metti(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


## quanti pixel vale un punto: i telefoni hanno schermi fitti, un tasto di 44 punti deve restare largo un dito
func _punti() -> float:
	match OS.get_name():
		"iOS":
			return DisplayServer.screen_get_scale()
		"Android":
			return DisplayServer.screen_get_dpi() / 160.0
	return 1.0


func _sicura() -> Rect2i:
	var f: Vector2i = get_window().size
	# sul computer il collaudo finge la tacca dell'iPhone
	if ProjectSettings.has_setting("aurora/collaudo/tacca"):
		var t: Array = ProjectSettings.get_setting("aurora/collaudo/tacca")
		return Rect2i(int(t[0]), int(t[1]), f.x - int(t[0]) - int(t[2]), f.y - int(t[1]) - int(t[3]))
	if OS.has_feature("mobile"):
		var s: Rect2i = DisplayServer.get_display_safe_area().intersection(Rect2i(Vector2i.ZERO, f))
		if s.has_area():
			return s
	return Rect2i(Vector2i.ZERO, f)


func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var t: InputEventScreenTouch = e as InputEventScreenTouch
		if t.pressed and _dito < 0 and _leva.get_global_rect().has_point(t.position):
			_dito = t.index
			_vira(t.position)
		elif not t.pressed and t.index == _dito:
			_dito = -1
			_volo.set(&"virata", 0.0)
	elif e is InputEventScreenDrag and (e as InputEventScreenDrag).index == _dito:
		_vira((e as InputEventScreenDrag).position)


func _vira(dove: Vector2) -> void:
	var meta: float = _leva.size.x * 0.5
	_volo.set(&"virata", clampf((dove.x - _leva.global_position.x - meta) / meta, -1.0, 1.0))
