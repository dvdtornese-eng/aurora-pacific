class_name PaginaCasa
extends Control
## La prima schermata. L'aereo è il protagonista: attorno restano il titolo, quattro tasti grandi sotto il pollice sinistro (campagna,
## scuola di volo, battaglie, hangar), VOLA sotto il destro con sopra che cosa si vola, e in alto a destra pilota e impostazioni.

signal vola
signal voce(quale: StringName)   ## &"volo" (che cosa si vola: duelli, battaglie, sfida del giorno), &"campagna", &"scuola" (si parte subito), &"hangar", &"pilota", &"impostazioni"; nel browser &"esci", &"intero" e, per l'amministratore, &"studio"
signal trascina(quanto: float)   ## il dito gira l'aereo, in radianti

const GRANDI: Array[Array] = [[&"campagna", "CAMPAIGN", "campagna"], [&"scuola", "SCHOOL", "scuola"], [&"volo", "BATTLES", "battaglie"], [&"hangar", "HANGAR", "hangar"]]
const PICCOLI: Array[Array] = [[&"pilota", "PILOT", "pilota"], [&"impostazioni", "SETTINGS", "impostazioni"]]
const SEGNI: String = "res://interfaccia/hangar/ui/segni/%s.svg"
const LATO: float = 48.0                             ## punti: i tasti tondi in alto

var tasti: Dictionary[StringName, Button] = {}
var tasto_vola: Button = KitMenu.pulsante("via")
var tasto_volo: Button = KitMenu.pulsante("riga")    ## che cosa si vola: apre la scelta del volo
## solo nel browser, in alto: torna al Portale, e schermo intero dove si può (su iPhone no)
var angoli: Dictionary[StringName, Button] = {}
var riquadro: Rect2                                  ## il posto lasciato all'aereo, in frazioni dello schermo

var _palco: Control = Control.new()                  # sotto a tutto: raccoglie il dito che gira l'aereo
var _titolo: Label = KitMenu.etichetta()
var _riga_volo: Label = KitMenu.etichetta()
var _sotto: Label = KitMenu.etichetta("", TemaUI.SPENTO)
var _stelle: HBoxContainer = null                    # le stelle della missione scelta
var _riga_aereo: Label = KitMenu.etichetta("", TemaUI.SPENTO)
var _nome_aereo: String = ""
var _in_piedi: bool = false
var _punto: float = 0.0               ## il punto di questa impaginazione: su tablet e computer è più grande (`punto_scena`)
var _premuto: bool = false


func _init() -> void:
	name = "Casa"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.name = "Palco"
	_palco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_palco.gui_input.connect(_gesto)
	add_child(_palco)
	_titolo.name = "Titolo"
	add_child(_titolo)
	for v: Array in GRANDI:
		tasti[v[0]] = _tasto(v[0], "tessera", v[2])
	for v: Array in PICCOLI:
		tasti[v[0]] = _tasto(v[0], "tondo", v[2])
	if PaginaWeb.schermo_intero_possibile():
		angoli[&"intero"] = _tasto(&"intero", "tondo", "intero")
	if PaginaWeb.si_esce():
		angoli[&"esci"] = _tasto(&"esci", "tondo", "esci")
	add_child(tasto_volo)
	tasto_volo.name = "Volo"
	tasto_volo.pressed.connect(func() -> void: voce.emit(&"volo"))
	for c: Control in [_riga_volo, _sotto, _riga_aereo]:
		tasto_volo.add_child(c)
	add_child(tasto_vola)
	tasto_vola.name = "Vola"
	tasto_vola.pressed.connect(func() -> void: vola.emit())


func _tasto(quale: StringName, genere: String, segno: String) -> Button:
	var b: Button = KitMenu.pulsante(genere)
	b.name = String(quale)
	b.icon = load(SEGNI % segno) as Texture2D
	b.pressed.connect(func() -> void: voce.emit(quale))
	add_child(b)
	return b


## la porta dello studio delle missioni: c'è solo se il menu la chiede (il sito lo apre solo all'amministratore)
func mostra_studio() -> void:
	if not angoli.has(&"studio"):
		angoli[&"studio"] = _tasto(&"studio", "tondo", "studio")


