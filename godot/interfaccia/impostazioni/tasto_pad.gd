class_name TastoPad
extends Control
## Un tasto del controller, disegnato come sta scritto su quello che si ha in mano: PlayStation, Xbox o Nintendo.
## I tasti hanno i nomi di Godot (posizione sul controller); la croce e le levette sono uguali per tutti.

enum Marca {PLAYSTATION, XBOX, NINTENDO}

## tasto -> [PlayStation, Xbox, Nintendo]. I quattro di destra della PlayStation sono figure, disegnate sotto
const NOMI: Dictionary[StringName, Array] = {
	&"giu": ["", "A", "B"], &"destra": ["", "B", "A"], &"sinistra": ["", "X", "Y"], &"su": ["", "Y", "X"],
	&"l1": ["L1", "LB", "L"], &"r1": ["R1", "RB", "R"], &"l2": ["L2", "LT", "ZL"], &"r2": ["R2", "RT", "ZR"],
	&"l3": ["L3", "LS", "LS"], &"r3": ["R3", "RS", "RS"], &"start": ["OPTIONS", "MENU", "+"], &"indietro": ["CREATE", "VIEW", "-"],
	&"levetta_sx": ["L", "L", "L"], &"levetta_dx": ["R", "R", "R"], &"croce_su": ["", "", ""], &"croce_giu": ["", "", ""], &"croce_dx": ["", "", ""], &"croce": ["", "", ""],
}
const LATO: float = 30.0              ## punti

var quale: StringName = &"giu"
var marca: Marca = Marca.PLAYSTATION
var _p: float = 1.0


func _init(tasto: StringName, di: Marca, p: float) -> void:
	quale = tasto
	marca = di
	_p = p
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	custom_minimum_size = Vector2(_largo(), LATO) * p


## dal nome che dà il browser o il sistema: «DualSense Wireless Controller», «054c-0ce6-…», «Xbox Wireless Controller»…
static func marca_di(nome: String) -> Marca:
	var n: String = nome.to_lower()
	for s: String in ["dualsense", "dualshock", "playstation", "054c", "sony", "ps3", "ps4", "ps5"]:
		if n.contains(s):
			return Marca.PLAYSTATION
	for s: String in ["nintendo", "joy-con", "switch", "057e"]:
		if n.contains(s):
			return Marca.NINTENDO
	return Marca.XBOX


## il controller collegato; finché non ce n'è uno, PlayStation
static func marca_in_uso() -> Marca:
	var pad: Array[int] = Input.get_connected_joypads()
	return Marca.PLAYSTATION if pad.is_empty() else marca_di(PaginaWeb.nome_controller(pad[0]))


func _largo() -> float:
	return maxf(LATO, 9.5 * (NOMI[quale][marca] as String).length() + 14.0)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = LATO * 0.5 * _p - _p
	var tratto: float = 2.0 * _p
	var nome: String = NOMI[quale][marca]
	if quale in [&"croce_su", &"croce_giu", &"croce_dx", &"croce"]:
		var b: float = r * 0.36
		draw_colored_polygon(PackedVector2Array([c + Vector2(-b, -r), c + Vector2(b, -r), c + Vector2(b, -b), c + Vector2(r, -b), c + Vector2(r, b),
			c + Vector2(b, b), c + Vector2(b, r), c + Vector2(-b, r), c + Vector2(-b, b), c + Vector2(-r, b), c + Vector2(-r, -b), c + Vector2(-b, -b)]), Color(TemaUI.CARTA, 0.35))
		if quale == &"croce_su":      # lo sgancio: in su o a sinistra
			draw_rect(Rect2(c + Vector2(-b, -r), Vector2(b * 2.0, r - b)), TemaUI.AMBRA)
			draw_rect(Rect2(c + Vector2(-r, -b), Vector2(r - b, b * 2.0)), TemaUI.AMBRA)
		elif quale == &"croce_dx":
			draw_rect(Rect2(c + Vector2(b, -b), Vector2(r - b, b * 2.0)), TemaUI.AMBRA)
		elif quale == &"croce_giu":
			draw_rect(Rect2(c + Vector2(-b, b), Vector2(b * 2.0, r - b)), TemaUI.AMBRA)
		return
	if quale in [&"giu", &"destra", &"sinistra", &"su", &"levetta_sx", &"levetta_dx", &"l3", &"r3"]:
		draw_circle(c, r, Color(TemaUI.NOTTE, 0.9))
		draw_arc(c, r, 0.0, TAU, 40, TemaUI.OTTONE, tratto, true)
		if quale in [&"levetta_sx", &"levetta_dx"]:
			draw_arc(c, r * 0.66, 0.0, TAU, 32, Color(TemaUI.CARTA, 0.55), _p, true)
	else:
		draw_style_box(KitMenu.stile(Color(TemaUI.NOTTE, 0.9), TemaUI.OTTONE, tratto), Rect2(Vector2(_p, 3.0 * _p), size - Vector2(2.0, 6.0) * _p))
	if nome != "":
		var f: Font = TemaUI.voci()
		var corpo: int = int(15.0 * _p)
		var m: Vector2 = f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo)
		draw_string(f, Vector2(c.x - m.x * 0.5, c.y + f.get_ascent(corpo) * 0.5 - f.get_descent(corpo) * 0.5), nome, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, TemaUI.CREMA)
		return
	# le figure della PlayStation
	var a: float = r * 0.46
	match quale:
		&"giu":
			draw_line(c - Vector2(a, a), c + Vector2(a, a), TemaUI.CREMA, tratto, true)
			draw_line(c + Vector2(-a, a), c + Vector2(a, -a), TemaUI.CREMA, tratto, true)
		&"destra":
			draw_arc(c, a * 1.1, 0.0, TAU, 32, TemaUI.CREMA, tratto, true)
		&"sinistra":
			draw_rect(Rect2(c - Vector2(a, a), Vector2(a, a) * 2.0), TemaUI.CREMA, false, tratto)
		&"su":
			var t: PackedVector2Array = [c + Vector2(0.0, -a * 1.15), c + Vector2(a * 1.1, a * 0.8), c + Vector2(-a * 1.1, a * 0.8), c + Vector2(0.0, -a * 1.15)]
			draw_polyline(t, TemaUI.CREMA, tratto, true)
