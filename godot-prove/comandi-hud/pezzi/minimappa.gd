extends "res://pezzi/pezzo.gd"
## La carta nautica tonda, muso in su. I DATI SONO DI PROVA (isole e contatti fissi): la carta vera la cuocerà il mondo.

const ROSA_AEREO: PackedVector2Array = [Vector2(0, -1), Vector2(0.16, -0.4), Vector2(1, 0.02), Vector2(1, 0.2), Vector2(0.16, 0.14),
	Vector2(0.12, 0.62), Vector2(0.4, 0.82), Vector2(-0.4, 0.82), Vector2(-0.12, 0.62), Vector2(-0.16, 0.14), Vector2(-1, 0.2),
	Vector2(-1, 0.02), Vector2(-0.16, -0.4)]

var raggio: float = 58.0


func _init() -> void:
	tondo = false


func _aereo(p: Vector2, s: float, ang: float, col: Color) -> void:
	var punti: PackedVector2Array = PackedVector2Array()
	for v: Vector2 in ROSA_AEREO:
		punti.append(p + v.rotated(ang) * s)
	draw_colored_polygon(punti, col)
	punti.append(punti[0])
	draw_polyline(punti, Color(0.03, 0.05, 0.07, 0.85), 1.0, true)


func _isola(c: Vector2, centro: Vector2, rx: float, ry: float, giro: float, ondula: float) -> void:
	var terra: PackedVector2Array = PackedVector2Array()
	var reef: PackedVector2Array = PackedVector2Array()
	for i: int in 40:
		var a: float = TAU * i / 40.0
		var k: float = 1.0 + ondula * sin(a * 3.0 + giro * 4.0) + ondula * 0.6 * sin(a * 5.0)
		var v: Vector2 = Vector2(cos(a) * rx, sin(a) * ry).rotated(giro) * k * raggio
		terra.append(c + centro * raggio + v)
		reef.append(c + centro * raggio + v * 1.55)
	draw_colored_polygon(reef, Color("3a8086"))
	draw_colored_polygon(terra, Color("c4b484"))
	terra.append(terra[0])
	draw_polyline(terra, Color("4a3b24"), 1.0, true)


func _draw() -> void:
	var c: Vector2 = Vector2(size.x / 2.0, size.y - raggio - 4.0)
	var r: float = raggio
	disco(c + Vector2(0, 3), r + 4.0, Color(0, 0, 0, 0.3))
	disco(c, r + 4.0, OTTONE)
	disco(c, r + 1.0, OTTONE_SCURO)
	disco(c, r, Color("1b3c48"))
	for k: float in [0.34, 0.67]:
		anello(c, r * k, Color(CARTA, 0.16), 1.0)
	draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), Color(CARTA, 0.10), 1.0)
	draw_line(c + Vector2(0, -r), c + Vector2(0, r), Color(CARTA, 0.10), 1.0)
	_isola(c, Vector2(0.30, 0.22), 0.20, 0.13, 0.4, 0.10)
	_isola(c, Vector2(-0.14, 0.45), 0.10, 0.08, 1.7, 0.12)
	_isola(c, Vector2(-0.52, -0.38), 0.11, 0.07, -0.6, 0.14)
	draw_line(c + Vector2(0.21, 0.24) * r, c + Vector2(0.40, 0.19) * r, Color("4a3b24"), 2.2, true)   # la pista
	_aereo(c + Vector2(0.28, -0.56) * r, r * 0.09, PI * 0.9, ROSSO)
	_aereo(c + Vector2(0.46, -0.46) * r, r * 0.09, PI * 0.86, ROSSO)
	_aereo(c + Vector2(0.12, -0.42) * r, r * 0.09, PI * 1.02, ROSSO)
	_aereo(c + Vector2(-0.26, 0.14) * r, r * 0.09, 0.1, BLU_AMICO)
	_aereo(c + Vector2(0.24, 0.10) * r, r * 0.09, -0.1, BLU_AMICO)
	# il giocatore, muso in su
	_aereo(c, r * 0.14, 0.0, Color.WHITE)
	scritta("N", c + Vector2(0, -r * 0.83), maxi(9, int(r * 0.19)), CREMA)
	scritta("5 KM", c + Vector2(0, -r - 11.0), 10, CREMA)
