extends Control
## Base di ogni elemento dell'HUD: colori dello stile anni '40 (PAC/src/stile-40.css), font del gioco, scritte che si adattano.

const CREMA: Color = Color("f2e6c8")
const AMBRA: Color = Color("ffb53d")
const ROSSO: Color = Color("ff5a3d")
const CIELO: Color = Color("8fd3e8")
const VERDE: Color = Color("9fd88a")
const BLU_AMICO: Color = Color("5aa0ff")
const SPENTO: Color = Color("a9bcc1")
const NOTTE: Color = Color(0.039, 0.071, 0.086)
const INCHIOSTRO: Color = Color("14222b")
const CARTA: Color = Color("e9e6d3")
const OTTONE: Color = Color("b8925a")
const OTTONE_SCURO: Color = Color("6e5430")
const QUADRANTE: Color = Color("15130f")
const LANCETTA: Color = Color("ff9a2e")

static var TITOLO: Font = preload("res://font/stardos-stencil-latin-700-normal.woff2")
static var MACCHINA: Font = preload("res://font/courier-prime-latin-400-normal.woff2")
static var GIAPPONESE_400: Font = preload("res://font/noto-sans-jp-400.woff2")
static var GIAPPONESE_700: Font = preload("res://font/noto-sans-jp-700.woff2")

var tondo: bool = false       # l'ingombro è il cerchio inscritto, non il rettangolo
var tocco: bool = false       # è un bersaglio da toccare (minimo 44 x 44 pt)


static func prepara_font() -> void:
	TITOLO.fallbacks = [GIAPPONESE_700]
	MACCHINA.fallbacks = [GIAPPONESE_400]
	for f: Font in [TITOLO, MACCHINA, GIAPPONESE_400, GIAPPONESE_700]:
		# nessun carattere preso di nascosto dal sistema: se manca, la prova lo dice
		(f as FontFile).allow_system_fallback = false


## Il corpo più grande (fino a `corpo`) con cui il testo sta in `largo`; -1 se non basta nemmeno `minimo`.
static func corpo_adatto(testo: String, font: Font, corpo: int, minimo: int, largo: float) -> int:
	for c: int in range(corpo, minimo - 1, -1):
		if font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, c).x <= largo:
			return c
	return -1


## Scritta centrata in (cx, cy), rimpicciolita se serve.
func scritta(testo: String, centro: Vector2, corpo: int, colore: Color, largo: float = 10000.0,
		font: Font = TITOLO, minimo: int = 7, ombra: bool = true) -> void:
	var c: int = corpo_adatto(testo, font, corpo, minimo, largo)
	if c < 0:
		c = minimo
	var w: float = font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, c).x
	var p: Vector2 = Vector2(centro.x - w / 2.0, centro.y + (font.get_ascent(c) - font.get_descent(c)) / 2.0)
	if ombra:
		draw_string_outline(font, p, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, c, 3, Color(0, 0, 0, 0.55))
	draw_string(font, p, testo, HORIZONTAL_ALIGNMENT_LEFT, -1, c, colore)


## Targhetta blu notte col filo tratteggiato della carta nautica.
func targa(r: Rect2, raggio: int = 6, alfa: float = 0.62) -> void:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(NOTTE, alfa)
	s.set_corner_radius_all(raggio)
	s.border_color = Color(CARTA, 0.30)
	s.set_border_width_all(1)
	s.shadow_color = Color(0, 0, 0, 0.30)
	s.shadow_size = 5
	draw_style_box(s, r)
	var d: Rect2 = r.grow(-3.5)
	var col: Color = Color(CARTA, 0.22)
	draw_dashed_line(d.position, Vector2(d.end.x, d.position.y), col, 1.0, 3.0)
	draw_dashed_line(Vector2(d.position.x, d.end.y), d.end, col, 1.0, 3.0)
	draw_dashed_line(d.position, Vector2(d.position.x, d.end.y), col, 1.0, 3.0)
	draw_dashed_line(Vector2(d.end.x, d.position.y), d.end, col, 1.0, 3.0)


func anello(centro: Vector2, r: float, colore: Color, spessore: float = 1.0) -> void:
	draw_arc(centro, r, 0.0, TAU, 72, colore, spessore, true)


func disco(centro: Vector2, r: float, colore: Color) -> void:
	draw_circle(centro, r, colore, true, -1.0, true)


## Testi che non stanno nemmeno col corpo minimo (per la prova della disposizione).
func testi_stretti() -> PackedStringArray:
	return PackedStringArray()
