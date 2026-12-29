class_name TesseraMissione
extends Button
## Una missione nella scheda dell'operazione: il segno a sinistra dice di che strada è (numero = principale, rombo =
## secondaria, sole = lato giapponese), poi il titolo e sotto le stelle prese, o perché ancora non si vola.

const SEGNO: float = 24.0        ## punti, larghezza del segno

var id: StringName
var ruolo: String
var stato: StatoCampagna.Stato
var scelta: bool = false
var prossima: bool = false
var punto: float = 1.0

var _titolo: Label = KitMenu.etichetta()
var _sotto: Label = KitMenu.etichetta("", TemaUI.SPENTO)
var _stelle: HBoxContainer = null


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	set_meta(&"genere", "piena")
	pressed.connect(KitMenu.suono.bind(&"clic"))
	_titolo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_titolo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_titolo.clip_text = true   # senza, la scritta si allungherebbe da sola invece di rimpicciolire
	_titolo.name = "Titolo"
	_sotto.name = "Sotto"
	_sotto.clip_text = true
	add_child(_titolo)
	add_child(_sotto)


func mostra(missione: StringName, p: float) -> void:
	id = missione
	punto = p
	name = String(id)
	ruolo = StatoCampagna.missione(id)["ruolo"]
	stato = StatoCampagna.stato(id)
	KitMenu.vesti(self, p)
	if scelta:
		var s: StyleBoxFlat = KitMenu.stile(Color(TemaUI.AMBRA.darkened(0.72), 0.96), TemaUI.AMBRA, 2.0 * p, 0.0, 10.0 * p)
		s.shadow_color = Color(TemaUI.AMBRA, 0.30)
		s.shadow_offset = Vector2.ZERO
		s.set_corner_radius_all(int(10.0 * p))
		for quale: String in ["normal", "hover", "pressed", "hover_pressed"]:
			add_theme_stylebox_override(quale, s)
	KitMenu.luce(self, 0.14 if scelta else 0.08, 0.20, 0.26)
	var aperta: bool = StatoCampagna.si_gioca(id)
	var x: float = (SEGNO + 14.0) * p
	var largo: float = size.x - x - 6.0 * p
	var riga: float = 18.0 * p
	var alto: float = minf(size.y, 72.0 * p)      # nelle tessere alte titolo e stelle restano vicini, al centro
	var su: float = (size.y - alto) * 0.5
	_titolo.position = Vector2(x, su + 3.0 * p)
	_titolo.size = Vector2(largo, alto - riga - 5.0 * p)
	_titolo.add_theme_color_override("font_color", TemaUI.AMBRA if scelta else (TemaUI.CREMA if aperta else TemaUI.SPENTO))
	scrivi(_titolo, StatoCampagna.titolo(id), TemaUI.voci(), 17.0 if size.y < 90.0 * p else 20.0, p)
	var y: float = su + alto - riga - 2.0 * p
	if _stelle != null:
		remove_child(_stelle)
		_stelle.queue_free()
		_stelle = null
	if aperta:
		_stelle = StellaUI.fila(Archivio.missione(id)["stelle"], 13.0, p)
		_stelle.position = Vector2(x, y + 1.0 * p)
		add_child(_stelle)
	var scritta: String = ""
	if stato == StatoCampagna.Stato.IN_ARRIVO:
		scritta = "COMING SOON"
	elif stato == StatoCampagna.Stato.CHIUSA:
		scritta = "LATER"
	elif prossima:
		scritta = "NEXT"
	var scarto: float = 52.0 * p if aperta else 0.0
	_sotto.visible = not scritta.is_empty()
	_sotto.position = Vector2(x + scarto, y)
	_sotto.size = Vector2(largo - scarto, riga)
	_sotto.add_theme_color_override("font_color", TemaUI.AMBRA if prossima else TemaUI.SPENTO)
	if not scritta.is_empty():
		KitMenu.adatta(_sotto, Traduzioni.t(scritta), TemaUI.note(), 12.0, largo - scarto, p)
	queue_redraw()


