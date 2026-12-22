extends "res://interfaccia/hud/pezzo.gd"
## Strumenti tondi di bordo: anemometro (km/h), manetta del motore e altimetro (metri, due lancette).

var tipo: StringName = &"kmh"   ## kmh, motore, alt
var valore: int = -1            ## km/h, percento o metri: si ridisegna solo quando cambia
var rosso: bool = false         ## potenza d'emergenza


func _init() -> void:
	super()
	tondo = true


func metti(v: int, r: bool = false) -> void:
	if v != valore or r != rosso:
		valore = v
		rosso = r
		queue_redraw()


func _p(c: Vector2, a: float, r: float) -> Vector2:
	return c + Vector2(sin(a), -cos(a)) * r   # 0 = in alto, senso orario


func _lancetta(c: Vector2, a: float, lunga: float, coda: float, mezza: float, col: Color) -> void:
	var lato: Vector2 = Vector2(cos(a), sin(a)) * mezza
	var p: PackedVector2Array = PackedVector2Array([_p(c, a, lunga), c + lato, _p(c, a + PI, coda), c - lato])
	var ombra: PackedVector2Array = Transform2D(0.0, Vector2(1.0, 1.6)) * p
	poli(ombra, Color(0, 0, 0, 0.45))
	poli(p, col)


func _draw() -> void:
	var c: Vector2 = dim() / 2.0
	var r: float = dim().x / 2.2
	disco(c + Vector2(0, 2.0), r * 1.1, Color(0, 0, 0, 0.28))
	disco(c, r * 1.1, TemaUI.OTTONE_SCURO)
	disco(c, r * 1.06, OTTONE)
	disco(c, r, TemaUI.QUADRANTE)
	# gli angoli: velocità e motore su tre quarti di giro, altimetro sul giro intero
	var a0: float = 0.0 if tipo == &"alt" else -PI * 0.75
	var a1: float = TAU if tipo == &"alt" else PI * 0.75
	var tacche: int = 50 if tipo == &"alt" else (14 if tipo == &"kmh" else 10)
	var ogni: int = 5 if tipo == &"alt" else 2
	if tipo == &"alt" and r < 34.0:
		tacche = 20
		ogni = 2
	for i: int in tacche + (0 if tipo == &"alt" else 1):
		var a: float = lerpf(a0, a1, float(i) / tacche)
		var grande: bool = i % ogni == 0
		linea(_p(c, a, r * (0.74 if grande else 0.83)), _p(c, a, r * 0.93), Color(CREMA, 1.0 if grande else 0.55), 1.6 if grande else 1.0)
	if tipo == &"motore":
		arco(c, r * 0.88, a1 - PI * 0.5 - PI * 0.2, a1 - PI * 0.5, Color(TemaUI.ROSSO, 0.85), r * 0.1)
		# un'elica al posto della parola: si legge in ogni lingua
		var e: Vector2 = c + Vector2(0, -r * 0.34)
		for i: int in 3:
			var v: Vector2 = Vector2.UP.rotated(i * TAU / 3.0)
			poli(PackedVector2Array([e, e + v * r * 0.24 + v.orthogonal() * r * 0.07, e + v * r * 0.27, e + v * r * 0.22 - v.orthogonal() * r * 0.03]), Color(CREMA, 0.75))
		disco(e, r * 0.05, OTTONE)
	else:
		scritta("KM/H" if tipo == &"kmh" else "M", c + Vector2(0, -r * (0.34 if tipo == &"kmh" else 0.24)), 11, Color(CREMA, 0.75), r * 1.4, null, false)
	# i numeri sul giro solo negli strumenti grandi, e solo dove non coprono l'unità e la finestrella
	if r >= 40.0 and tipo != &"motore":
		var quali: PackedInt32Array = [2, 12] if tipo == &"kmh" else [0, 10, 40]
		for i: int in quali:
			scritta(str(i * 50) if tipo == &"kmh" else str(i / 5), _p(c, lerpf(a0, a1, float(i) / tacche), r * 0.57), 11, CREMA, r, null, false)
	var v: float = maxf(0.0, valore)
	match tipo:
		&"kmh":
			_lancetta(c, lerpf(a0, a1, clampf(v / 700.0, 0.0, 1.0)), r * 0.8, r * 0.16, r * 0.07, TemaUI.LANCETTA)
		&"motore":
			_lancetta(c, lerpf(a0, a1, clampf(v / 100.0 * 0.8 + (0.2 if rosso else 0.0), 0.0, 1.0)), r * 0.8, r * 0.16, r * 0.07, TemaUI.ROSSO if rosso else TemaUI.LANCETTA)
		&"alt":
			_lancetta(c, v / 10000.0 * TAU, r * 0.5, r * 0.12, r * 0.085, CREMA)
			_lancetta(c, fmod(v, 1000.0) / 1000.0 * TAU, r * 0.84, r * 0.18, r * 0.05, TemaUI.LANCETTA)
	disco(c, r * 0.09, OTTONE)
	disco(c, r * 0.035, TemaUI.QUADRANTE)
	# la finestrella col numero
	var testo: String = str(int(v)) + ("%" if tipo == &"motore" else "")
	var corpo: int = 13 if r < 34.0 else 15
	var l: float = largo(testo, corpo, TemaUI.titoli()) + 7.0
	var box: Rect2 = Rect2(c.x - l / 2.0, c.y + r * 0.56 - corpo * 0.6, l, corpo * 1.2)
	rett(box, Color(0.015, 0.02, 0.02, 0.95))
	rett(box, TemaUI.OTTONE_SCURO, false, 1.0)
	scritta(testo, box.get_center(), corpo, TemaUI.ROSSO if rosso else CREMA, l, null, false)
	arco(c, r * 0.9, PI * 1.05, PI * 1.45, Color(1, 1, 1, 0.07), r * 0.12)   # il riflesso del vetro
