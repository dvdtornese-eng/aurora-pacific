extends Control
## Il piano di volo sul briefing (Davide, 22/12: «gli fai capire bene cosa deve fare prima di partire»): le tappe in fila, numerate,
## sopra VOLA, con le stesse parole che poi si leggono in volo. Si vede senza aprire niente e senza toccare niente.

const CORPO: float = 13.0
const ALTO: float = 28.0              ## punti: un riquadro di tappa
const SPAZIO: float = 5.0
const TITOLO: float = 18.0

var parole: PackedStringArray = []    ## già tradotte, in ordine
var _p: float = 1.0
var _pezzi: Array[Dictionary] = []    ## {rett, numero, testo, corpo}
var _righe: int = 0
var _testa: float = TITOLO           ## punti presi dal titolo (0 = senza: in piedi lo spazio serve al capo)


func _init() -> void:
	name = "Piano"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func metti(missione: Dictionary) -> void:
	parole = PackedStringArray()
	for t: Dictionary in PianoVolo.tappe(missione):
		parole.append(Traduzioni.t(PianoVolo.PAROLE[t["azione"]]))
	visible = not parole.is_empty()


## dispone i riquadri in quella larghezza (andando a capo quando serve) e torna l'altezza che occupa, in unità dello schermo
func disponi(largo: float, punto: float, con_titolo: bool = true) -> float:
	_p = punto
	_testa = TITOLO if con_titolo else 0.0
	_pezzi.clear()
	_righe = 0
	if parole.is_empty():
		size = Vector2(largo, 0.0)
		return 0.0
	var font: Font = TemaUI.voci()
	var x: float = 0.0
	var y: float = _testa * punto
	for i: int in parole.size():
		var corpo: int = TemaUI.corpo_adatto(parole[i], font, roundi(CORPO * punto), roundi(TemaUI.CORPO_MINIMO * punto), int(largo - 34.0 * punto))
		if corpo < 0:
			corpo = roundi(TemaUI.CORPO_MINIMO * punto)
		var w: float = minf(largo, font.get_string_size(parole[i], HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x + 36.0 * punto)
		if x > 0.0 and x + w > largo:
			x = 0.0
			y += (ALTO + SPAZIO) * punto
		_pezzi.append({"rett": Rect2(x, y, w, ALTO * punto), "numero": str(i + 1), "testo": parole[i], "corpo": corpo})
		x += w + SPAZIO * punto
	_righe = roundi((y - _testa * punto) / ((ALTO + SPAZIO) * punto)) + 1
	size = Vector2(largo, y + ALTO * punto)
	queue_redraw()
	return size.y


func righe() -> int:
	return _righe


## i riquadri disegnati, in coordinate di questo pezzo (per le prove)
func riquadri() -> Array[Rect2]:
	var v: Array[Rect2] = []
	for q: Dictionary in _pezzi:
		v.append(q["rett"])
	return v


func _draw() -> void:
	if _pezzi.is_empty():
		return
	var font: Font = TemaUI.voci()
	var piccolo: Font = TemaUI.note()
	var testa: int = roundi(12.0 * _p)
	if _testa > 0.0:
		draw_string_outline(piccolo, Vector2(2.0 * _p, 12.0 * _p), Traduzioni.t("FLIGHT PLAN"), HORIZONTAL_ALIGNMENT_LEFT, -1, testa, roundi(3.0 * _p), Color(TemaUI.NOTTE, 0.8))
		draw_string(piccolo, Vector2(2.0 * _p, 12.0 * _p), Traduzioni.t("FLIGHT PLAN"), HORIZONTAL_ALIGNMENT_LEFT, -1, testa, TemaUI.OTTONE.lightened(0.35))
	for i: int in _pezzi.size():
		var q: Dictionary = _pezzi[i]
		var r: Rect2 = q["rett"]
		var fondo: StyleBoxFlat = TemaUI.targa(roundi(7.0 * _p), 0.72)
		if i == 0:                    # la prima cosa da fare
			fondo.border_color = TemaUI.AMBRA
			fondo.set_border_width_all(maxi(1, roundi(1.5 * _p)))
		draw_style_box(fondo, r)
		var centro: Vector2 = Vector2(r.position.x + 15.0 * _p, r.get_center().y)
		draw_circle(centro, 9.0 * _p, TemaUI.AMBRA if i == 0 else Color(TemaUI.CREMA, 0.28), true, -1.0, true)
		var n: int = roundi(12.0 * _p)
		draw_string(font, centro + Vector2(-9.0 * _p, n * 0.36), q["numero"], HORIZONTAL_ALIGNMENT_CENTER, 18.0 * _p, n, TemaUI.NOTTE if i == 0 else TemaUI.CREMA)
		var corpo: int = q["corpo"]
		draw_string(font, Vector2(r.position.x + 29.0 * _p, r.get_center().y + corpo * 0.36), q["testo"], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 34.0 * _p, corpo, TemaUI.CREMA)
