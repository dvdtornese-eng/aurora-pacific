class_name PaginaCasa
extends Control
## La prima schermata, come l'atrio di un gioco d'azione. L'aereo in sala resta al centro; in alto la targa del pilota, il nome del gioco e le
## icone; la carta grande in primo piano (di partenza la battaglia aperta) con VOLA dentro; quattro carte illustrate: campagna, battaglie,
## scuola di volo, hangar. Di lato la carta grande sta a destra e le quattro in fila in basso a sinistra; in piedi la carta grande prende tutta la
## larghezza, sopra le quattro.

signal vola
signal voce(quale: StringName)   ## &"volo" (che cosa si vola: duelli, battaglie, sfida del giorno), &"campagna", &"scuola" (si parte subito), &"hangar", &"pilota", &"impostazioni"; nel browser &"esci", &"intero" e, per l'amministratore, &"studio"
signal trascina(quanto: float)   ## il dito gira l'aereo, in radianti
signal tocca_aereo              ## un tocco secco sulla scena, dove sta l'aereo

## le quattro carte: voce, nome, figura in `carte/`, quale altezza della figura tenere
const GRANDI: Array[Array] = [[&"campagna", "CAMPAIGN", "campagna", 0.62], [&"volo", "BATTLES", "dogfight", 0.52], [&"scuola", "SCHOOL", "scuola", 0.3], [&"hangar", "HANGAR", "hangar", 0.5]]
const PICCOLI: Array[Array] = [[&"impostazioni", "SETTINGS", "impostazioni"]]
## la carta in primo piano: quale altezza della figura tenere per ogni volo
## a che altezza sta il soggetto nell'arte di ogni volo (0 in alto, 1 in basso): la carta grande lo porta sopra le scritte
const SOGGETTO: Dictionary[StringName, float] = {&"campagna": 0.34, &"atollo": 0.56, &"scuola": 0.45, &"dogfight": 0.62, &"sopravvivenza": 0.70, &"libera": 0.62, &"giorno": 0.48, &"bombardieri": 0.52}
const MIRA: float = 0.26     ## dove lo porta: a che altezza della carta
## il nastro d'angolo della carta in primo piano; gli altri sono voli liberi
const NASTRI: Dictionary[StringName, String] = {&"campagna": "YOUR MISSION", &"atollo": "BATTLE UNDER WAY", &"giorno": "TODAY ONLY"}
const SEGNI: String = "res://interfaccia/hangar/ui/segni/%s.svg"
const LATO: float = 46.0                             ## punti: le icone in alto
const CARTA_PARLANTE: float = 104.0                  ## punti: sotto, una carta piccola porta solo figura e nome
const CORPO_TITOLO: float = 44.0                     ## punti: il titolo della carta in primo piano (si stringe se non ci sta)
const CORPO_VOLA: float = 36.0
const FRECCE: float = 34.0                           ## punti: il posto delle tre frecce dentro VOLA
const RICHIAMO: float = 4.5                          ## secondi fra due lampi su VOLA
const RICHIAMI: int = 6                              ## poi basta, finché non si torna su questa pagina

var tasti: Dictionary[StringName, Button] = {}
var tasto_volo: CartaArte = CartaArte.new("atollo", 0.5)   ## la carta in primo piano: toccarla apre la scelta del volo
var tasto_vola: Button = KitMenu.pulsante("via")                        ## sta dentro la carta: si parte con ciò che la carta mostra
var targa: TargaPilota = TargaPilota.new()
## solo nel browser, in alto: torna al Portale, e schermo intero dove si può (su iPhone no)
var angoli: Dictionary[StringName, Button] = {}
var riquadro: Rect2                                  ## il posto lasciato all'aereo, in frazioni dello schermo
var scintille: Scintille = Scintille.new()
var leggera: bool = false                            ## profilo «leggera»: meno scintille

var _palco: Control = Control.new()                  # sotto a tutto: raccoglie il dito che gira l'aereo
var _titolo: Label = KitMenu.etichetta("", Color.WHITE)     # il nome del gioco
var _filo: Control = Control.new()                   # il filo d'ambra sotto il nome
var _logo: ShaderMaterial = ShaderMaterial.new()
var _nastro: Panel = Panel.new()
var _nastro_testo: Label = KitMenu.etichetta("", TemaUI.INCHIOSTRO)
var _cambia: Panel = Panel.new()
var _cambia_testo: Label = KitMenu.etichetta()
var _riga_volo: Label = KitMenu.etichetta()
var _sotto: Label = KitMenu.etichetta("", TemaUI.CARTA)
var _stelle: HBoxContainer = null                    # le stelle della missione scelta, sulla carta in primo piano
var _riga_aereo: Label = KitMenu.etichetta("", TemaUI.CIELO)
var _frecce: Control = Control.new()
var _nomi: Dictionary[StringName, Label] = {}
var _missione: Label = KitMenu.etichetta("", TemaUI.CARTA)          # sulla carta CAMPAGNA: la missione da fare
var _stelle_campagna: HBoxContainer = null
var _aereo_in_sala: Label = KitMenu.etichetta("", TemaUI.CARTA)     # sulla carta HANGAR: che aereo c'è dentro
var _nome_aereo: String = ""
var _in_piedi: bool = false
var _basso: bool = false              ## telefono di lato: poco spazio in altezza
var _punto: float = 0.0               ## il punto di questa impaginazione: su tablet e computer è più grande (`punto_scena`)
var _premuto: bool = false
var _da_dove: Vector2                 # dove si è posato il dito, quanto ha camminato e da quando: per capire se è un tocco secco
var _strada: float = 0.0
var _quando: int = 0
var lampo_vola: Riflesso = Riflesso.new(0.55, 0.10)    ## la luce che ogni tanto passa su VOLA
var lampo_carta: Riflesso = Riflesso.new(0.16, 0.13)   ## e quella che attraversa la carta grande
var _richiamo: Timer = Timer.new()
var _richiami: int = 0
var _sveglia: bool = false            ## la sala si muove: frecce, figure e scintille con lei
var _fase: float = 0.0
var conto_stelle: Label               ## sulla targa del pilota: le stelle prese su tutte
var segno_oggi: Panel = Panel.new()   ## su BATTAGLIE: la sfida di oggi non è ancora stata volata


