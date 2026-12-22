extends "res://pezzi/pezzo.gd"
## I tre tondi in alto: visuale, musica, pausa.

var icona: String = "pausa"
var premuto: bool = false


func _init() -> void:
	tondo = true
	tocco = true


func _draw() -> void:
	var c: Vector2 = size / 2.0
	var r: float = size.x / 2.0
	disco(c + Vector2(0, 2), r - 1.0, Color(0, 0, 0, 0.25))
	disco(c, r - 1.0, Color(AMBRA, 0.7) if premuto else Color(NOTTE, 0.62))
	anello(c, r - 1.5, Color(CARTA, 0.65), 1.8)
	anello(c, r - 4.5, Color(NOTTE, 0.7), 2.0)
	match icona:
		"pausa":
			draw_rect(Rect2(c + Vector2(-7, -8), Vector2(4.5, 16)), CREMA)
			draw_rect(Rect2(c + Vector2(2.5, -8), Vector2(4.5, 16)), CREMA)
		"visuale":
			var su: PackedVector2Array = PackedVector2Array()
			var giu: PackedVector2Array = PackedVector2Array()
			for i: int in 21:
				var t: float = i / 20.0
				var x: float = lerpf(-12.0, 12.0, t)
				var y: float = 7.5 * sin(PI * t)
				su.append(c + Vector2(x, -y))
				giu.append(c + Vector2(x, y))
			draw_polyline(su, CREMA, 2.0, true)
			draw_polyline(giu, CREMA, 2.0, true)
			disco(c, 3.6, CREMA)
		"musica":
			draw_polyline(PackedVector2Array([c + Vector2(-4, 6), c + Vector2(-4, -8), c + Vector2(8, -11), c + Vector2(8, 3)]), CREMA, 2.0, true)
			disco(c + Vector2(-7, 6.5), 3.6, CREMA)
			disco(c + Vector2(5, 3.5), 3.6, CREMA)
