class_name TemaUI
extends RefCounted
## Colori, caratteri e tema dei menu e dell'HUD (stile anni '40 di oggi: carta nautica, targhe blu notte, ottone).
## Un solo posto: chi disegna un pezzo di interfaccia prende da qui, non scrive colori o caratteri suoi.

const CREMA: Color = Color("f2e6c8")
const AMBRA: Color = Color("ffb53d")
const ROSSO: Color = Color("ff5a3d")          ## solo nemici e allarmi
const CIELO: Color = Color("8fd3e8")
const VERDE: Color = Color("9fd88a")
const BLU_AMICO: Color = Color("5aa0ff")
const SPENTO: Color = Color("a9bcc1")
const NOTTE: Color = Color("0a1216")
const INCHIOSTRO: Color = Color("14222b")
const CARTA: Color = Color("e9e6d3")
const OTTONE: Color = Color("b8925a")
const OTTONE_SCURO: Color = Color("6e5430")
const QUADRANTE: Color = Color("15130f")
const LANCETTA: Color = Color("ff9a2e")
## al posto di rosso e blu con `accesso/colori` = daltonici (arancio e azzurro restano distinti in tutti i tipi)
const NEMICO_DALTONICI: Color = Color("ff9f1c")
const AMICO_DALTONICI: Color = Color("56b4e9")

const TOCCO_MINIMO: float = 44.0              ## punti dello schermo, lato più corto di ogni cosa che si tocca
const CORPO_MINIMO: float = 11.0              ## punti dello schermo, scritta più piccola ammessa

const _FONT: String = "res://interfaccia/tema/font/"
static var _pronti: bool = false
static var _titoli: FontFile
static var _testo: FontFile
static var _piccolo: FontFile
static var _titoli_ja: FontFile
static var _testo_ja: FontFile
static var _voci: FontFile
static var _note: FontFile
static var _azione: FontFile
static var _forte: FontFile
static var _tema: Theme


static func _prepara() -> void:
	if _pronti:
		return
	_pronti = true
	_titoli = load(_FONT + "stardos-stencil-latin-700-normal.woff2") as FontFile
	_testo = load(_FONT + "courier-prime-latin-400-normal.woff2") as FontFile
	_piccolo = load(_FONT + "barlow-semi-condensed-latin-600-normal.woff2") as FontFile
	_titoli_ja = load(_FONT + "noto-sans-jp-700.woff2") as FontFile
	_testo_ja = load(_FONT + "noto-sans-jp-400.woff2") as FontFile
	var simboli: FontFile = load(_FONT + "simboli-inter-subset.woff2") as FontFile
	# un carattere che manca si cerca nei simboli, poi nel giapponese; mai di nascosto nel telefono: se manca lo dice una prova
	_titoli.fallbacks = [simboli, _titoli_ja]
	_testo.fallbacks = [simboli, _testo_ja]
	_piccolo.fallbacks = [simboli, _titoli_ja]
	_titoli_ja.fallbacks = [simboli]
	_testo_ja.fallbacks = [simboli]
	_voci = load(_FONT + "barlow-condensed-latin-600-normal.woff2") as FontFile
	_note = load(_FONT + "barlow-condensed-latin-500-normal.woff2") as FontFile
	_voci.fallbacks = [simboli, _titoli_ja]
	_note.fallbacks = [simboli, _testo_ja]
	_azione = load(_FONT + "barlow-condensed-latin-900-italic.woff2") as FontFile
	_forte = load(_FONT + "barlow-condensed-latin-800-italic.woff2") as FontFile
	_azione.fallbacks = [simboli, _titoli_ja]
	_forte.fallbacks = [simboli, _titoli_ja]
	for f: FontFile in [_titoli, _testo, _piccolo, _titoli_ja, _testo_ja, _voci, _note, _azione, _forte, simboli]:
		f.allow_system_fallback = false


## stampatello a stencil: titoli, pulsanti, numeri grandi
static func titoli() -> Font:
	_prepara()
	return _titoli_ja if Traduzioni.lingua == "ja" else _titoli


## macchina da scrivere: testi, dati
static func testo() -> Font:
	_prepara()
	return _testo_ja if Traduzioni.lingua == "ja" else _testo


## stretto e pieno: si legge anche piccolo e senza fondo, contro il cielo (la radio in volo)
static func piccolo() -> Font:
	_prepara()
	return _titoli_ja if Traduzioni.lingua == "ja" else _piccolo


## stretto e pieno: le voci dei menu. Si legge anche piccolo sopra la scena, dove lo stencil si impasta
static func voci() -> Font:
	_prepara()
	return _titoli_ja if Traduzioni.lingua == "ja" else _voci


## lo stesso, più leggero: la riga di spiegazione sotto una voce
static func note() -> Font:
	_prepara()
	return _testo_ja if Traduzioni.lingua == "ja" else _note


## corsivo pesantissimo da gioco d'azione: logo, titolo della carta in primo piano, VOLA (il giapponese ripiega sul Noto)
static func azione() -> Font:
	_prepara()
	return _titoli_ja if Traduzioni.lingua == "ja" else _azione


## il nome del gioco: sempre il corsivo latino, anche in giapponese
static func logo() -> Font:
	_prepara()
	return _azione


## lo stesso un filo più leggero: carte piccole, titoli dei pannelli, tasti dei menu
static func forte() -> Font:
	_prepara()
	return _titoli_ja if Traduzioni.lingua == "ja" else _forte


