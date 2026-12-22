class_name Scarico
extends CanvasLayer
## Nel browser una missione arriva da fuori la prima volta che la si gioca: qui si vede quanto manca, e se la rete cade si sceglie se
## riprovare o tornare indietro. Arrivata, se ne prepara il volo: all'apertura del gioco non si poteva. Intanto la carta del Pacifico si
## avvicina al posto della battaglia: è già in memoria, non pesa niente. Sta sopra il sipario e sotto la schermata d'attesa dell'avvio.

signal _scelta(riprova: bool)

const NOTTE: Color = Color(0.02, 0.04, 0.07)
const AVVICINA: float = 1.8                ## secondi in cui la carta va dal Pacifico intero al posto della missione
const INTORNO: Vector2 = Vector2(15.0, 9.0) ## gradi che si vedono attorno alla missione, per parte
const GRADO: float = 22.0                  ## un grado non diventa mai più largo di così (punti): oltre, la carta sgrana
const ARRIVO_DAL_DISCO: float = 0.15       ## la parte di barra quando i pacchetti sono già scesi e vanno solo aperti

var arrivo: float = 0.6                    ## la parte di barra che spetta allo scaricamento; il resto è la preparazione del volo
var barra: Attesa.Barra = Attesa.Barra.new()
var riprova: Button = KitMenu.pulsante("via")
var indietro: Button = KitMenu.pulsante()

var _radice: Control = Control.new()
var _carta: CartaPacifico = null
var _segno: Control = Control.new()        ## il cerchio attorno al posto della missione
var _dove: Vector2 = Vector2.INF
var _missione: StringName
var _titolo: Label = KitMenu.etichetta()
var _luogo: Label = KitMenu.etichetta()
var _fase: Label = KitMenu.etichetta()
var _percento: Label = KitMenu.etichetta()
var _nome: String = ""
var _mega: float = 0.0
var _caduta: bool = false
var _c_era_il_3d: bool = false
var _prepara: StringName = &""             ## che cosa si sta preparando (Attesa.GRUPPI); vuoto = si scarica ancora


func _init(titolo: String = "", missione: StringName = &"") -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "Scarico"
	_nome = titolo
	_missione = missione
	_dove = LuoghiMissioni.di(missione)


func _ready() -> void:
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.mouse_filter = Control.MOUSE_FILTER_STOP
	_radice.theme = TemaUI.tema()
	_radice.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(_radice)
	var fondo: ColorRect = ColorRect.new()
	fondo.color = NOTTE
	fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(fondo)
	if _dove.is_finite():
		_metti_carta()
	for c: Control in [_titolo, _luogo, _fase, _percento, barra]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_radice.add_child(c)
	for b: Button in [riprova, indietro]:
		b.visible = false
		_radice.add_child(b)
	riprova.pressed.connect(_scelta.emit.bind(true))
	indietro.pressed.connect(_scelta.emit.bind(false))
	# questa schermata copre tutto: l'hangar che le sta dietro non lo vede nessuno, e disegnarlo rallentava ogni passo della preparazione
	_c_era_il_3d = not get_viewport().disable_3d
	get_viewport().disable_3d = true
	get_viewport().size_changed.connect(_cambia_misura)
	_cambia_misura(true)


func _exit_tree() -> void:
	if _c_era_il_3d:
		get_viewport().disable_3d = false


func _cambia_misura(appena_aperta: bool = false) -> void:
	impagina()
	if _carta == null:
		return
	var v: Vector2 = get_viewport().get_visible_rect().size
	var p: float = KitMenu.punto(get_viewport())
	_carta.punto = p
	_carta.size = v
	var scritte: Rect2 = Rect2(_titolo.position, Vector2(_titolo.size.x, v.y - _titolo.position.y))
	_carta.occupati = [scritte]
	if appena_aperta:
		var tutto: Array[Vector2] = []
		for o: Dictionary in StatoCampagna.OPERAZIONI:
			tutto.append(o["punto"])
		_carta.inquadra(tutto, Rect2(Vector2.ZERO, v), true)
	var intorno: Vector2 = Vector2(maxf(INTORNO.x, v.x * 0.5 / (GRADO * p)), INTORNO.y)
	var sopra: Rect2 = Rect2(0.0, 0.0, v.x, scritte.position.y)
	_carta.inquadra([_dove - intorno, _dove + intorno] as Array[Vector2], sopra, not appena_aperta, AVVICINA)


func _metti_carta() -> void:
	_carta = CartaPacifico.new()
	_carta.cerchiato = _dove
	_radice.add_child(_carta)
	# le scritte stanno in basso, sul buio
	var sfuma: Gradient = Gradient.new()
	sfuma.set_color(0, Color(NOTTE, 0.0))
	sfuma.set_color(1, Color(NOTTE, 0.94))
	sfuma.set_offset(0, 0.35)
	sfuma.set_offset(1, 0.82)
	var tinta: GradientTexture2D = GradientTexture2D.new()
	tinta.gradient = sfuma
	tinta.width = 4
	tinta.height = 256
	tinta.fill_to = Vector2(0.0, 1.0)
	var velo: TextureRect = TextureRect.new()
	velo.texture = tinta
	velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	velo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_radice.add_child(velo)
	_segno.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_segno.draw.connect(_disegna_segno)
	_radice.add_child(_segno)


