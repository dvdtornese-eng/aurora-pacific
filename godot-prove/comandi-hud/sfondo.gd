extends Control
## SFONDO DI PROVA: cielo e mare a gradiente per vedere l'HUD su chiaro e scuro. Non è il mondo del gioco.


func _fascia(y0: float, y1: float, c0: Color, c1: Color) -> void:
	draw_polygon(PackedVector2Array([Vector2(0, y0), Vector2(size.x, y0), Vector2(size.x, y1), Vector2(0, y1)]),
		PackedColorArray([c0, c0, c1, c1]))


func _draw() -> void:
	var o: float = size.y * 0.46
	_fascia(0.0, o * 0.6, Color("2c5f93"), Color("6c9fc4"))
	_fascia(o * 0.6, o, Color("6c9fc4"), Color("d9e3dd"))
	_fascia(o, o + (size.y - o) * 0.12, Color("7fa9b4"), Color("35707f"))
	_fascia(o + (size.y - o) * 0.12, size.y, Color("35707f"), Color("0c2a36"))