func _init() -> void:
	name = "Casa"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_palco.name = "Palco"
	_palco.set_anchors_preset(Control.PRESET_FULL_RECT)
	_palco.gui_input.connect(_gesto)
	add_child(_palco)
	add_child(scintille)
	_titolo.name = "Titolo"
	_logo.shader = load("res://interfaccia/hangar/ui/logo.gdshader") as Shader
	_titolo.material = _logo
	add_child(_titolo)
	_filo.name = "Filo"
	_filo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_filo.draw.connect(_disegna_filo)
	add_child(_filo)
	conto_stelle = targa.conto_stelle
	tasti[&"pilota"] = targa
	targa.pressed.connect(func() -> void: voce.emit(&"pilota"))
	add_child(targa)
	for v: Array in PICCOLI:
		tasti[v[0]] = _tasto(v[0], "tondo", v[2])
	if PaginaWeb.schermo_intero_possibile():
		angoli[&"intero"] = _tasto(&"intero", "tondo", "intero")
	if PaginaWeb.si_esce():
		angoli[&"esci"] = _tasto(&"esci", "tondo", "esci")
	for v: Array in GRANDI:
		tasti[v[0]] = _carta(v[0], v[2], v[3])
	_prepara_primo_piano()
	_richiamo.wait_time = RICHIAMO
	_richiamo.timeout.connect(_chiama)
	add_child(_richiamo)
	for b: Button in tasti.values() + angoli.values() + [tasto_volo, tasto_vola]:
		MosseUI.premi(b)
	set_process(false)


func _tasto(quale: StringName, genere: String, segno: String) -> Button:
	var b: Button = KitMenu.pulsante(genere)
	b.name = String(quale)
	b.icon = load(SEGNI % segno) as Texture2D
	b.pressed.connect(func() -> void: voce.emit(quale))
	add_child(b)
	return b


func _carta(quale: StringName, arte: String, fuoco_y: float) -> CartaArte:
	var c: CartaArte = CartaArte.new(arte, fuoco_y)
	c.name = String(quale)
	c.pressed.connect(func() -> void:
		KitMenu.suono(&"clic")
		voce.emit(quale))
	var nome: Label = _scritta(KitMenu.etichetta())
	nome.uppercase = true
	_nomi[quale] = nome
	match quale:
		&"campagna":
			_missione = _scritta(_missione)
			_missione.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_missione.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			c.add_child(_missione)
		&"hangar":
			_aereo_in_sala = _scritta(_aereo_in_sala)
			_aereo_in_sala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_aereo_in_sala.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
			c.add_child(_aereo_in_sala)
		&"volo":
			segno_oggi.name = "Oggi"
			segno_oggi.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.add_child(segno_oggi)
	c.add_child(nome)
	add_child(c)
	return c


