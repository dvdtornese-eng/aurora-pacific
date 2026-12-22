extends "res://interfaccia/hud/pezzo.gd"
## La sagoma del proprio aereo: compare solo se qualcosa è rotto. Legge Menomazioni (1 = intatto).

var parti: PackedFloat32Array = [1.0, 1.0, 1.0, 1.0, 1.0]   ## ala sinistra, ala destra, motore, coda, pilota


func metti(p: PackedFloat32Array) -> void:
	if p != parti:
		parti = p
		queue_redraw()


func _colore(v: float) -> Color:
	if v > 0.999:
		return Color(CARTA, 0.55)
	return AMBRA if v > 0.5 else TemaUI.ROSSO


func _draw() -> void:
	var d: Vector2 = dim()
	targa(Rect2(Vector2.ZERO, d), 6.0, 0.45)
	var c: Vector2 = d / 2.0
	var s: float = d.x / 56.0
	var scura: Color = Color(0, 0, 0, 0.7)
	for lato: int in [-1, 1]:
		poli(Transform2D(0.0, Vector2(s, s), 0.0, c) * PackedVector2Array([Vector2(4 * lato, -7), Vector2(23 * lato, -2), Vector2(23 * lato, 4), Vector2(4 * lato, 5)]),
			_colore(parti[0 if lato < 0 else 1]), scura)
	poli(Transform2D(0.0, Vector2(s, s), 0.0, c) * PackedVector2Array([Vector2(-4, -19), Vector2(4, -19), Vector2(5, -7), Vector2(-5, -7)]), _colore(parti[2]), scura)
	poli(Transform2D(0.0, Vector2(s, s), 0.0, c) * PackedVector2Array([Vector2(-5, -6), Vector2(5, -6), Vector2(3, 12), Vector2(-3, 12)]), _colore(parti[4]), scura)
	poli(Transform2D(0.0, Vector2(s, s), 0.0, c) * PackedVector2Array([Vector2(-3, 12), Vector2(3, 12), Vector2(11, 17), Vector2(11, 20), Vector2(-11, 20), Vector2(-11, 17)]), _colore(parti[3]), scura)
