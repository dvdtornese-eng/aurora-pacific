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


## le sagome delle parti, per una sagoma larga 56: ala sinistra, ala destra, motore, coda, pilota
func _sagoma(parte: int) -> PackedVector2Array:
	match parte:
		0, 1:
			var lato: float = -1.0 if parte == 0 else 1.0
			return PackedVector2Array([Vector2(4 * lato, -7), Vector2(23 * lato, -2), Vector2(23 * lato, 4), Vector2(4 * lato, 5)])
		2:
			return PackedVector2Array([Vector2(-4, -19), Vector2(4, -19), Vector2(5, -7), Vector2(-5, -7)])
		3:
			return PackedVector2Array([Vector2(-3, 12), Vector2(3, 12), Vector2(11, 17), Vector2(11, 20), Vector2(-11, 20), Vector2(-11, 17)])
	return PackedVector2Array([Vector2(-5, -6), Vector2(5, -6), Vector2(3, 12), Vector2(-3, 12)])


## il pieno (bianco, da tingere) o il bordo scuro di una parte
func _parte(parte: int, s: float, bordo: bool) -> TelaHud.Figura:
	var punti: PackedVector2Array = Transform2D(0.0, Vector2(s, s), 0.0, Vector2.ZERO) * _sagoma(parte)
	var lato: float = 25.0 * s
	return figura("parte|%d|%.2f|%d" % [parte, s, int(bordo)], Rect2(-lato, -lato, lato * 2.0, lato * 2.0), func(p: Control) -> void:
		if bordo:
			var chiuso: PackedVector2Array = punti.duplicate()
			chiuso.append(punti[0])
			p.call(&"spezzata", chiuso, Color(0, 0, 0, 0.7), 1.0)
		else:
			p.call(&"poli", punti, Color.WHITE))


func cataloga() -> void:
	targa_figura(6.0, 0.45)
	for i: int in 5:
		_parte(i, dim().x / 56.0, false)
		_parte(i, dim().x / 56.0, true)


func _draw() -> void:
	var d: Vector2 = dim()
	lastra(Rect2(Vector2.ZERO, d), 6.0, 0.45)
	var s: float = d.x / 56.0
	# l'ordine di `parti`: le ali, il motore, il pilota sotto la coda
	for i: int in [0, 1, 2, 4, 3]:
		timbro(_parte(i, s, false), d / 2.0, _colore(parti[i]))
		timbro(_parte(i, s, true), d / 2.0)
