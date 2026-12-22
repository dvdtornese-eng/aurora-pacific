extends "res://interfaccia/hud/pezzo.gd"
## La carta tonda, muso in su: nemici rossi, amici blu, navi rettangolini. I contatti più lontani stanno sul bordo.

const PORTATA: float = 4000.0

var contatti: PackedVector3Array = PackedVector3Array()   ## x destra e y avanti in raggi, z = 0 nemico, 1 amico, 2 nave nemica, 3 nave amica
var nord: float = 0.0                                     ## angolo del nord sulla carta, rad in senso orario dall'alto


func metti(c: PackedVector3Array, n: float) -> void:
	n = snappedf(n, 0.02)
	if c != contatti or n != nord:
		contatti = c.duplicate()
		nord = n
		queue_redraw()


func _freccia(p: Vector2, s: float, col: Color) -> void:
	poli(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s * 0.75, s * 0.8), p + Vector2(0, s * 0.35), p + Vector2(-s * 0.75, s * 0.8)]), col, Color(0, 0, 0, 0.8), 0.8)


func _draw() -> void:
	var c: Vector2 = dim() / 2.0
	var r: float = dim().x / 2.0 - 4.0
	disco(c + Vector2(0, 2), r + 3.0, Color(0, 0, 0, 0.25))
	disco(c, r + 3.0, Color(OTTONE, 0.9))
	disco(c, r, Color(0.07, 0.17, 0.22, 0.82))
	for q: float in [0.33, 0.66]:
		anello(c, r * q, Color(CARTA, 0.14), 1.0)
	linea(c + Vector2(-r, 0), c + Vector2(r, 0), Color(CARTA, 0.09), 1.0)
	linea(c + Vector2(0, -r), c + Vector2(0, r), Color(CARTA, 0.09), 1.0)
	var s: float = clampf(r * 0.075, 3.5, 5.5)
	for v: Vector3 in contatti:
		var p: Vector2 = c + Vector2(v.x, -v.y).limit_length(0.92) * r
		var col: Color = TemaUI.nemico() if int(v.z) % 2 == 0 else TemaUI.amico()
		if v.z >= 2.0:
			rett(Rect2(p - Vector2(s, s * 0.5), Vector2(s * 2.0, s)), col)
		elif int(v.z) == 0:
			poli(PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)]), col, Color(0, 0, 0, 0.8), 0.8)
		else:
			disco(p, s * 0.8, col)
	_freccia(c, s * 1.5, Color.WHITE)
	scritta("N" if Traduzioni.lingua != "ja" else "北", c + Vector2(sin(nord), -cos(nord)) * (r - 9.0), 11, CREMA)
