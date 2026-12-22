extends "res://interfaccia/hud/pezzo.gd"
## Lo stick che nasce sotto il pollice: compare dove si appoggia, non fa parte della disposizione fissa.

var pomello: Vector2 = Vector2.ZERO   ## punti dal centro


func _init() -> void:
	super()
	visible = false


func _base() -> TelaHud.Figura:
	return figura("leva_base", Rect2(-66, -66, 132, 132), func(p: Control) -> void:
		var c: Vector2 = Vector2.ZERO
		p.call(&"disco", c, 64.0, Color(NOTTE, 0.18))
		p.call(&"anello", c, 63.0, Color(CARTA, 0.45), 1.6)
		p.call(&"anello", c, 54.0, Color(CARTA, 0.14), 1.0)
		for i: int in 4:
			var v: Vector2 = Vector2.UP.rotated(i * PI / 2.0)
			p.call(&"poli", PackedVector2Array([c + v * 61.0, c + v * 53.0 + v.orthogonal() * 5.0, c + v * 53.0 - v.orthogonal() * 5.0]), Color(CARTA, 0.5)))


func _manopola() -> TelaHud.Figura:
	return figura("leva_manopola", Rect2(-29, -29, 58, 62), func(p: Control) -> void:
		p.call(&"disco", Vector2(0, 3), 27.0, Color(0, 0, 0, 0.25))
		p.call(&"disco", Vector2.ZERO, 27.0, Color(CARTA, 0.55))
		p.call(&"anello", Vector2.ZERO, 26.0, Color(TemaUI.INCHIOSTRO, 0.7), 1.5)
		p.call(&"anello", Vector2.ZERO, 16.0, Color(TemaUI.INCHIOSTRO, 0.3), 1.0))


func cataloga() -> void:
	_base()
	_manopola()


func _draw() -> void:
	var c: Vector2 = dim() / 2.0
	timbro(_base(), c)
	timbro(_manopola(), c + pomello)
