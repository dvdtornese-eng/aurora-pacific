extends "res://interfaccia/hud/pezzo.gd"
## La spia degli allarmi sopra gli strumenti: stallo o quota bassa. Una piccola lampada che pulsa, niente cartelli.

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
	for a: String in ["STALL", "PULL UP"]:
		if corpo_per(Traduzioni.t(a), TemaUI.titoli(), 14, dim().x - 34.0) < 0:
			return PackedStringArray(["«%s» non sta nella spia" % Traduzioni.t(a)])
	return PackedStringArray()


func _draw() -> void:
	if allarme == "":
		return
	var d: Vector2 = dim()
	var col: Color = TemaUI.ROSSO if allarme == "PULL UP" else AMBRA
	var t: String = Traduzioni.t(allarme)
	var l: float = minf(d.x - 34.0, largo(t, 14, TemaUI.titoli()))
	var w: float = l + 34.0
	var x: float = (d.x - w) / 2.0
	targa(Rect2(x, 0, w, d.y), d.y / 2.0, 0.6)
	disco(Vector2(x + 14, d.y / 2.0), 5.0, col if _fase == 0 else Color(col, 0.35))
	scritta(t, Vector2(x + 24 + l / 2.0, d.y / 2.0), 14, col, l + 1.0)