## le scritte posate su una figura hanno sempre la loro ombra: sotto passano nuvole e mare chiari
static func _scritta(l: Label) -> Label:
	l.add_theme_color_override("font_shadow_color", Color(TemaUI.NOTTE, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 5)
	return l


func _prepara_primo_piano() -> void:
	tasto_volo.name = "Volo"
	tasto_volo.in_primo_piano(0.75)
	tasto_volo.pressed.connect(func() -> void:
		KitMenu.suono(&"clic")
		voce.emit(&"volo"))
	add_child(tasto_volo)
	tasto_volo.add_child(lampo_carta)
	lampo_carta.set_anchors_preset(Control.PRESET_FULL_RECT)
	for striscia: Panel in [_nastro, _cambia]:
		striscia.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tasto_volo.add_child(striscia)
	for l: Label in [_nastro_testo, _cambia_testo]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.uppercase = true
		tasto_volo.add_child(l)
	for l: Label in [_riga_volo, _riga_aereo, _sotto]:
		tasto_volo.add_child(_scritta(l))
	_riga_volo.uppercase = true
	_riga_aereo.uppercase = true
	_riga_volo.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	_sotto.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	tasto_vola.name = "Vola"
	tasto_vola.pressed.connect(func() -> void: vola.emit())
	tasto_volo.add_child(tasto_vola)
	tasto_vola.add_child(lampo_vola)
	lampo_vola.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frecce.name = "Frecce"
	_frecce.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frecce.draw.connect(_disegna_frecce)
	tasto_vola.add_child(_frecce)
	# VOLA sta dentro la carta: con la croce direzionale ci si passa così
	tasto_volo.focus_neighbor_bottom = NodePath("Vola")
	tasto_vola.focus_neighbor_top = NodePath("..")


## la porta della Regia: c'è solo se il menu la chiede. Con la scritta, perché si trovi senza indovinare
func mostra_studio() -> void:
	if not angoli.has(&"studio"):
		var b: Button = _tasto(&"studio", "targa", "studio")
		b.text = "Regia"
		angoli[&"studio"] = b
		MosseUI.premi(b)


func _gesto(e: InputEvent) -> void:
	var b: InputEventMouseButton = e as InputEventMouseButton
	var m: InputEventMouseMotion = e as InputEventMouseMotion
	if b != null and b.button_index == MOUSE_BUTTON_LEFT:
		if b.pressed:
			_da_dove = b.position
			_strada = 0.0
			_quando = Time.get_ticks_msec()
		elif _premuto and _strada < 12.0 * _punto and Time.get_ticks_msec() - _quando < 450 and _sull_aereo(_da_dove):
			tocca_aereo.emit()
		_premuto = b.pressed
	elif m != null and _premuto:
		_strada += m.relative.length()
		trascina.emit(-m.relative.x / KitMenu.punto(get_viewport()) * 0.0075)


func _sull_aereo(dove: Vector2) -> bool:
	return Rect2(riquadro.position * size, riquadro.size * size).has_point(dove)


func aggiorna(nome_aereo: String) -> void:
	_nome_aereo = nome_aereo
	_scritte()


## la sala dorme o si muove: frecce, figure delle carte e scintille fanno lo stesso (con «meno movimento» stanno ferme)
func veglia(si: bool) -> void:
	var va: bool = si and MosseUI.vive()
	if va == _sveglia and scintille.visible == MosseUI.vive():
		return
	_sveglia = va
	set_process(va)
	scintille.veglia(va)
	tasto_volo.veglia(va)
	for v: Array in GRANDI:
		(tasti[v[0]] as CartaArte).veglia(va)
	if not va:
		_frecce.queue_redraw()
		segno_oggi.modulate.a = 1.0


func _process(dt: float) -> void:
	_fase += dt
	_frecce.queue_redraw()
	if segno_oggi.visible:
		segno_oggi.modulate.a = 0.72 + 0.28 * sin(_fase * 4.0)


## ogni tanto un lampo su VOLA e, una volta sì e una no, sulla carta
func _chiama() -> void:
	_richiami += 1
	if _richiami > RICHIAMI:
		_richiamo.stop()
	elif is_visible_in_tree():
		lampo_vola.passa(0.8)
		if _richiami % 2 == 0:
			lampo_carta.passa(1.1)


## i pezzi arrivano ognuno dal suo bordo, uno dopo l'altro e con un piccolo rimbalzo. `ritardo` in secondi: all'apertura la camera ha
## qualche istante da sola
func entra(ritardo: float = 0.0) -> void:
	_richiami = 0
	if is_inside_tree():
		_richiamo.start()
		if MosseUI.vive():
			create_tween().tween_callback(func() -> void: lampo_carta.passa(1.0)).set_delay(ritardo + 0.8)
	var p: float = KitMenu.punto(get_viewport())
	var molla: Tween.TransitionType = Tween.TRANS_BACK
	MosseUI.entra(_titolo, Vector2(0.0, -44.0 * p), ritardo, 0.6, molla)
	MosseUI.entra(_filo, Vector2(-60.0 * p, 0.0), ritardo + 0.2, 0.5)
	MosseUI.entra(targa, Vector2(-80.0 * p, 0.0), ritardo + 0.05, 0.5, molla)
	var i: int = 0
	for b: Button in _in_alto():
		MosseUI.entra(b, Vector2(0.0, -44.0 * p), ritardo + i * MosseUI.FILA)
		i += 1
	i = 0
	for v: Array in GRANDI:
		MosseUI.entra(tasti[v[0]], Vector2(0.0, 90.0 * p), ritardo + 0.14 + i * 0.07, 0.55, molla)
		i += 1
	MosseUI.entra(tasto_volo, Vector2(0.0, 150.0 * p) if _in_piedi else Vector2(150.0 * p, 0.0), ritardo + 0.06, 0.6, molla)
	MosseUI.entra(tasto_vola, Vector2(0.0, 34.0 * p), ritardo + 0.42, 0.45, molla)


## tutto fuori, per lasciare la scena alla camera (si parte in volo)
func esce() -> void:
	var p: float = KitMenu.punto(get_viewport())
	for c: Control in [_titolo, _filo] + _in_alto():
		MosseUI.esce(c, Vector2(0.0, -60.0 * p))
	MosseUI.esce(targa, Vector2(-90.0 * p, 0.0))
	for v: Array in GRANDI:
		MosseUI.esce(tasti[v[0]], Vector2(0.0, 100.0 * p))
	MosseUI.esce(tasto_volo, Vector2(0.0, 160.0 * p) if _in_piedi else Vector2(160.0 * p, 0.0))


## le icone, dal bordo verso il centro
func _in_alto() -> Array:
	return ([angoli.get(&"esci"), angoli.get(&"intero"), tasti[&"impostazioni"], angoli.get(&"studio")] as Array).filter(func(b: Variant) -> bool: return b != null)


# ---------------------------------------------------------------- disposizione

func impagina(area: Rect2, p: float) -> void:
	# la misura minima segue il carattere di prima: senza rimpicciolirlo, girando il telefono le scritte restano larghe com'erano
	for c: Control in [_titolo, _nastro_testo, _cambia_testo, _riga_volo, _riga_aereo, _sotto, _missione, _aereo_in_sala, targa.nome, conto_stelle, tasto_vola] + _nomi.values():
		c.add_theme_font_size_override("font_size", 1)
	position = Vector2.ZERO
	_punto = p
	var vista: Vector2 = get_viewport().get_visible_rect().size
	size = vista
	_in_piedi = area.size.x < area.size.y * 0.85      # quasi quadrata (finestra di computer): si impagina di lato
	_basso = area.size.y / p < 520.0
	var spazio: float = 8.0 * p
	# in alto a destra le icone
	var lato: float = LATO * p
	var x: float = area.end.x
	for b: Button in _in_alto():
		KitMenu.vesti(b, p)
		b.add_theme_constant_override("icon_max_width", int(22.0 * p))
		var largo_tasto: float = lato
		if not b.text.is_empty():                      # la Regia: segno e nome, larga quanto serve
			KitMenu.carattere(b, TemaUI.forte(), 16.0 * p)
			b.add_theme_constant_override("h_separation", int(6.0 * p))
			b.size = Vector2(0.0, lato)
			largo_tasto = maxf(lato, b.get_combined_minimum_size().x)
		b.size = Vector2(largo_tasto, lato)
		x -= largo_tasto
		b.position = Vector2(x, area.position.y)
		x -= spazio * 0.9
	# in alto a sinistra la targa del pilota
	var largo_targa: float = minf(x - area.position.x - spazio, (220.0 if _in_piedi else 190.0) * p)
	targa.position = area.position
	targa.size = Vector2(largo_targa, 52.0 * p)
	var eroe: Rect2
	var carte: Array[Rect2] = []
	var w: float
	var h: float
	if _in_piedi:
		var tutto: float = minf(area.size.x, 720.0 * p)
		var sporge: float = CartaArte.PENDENZA * 52.0 * p              # il taglio inclinato resta dentro i margini
		var largo: float = tutto - sporge * 2.0
		var x0: float = area.get_center().x - largo * 0.5
		w = (largo - spazio * 3.0) / 4.0
		if _nomi_ci_stanno(w - 16.0 * p, p):
			h = clampf(w * 1.2, 84.0 * p, clampf(area.size.y * 0.13, 84.0 * p, 150.0 * p))
			for i: int in 4:
				carte.append(Rect2(x0 + i * (w + spazio), area.end.y - h, w, h))
		else:                                                   # due per fila
			w = (largo - spazio) * 0.5
			h = clampf(area.size.y * 0.085, 56.0 * p, 72.0 * p)
			for i: int in 4:
				carte.append(Rect2(x0 + (i % 2) * (w + spazio), area.end.y - h * 2.0 - spazio + (i / 2) * (h + spazio), w, h))
		var alto: float = clampf(area.size.y * 0.30, 196.0 * p, 310.0 * p)      # l'aereo della sala resta grande
		if carte[0].position.y < carte[2].position.y - 1.0 and area.size.y < 700.0 * p:
			alto -= 22.0 * p          # telefono basso con le carte su due file: l'aereo ha bisogno di quel posto
		sporge = CartaArte.PENDENZA * alto * 0.5
		eroe = Rect2(area.get_center().x - tutto * 0.5 + sporge, carte[0].position.y - spazio * 1.4 - alto, tutto - sporge * 2.0, alto)
	else:
		var largo: float = clampf(area.size.x * 0.36, 232.0 * p, 440.0 * p)
		var alto: float = minf(area.size.y - lato - spazio, largo * 1.28)
		eroe = Rect2(area.end.x - largo - CartaArte.PENDENZA * alto * 0.5, area.end.y - alto, largo, alto)
		# la carta grande pende verso le piccole quanto più è alta: l'aria fra loro e il primo margine ne tengono conto
		var alta: float = clampf(area.size.y * 0.30, 92.0 * p, 112.0 * p) if _basso else clampf(area.size.x * 0.14, 92.0 * p, 220.0 * p)
		var primo: float = area.position.x + CartaArte.PENDENZA * alta * 0.5
		var aria_eroe: float = spazio * 1.6 + CartaArte.PENDENZA * (alto - alta) * 0.5
		w = minf((eroe.position.x - aria_eroe - primo - spazio * 3.0) / 4.0, 200.0 * p)
		h = alta if _basso else clampf(w * 1.12, 92.0 * p, alta)
		if _basso or _nomi_ci_stanno(w - 16.0 * p, p):
			for i: int in 4:
				carte.append(Rect2(primo + i * (w + spazio), area.end.y - h, w, h))
		else:                                                   # nomi lunghi in una finestra quasi quadrata: due per fila
			w = (eroe.position.x - aria_eroe - primo - spazio) * 0.5
			h = 84.0 * p
			for i: int in 4:
				carte.append(Rect2(primo + (i % 2) * (w + spazio), area.end.y - h * 2.0 - spazio + (i / 2) * (h + spazio), w, h))
	tasto_volo.position = eroe.position
	tasto_volo.size = eroe.size
	tasto_volo.disponi(p, 16.0, 0.30)
	for i: int in GRANDI.size():
		var c: CartaArte = tasti[GRANDI[i][0]] as CartaArte
		c.position = carte[i].position
		c.size = carte[i].size
		c.disponi(p, 11.0, 0.34)
	_impagina_logo(area, eroe, p)
	for v: Array in PICCOLI + [[&"intero", "Full screen"], [&"esci", "EXIT"], [&"studio", "Studio"], [&"pilota", "PILOT"], [&"campagna", "CAMPAIGN"], [&"volo", "BATTLES"], [&"scuola", "SCHOOL"], [&"hangar", "HANGAR"]]:
		var b: Button = tasti.get(v[0], angoli.get(v[0]))
		if b != null:
			b.accessibility_name = Traduzioni.t(v[1])
			b.tooltip_text = b.accessibility_name if b.icon != null else ""
	tasto_volo.accessibility_name = Traduzioni.t("CHANGE FLIGHT")
	# l'aereo: tutto quello che resta fra il nome del gioco e le carte
	var su: float = maxf(targa.position.y + targa.size.y, _titolo.position.y + _titolo.size.y)
	var aria: float = area.size.x * 0.02                   # la camera dondola: senza, l'elica uscirebbe dal bordo
	if _in_piedi:
		riquadro = _frazioni(Rect2(area.position.x + aria, su, area.size.x - aria * 2.0, eroe.position.y - spazio - su), vista)
	else:
		var giu: float = carte[0].position.y - spazio * 0.5
		riquadro = _frazioni(Rect2(area.position.x + aria, su, eroe.position.x - spazio - area.position.x - aria * 2.0, giu - su), vista)
	scintille.impagina(vista, p, leggera)
	_scritte()


## il nome del gioco: di lato su un telefono accanto alla targa, altrimenti sotto; il più grande che ci sta
func _impagina_logo(area: Rect2, eroe: Rect2, p: float) -> void:
	var font: Font = TemaUI.logo()            # il nome del gioco è latino in ogni lingua
	var x: float = area.position.x
	var su: float = targa.position.y + targa.size.y + 4.0 * p
	var largo: float = area.size.x
	var massimo: float = 60.0 * p
	var accanto: bool = not _in_piedi and _basso
	if accanto:
		x = targa.position.x + targa.size.x + 16.0 * p
		su = area.position.y
		largo = eroe.position.x - x - 10.0 * p
		massimo = 42.0 * p
	elif not _in_piedi:
		largo = eroe.position.x - x - 16.0 * p
		massimo = 68.0 * p
	var righe: PackedStringArray = ["AURORA PACIFIC"]
	var corpo: int = _corpo_per(righe, int(massimo), largo, font)
	if corpo < int(30.0 * p):
		righe = ["AURORA", "PACIFIC"]
		corpo = _corpo_per(righe, int(minf(massimo, 34.0 * p)), largo, font)
	KitMenu.carattere(_titolo, font, corpo)
	_titolo.text = "\n".join(righe)
	var fra: int = int(-corpo * 0.30)
	_titolo.add_theme_constant_override("line_spacing", fra)
	_titolo.add_theme_color_override("font_shadow_color", Color(TemaUI.NOTTE, 0.75))
	_titolo.add_theme_constant_override("shadow_offset_x", 0)
	_titolo.add_theme_constant_override("shadow_offset_y", int(3.0 * p))
	_titolo.add_theme_constant_override("shadow_outline_size", int(7.0 * p))
	var alto: float = font.get_height(corpo) * righe.size() + fra * (righe.size() - 1)
	_titolo.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_titolo.size = Vector2.ZERO
	_titolo.size = Vector2(minf(_larga(righe, corpo, font) + 6.0 * p, largo), alto)
	if accanto:
		_titolo.position = Vector2(x, maxf(area.position.y, targa.position.y + (targa.size.y - alto) * 0.5))
	else:
		_titolo.position = Vector2(x, su)
	_logo.set_shader_parameter("alto", _titolo.size.y)
	_filo.position = _titolo.position + Vector2(2.0 * p, _titolo.size.y - corpo * 0.12)
	_filo.size = Vector2(_titolo.size.x * 0.82, maxf(2.0, 3.0 * p))
	_filo.queue_redraw()


static func _corpo_per(righe: PackedStringArray, massimo: int, largo: float, font: Font) -> int:
	for c: int in range(massimo, 11, -1):
		if _larga(righe, c, font) + 6.0 <= largo:
			return c
	return 12


func _disegna_filo() -> void:
	var w: float = _filo.size.x
	var h: float = _filo.size.y
	var oro: Color = Color(1.0, 0.82, 0.44)
	_filo.draw_polygon(PackedVector2Array([Vector2(h, 0.0), Vector2(w, 0.0), Vector2(w - h, h), Vector2(0.0, h)]),
			PackedColorArray([oro, Color(oro, 0.0), Color(oro, 0.0), oro]))


## tre punte che scorrono verso destra: «di qui si parte»
func _disegna_frecce() -> void:
	var p: float = _punto
	var cy: float = _frecce.size.y * 0.5
	for i: int in 3:
		var quanto: float = 0.85 if not _sveglia else 0.22 + 0.78 * maxf(0.0, sin(_fase * 5.0 - i * 0.9))
		var x: float = (2.0 + i * 10.0) * p
		_frecce.draw_polyline(PackedVector2Array([Vector2(x, cy - 9.0 * p), Vector2(x + 7.0 * p, cy), Vector2(x, cy + 9.0 * p)]),
				Color(TemaUI.INCHIOSTRO, quanto), 3.4 * p, true)


func _nomi_ci_stanno(largo: float, p: float) -> bool:
	var font: Font = TemaUI.forte()
	return GRANDI.all(func(v: Array) -> bool:
		return font.get_string_size(Traduzioni.t(v[1]).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(ceil(11.0 * p))).x <= largo)


# ---------------------------------------------------------------- scritte

func _scritte() -> void:
	if size.x <= 0.0 or tasto_volo.size.x <= 0.0:
		return
	var p: float = _punto
	_primo_piano(p)
	_carte(p)
	_inviti(p)


## la carta grande: figura, nastro, «cambia volo», stelle o aereo, titolo, una riga, VOLA
func _primo_piano(p: float) -> void:
	var modo: StringName = SceltaVolo.modalita
	var in_campagna: bool = modo == &"campagna"
	if tasto_volo.arte() != String(modo):
		tasto_volo.cambia_arte(String(modo), 0.5)
	tasto_volo.mira_a(SOGGETTO[modo], MIRA)
	var w: float = tasto_volo.size.x
	var h: float = tasto_volo.size.y
	var stretta: bool = h < 230.0 * p
	var margine: float = clampf(w * 0.05 / p, 13.0, 22.0) * p
	var dentro: float = w - margine * 2.0
	# VOLA, in fondo
	var alto_vola: float = (58.0 if stretta else 64.0) * p
	tasto_vola.size = Vector2(dentro, alto_vola)
	tasto_vola.position = Vector2(margine, h - margine * 0.85 - alto_vola)
	KitMenu.vesti(tasto_vola, p)
	var posto_frecce: float = FRECCE * p
	for stato: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var s: StyleBox = tasto_vola.get_theme_stylebox(stato)
		s.content_margin_left = 10.0 * p + posto_frecce * 0.5
		s.content_margin_right = 10.0 * p + posto_frecce * 0.5
	KitMenu.adatta(tasto_vola, Traduzioni.t("FLY"), TemaUI.azione(), CORPO_VOLA, dentro - 24.0 * p - posto_frecce, p)
	tasto_vola.clip_text = true
	var scritta_vola: float = tasto_vola.get_theme_font("font").get_string_size(tasto_vola.text, HORIZONTAL_ALIGNMENT_LEFT, -1, tasto_vola.get_theme_font_size("font_size")).x
	_frecce.size = Vector2(posto_frecce, alto_vola)
	_frecce.position = Vector2(minf((dentro + scritta_vola) * 0.5 + 12.0 * p, dentro - posto_frecce - 4.0 * p), 0.0)
	_frecce.queue_redraw()
	for lampo: Array in [[lampo_vola, KitMenu.PENDENZA["via"], 13.0], [lampo_carta, CartaArte.PENDENZA, 16.0]]:
		var m: ShaderMaterial = (lampo[0] as Riflesso).material as ShaderMaterial
		m.set_shader_parameter("pendenza", lampo[1])
		m.set_shader_parameter("taglio", float(lampo[2]) * p)
	# in alto: il nastro a sinistra e «cambia volo» a destra
	var su: float = 11.0 * p
	var w_nastro: float = _striscia(_nastro, _nastro_testo, Traduzioni.t(NASTRI.get(modo, "FREE FLIGHT")), Color(TemaUI.CREMA, 0.96), Color(0, 0, 0, 0), dentro, p)
	_nastro.position = Vector2(margine, su)
	_nastro_testo.position = _nastro.position
	var cambia: String = Traduzioni.t("CHANGE FLIGHT") + "  →"
	var serve: float = TemaUI.forte().get_string_size(cambia.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.0 * p)).x + 22.0 * p
	var di_fianco: bool = w_nastro + 10.0 * p + serve <= dentro
	var w_cambia: float = _striscia(_cambia, _cambia_testo, cambia, Color(TemaUI.NOTTE, 0.70), Color(TemaUI.CARTA, 0.50), dentro, p)
	_cambia.position = Vector2(w - margine - w_cambia, su) if di_fianco else Vector2(margine, su + 29.0 * p)
	_cambia_testo.position = _cambia.position
	var sotto_le_strisce: float = _cambia.position.y + _cambia.size.y + 1.0 * p
	# dal basso: la riga, il titolo, e sopra le stelle (campagna) o l'aereo (volo libero). Le altezze sono quelle vere dei caratteri (col
	# ripiego giapponese sono alte una volta e mezza il corpo): sopra le maiuscole resta aria, e le righe ci si appoggiano
	var y: float = tasto_vola.position.y - 4.0 * p
	var da_prendere: String = _da_prendere()
	_sotto.add_theme_color_override("font_color", TemaUI.CARTA if da_prendere.is_empty() else TemaUI.AMBRA)
	var frase: String = _dove() if da_prendere.is_empty() else da_prendere
	var alto_sotto: float = _riga_sotto(frase, dentro, p)
	_sotto.position = Vector2(margine, y - alto_sotto)
	_sotto.size = Vector2(dentro, alto_sotto)
	y -= alto_sotto
	var tetto: float = sotto_le_strisce
	var riga_sopra: float = TemaUI.forte().get_height(int(16.0 * p))
	var posto: float = y - tetto - riga_sopra
	var due: int = 2 if posto >= 2.0 * 34.0 * p else 1
	var alto_titolo: float = _titolo_su(_riga_volo, _che_cosa(), minf(CORPO_TITOLO * p, posto * 0.72) / p, dentro, due, p)
	var corpo: float = float(_riga_volo.get_theme_font_size("font_size"))
	var cima: float = y - alto_titolo + corpo * 0.12
	_riga_volo.position = Vector2(margine, cima)
	_riga_volo.size = Vector2(dentro, 0.0)
	_riga_volo.size = Vector2(dentro, alto_titolo)
	var sopra_il_titolo: float = maxf(tetto, cima - riga_sopra + minf(corpo * 0.22, 9.0 * p))
	if _stelle != null:
		tasto_volo.remove_child(_stelle)
		_stelle.queue_free()
		_stelle = null
	_riga_aereo.visible = not in_campagna
	if in_campagna:
		_stelle = StellaUI.fila(Archivio.missione(SceltaVolo.missione_campagna)["stelle"], 17.0, p)
		tasto_volo.add_child(_stelle)
		_stelle.position = Vector2(margine, sopra_il_titolo + 2.0 * p)
		# sopra il cielo chiaro le stelle vuote si perdono: sotto, una striscia scura
		var fila: HBoxContainer = _stelle
		var dietro: StyleBoxFlat = KitMenu.stile(Color(TemaUI.NOTTE, 0.62), Color(0, 0, 0, 0), 0.0, 6.0 * p)
		dietro.corner_detail = 1
		dietro.skew = Vector2(CartaArte.PENDENZA, 0.0)
		fila.draw.connect(func() -> void: fila.draw_style_box(dietro, Rect2(Vector2(-6.0 * p, -2.0 * p), fila.size + Vector2(12.0, 4.0) * p)))
	else:
		KitMenu.adatta(_riga_aereo, _nome_aereo, TemaUI.forte(), 16.0, dentro, p)
		_riga_aereo.clip_text = true
		_riga_aereo.visible = sopra_il_titolo >= su + _nastro.size.y + 24.0 * p          # in una carta bassa l'aereo si vede già dietro
		_riga_aereo.position = Vector2(margine, sopra_il_titolo)
		_riga_aereo.size = Vector2(dentro, 0.0)
		_riga_aereo.size = Vector2(dentro, riga_sopra)


