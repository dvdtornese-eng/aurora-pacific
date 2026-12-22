extends "res://pezzi/pezzo.gd"
## Anemometro (km/h), bussola con la prua (HDG) e altimetro (metri, due lancette), come in PAC/src/hud.js.

var tipo: String = "kmh"   # kmh | hdg | alt
var valore: float = 0.0
var rosa: String = "NESW"


func _init() -> void:
	tondo = true


func _p(c: Vector2, a: float, r: float) -> Vector2:
	return c + Vector2(sin(a), -cos(a)) * r   # 0 = in alto, senso orario


func _lancetta(c: Vector2, a: float, lunga: float, coda: float, largo: float, col: Color) -> void:
	var lato: Vector2 = Vector2(cos(a), sin(a)) * largo
	var p: PackedVector2Array = PackedVector2Array([_p(c, a, lunga), c + lato, _p(c, a + PI, coda), c - lato])
	var ombra: PackedVector2Array = PackedVector2Array()
	for v: Vector2 in p:
		ombra.append(v + Vector2(1.2, 1.8))
	draw_colored_polygon(ombra, Color(0, 0, 0, 0.5))
	draw_colored_polygon(p, col)
	p.append(p[0])
	draw_polyline(p, Color(col, 0.9), 0.8, true)


## La finestrella col numero: `dy` è la sua distanza dal perno, in raggi.
func _finestra(c: Vector2, r: float, testo: String, dy: float) -> void:
	var corpo: int = maxi(10, int(round(r * 0.28)))
	var w: float = TITOLO.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x + r * 0.14
	var rett: Rect2 = Rect2(c.x - w / 2.0, c.y + r * dy - corpo * 0.6, w, corpo * 1.2)
	draw_rect(rett, Color(0.015, 0.023, 0.023, 0.95))
	draw_rect(rett, OTTONE_SCURO, false, 1.0)
	scritta(testo, rett.get_center(), corpo, CREMA, w, TITOLO, 8, false)


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var r: float = size.x / 2.0 / 1.1
	disco(c + Vector2(0, 2.5), r * 1.1, Color(0, 0, 0, 0.3))
	disco(c, r * 1.1, OTTONE_SCURO)
	disco(c, r * 1.065, OTTONE)
	draw_arc(c, r * 1.05, PI * 0.9, PI * 1.6, 24, Color("e2c58f"), r * 0.05, true)
	disco(c, r, QUADRANTE)
	anello(c, r * 0.985, Color(0, 0, 0, 0.6), r * 0.05)
	for i: int in 4:
		disco(_p(c, PI / 4.0 + i * PI / 2.0, r * 1.055), maxf(1.0, r * 0.03), QUADRANTE)
	if tipo == "hdg":
		_bussola(c, r)
	else:
		_quadrante_con_tacche(c, r)
	if tipo != "hdg":
		disco(c, r * 0.09, OTTONE)
		disco(c, r * 0.035, QUADRANTE)
	draw_arc(c, r * 0.9, PI * 1.05, PI * 1.45, 16, Color(1, 1, 1, 0.07), r * 0.12, true)   # il vetro


func _quadrante_con_tacche(c: Vector2, r: float) -> void:
	var kmh: bool = tipo == "kmh"
	var a0: float = -PI * 0.75 if kmh else 0.0
	var a1: float = PI * 0.75 if kmh else TAU * 0.9
	var n: int = 14 if kmh else 50
	var ogni: int = 2 if kmh else 5
	for i: int in n + 1:
		var a: float = a0 + (a1 - a0) * i / n
		var grande: bool = i % ogni == 0
		draw_line(_p(c, a, r * (0.76 if grande else 0.85)), _p(c, a, r * 0.93), Color(CREMA, 1.0 if grande else 0.65), 1.8 if grande else 1.0, true)
	# sul telefono (quadranti piccoli) niente numeri sul giro: restano le tacche, l'unità e il numero grande sotto
	var numeri: bool = r >= 30.0
	var cifre: int = maxi(8, int(round(r * 0.21)))
	var unita: int = maxi(7, int(round(r * 0.2)))
	scritta("KM/H" if kmh else "ALT M", c + Vector2(0, r * (0.25 if numeri else 0.2)), unita, Color(CREMA, 0.7), r * 1.3, TITOLO, 6, false)
	if numeri:
		var quali: PackedInt32Array = PackedInt32Array([0, 4, 8, 12] if kmh else [0, 2, 8])
		for i: int in quali:
			var a_n: float = a0 + (a1 - a0) * i / n if kmh else TAU * i / 10.0
			scritta(str(i * 50) if kmh else str(i), _p(c, a_n, r * (0.6 if kmh and (i == 0 or i == 12) else 0.56)), cifre, CREMA, r, TITOLO, 7, false)
	if kmh:
		_lancetta(c, a0 + (a1 - a0) * clampf(valore / 700.0, 0.0, 1.0), r * 0.82, r * 0.16, r * 0.07, LANCETTA)
		_finestra(c, r, str(int(round(valore))), 0.6 if numeri else 0.65)
	else:
		_lancetta(c, valore / 10000.0 * TAU, r * 0.52, r * 0.12, r * 0.09, CREMA)
		_lancetta(c, fmod(valore, 1000.0) / 1000.0 * TAU, r * 0.86, r * 0.18, r * 0.055, LANCETTA)
		_finestra(c, r, str(int(round(valore))), 0.57 if numeri else 0.65)


func _bussola(c: Vector2, r: float) -> void:
	var giro: float = -deg_to_rad(valore)
	for i: int in 36:
		var a: float = giro + i * PI / 18.0
		draw_line(_p(c, a, r * (0.8 if i % 3 == 0 else 0.87)), _p(c, a, r * 0.94), CREMA, 1.8 if i % 9 == 0 else 1.0, true)
	for i: int in 4:
		var a2: float = giro + i * PI / 2.0
		draw_set_transform(_p(c, a2, r * 0.6), a2)
		scritta(rosa[i], Vector2.ZERO, maxi(8, int(round(r * 0.3))), LANCETTA if i == 0 else CREMA, r, TITOLO, 7, false)
		draw_set_transform(Vector2.ZERO)
	# la prua in gradi al centro, dentro il giro delle lettere; la linea di fede in alto
	_finestra(c, r, "%03d" % (int(round(valore)) % 360), 0.0)
	draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r * 0.74), c + Vector2(-r * 0.11, -r * 0.99), c + Vector2(r * 0.11, -r * 0.99)]), LANCETTA)
