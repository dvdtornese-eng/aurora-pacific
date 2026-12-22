class_name TargaOperazione
extends Button
## La targa di un'operazione sulla carta: il numero in un tondo, più grande da toccare che da vedere. Una lineetta la lega
## al suo posto vero quando due targhe vicine si sono dovute scostare.

const TONDO: float = 15.5        ## punti, raggio

var numero: int
var scelta: bool = false
var pronta: bool = false         ## c'è già qualcosa da volare
var finita: bool = false
var prossima: bool = false       ## qui dentro c'è la prossima missione
var ancora: Vector2              ## il posto vero, rispetto al centro della targa
var punto: float = 1.0


func _init(n: int) -> void:
	numero = n
	name = "Operazione%d" % n
	focus_mode = Control.FOCUS_ALL
	for stato: String in ["normal", "hover", "pressed", "focus", "disabled", "hover_pressed"]:
		add_theme_stylebox_override(stato, StyleBoxEmpty.new())
	pressed.connect(KitMenu.suono.bind(&"clic"))
	for s: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		s.connect(queue_redraw)


func _draw() -> void:
	var c: Vector2 = size * 0.5
	var r: float = TONDO * punto * (1.14 if scelta else 1.0)
	if ancora.length() > r:
		draw_line(c + ancora.normalized() * r, c + ancora, CartaPacifico.INCHIOSTRO, 1.5 * punto, true)
		draw_circle(c + ancora, 3.0 * punto, CartaPacifico.INCHIOSTRO, true, -1.0, true)
	if prossima and not scelta:
		draw_circle(c, r + 4.5 * punto, Color(TemaUI.AMBRA, 0.95), false, 2.0 * punto, true)
	draw_circle(c + Vector2(0.0, 1.5 * punto), r + 1.0 * punto, Color(0.0, 0.0, 0.0, 0.35), true, -1.0, true)
	var fondo: Color = TemaUI.NOTTE
	var bordo: Color = TemaUI.OTTONE
	var scritta: Color = TemaUI.CREMA
	if scelta:
		fondo = TemaUI.AMBRA
		bordo = TemaUI.NOTTE
		scritta = TemaUI.NOTTE
	elif finita:
		fondo = TemaUI.OTTONE
		bordo = TemaUI.NOTTE
		scritta = TemaUI.NOTTE
	elif not pronta:
		fondo = Color(TemaUI.INCHIOSTRO, 0.72)
		bordo = Color(TemaUI.SPENTO, 0.6)
		scritta = TemaUI.SPENTO
	if is_hovered() and not scelta:
		fondo = fondo.lightened(0.15)
	draw_circle(c, r, fondo, true, -1.0, true)
	draw_circle(c, r, bordo, false, 2.0 * punto, true)
	var font: Font = TemaUI.titoli()
	var corpo: int = int(16.0 * punto)
	var testo: String = str(numero)
	var misura: Vector2 = font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo)
	draw_string(font, c + Vector2(-misura.x * 0.5, font.get_ascent(corpo) - misura.y * 0.5), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, scritta)
	if has_focus(true):
		draw_circle(c, size.x * 0.5 - punto, TemaUI.AMBRA, false, 2.5 * punto, true)
