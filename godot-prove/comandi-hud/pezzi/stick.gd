extends "res://pezzi/pezzo.gd"
## Lo stick che nasce sotto il pollice: compare dove si appoggia, non fa parte della disposizione fissa.

var pomello: Vector2 = Vector2.ZERO


func _draw() -> void:
	var c: Vector2 = size / 2.0
	disco(c, 64.0, Color(NOTTE, 0.22))
	anello(c, 63.0, Color(CARTA, 0.5), 1.8)
	anello(c, 54.0, Color(CARTA, 0.16), 1.0)
	for i: int in 4:
		var v: Vector2 = Vector2.UP.rotated(i * PI / 2.0)
		draw_colored_polygon(PackedVector2Array([c + v * 61.0, c + v * 53.0 + v.orthogonal() * 5.0, c + v * 53.0 - v.orthogonal() * 5.0]), Color(CARTA, 0.55))
	disco(c + pomello + Vector2(0, 3), 27.0, Color(0, 0, 0, 0.3))
	disco(c + pomello, 27.0, Color(CARTA, 0.62))
	anello(c + pomello, 26.0, Color(INCHIOSTRO, 0.7), 1.5)
	anello(c + pomello, 16.0, Color(INCHIOSTRO, 0.35), 1.0)