static func nemico() -> Color:
	return NEMICO_DALTONICI if Impostazioni.leggi("accesso/colori") == "daltonici" else ROSSO


static func amico() -> Color:
	return AMICO_DALTONICI if Impostazioni.leggi("accesso/colori") == "daltonici" else BLU_AMICO


## quante unità dell'interfaccia vale un punto dello schermo. Il progetto allarga 1280x720 a tutto lo schermo: su un telefono
## un pulsante di 44 unità sarebbe 24 punti. Chi dispone pulsanti e scritte moltiplica le misure in punti per questo numero.
static func punto(vista: Viewport) -> float:
	var finestra: Window = vista.get_window()
	if finestra == null or finestra.size.x <= 0:
		return 1.0
	var scala: float = vista.get_visible_rect().size.x / float(finestra.size.x)
	return scala * pixel_per_punto()


## quanti pixel veri vale un punto dello schermo. L'unico posto che lo decide
static func pixel_per_punto() -> float:
	return densita(OS.get_name(), DisplayServer.screen_get_scale(), DisplayServer.screen_get_dpi())


## su Android Godot abbassa apposta la scala dello schermo (al massimo il lato corto diviso 600: su un Pixel 7 dice 1,8 invece di
## 2,6) e i tasti verrebbero piccoli per un dito: lì vale la densità vera, 160 punti per pollice
static func densita(sistema: String, scala: float, dpi: int) -> float:
	return maxf(1.0, dpi / 160.0 if sistema == "Android" else scala)


## il più grande corpo, da `corpo` a `minimo`, con cui il testo sta in `largo`; -1 se non ci sta
static func corpo_adatto(scritta: String, font: Font, corpo: int, minimo: int, largo: float) -> int:
	for c: int in range(corpo, minimo - 1, -1):
		if font.get_string_size(scritta, HORIZONTAL_ALIGNMENT_LEFT, -1, c).x <= largo:
			return c
	return -1


static func targa(raggio: int = 6, alfa: float = 0.72) -> StyleBoxFlat:
	var s: StyleBoxFlat = StyleBoxFlat.new()
	s.bg_color = Color(NOTTE, alfa)
	s.set_corner_radius_all(raggio)
	s.border_color = Color(CARTA, 0.30)
	s.set_border_width_all(1)
	s.shadow_color = Color(0, 0, 0, 0.30)
	s.shadow_size = 5
	s.set_content_margin_all(12)
	return s


static func foglio(raggio: int = 4) -> StyleBoxFlat:
	var s: StyleBoxFlat = targa(raggio, 1.0)
	s.bg_color = CARTA
	s.border_color = Color(INCHIOSTRO, 0.35)
	return s


## il tema dei menu: pulsanti, cursori, interruttori, campi di testo. L'HUD disegna da sé
static func tema() -> Theme:
	if _tema != null:
		return _tema
	_prepara()
	var t: Theme = Theme.new()
	t.default_font = _note
	t.default_font_size = 20
	for classe: String in ["Button", "CheckButton", "OptionButton"]:
		t.set_font("font", classe, _forte)
		t.set_font_size("font_size", classe, 24)
		t.set_color("font_color", classe, CREMA)
		t.set_color("font_hover_color", classe, Color.WHITE)
		t.set_color("font_focus_color", classe, Color.WHITE)
		t.set_color("font_pressed_color", classe, AMBRA)
		t.set_color("font_disabled_color", classe, Color(SPENTO, 0.55))
		t.set_stylebox("normal", classe, targa())
		var sopra: StyleBoxFlat = targa(6, 0.88)
		sopra.border_color = OTTONE
		t.set_stylebox("hover", classe, sopra)
		var giu: StyleBoxFlat = targa(6, 0.95)
		giu.border_color = AMBRA
		t.set_stylebox("pressed", classe, giu)
		var fermo: StyleBoxFlat = targa(6, 0.45)
		t.set_stylebox("disabled", classe, fermo)
		var scelto: StyleBoxFlat = targa(6, 0.0)
		scelto.draw_center = false
		scelto.border_color = AMBRA
		scelto.set_border_width_all(2)
		scelto.shadow_size = 0
		t.set_stylebox("focus", classe, scelto)
		for stato: String in ["normal", "hover", "pressed", "disabled", "focus"]:   # anche questi ad angoli tagliati, come quelli di KitMenu
			var s: StyleBoxFlat = t.get_stylebox(stato, classe) as StyleBoxFlat
			s.corner_detail = 1
			s.set_corner_radius_all(9)
	t.set_color("font_color", "Label", CREMA)
	t.set_stylebox("panel", "PanelContainer", targa(8, 0.80))
	t.set_stylebox("panel", "Panel", targa(8, 0.80))
	t.set_stylebox("normal", "LineEdit", foglio())
	t.set_color("font_color", "LineEdit", INCHIOSTRO)
	t.set_color("caret_color", "LineEdit", INCHIOSTRO)
	t.set_color("font_placeholder_color", "LineEdit", Color(INCHIOSTRO, 0.5))
	_tema = t
	return t


## 12450 → «12 450»: lo spazio va bene in ogni lingua
static func migliaia(n: int) -> String:
	var t: String = str(n)
	for i: int in range(t.length() - 3, 0, -3):
		t = t.insert(i, " ")
	return t