func _gesto(e: InputEvent) -> void:
	var b: InputEventMouseButton = e as InputEventMouseButton
	var m: InputEventMouseMotion = e as InputEventMouseMotion
	if b != null and b.button_index == MOUSE_BUTTON_LEFT:
		_premuto = b.pressed
	elif m != null and _premuto:
		trascina.emit(-m.relative.x / KitMenu.punto(get_viewport()) * 0.0075)


func aggiorna(nome_aereo: String) -> void:
	_nome_aereo = nome_aereo
	_scritte()


## i pezzi arrivano ognuno dal suo bordo, uno dopo l'altro. `ritardo` in secondi: all'apertura la camera ha qualche istante da sola
func entra(ritardo: float = 0.0) -> void:
	var p: float = KitMenu.punto(get_viewport())
	var dal_basso: Vector2 = Vector2(0.0, 46.0 * p)
	MosseUI.entra(_titolo, Vector2(0.0, -34.0 * p), ritardo, 0.6)
	var i: int = 0
	for b: Button in _in_alto():
		MosseUI.entra(b, Vector2(0.0, -34.0 * p), ritardo + i * MosseUI.FILA)
		i += 1
	i = 0
	for v: Array in GRANDI:
		MosseUI.entra(tasti[v[0]], dal_basso if _in_piedi else Vector2(-46.0 * p, 0.0), ritardo + (GRANDI.size() - 1 - i if not _in_piedi else i) * MosseUI.FILA)
		i += 1
	MosseUI.entra(tasto_volo, dal_basso if _in_piedi else Vector2(56.0 * p, 0.0), ritardo + MosseUI.FILA)
	MosseUI.entra(tasto_vola, dal_basso if _in_piedi else Vector2(56.0 * p, 0.0), ritardo)


## tutto fuori, per lasciare la scena alla camera (si parte in volo)
func esce() -> void:
	var p: float = KitMenu.punto(get_viewport())
	for c: Control in [_titolo] + _in_alto():
		MosseUI.esce(c, Vector2(0.0, -40.0 * p))
	for v: Array in GRANDI:
		MosseUI.esce(tasti[v[0]], Vector2(0.0, 60.0 * p) if _in_piedi else Vector2(-60.0 * p, 0.0))
	for c: Control in [tasto_volo, tasto_vola]:
		MosseUI.esce(c, Vector2(0.0, 60.0 * p) if _in_piedi else Vector2(60.0 * p, 0.0))


## i tasti tondi, dal bordo verso il centro
func _in_alto() -> Array:
	return ([angoli.get(&"esci"), angoli.get(&"intero")] as Array).filter(func(b: Variant) -> bool: return b != null) + [tasti[&"impostazioni"], tasti[&"pilota"]] \
			+ ([angoli[&"studio"]] if angoli.has(&"studio") else [])


func _scritte() -> void:
	if size.x <= 0.0 or tasto_volo.size.x <= 0.0:
		return
	var p: float = _punto
	var in_campagna: bool = SceltaVolo.modalita == &"campagna"
	var dentro: float = tasto_volo.size.x - 26.0 * p             # a destra resta la freccia
	if _stelle != null:
		tasto_volo.remove_child(_stelle)
		_stelle.queue_free()
		_stelle = null
	# a destra del nome: le stelle già prese o, in un volo libero, l'aereo con cui si va (in campagna lo dà la missione)
	var di_lato: float = 0.0
	_riga_aereo.visible = not in_campagna
	if in_campagna:
		_stelle = StellaUI.fila(Archivio.missione(SceltaVolo.missione_campagna)["stelle"], 14.0, p)
		tasto_volo.add_child(_stelle)
		di_lato = (14.0 * 3.0 + 3.0 * 2.0) * p
		_stelle.position = Vector2(dentro - di_lato, 9.0 * p)
	else:
		KitMenu.adatta(_riga_aereo, _nome_aereo, TemaUI.note(), 14.0, dentro * 0.5, p)
		di_lato = minf(_riga_aereo.get_theme_font("font").get_string_size(_nome_aereo, HORIZONTAL_ALIGNMENT_LEFT, -1, _riga_aereo.get_theme_font_size("font_size")).x + 2.0 * p, dentro * 0.5)
		_riga_aereo.size = Vector2(di_lato, 24.0 * p)
		_riga_aereo.position = Vector2(dentro - di_lato, 5.0 * p)
	var largo: float = dentro - di_lato - 10.0 * p
	KitMenu.adatta(_riga_volo, _che_cosa(), TemaUI.voci(), 21.0, largo, p)
	_riga_volo.position = Vector2(0.0, 3.0 * p)
	_riga_volo.size = Vector2(largo, 27.0 * p)
	KitMenu.adatta(_sotto, _dove(), TemaUI.note(), 14.0, dentro, p)
	_sotto.position = Vector2(0.0, 29.0 * p)
	_sotto.size = Vector2(dentro, 20.0 * p)
	KitMenu.adatta(tasto_vola, Traduzioni.t("FLY"), TemaUI.voci(), 34.0, tasto_vola.size.x - 24.0 * p, p)


