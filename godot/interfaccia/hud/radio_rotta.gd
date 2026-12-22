extends "res://interfaccia/hud/pezzo.gd"
## La radio guasta, al posto della striscia: un altoparlante incrinato, senza scritte.


func _init() -> void:
	super()
	tondo = true


func _draw() -> void:
	var c: Vector2 = dim() / 2.0
	var r: float = dim().x / 2.0 - 2.0
	disco(c, r + 2.0, Color(OTTONE, 0.9))
	disco(c, r, TemaUI.QUADRANTE)
	var col: Color = Color(CREMA, 0.9 if lampo() else 0.35)
	poli(PackedVector2Array([c + Vector2(-10, -4), c + Vector2(-5, -4), c + Vector2(2, -10), c + Vector2(2, 10),
			c + Vector2(-5, 4), c + Vector2(-10, 4)]), col)
	for i: int in [1, 2]:
		arco(c + Vector2(2, 0), 4.0 * i + 1.0, -0.8, 0.8, col, 1.6)
	incrinature(c, r)