## un'etichetta su una striscia inclinata (nastro e «cambia volo»); torna la larghezza
func _striscia(fondo: Panel, l: Label, testo: String, colore: Color, bordo: Color, largo: float, p: float) -> float:
	KitMenu.adatta(l, testo, TemaUI.forte(), 13.0, largo - 18.0 * p, p)
	var font: Font = TemaUI.forte()
	var scritto: float = font.get_string_size(testo.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x
	var misura: Vector2 = Vector2(scritto + 20.0 * p, 23.0 * p)
	var s: StyleBoxFlat = KitMenu.stile(colore, bordo, maxf(1.0, p) if bordo.a > 0.0 else 0.0)
	s.set_corner_radius_all(int(6.0 * p))
	s.skew = Vector2(0.22, 0.0)
	fondo.add_theme_stylebox_override("panel", s)
	fondo.size = misura
	l.size = misura
	return misura.x


## la riga sotto il titolo: una sola se ci sta, altrimenti due. Torna l'altezza
func _riga_sotto(frase: String, largo: float, p: float) -> float:
	var font: Font = TemaUI.note()
	var corpo: int = TemaUI.corpo_adatto(frase, font, int(15.0 * p), int(ceil(12.0 * p)), largo)
	_sotto.autowrap_mode = TextServer.AUTOWRAP_OFF if corpo > 0 else TextServer.AUTOWRAP_WORD_SMART
	if corpo < 0:
		corpo = int(ceil(12.0 * p))
	KitMenu.carattere(_sotto, font, corpo)
	_sotto.text = frase
	_sotto.add_theme_constant_override("line_spacing", int(-2.0 * p))
	var righe: int = 1 if _sotto.autowrap_mode == TextServer.AUTOWRAP_OFF else 2
	_sotto.max_lines_visible = righe
	_sotto.clip_text = true
	return font.get_height(corpo) * righe - 2.0 * p * (righe - 1)


## un titolo in corsivo al corpo più grande con cui sta in una riga; se dovesse scendere sotto i tre quarti va su due. Torna l'altezza
static func _titolo_su(l: Label, testo: String, corpo: float, largo: float, righe_max: int, p: float) -> float:
	var font: Font = TemaUI.azione()
	var maiuscole: String = testo.to_upper()
	var minimo: int = int(ceil(16.0 * p))
	var scelto: int = minimo
	var intera: bool = maiuscole.contains(" ")          # senza spazi (giapponese) non si spezza: si rimpicciolisce
	var righe: int = righe_max if intera else 1
	for c: int in range(int(corpo * p), minimo - 1, -1):
		if font.get_string_size(maiuscole, HORIZONTAL_ALIGNMENT_LEFT, -1, c).x <= largo and (righe_max < 2 or c >= corpo * p * 0.72 or not intera):
			scelto = c
			righe = 1
			break
		if righe_max >= 2 and intera and c <= corpo * p * 0.84 and _sta_in_due(font, maiuscole, c, largo):
			scelto = c
			righe = 2
			break
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if righe > 1 else TextServer.AUTOWRAP_OFF
	l.max_lines_visible = righe
	l.clip_text = true
	KitMenu.carattere(l, font, scelto)
	l.text = testo
	var fra: int = int(-scelto * 0.40)
	l.add_theme_constant_override("line_spacing", fra)
	return font.get_height(scelto) * righe + fra * (righe - 1)


static func _sta_in_due(font: Font, testo: String, corpo: int, largo: float) -> bool:
	for parola: String in testo.split(" ", false):
		if font.get_string_size(parola, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x > largo:
			return false
	return font.get_multiline_string_size(testo, HORIZONTAL_ALIGNMENT_LEFT, largo, corpo).y <= font.get_height(corpo) * 2.0 + 1.0


## le quattro carte: il nome in basso; su CAMPAGNA la missione da fare con le sue stelle, su HANGAR l'aereo che c'è
func _carte(p: float) -> void:
	var margine: float = 9.0 * p
	var cime: Dictionary[StringName, float] = {}           # dove comincia il nome di ogni carta
	for v: Array in GRANDI:
		var c: CartaArte = tasti[v[0]] as CartaArte
		var nome: Label = _nomi[v[0]]
		var dentro: float = c.size.x - margine * 2.0 + 2.0 * p
		var font: Font = TemaUI.forte()
		var testo: String = Traduzioni.t(v[1])
		var corpo: int = TemaUI.corpo_adatto(testo.to_upper(), font, int(minf(22.0 * p, c.size.y * 0.22)), int(ceil(11.0 * p)), dentro)
		if corpo < 0:
			corpo = int(ceil(11.0 * p))
		KitMenu.carattere(nome, font, corpo)
		nome.text = testo
		nome.clip_text = true
		var alto: float = font.get_height(corpo)
		nome.position = Vector2(margine - p, c.size.y - alto - p)
		nome.size = Vector2(dentro, 0.0)
		nome.size = Vector2(dentro, alto)
		cime[v[0]] = nome.position.y + corpo * 0.24
	var campagna: CartaArte = tasti[&"campagna"] as CartaArte
	if _stelle_campagna != null:
		campagna.remove_child(_stelle_campagna)
		_stelle_campagna.queue_free()
	_stelle_campagna = StellaUI.fila(Archivio.missione(SceltaVolo.missione_campagna)["stelle"], 13.0, p)
	campagna.add_child(_stelle_campagna)
	_stelle_campagna.position = Vector2(margine, cime[&"campagna"] - 13.0 * p)
	# su una carta stretta missione e stelle si leggono a fatica e coprono la figura: lì restano figura e nome
	_stelle_campagna.visible = campagna.size.x >= CARTA_PARLANTE * p
	for coppia: Array in [[_missione, campagna, str(SceltaVolo.dati_missione(SceltaVolo.missione_campagna)["nome"]), _stelle_campagna.position.y - p],
			[_aereo_in_sala, tasti[&"hangar"], _nome_aereo, cime[&"hangar"] + p]]:
		var l: Label = coppia[0]
		var c: CartaArte = coppia[1]
		var fondo: float = coppia[3]
		var largo: float = c.size.x - margine * 2.0 + 4.0 * p
		var font: Font = TemaUI.note()
		var corpo: int = int(maxf(ceil(11.0 * p), 12.0 * p))
		var riga: float = font.get_height(corpo) - 3.0 * p
		var righe: int = clampi(int((fondo - 4.0 * p) / riga), 0, 2)
		KitMenu.carattere(l, font, corpo)
		l.text = coppia[2]
		l.visible = righe > 0 and not l.text.is_empty() and c.size.x >= CARTA_PARLANTE * p
		l.max_lines_visible = maxi(1, righe)
		l.clip_text = true
		l.add_theme_constant_override("line_spacing", int(-3.0 * p))
		var alto: float = riga * maxi(1, righe) + 3.0 * p
		l.size = Vector2(largo, 0.0)
		l.size = Vector2(largo, alto)
		l.position = Vector2(margine, fondo - alto)


## invito a tornare: le stelle prese su quelle che ci sono, e un segno finché la sfida di oggi non è stata volata
func _inviti(p: float) -> void:
	var prese: int = 0
	var missioni: Array[StringName] = SceltaVolo.campagna()
	var carriera: Dictionary = Archivio.conto().leggi_carriera()     # una lettura sola: ogni lettura copia tutto
	var fatte: Dictionary = RegoleCarriera.missioni(carriera)
	for id: StringName in missioni:
		for s: Variant in fatte.get(String(id), {}).get("stelle", []):
			prese += 1 if int(s) > 0 else 0
	conto_stelle.text = "%d/%d" % [prese, missioni.size() * 3]
	targa.quota = float(prese) / maxf(1.0, missioni.size() * 3.0)
	var chi: String = str(Archivio.pilota().get("nominativo", ""))
	targa.disponi(p, chi if not chi.is_empty() else Traduzioni.t("PILOT"))
	var battaglie: Button = tasti[&"volo"]
	var rombo: StyleBoxFlat = KitMenu.stile(TemaUI.CIELO, TemaUI.NOTTE, maxf(1.0, p))
	rombo.set_corner_radius_all(int(7.0 * p))              # tagliato a metà del lato: viene un rombo
	rombo.shadow_color = Color(TemaUI.CIELO, 0.55)
	rombo.shadow_size = int(6.0 * p)
	segno_oggi.add_theme_stylebox_override("panel", rombo)
	segno_oggi.size = Vector2(14.0, 14.0) * p
	segno_oggi.position = Vector2(battaglie.size.x - 18.0 * p, 8.0 * p)
	segno_oggi.visible = carriera.get("sopravvivenza", {}).get("giorno", {}).get("d", "") != ModoSopravvivenza.oggi()


## la prima stella che manca alla missione scelta, se qualcuna c'è già: la si riprova per prenderla
func _da_prendere() -> String:
	if SceltaVolo.modalita != &"campagna":
		return ""
	var stelle: Array = Archivio.missione(SceltaVolo.missione_campagna)["stelle"]
	var prese: int = stelle.filter(func(s: Variant) -> bool: return int(s) > 0).size()
	if prese == 0 or prese >= stelle.size():
		return ""
	for i: int in stelle.size():
		if int(stelle[i]) == 0:
			return TestiMissione.testo("%s.stella.%d" % [SceltaVolo.missione_campagna, i + 1])
	return ""


func _che_cosa() -> String:
	if SceltaVolo.modalita == &"campagna":
		return str(SceltaVolo.dati_missione(SceltaVolo.missione_campagna)["nome"])
	return Traduzioni.t(SceltaVolo.NOMI_MODALITA[SceltaVolo.modalita])


## dove e quando si vola (senza l'ora); di un volo libero, che cosa si fa: il posto cambia ogni volta
func _dove() -> String:
	if SceltaVolo.modalita != &"campagna":
		return Traduzioni.t(SceltaVolo.spiega(SceltaVolo.modalita))
	return str(SceltaVolo.dati_missione(SceltaVolo.missione_campagna)["luogo"]).get_slice(". ", 0)


static func _larga(righe: PackedStringArray, corpo: int, font: Font) -> float:
	var largo: float = 0.0
	for r: String in righe:
		largo = maxf(largo, font.get_string_size(r, HORIZONTAL_ALIGNMENT_LEFT, -1, corpo).x)
	return largo


static func _frazioni(r: Rect2, vista: Vector2) -> Rect2:
	return Rect2(r.position / vista, r.size / vista)
