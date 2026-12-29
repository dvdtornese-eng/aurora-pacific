extends Control
## La parte giocosa della scuola di volo (Davide, 22/12: «gira a sinistra, gira a destra con la freccetta, molto giocareccia, piacevole»):
## il pollice fantasma che fa vedere il gesto, i due tocchetti della schivata, il tasto o la leva per chi non ha lo schermo a tocco,
## e i coriandoli quando il gesto riesce. Tutto disegnato su un foglio sopra la scena: non prende tocchi.

const VERDE: Color = Color("30d158")
const GIRO: float = 1.5              ## s: quanto dura una ripetizione del gesto fantasma
const CORSA: float = 72.0            ## punti: quanto trascina il pollice fantasma (lo stick pieno è 64)
const POLLICE: float = 22.0          ## punti: raggio del polpastrello
const CORIANDOLI: int = 40
const VITA: float = 1.1
const TASTI: Dictionary[String, String] = {"sinistra": "A  ←", "destra": "D  →", "su": "W  ↑", "giu": "S  ↓", "turbo": "SHIFT", "schivata": "E",
	"mira": "SPACE", "curva": "SPACE"}
const BOTTONI: Dictionary[String, StringName] = {"turbo": &"r2", "schivata": &"sinistra", "mira": &"giu", "curva": &"giu"}   ## posizione sul controller (TastoPad)
const VERSI: Dictionary[String, Vector2] = {"sinistra": Vector2.LEFT, "destra": Vector2.RIGHT, "su": Vector2.UP, "giu": Vector2.DOWN}

var gesto: String = ""               ## "" = niente da mostrare
var in_mano: String = "dito"         ## dito, tasti, pad
var mancino: bool = false
var turbo: Rect2 = Rect2()           ## dove sta il tasto TURBO, sullo schermo
var punto: float = 1.0

var _glifo: TastoPad = null
var _t: float = 0.0
var _coriandoli: Array[Dictionary] = []
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	for i: int in range(_coriandoli.size() - 1, -1, -1):
		var c: Dictionary = _coriandoli[i]
		c["vita"] = float(c["vita"]) - delta
		if float(c["vita"]) <= 0.0:
			_coriandoli.remove_at(i)
			continue
		c["vel"] = (c["vel"] as Vector2) * (1.0 - 1.6 * delta) + Vector2(0, 520.0 * punto * delta)
		c["p"] = (c["p"] as Vector2) + (c["vel"] as Vector2) * delta
		c["giro"] = float(c["giro"]) + float(c["ruota"]) * delta
	_glifo_del_pad()
	queue_redraw()


## il tasto da premere, disegnato come sta scritto sul controller in mano (sulla PlayStation «X» è lo sparo, non la schivata)
func _glifo_del_pad() -> void:
	var quale: StringName = BOTTONI.get(gesto, &"") if in_mano == "pad" else &""
	if _glifo != null and _glifo.quale != quale:
		_glifo.free()
		_glifo = null
	if quale == &"":
		return
	if _glifo == null:
		_glifo = TastoPad.new(quale, TastoPad.marca_in_uso(), punto * 1.3)
		add_child(_glifo)
	_glifo.size = _glifo.custom_minimum_size
	_glifo.position = posto() - _glifo.size * 0.5


## il gesto è riuscito: coriandoli dai due fianchi del riquadro e verso fuori, così la scritta resta leggibile
func scoppia(riquadro: Rect2) -> void:
	var colori: Array[Color] = [VERDE, TemaUI.AMBRA, TemaUI.CREMA, TemaUI.CIELO]
	for i: int in CORIANDOLI:
		var lato: float = -1.0 if i % 2 == 0 else 1.0
		var da: Vector2 = riquadro.get_center() + Vector2(lato * (riquadro.size.x * 0.5 + 4.0 * punto), _caso.randf_range(-0.5, 0.5) * riquadro.size.y)   # appena fuori dal bordo, non sopra
		var a: float = _caso.randf_range(-1.25, 0.5)      # in su o poco in giù, mai verso l'interno
		var v: float = _caso.randf_range(90.0, 330.0) * punto
		_coriandoli.append({"p": da, "vel": Vector2(lato * cos(a), sin(a)) * v, "colore": colori[i % colori.size()],
			"giro": a, "ruota": _caso.randf_range(-9.0, 9.0), "vita": VITA * _caso.randf_range(0.6, 1.0)})


