class_name SchermoBattaglie
extends Control
## Che cosa si vola: le carte a figura piena sopra l'hangar. Si tocca una carta e si torna alla prima schermata, pronti a VOLA.

const STRETTA: float = 140.0          ## punti: sotto, sulle carte in fila i nomi tedeschi e giapponesi non ci stanno

signal chiusa
signal scelta(modalita: StringName)

var carte: Array[CartaVolo] = []

var _velo: ColorRect = ColorRect.new()
var _indietro: Button = KitMenu.pulsante("tondo")
var _titolo: Label = KitMenu.etichetta()


func _init() -> void:
	name = "Battaglie"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_velo.name = "Velo"
	_velo.color = Color(TemaUI.NOTTE, 0.55)
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_velo)
	_indietro.name = "Indietro"
	_indietro.icon = load(PaginaCasa.SEGNI % "indietro") as Texture2D
	_indietro.pressed.connect(func() -> void: chiusa.emit())
	add_child(_indietro)
	add_child(_titolo)
	for m: StringName in SceltaVolo.voli():
		var c: CartaVolo = CartaVolo.new(m, SceltaVolo.modalita == m)
		c.pressed.connect(func() -> void: scelta.emit(m))
		add_child(c)
		carte.append(c)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	impagina()
	get_viewport().size_changed.connect(impagina)
	for c: CartaVolo in carte:
		if c.scelta:
			KitMenu.fuoco(c)


func _notification(che: int) -> void:
	if che == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		impagina.call_deferred()


## le carte salgono una dopo l'altra
func entra() -> void:
	var p: float = KitMenu.punto_scena(get_viewport())
	MosseUI.entra(_indietro, Vector2(-30.0 * p, 0.0))
	MosseUI.entra(_titolo, Vector2(-30.0 * p, 0.0), MosseUI.FILA)
	for i: int in carte.size():
		MosseUI.entra(carte[i], Vector2(0.0, 70.0 * p), 0.05 + i * MosseUI.FILA, 0.5)


func impagina() -> void:
	var p: float = KitMenu.punto_scena(get_viewport())
	var area: Rect2 = KitMenu.area(get_viewport())
	var spazio: float = 8.0 * p
	var lato: float = PaginaCasa.LATO * p
	KitMenu.vesti(_indietro, p)
	_indietro.add_theme_constant_override("icon_max_width", int(24.0 * p))
	_indietro.accessibility_name = Traduzioni.t("BACK")
	_indietro.size = Vector2(lato, lato)
	_indietro.position = area.position
	var largo: float = area.size.x - lato - spazio * 1.5
	KitMenu.adatta(_titolo, Traduzioni.t("CHOOSE YOUR FLIGHT"), TemaUI.azione(), 34.0, largo, p)
	_titolo.add_theme_color_override("font_shadow_color", Color(TemaUI.NOTTE, 0.7))
	_titolo.size = Vector2(largo, lato)
	_titolo.position = area.position + Vector2(lato + spazio * 1.5, 0.0)
	var resto: Rect2 = Rect2(area.position.x, area.position.y + lato + spazio * 1.5, area.size.x, area.size.y - lato - spazio * 1.5)
	# le carte pendono: di tanto restano dentro i margini
	var sporge: float = CartaArte.PENDENZA * resto.size.y * (0.5 if resto.size.x >= resto.size.y else 0.25) * 0.5
	var posti: Array[Rect2] = _posti(carte.size(), resto.grow_individual(-sporge, 0.0, -sporge, 0.0), spazio, p)
	var missione: Dictionary = SceltaVolo.dati_missione(SceltaVolo.missione_campagna)
	for i: int in carte.size():
		carte[i].position = posti[i].position
		carte[i].size = posti[i].size
		var m: StringName = carte[i].modalita
		carte[i].riempi(Traduzioni.t(SceltaVolo.NOMI_MODALITA[m]), str(missione["nome"]) if m == &"campagna" else Traduzioni.t(SceltaVolo.spiega(m)), p)


## di lato una fila di manifesti (o due, se verrebbero strette); in piedi a coppie. Dove non sono pari, la campagna sta larga in cima
static func _posti(quante: int, r: Rect2, spazio: float, p: float) -> Array[Rect2]:
	var esito: Array[Rect2] = []
	if r.size.x >= r.size.y:
		var w: float = minf((r.size.x - spazio * (quante - 1)) / quante, 270.0 * p)
		if w < STRETTA * p:                          # troppo strette per il nome: due file, e il pollice trova carte più larghe
			var colonne: int = (quante + 1) / 2
			var doppia: int = quante % 2             # se avanza un posto se lo prende la prima
			w = (r.size.x - spazio * (colonne - 1)) / colonne
			var alta: float = minf((r.size.y - spazio) * 0.5, w)
			for i: int in quante:
				var k: int = i + doppia if i > 0 else 0
				esito.append(Rect2(r.position.x + (k % colonne) * (w + spazio), r.position.y + (k / colonne) * (alta + spazio), w * 2.0 + spazio if i == 0 and doppia == 1 else w, alta))
			return esito
		var h: float = minf(r.size.y, w * 1.72)
		var x: float = r.get_center().x - (w * quante + spazio * (quante - 1)) * 0.5
		var y: float = r.position.y + (r.size.y - h) * 0.42
		for i: int in quante:
			esito.append(Rect2(x + i * (w + spazio), y, w, h))
		return esito
	var largo: float = minf(r.size.x, 640.0 * p)
	var x0: float = r.get_center().x - largo * 0.5
	var meta: float = (largo - spazio) * 0.5
	var righe: int = quante / 2
	var y0: float = r.position.y
	if quante % 2 == 1:
		var prima: float = minf(r.size.y * 0.27, largo * 0.52)
		esito.append(Rect2(x0, y0, largo, prima))
		y0 += prima + spazio
	var alta: float = minf((r.end.y - y0 - spazio * (righe - 1)) / righe, meta * 1.35)
	for i: int in righe * 2:
		esito.append(Rect2(x0 + (i % 2) * (meta + spazio), y0 + (i / 2) * (alta + spazio), meta, alta))
	return esito