func _che_cosa() -> String:
	if SceltaVolo.modalita == &"campagna":
		return str(SceltaVolo.dati_missione(SceltaVolo.missione_campagna)["nome"])
	return Traduzioni.t(SceltaVolo.NOMI_MODALITA[SceltaVolo.modalita])


## dove e quando si vola (senza l'ora); di un volo libero, che cosa si fa: il posto cambia ogni volta
func _dove() -> String:
	if SceltaVolo.modalita != &"campagna":
		return Traduzioni.t(SceltaVolo.spiega(SceltaVolo.modalita))
	return str(SceltaVolo.dati_missione(SceltaVolo.missione_campagna)["luogo"]).get_slice(". ", 0)


func impagina(area: Rect2, p: float) -> void:
	# la misura minima segue il carattere di prima: senza rimpicciolirlo, girando il telefono i riquadri restano alti
	# com'erano e si montano uno sull'altro (il carattere giusto torna più sotto, con `adatta`)
	for c: Control in [tasto_volo, tasto_vola, _riga_volo, _riga_aereo, _sotto, _titolo] + tasti.values():
		c.add_theme_font_size_override("font_size", 1)
	position = Vector2.ZERO
	_punto = p
	var vista: Vector2 = get_viewport().get_visible_rect().size
	size = vista
	_in_piedi = area.size.x < area.size.y
	var corto: float = minf(area.size.x, area.size.y) / p
	var spazio: float = 8.0 * p
	for t: Button in tasti.values() + angoli.values() + [tasto_volo, tasto_vola]:
		KitMenu.vesti(t, p)
	# in alto a destra
	var lato: float = LATO * p
	var x: float = area.end.x
	for b: Button in _in_alto():
		b.add_theme_constant_override("icon_max_width", int(24.0 * p))
		b.size = Vector2(lato, lato)
		x -= lato
		b.position = Vector2(x, area.position.y)
		x -= spazio * 0.75
	# il titolo prende quello che resta: su una riga di lato, su due in piedi. Col telefono in piedi e la fila dei tasti piena
	# (studio, schermo intero, esci) resterebbe schiacciato in un angolo: allora va sotto i tasti, su una riga, largo quanto lo schermo
	var largo_titolo: float = x - area.position.x - spazio
	var sotto_i_tasti: bool = _in_piedi and largo_titolo < area.size.x * 0.55
	var su_titolo: float = 2.0 * p
	if sotto_i_tasti:
		largo_titolo = area.size.x
		su_titolo = lato + spazio
	var righe: PackedStringArray = PackedStringArray(["AURORA", "PACIFIC"]) if _in_piedi and not sotto_i_tasti else PackedStringArray(["AURORA PACIFIC"])
	var corpo: float = 24.0
	for prova: int in range(int(clampf(corto * (0.13 if _in_piedi else 0.105), 30.0, 64.0)), 23, -1):
		corpo = prova
		if _larga(righe, int(prova * p)) <= largo_titolo:
			break
	KitMenu.carattere(_titolo, TemaUI.titoli(), corpo * p)
	_titolo.text = "\n".join(righe)
	_titolo.add_theme_constant_override("line_spacing", int(-corpo * 0.16 * p))
	_titolo.add_theme_color_override("font_shadow_color", Color(TemaUI.NOTTE, 0.55))
	_titolo.add_theme_constant_override("shadow_offset_x", 0)
	_titolo.add_theme_constant_override("shadow_offset_y", int(2.0 * p))
	_titolo.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_titolo.size = Vector2.ZERO
	_titolo.size = Vector2(minf(_larga(righe, int(corpo * p)) + 2.0, largo_titolo), corpo * (1.02 * righe.size() + 0.2) * p)
	_titolo.position = area.position + Vector2(0.0, su_titolo)
	# in basso: i tasti grandi e VOLA. Sul telefono la riga dei tasti è alta quanto un pollice
	var grande: bool = corto >= 600.0
	var h_tessera: float = (96.0 if grande else 80.0) * p
	var h_vola: float = (80.0 if grande else 72.0) * p
	var h_volo: float = 54.0 * p
	var ids: Array = GRANDI.map(func(v: Array) -> StringName: return v[0])
	var w_tessera: float
	var x_tessera: float = area.position.x
	var y_tessera: float = area.end.y - h_tessera
	if _in_piedi:
		var largo: float = minf(area.size.x, 520.0 * p)
		x_tessera = area.get_center().x - largo * 0.5
		w_tessera = (largo - spazio * (ids.size() - 1)) / ids.size()
		tasto_vola.size = Vector2(largo, h_vola)
		tasto_vola.position = Vector2(x_tessera, y_tessera - spazio * 1.5 - h_vola)
		tasto_volo.size = Vector2(largo, h_volo)
		tasto_volo.position = Vector2(x_tessera, tasto_vola.position.y - spazio - h_volo)
	else:
		w_tessera = clampf(area.size.x * 0.135 / p, 92.0, 132.0) * p
		var largo_vola: float = clampf(area.size.x * 0.30 / p, 220.0, 330.0) * p
		tasto_vola.size = Vector2(largo_vola, h_vola)
		tasto_vola.position = area.end - tasto_vola.size
		tasto_volo.size = Vector2(largo_vola, h_volo)
		tasto_volo.position = Vector2(tasto_vola.position.x, tasto_vola.position.y - spazio - h_volo)
	for i: int in ids.size():
		var t: Button = tasti[ids[i]]
		t.add_theme_constant_override("icon_max_width", int((34.0 if grande else 28.0) * p))
		t.size = Vector2(w_tessera, h_tessera)
		t.position = Vector2(x_tessera + i * (w_tessera + spazio), y_tessera)
		KitMenu.adatta(t, Traduzioni.t(GRANDI[i][1]), TemaUI.voci(), 19.0 if grande else 17.0, w_tessera - 12.0 * p, p)
		t.clip_text = true
	for v: Array in PICCOLI + [[&"intero", "Full screen"], [&"esci", "EXIT"], [&"studio", "Studio"]]:
		var b: Button = tasti.get(v[0], angoli.get(v[0]))
		if b != null:
			b.accessibility_name = Traduzioni.t(v[1])
			b.tooltip_text = b.accessibility_name
	# l'aereo: tutto quello che resta fra il titolo e i tasti, da bordo a bordo
	var su: float = _titolo.position.y + _titolo.size.y
	var giu: float = tasto_volo.position.y - spazio
	if not _in_piedi:
		giu = minf(tasto_volo.position.y, y_tessera) - spazio * 0.5
	var aria: float = area.size.x * 0.03                   # la camera dondola: senza, l'elica uscirebbe dal bordo
	riquadro = _frazioni(Rect2(area.position.x + aria, su, area.size.x - aria * 2.0, giu - su), vista)
	tasto_vola.clip_text = true
	for riga: Label in [_riga_volo, _riga_aereo, _sotto]:
		riga.clip_text = true
	_scritte()


static func _larga(righe: PackedStringArray, corpo: int) -> float:
	var largo: float = 0.0
	for r: String in righe:
		largo = maxf(largo, TemaUI.titoli().get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x)
	return largo


static func _frazioni(r: Rect2, vista: Vector2) -> Rect2:
	return Rect2(r.position / vista, r.size / vista)
