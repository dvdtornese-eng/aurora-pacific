extends "res://interfaccia/hud/pezzo.gd"
## La spia degli allarmi sopra gli strumenti, niente cartelli: lo stallo è una lampada con la sua parola; la quota
## bassa è un segno senza scritte, tre frecce rosse che salgono.

var allarme: String = ""      ## "", STALL, PULL UP
var _fase: int = -1


func _init() -> void:
	super()
	visible = false


func metti(a: String, tempo: float) -> void:
	var fase: int = int(tempo * 6.0) % 2
	if a != allarme or (a != "" and fase != _fase):
		allarme = a
		_fase = fase
		visible = a != ""
		queue_redraw()


func testi_stretti() -> PackedStringArray:
	if corpo_per(Traduzioni.t("STALL"), TemaUI.titoli(), 14, dim().x - 34.0) < 0:
		return PackedStringArray(["«%s» non sta nella spia" % Traduzioni.t("STALL")])
	return PackedStringArray()


func _draw() -> void:
	if allarme == "":
		return
	var d: Vector2 = dim()
	if allarme == "PULL UP":
		_tira_su(d)
		return
	var col: Color = AMBRA
	var t: String = Traduzioni.t(allarme)
	var l: float = minf(d.x - 34.0, largo(t, 14, TemaUI.titoli()))
	var w: float = l + 34.0
	var x: float = (d.x - w) / 2.0
	targa(Rect2(x, 0, w, d.y), d.y / 2.0, 0.6)
	disco(Vector2(x + 14, d.y / 2.0), 5.0, col if _fase == 0 else Color(col, 0.35))
	scritta(t, Vector2(x + 24 + l / 2.0, d.y / 2.0), 14, col, l + 1.0)


func _tira_su(d: Vector2) -> void:
	var col: Color = TemaUI.ROSSO if _fase == 0 else Color(TemaUI.ROSSO, 0.45)
	var c: Vector2 = d / 2.0
	targa(Rect2(c.x - 48.0, 0, 96.0, d.y), d.y / 2.0, 0.7)
	for i: int in [-1, 0, 1]:
		var x: float = c.x + i * 27.0
		for y: float in [-3.0, 5.0]:
			spezzata(PackedVector2Array([Vector2(x - 10, c.y + y + 3), Vector2(x, c.y + y - 5), Vector2(x + 10, c.y + y + 3)]), col, 3.4)