## il testo al corpo più grande che sta nella scritta, su quante righe servono. L'altezza di riga di Godot conta anche i
## caratteri giapponesi di riserva, molto più alti: con le lettere latine si toglie il di più, se no le righe si allargano
static func scrivi(dove: Label, testo: String, font: Font, massimo: float, p: float) -> void:
	var minimo: int = int(ceil(TemaUI.CORPO_MINIMO * p))
	dove.text = testo
	for corpo: int in range(int(massimo * p), minimo - 1, -1):
		KitMenu.carattere(dove, font, corpo)
		var riga: float = font.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).y * 1.04
		dove.add_theme_constant_override("line_spacing", int(minf(0.0, riga - dove.get_line_height())))
		if dove.get_visible_line_count() >= dove.get_line_count() and dove.get_line_count() * riga <= dove.size.y and _larga(testo, font, corpo) <= dove.size.x:
			return


## la parola più larga: non si spezza mai
static func _larga(testo: String, font: Font, corpo: int) -> float:
	var massima: float = 0.0
	for parola: String in testo.split(" "):
		massima = maxf(massima, font.get_string_size(parola, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x)
	return massima


func _draw() -> void:
	var c: Vector2 = Vector2((SEGNO * 0.5 + 7.0) * punto, size.y * 0.5)
	var spenta: bool = not StatoCampagna.si_gioca(id)
	var forte: float = 0.45 if spenta else 1.0
	segno(self, c, SEGNO * 0.5 * punto, ruolo, forte, punto)
	if stato == StatoCampagna.Stato.CHIUSA:
		_lucchetto(c)
	elif ruolo in ["principale", "finale"]:
		numero(self, c, String(id).right(1), forte, punto)


## il segno di una strada (principale, finale, secondaria, giapponese): lo stesso sulle tessere e nella legenda
static func segno(su: CanvasItem, c: Vector2, r: float, strada: String, forte: float, p: float) -> void:
	match strada:
		"giapponese":
			su.draw_circle(c, r, Color(TemaUI.CARTA, forte), true, -1.0, true)
			su.draw_circle(c, r * 0.58, Color(TemaUI.ROSSO.darkened(0.25), forte), true, -1.0, true)
		"secondaria":
			var rombo: PackedVector2Array = [c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]
			su.draw_colored_polygon(rombo, Color(TemaUI.OTTONE, 0.35 * forte))
			rombo.append(rombo[0])
			su.draw_polyline(rombo, Color(TemaUI.OTTONE.lightened(0.2), forte), 1.5 * p, true)
		_:
			su.draw_circle(c, r, Color(TemaUI.NOTTE, 0.9), true, -1.0, true)
			su.draw_circle(c, r, Color(TemaUI.OTTONE, forte), false, 1.5 * p, true)
			if strada == "finale":   # il finale ha il doppio bordo
				su.draw_circle(c, r * 0.75, Color(TemaUI.OTTONE, forte), false, 1.0 * p, true)


## il numero della missione dentro il tondo
static func numero(su: CanvasItem, c: Vector2, testo: String, forte: float, p: float, corpo_punti: float = 14.0) -> void:
	var font: Font = TemaUI.voci()
	var corpo: int = int(corpo_punti * p)
	var misura: Vector2 = font.get_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo)
	su.draw_string(font, c + Vector2(-misura.x * 0.5, font.get_ascent(corpo) - misura.y * 0.5), testo, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo, Color(TemaUI.CREMA, maxf(forte, 0.7)))


func _lucchetto(c: Vector2) -> void:
	draw_rect(Rect2(c + Vector2(-5.0, -1.0) * punto, Vector2(10.0, 7.5) * punto), TemaUI.CARTA)
	draw_arc(c + Vector2(0.0, -1.5) * punto, 3.4 * punto, PI, TAU, 12, TemaUI.CARTA, 1.8 * punto, true)
