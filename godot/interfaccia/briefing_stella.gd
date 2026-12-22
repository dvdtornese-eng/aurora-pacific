class_name StellaUI
extends Control
## Una stella disegnata (nei caratteri non c'è sempre): piena d'ambra se presa, altrimenti solo il contorno.

var piena: bool:
	set(v):
		piena = v
		queue_redraw()


func _init(presa: bool = false, lato: float = 16.0) -> void:
	piena = presa
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(lato, lato)
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN


func _draw() -> void:
	var centro: Vector2 = size * 0.5
	var r: float = minf(size.x, size.y) * 0.52
	var punti: PackedVector2Array = []
	for i: int in 10:
		punti.append(centro + Vector2.from_angle(-PI / 2.0 + i * PI / 5.0) * (r if i % 2 == 0 else r * 0.44))
	if piena:
		draw_colored_polygon(punti, TemaUI.AMBRA)
	punti.append(punti[0])
	draw_polyline(punti, TemaUI.OTTONE_SCURO if piena else Color(TemaUI.SPENTO, 0.85), maxf(1.0, r * 0.11), true)


## una riga «stella + condizione», come la usano menu, briefing e debriefing; `corpo` è in punti
static func riga(testo: String, presa: bool, corpo: float, p: float) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", int(8.0 * p))
	h.add_child(StellaUI.new(presa, (corpo + 4.0) * p))
	var l: Label = RigheMenu.testo(testo, p, corpo, TemaUI.CREMA)
	h.add_child(l)
	return h


## le tre stelle in fila (menu)
static func fila(prese: Array, lato: float, p: float) -> HBoxContainer:
	var h: HBoxContainer = HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", int(3.0 * p))
	for i: int in 3:
		h.add_child(StellaUI.new(i < prese.size() and int(prese[i]) > 0, lato * p))
	return h
