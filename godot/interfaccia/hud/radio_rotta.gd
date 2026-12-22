extends "res://interfaccia/hud/pezzo.gd"
## La radio guasta, al posto della striscia: un altoparlante incrinato, senza scritte.


func _init() -> void:
	super()
	tondo = true


func _faccia(acceso: bool) -> TelaHud.Figura:
	var r: float = dim().x / 2.0 - 2.0
	return figura("radio_rotta|%.2f|%d" % [r, int(acceso)], Rect2(-r - 4.0, -r - 4.0, r * 2.0 + 8.0, r * 2.0 + 8.0), func(p: Control) -> void:
		var c: Vector2 = Vector2.ZERO
		p.call(&"disco", c, r + 2.0, Color(OTTONE, 0.9))
		p.call(&"disco", c, r, TemaUI.QUADRANTE)
		var col: Color = Color(CREMA, 0.9 if acceso else 0.35)
		p.call(&"poli", PackedVector2Array([c + Vector2(-10, -4), c + Vector2(-5, -4), c + Vector2(2, -10), c + Vector2(2, 10),
				c + Vector2(-5, 4), c + Vector2(-10, 4)]), col)
		for i: int in [1, 2]:
			p.call(&"arco", c + Vector2(2, 0), 4.0 * i + 1.0, -0.8, 0.8, col, 1.6)
		p.call(&"incrinature", c, r))


func cataloga() -> void:
	for acceso: bool in [false, true]:
		_faccia(acceso)


func _draw() -> void:
	timbro(_faccia(lampo()), dim() / 2.0)