func _process(_delta: float) -> void:
	if _carta != null:
		_segno.queue_redraw()


## un tondo rosso e un cerchio che si allarga, come una matita grassa sulla carta di un comando
func _disegna_segno() -> void:
	var p: float = _carta.punto
	var qui: Vector2 = _carta.dove(_dove)
	var onda: float = fmod(Time.get_ticks_msec() / 1600.0, 1.0)
	_segno.draw_arc(qui, 13.0 * p, 0.0, TAU, 48, TemaUI.ROSSO, 2.5 * p, true)
	_segno.draw_arc(qui, (13.0 + 22.0 * onda) * p, 0.0, TAU, 48, Color(TemaUI.ROSSO, 0.7 * (1.0 - onda)), 2.0 * p, true)
	_segno.draw_circle(qui, 3.5 * p, TemaUI.ROSSO, true, -1.0, true)


## fa arrivare i pacchetti che mancano. Falso se chi gioca ci ha rinunciato
func porta(nomi: Array[StringName]) -> bool:
	_mega = Pacchetti.da_scaricare(nomi) / 1e6
	if _mega < 0.5:                          # è già tutto sul dispositivo: non si parla di scaricare
		arrivo = 0.0 if Pacchetti.mancano(nomi).is_empty() else ARRIVO_DAL_DISCO
		_prepara = &"carica"
	while true:
		_caduta = false
		impagina()
		if await Pacchetti.prendi(nomi, _avanza):
			return true
		_caduta = true
		impagina()
		KitMenu.fuoco(riprova)
		if not await _scelta:
			return false
	return false


func _avanza(parte: float) -> void:
	barra.vera = parte * arrivo
	_percento.text = "%d%%" % floori(barra.vera * 100.0)


## terreno, mezzi ed effetti della missione appena arrivata: gli shader si compilano qui, non in mezzo alla battaglia
func prepara(id_missione: StringName) -> void:
	var p: Preparazione = Preparazione.new()
	add_child(p)
	p.avanzata.connect(func(parte: float, gruppo: StringName) -> void:
		barra.vera = lerpf(arrivo, 1.0, parte)
		_percento.text = "%d%%" % floori(barra.vera * 100.0)
		if gruppo != _prepara:
			_prepara = gruppo
			impagina())
	p.elenca(id_missione, false)
	await p.esegui()
	p.queue_free()


func impagina() -> void:
	if not is_inside_tree():
		return
	var v: Viewport = get_viewport()
	var p: float = KitMenu.punto(v)
	var area: Rect2 = KitMenu.area(v)
	var largo: float = minf(area.size.x - 32.0 * p, 480.0 * p)
	var x: float = area.get_center().x - largo * 0.5
	# con la carta le scritte stanno in basso, come sul video d'apertura; i tasti di quando la rete cade vogliono il loro posto
	var y: float = area.get_center().y if _carta == null else area.end.y - (92.0 if _caduta else 30.0) * p
	KitMenu.adatta(_titolo, _nome, TemaUI.titoli(), 28.0, largo, p)
	_posa(_titolo, Rect2(x, y - (78.0 if _carta == null else 103.0) * p, largo, 38.0 * p))
	_titolo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_luogo.visible = _carta != null
	if _luogo.visible:
		KitMenu.adatta(_luogo, TestiMissione.testo(String(_missione) + ".luogo").get_slice(". ", 0), TemaUI.testo(), 14.0, largo, p)
		_luogo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_posa(_luogo, Rect2(x, y - 59.0 * p, largo, 20.0 * p))
	if _caduta:
		KitMenu.carattere(_fase, TemaUI.testo(), 15.0 * p)
		_fase.text = Traduzioni.t("The download stopped. Check the connection and try again.")
	elif _prepara != &"":
		KitMenu.adatta(_fase, Traduzioni.t(Attesa.GRUPPI[_prepara]), TemaUI.testo(), 15.0, largo * 0.8, p)
	else:
		KitMenu.adatta(_fase, "%s · %d MB" % [Traduzioni.t("DOWNLOADING THE MISSION"), ceili(_mega)], TemaUI.testo(), 15.0, largo * 0.8, p)
	_fase.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if _caduta else TextServer.AUTOWRAP_OFF
	_fase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if _caduta else HORIZONTAL_ALIGNMENT_LEFT
	_posa(_fase, Rect2(x, y - 30.0 * p, largo if _caduta else largo * 0.8, (44.0 if _caduta else 26.0) * p))
	KitMenu.carattere(_percento, TemaUI.titoli(), 18.0 * p)
	_percento.add_theme_color_override("font_color", TemaUI.AMBRA)
	_percento.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_posa(_percento, Rect2(x, y - 30.0 * p, largo, 26.0 * p))
	_posa(barra, Rect2(x, y, largo, 14.0 * p))
	_percento.visible = not _caduta
	barra.visible = not _caduta
	var meta: float = (largo - 12.0 * p) * 0.5
	for b: Button in [riprova, indietro]:
		b.visible = _caduta
		KitMenu.vesti(b, p)
		KitMenu.adatta(b, Traduzioni.t("TRY AGAIN" if b == riprova else "MENU"), TemaUI.titoli(), 18.0, meta - 20.0 * p, p)
		_posa(b, Rect2(x if b == indietro else x + meta + 12.0 * p, y + 28.0 * p, meta, 48.0 * p))


func _posa(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size
