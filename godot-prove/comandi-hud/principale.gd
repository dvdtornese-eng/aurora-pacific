extends Control
## La prova viva: sfondo di prova, HUD, comandi. Il volo (altro lavoro) userà il contratto di `_physics_process`.
## Argomenti dopo «--»: --sicura=alto,destra,basso,sinistra  --lingua=de  --mancino  --tocco=0|1

const Hud := preload("res://hud.gd")

var ultimo_comando: Dictionary = {}
var passo: int = 0
var _hud: Hud
var _argomenti: Dictionary = {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var parti: PackedStringArray = a.trim_prefix("--").split("=")
		_argomenti[parti[0]] = parti[1] if parti.size() > 1 else ""
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	($Sfondo as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud = $Hud
	if OS.has_feature("mobile") or OS.has_feature("web"):
		# si disegna e si tocca in punti, non in pixel. [DA VERIFICARE] sul dispositivo vero
		get_window().content_scale_factor = maxf(1.0, DisplayServer.screen_get_scale())
	get_viewport().size_changed.connect(_disponi)
	_disponi()


func _disponi() -> void:
	var dim: Vector2 = get_viewport_rect().size
	_hud.dimensioni = dim
	_hud.con_tocco = str(_argomenti.get("tocco", "1" if DisplayServer.is_touchscreen_available() else "0")) == "1"
	_hud.lingua = str(_argomenti.get("lingua", "it"))
	_hud.mancino = _argomenti.has("mancino")
	_hud.sicura = _sicura(dim)
	_hud.disponi()
	Comandi.larg = dim.x
	Comandi.alt = dim.y
	Comandi.grossolano = _hud.con_tocco
	Comandi.opzioni["mancino"] = _hud.mancino
	Comandi.registra_pulsanti(_hud.pulsanti())


## Tacca e barra Home: dalla riga di comando (prove) oppure dal sistema. [DA VERIFICARE] su iPhone vero.
func _sicura(dim: Vector2) -> Array:
	if _argomenti.has("sicura"):
		var v: PackedStringArray = str(_argomenti["sicura"]).split(",")
		return [float(v[0]), float(v[1]), float(v[2]), float(v[3])]
	if not OS.has_feature("mobile"):
		return [0.0, 0.0, 0.0, 0.0]
	var schermo: Vector2 = Vector2(DisplayServer.window_get_size())
	var r: Rect2 = Rect2(DisplayServer.get_display_safe_area())
	var k: float = dim.x / schermo.x
	return [r.position.y * k, (schermo.x - r.end.x) * k, (schermo.y - r.end.y) * k, r.position.x * k]


func _physics_process(_dt: float) -> void:
	passo += 1
	# IL CONTRATTO: una lettura a ogni passo di fisica, {sx, sy, b}
	ultimo_comando = Comandi.leggi({"id": 1, "passo": passo, "fermoFino": 0})
