class_name LeggendaCampagna
extends Control
## Che cosa vogliono dire i segni sulle missioni: una riga piccola sopra la carta, coi segni veri delle tessere.
## Se la riga non sta nello spazio, due righe da due. Sul telefono in piedi è una colonnina: la carta è piccola.

## strada, numero nel tondo (come sulla tessera), chiave di traduzione
const VOCI: Array[Array] = [["principale", "1", "Main"], ["finale", "4", "Final"], ["secondaria", "", "Side"], ["giapponese", "", "Japanese"]]
const SEGNO: float = 13.0        ## punti, larghezza del segno
const RIGA: float = 18.0         ## punti
const CORPO: float = 12.0

var scritte: Array[Label] = []
var _segni: Array[Vector2] = []  # il centro di ogni segno
var _p: float = 1.0


func _init() -> void:
	name = "Leggenda"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for v: Array in VOCI:
		var l: Label = KitMenu.etichetta("", TemaUI.SPENTO)
		l.name = "Legenda" + String(v[0]).capitalize()
		add_child(l)
		scritte.append(l)


## dispone le voci in `largo` unità al massimo e torna la misura della legenda
func impagina(largo: float, p: float, colonna: bool = false) -> Vector2:
	_p = p
	var segno: float = SEGNO * p
	var stacco: float = 4.0 * p
	var fra: float = 14.0 * p
	var bordo: float = 8.0 * p
	var larghe: Array[float] = []
	for i: int in VOCI.size():
		KitMenu.adatta(scritte[i], Traduzioni.t(VOCI[i][2]), TemaUI.note(), CORPO, largo * 0.5 - segno - stacco - bordo - fra, p)
		var font: Font = scritte[i].get_theme_font("font")
		var w: float = ceilf(font.get_string_size(scritte[i].text, HORIZONTAL_ALIGNMENT_LEFT, -1, scritte[i].get_theme_font_size("font_size")).x) + 1.0
		larghe.append(segno + stacco + w)
	var tutta: float = larghe.reduce(func(a: float, b: float) -> float: return a + b, 0.0) + fra * (VOCI.size() - 1)
	var per_riga: int = 1 if colonna else VOCI.size() if tutta + 2.0 * bordo <= largo else 2
	var colonne: Array[float] = []
	for k: int in per_riga:
		var massima: float = 0.0
		for i: int in range(k, VOCI.size(), per_riga):
			massima = maxf(massima, larghe[i])
		colonne.append(massima)
	var intera: float = colonne.reduce(func(a: float, b: float) -> float: return a + b, 0.0) + fra * (per_riga - 1) + 2.0 * bordo
	var alta: float = RIGA * p * (VOCI.size() / per_riga) + 4.0 * p
	_segni.clear()
	for i: int in VOCI.size():
		var x: float = bordo
		for k: int in i % per_riga:
			x += colonne[k] + fra
		var y: float = 2.0 * p + RIGA * p * (i / per_riga)
		_segni.append(Vector2(x + segno * 0.5, y + RIGA * p * 0.5))
		scritte[i].position = Vector2(x + segno + stacco, y)
		scritte[i].size = Vector2(larghe[i] - segno - stacco, RIGA * p)
	size = Vector2(intera, alta)
	queue_redraw()
	return size


func _draw() -> void:
	var fondo: StyleBoxFlat = KitMenu.stile(Color(TemaUI.NOTTE, 0.78), Color.TRANSPARENT, 0.0)
	fondo.set_corner_radius_all(int(10.0 * _p))
	draw_style_box(fondo, Rect2(Vector2.ZERO, size))
	for i: int in _segni.size():
		TesseraMissione.segno(self, _segni[i], SEGNO * 0.5 * _p, VOCI[i][0], 1.0, _p)
		if not String(VOCI[i][1]).is_empty():
			TesseraMissione.numero(self, _segni[i], VOCI[i][1], 1.0, _p, 9.0)
