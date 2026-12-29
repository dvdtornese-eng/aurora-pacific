extends "res://interfaccia/hud/pezzo.gd"
## La spia degli allarmi sopra gli strumenti, niente cartelli: lo stallo è una lampada con la sua parola; la quota
## bassa è un segno senza scritte, tre frecce rosse che salgono; l'aereo in fiamme, una fiamma con le frecce che scendono:
## è picchiando che si spegne.

const FUOCO: Color = Color(1.0, 0.5, 0.16)

const PAROLE: Array[String] = ["STALL", "MAP LIMIT", "MAX ALTITUDE"]

var allarme: String = ""      ## "", STALL, PULL UP, FIRE; nella Battaglia aperta anche MAP LIMIT e MAX ALTITUDE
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
	var v: PackedStringArray = []
	for p: String in PAROLE:
		if corpo_per(Traduzioni.t(p), TemaUI.titoli(), 14, dim().x - 34.0) < 0:
			v.append("«%s» non sta nella spia" % Traduzioni.t(p))
	return v


## tre frecce in su, una sopra l'altra, da tingere di rosso
func _frecce() -> TelaHud.Figura:
	return figura("tira_su", Rect2(-42, -14, 84, 28), func(p: Control) -> void:
		for i: int in [-1, 0, 1]:
			var x: float = i * 27.0
			for y: float in [-3.0, 5.0]:
				p.call(&"spezzata", PackedVector2Array([Vector2(x - 10, y + 3), Vector2(x, y - 5), Vector2(x + 10, y + 3)]), Color.WHITE, 3.4))


## una fiamma fra due coppie di frecce in giù
func _fiamma() -> TelaHud.Figura:
	return figura("brucia", Rect2(-42, -14, 84, 28), func(p: Control) -> void:
		p.call(&"poli", PackedVector2Array([Vector2(1, -12), Vector2(5, -5), Vector2(8, 2), Vector2(7, 8), Vector2(3, 12), Vector2(-3, 12),
			Vector2(-7, 8), Vector2(-8, 2), Vector2(-5, -3), Vector2(-2, 1), Vector2(-1, -5)]), Color.WHITE)
		for x: float in [-27.0, 27.0]:
			for y: float in [-3.0, 5.0]:
				p.call(&"spezzata", PackedVector2Array([Vector2(x - 10, y - 5), Vector2(x, y + 3), Vector2(x + 10, y - 5)]), Color.WHITE, 3.4))


func cataloga() -> void:
	var h: float = dim().y
	_fiamma()
	targa_figura(h / 2.0, 0.6)
	targa_figura(h / 2.0, 0.7)
	_frecce()
	tondo_figura(5.0)
	for parola_sua: String in PAROLE:
		var t: String = Traduzioni.t(parola_sua)
		var c: int = corpo_per(t, TemaUI.titoli(), 14, minf(dim().x - 34.0, largo(t, 14, TemaUI.titoli())) + 1.0)
		tela.parola(t, c if c > 0 else int(TemaUI.CORPO_MINIMO), TemaUI.titoli(), true)


func _draw() -> void:
	if allarme == "":
		return
	var d: Vector2 = dim()
	if allarme == "PULL UP":
		var rosso: Color = TemaUI.ROSSO if _fase == 0 else Color(TemaUI.ROSSO, 0.45)
		lastra(Rect2(d.x / 2.0 - 48.0, 0, 96.0, d.y), d.y / 2.0, 0.7)
		timbro(_frecce(), d / 2.0, rosso)
		return
	if allarme == "FIRE":
		lastra(Rect2(d.x / 2.0 - 48.0, 0, 96.0, d.y), d.y / 2.0, 0.7)
		timbro(_fiamma(), d / 2.0, FUOCO if _fase == 0 else Color(FUOCO, 0.45))
		return
	var col: Color = AMBRA
	var t: String = Traduzioni.t(allarme)
	var l: float = minf(d.x - 34.0, largo(t, 14, TemaUI.titoli()))
	var w: float = l + 34.0
	var x: float = (d.x - w) / 2.0
	lastra(Rect2(x, 0, w, d.y), d.y / 2.0, 0.6)
	tondo_pieno(Vector2(x + 14, d.y / 2.0), 5.0, col if _fase == 0 else Color(col, 0.35))
	parola(t, Vector2(x + 24 + l / 2.0, d.y / 2.0), 14, col, l + 1.0)