func coriandoli() -> int:
	return _coriandoli.size()


## quanti coriandoli stanno sopra il riquadro: la scritta deve restare libera
func coriandoli_sopra(riquadro: Rect2) -> int:
	var quanti: int = 0
	for c: Dictionary in _coriandoli:
		if riquadro.has_point(c["p"]):
			quanti += 1
	return quanti


func _draw() -> void:
	for c: Dictionary in _coriandoli:
		draw_set_transform(c["p"], c["giro"])
		var colore: Color = c["colore"]
		colore.a = clampf(float(c["vita"]) * 2.5, 0.0, 1.0)
		draw_rect(Rect2(Vector2(-4, -2.5) * punto, Vector2(8, 5) * punto), colore)
	draw_set_transform(Vector2.ZERO)
	if gesto == "":
		return
	match in_mano:
		"dito": _dito()
		"tasti": _tasto()
		_: _leva()


## dove si mostra il gesto: in basso, dalla parte del pollice che pilota
func posto() -> Vector2:
	var alto: bool = size.y > size.x
	var x: float = size.x * (0.26 if alto else 0.17)
	return Vector2(size.x - x if mancino else x, size.y * (0.77 if alto else 0.66))


func _dito() -> void:
	if VERSI.has(gesto):
		var da: Vector2 = posto()
		var verso: Vector2 = VERSI[gesto]
		var f: float = fmod(_t, GIRO) / GIRO
		var avanti: float = smoothstep(0.18, 0.66, f)
		var alfa: float = smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.86, 1.0, f))
		var qui: Vector2 = da + verso * CORSA * punto * avanti
		draw_arc(da, 34.0 * punto, 0.0, TAU, 40, Color(TemaUI.CREMA, 0.35 * alfa), 2.0 * punto, true)
		if avanti > 0.02:
			draw_line(da, qui, Color(TemaUI.CREMA, 0.45 * alfa), 10.0 * punto, true)
		_polpastrello(qui, alfa)
		# la punta che dice dove andare, oltre la corsa
		var punta: Vector2 = da + verso * (CORSA + POLLICE + 18.0) * punto
		var lato: Vector2 = verso.orthogonal() * 13.0 * punto
		draw_colored_polygon(PackedVector2Array([punta + verso * 15.0 * punto, punta + lato, punta - lato]), Color(VERDE, 0.9 * alfa))
	elif gesto == "turbo" and turbo.size.x > 0.0:
		var c: Vector2 = turbo.get_center()
		var r: float = turbo.size.x / 2.0
		for i: int in 2:
			var f: float = fmod(_t * 0.9 + i * 0.5, 1.0)
			draw_arc(c, r * (1.05 + 0.55 * f), 0.0, TAU, 48, Color(VERDE, 1.0 - f), 4.0 * punto, true)
		_polpastrello(c, 0.55 + 0.25 * sin(_t * 3.0))
	elif gesto == "schivata":
		var alto: bool = size.y > size.x
		var x: float = size.x * (0.82 if alto else 0.74)
		var c: Vector2 = Vector2(size.x - x if mancino else x, size.y * (0.76 if alto else 0.52))
		var f: float = fmod(_t, 1.3)
		for colpo: float in [0.0, 0.26]:
			var d: float = f - colpo
			if d >= 0.0 and d < 0.45:
				draw_arc(c, (POLLICE + 46.0 * d) * punto, 0.0, TAU, 40, Color(VERDE, 1.0 - d / 0.45), 4.0 * punto, true)
		var giu: bool = (f < 0.12) or (f >= 0.26 and f < 0.38)
		_polpastrello(c, 0.95 if giu else 0.45)


func _polpastrello(c: Vector2, alfa: float) -> void:
	draw_circle(c, POLLICE * punto, Color(TemaUI.CREMA, 0.55 * alfa), true, -1.0, true)
	draw_arc(c, POLLICE * punto, 0.0, TAU, 40, Color(TemaUI.NOTTE, 0.8 * alfa), 2.5 * punto, true)


