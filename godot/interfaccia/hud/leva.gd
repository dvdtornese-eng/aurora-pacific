extends "res://interfaccia/hud/pezzo.gd"
## La manetta: si trascina col pollice e resta dove la si lascia. In alto, rossa, quando il turbo è premuto.

var valore: float = -1.0
var emergenza: bool = false


func _init() -> void:
	super()
	tocco = true


func metti(v: float, e: bool) -> void:
	v = snappedf(v, 0.01)
	if v != valore or e != emergenza:
		valore = v
		emergenza = e
		queue_redraw()


func _draw() -> void:
	var d: Vector2 = dim()
	targa(Rect2(Vector2.ZERO, d), 22.0, 0.45)
	var x: float = d.x / 2.0
	var su: float = 14.0
	var giu: float = d.y - 14.0
	linea(Vector2(x, su), Vector2(x, giu), Color(0, 0, 0, 0.6), 5.0)
	var y: float = lerpf(giu, su, clampf(valore, 0.0, 1.0))
	var col: Color = TemaUI.ROSSO if emergenza else AMBRA
	linea(Vector2(x, giu), Vector2(x, y), col, 3.0)
	for i: int in 5:
		var t: float = lerpf(su, giu, i / 4.0)
		linea(Vector2(x - 13, t), Vector2(x - 7, t), Color(CARTA, 0.45), 1.0)
		linea(Vector2(x + 7, t), Vector2(x + 13, t), Color(CARTA, 0.45), 1.0)
	# il pomello: una manopola di ottone
	rett(Rect2(x - 17, y - 8, 34, 18), Color(0, 0, 0, 0.3))
	poli(PackedVector2Array([Vector2(x - 17, y - 6), Vector2(x - 13, y - 10), Vector2(x + 13, y - 10), Vector2(x + 17, y - 6),
		Vector2(x + 17, y + 6), Vector2(x + 13, y + 10), Vector2(x - 13, y + 10), Vector2(x - 17, y + 6)]), OTTONE, TemaUI.OTTONE_SCURO, 1.2)
	for i: int in [-4, 0, 4]:
		linea(Vector2(x - 11, y + i), Vector2(x + 11, y + i), TemaUI.OTTONE_SCURO, 1.2)