func _tasto() -> void:
	if not TASTI.has(gesto):
		return
	var scritta: String = TASTI[gesto]
	var giu: float = 1.0 if fmod(_t, 0.9) < 0.45 else 0.0
	var font: Font = TemaUI.voci()
	var corpo: int = roundi(22.0 * punto)
	var largo: float = maxf(64.0 * punto, font.get_string_size(scritta, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x + 30.0 * punto)
	var r: Rect2 = Rect2(posto() - Vector2(largo / 2.0, 30.0 * punto), Vector2(largo, 60.0 * punto))
	var sotto: StyleBoxFlat = TemaUI.targa(roundi(10.0 * punto), 0.9)
	draw_style_box(sotto, Rect2(r.position + Vector2(0, 6.0 * punto), r.size))
	var sopra: StyleBoxFlat = TemaUI.targa(roundi(10.0 * punto), 0.95)
	sopra.bg_color = VERDE.darkened(0.55) if giu > 0.0 else TemaUI.INCHIOSTRO
	sopra.border_color = VERDE if giu > 0.0 else TemaUI.CREMA
	sopra.set_border_width_all(roundi(2.0 * punto))
	var cappello: Rect2 = Rect2(r.position + Vector2(0, 4.0 * punto * giu), r.size)
	draw_style_box(sopra, cappello)
	draw_string(font, Vector2(cappello.position.x, cappello.get_center().y + corpo * 0.36), scritta, HORIZONTAL_ALIGNMENT_CENTER, largo, corpo, TemaUI.CREMA)


func _leva() -> void:
	var c: Vector2 = posto()
	if VERSI.has(gesto):
		var f: float = fmod(_t, GIRO) / GIRO
		var fuori: Vector2 = VERSI[gesto] * smoothstep(0.15, 0.55, f) * (1.0 - smoothstep(0.85, 1.0, f))
		draw_circle(c, 36.0 * punto, Color(TemaUI.NOTTE, 0.55), true, -1.0, true)
		draw_arc(c, 36.0 * punto, 0.0, TAU, 48, TemaUI.CREMA, 2.0 * punto, true)
		draw_circle(c + fuori * 22.0 * punto, 19.0 * punto, VERDE, true, -1.0, true)
		var punta: Vector2 = c + VERSI[gesto] * 52.0 * punto
		var lato: Vector2 = VERSI[gesto].orthogonal() * 11.0 * punto
		draw_colored_polygon(PackedVector2Array([punta + VERSI[gesto] * 12.0 * punto, punta + lato, punta - lato]), VERDE)
	elif BOTTONI.has(gesto):
		var giu: bool = fmod(_t, 0.9) < 0.45
		draw_circle(c, 30.0 * punto, VERDE.darkened(0.45) if giu else Color(TemaUI.NOTTE, 0.75), true, -1.0, true)
		draw_arc(c, 30.0 * punto, 0.0, TAU, 48, VERDE if giu else TemaUI.CREMA, 3.0 * punto, true)


## la fila dei passi: fatti, quello di adesso, quelli che mancano
class Pallini:
	extends Control
	var quanti: int = 10
	var passo: int = 0
	var fatto: bool = false
	var punto: float = 1.0
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		custom_minimum_size = Vector2(quanti * 15.0, 14.0) * punto
		queue_redraw()

	func _draw() -> void:
		var x0: float = (size.x - (quanti - 1) * 15.0 * punto) / 2.0
		for i: int in quanti:
			var c: Vector2 = Vector2(x0 + i * 15.0 * punto, size.y / 2.0)
			if i < passo or (i == passo and fatto):
				draw_circle(c, 4.5 * punto, VERDE, true, -1.0, true)
			elif i == passo:
				draw_circle(c, (4.5 + 1.2 * sin(_t * 5.0)) * punto, TemaUI.AMBRA, true, -1.0, true)
			else:
				draw_arc(c, 3.5 * punto, 0.0, TAU, 20, Color(TemaUI.CREMA, 0.6), 1.5 * punto, true)


## quanto manca al gesto di adesso
class Barra:
	extends Control
	var quanto: float = 0.0
	var punto: float = 1.0

	func _process(_delta: float) -> void:
		custom_minimum_size = Vector2(150.0, 9.0) * punto
		queue_redraw()

	func _draw() -> void:
		var r: Rect2 = Rect2(Vector2(0, size.y / 2.0 - 3.5 * punto), Vector2(size.x, 7.0 * punto))
		draw_rect(r, Color(TemaUI.CREMA, 0.22))
		draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(quanto, 0.0, 1.0), r.size.y)), VERDE)
