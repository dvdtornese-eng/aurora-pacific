class_name Cinegiornale
extends Control
## Il cinegiornale di fine operazione, come nel gioco di prima: titoli d'epoca e le giocate migliori delle sue missioni. Là si rivolavano le
## missioni; qui, sul telefono, ricaricarne quattro costerebbe minuti: ogni giocata migliore lascia una foto (RipresaFinale), e il filmato si
## monta con quelle. Vale solo per la campagna; ogni missione tiene la sua foto più bella.

signal finito

const CARTELLA: String = "user://cinegiornale/"
const ELENCO: String = CARTELLA + "elenco.json"
const TESTI: String = "res://dati/foto/cinegiornale.json"
const LATO: int = 1024               ## pixel del lato lungo di una foto: circa 90 KB l'una
const QUALITA: float = 0.8
const TITOLO: float = 3.6            ## s
const FOTO: float = 4.4
const CHIUSA: float = 4.6
const STACCO: float = 0.35           ## s: il nero fra una scena e l'altra
const AL_MASSIMO: int = 5
const TOCCO_DOPO: float = 0.5        ## s: chi ha appena toccato «avanti» non lo salta senza volerlo
const IN_PIEDI: float = 1.18         ## altezza dell'immagine su un telefono in piedi, in larghezze
const MUSICA: String = "res://audio/suoni/musica_vittoria.ogg"

static var _testi: Dictionary = {}

var operazione: int = 0
var scene: Array[Dictionary] = []    ## {"testata"} | {"foto": Texture2D, "didascalia"} | {"fine"}, ognuna coi suoi secondi
var quale: int = -1
var _t: float = 0.0
var _vissuto: float = 0.0
var _foto: TextureRect = TextureRect.new()
var _quadro: Control = Control.new()
var _grande: Label = null
var _sotto: Label = null
var _didascalia: Label = null
var _salta: Label = null
var _pellicola: ColorRect = ColorRect.new()
var _nero: ColorRect = ColorRect.new()
var _righe: Array[ColorRect] = [ColorRect.new(), ColorRect.new()]     ## le due righe sopra e sotto i titoli
var _musica: AudioStreamPlayer = null
var _chiuso: bool = false


# ---------------------------------------------------------------- le foto

static func _elenco() -> Dictionary:
	if not FileAccess.file_exists(ELENCO):
		return {}
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(ELENCO))
	return d if d is Dictionary else {}


## la giocata migliore di una missione: resta la foto se vale più di quella che c'era. `specie`: aereo, nave, portaerei, terra
static func ricorda(id: StringName, valore: float, specie: String, i: Image) -> bool:
	if Bozza.aperta:                     # una bozza non lascia niente, neanche le foto
		return false
	if StatoCampagna.operazione_di(id) == 0 or i == null or i.is_empty():
		return false
	var e: Dictionary = _elenco()
	if float((e.get(String(id), {}) as Dictionary).get("valore", -INF)) > valore:
		return false
	var scala: float = minf(1.0, float(LATO) / maxi(i.get_width(), i.get_height()))
	i.convert(Image.FORMAT_RGB8)
	if scala < 1.0:
		i.resize(roundi(i.get_width() * scala), roundi(i.get_height() * scala), Image.INTERPOLATE_BILINEAR)
	DirAccess.make_dir_recursive_absolute(CARTELLA)
	if i.save_jpg(CARTELLA + String(id) + ".jpg", QUALITA) != OK:
		return false
	e[String(id)] = {"valore": valore, "specie": specie}
	_scrivi(e)
	return true


static func _scrivi(e: Dictionary) -> void:
	DirAccess.make_dir_recursive_absolute(CARTELLA)
	var f: FileAccess = FileAccess.open(ELENCO, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(e))


## le missioni dell'operazione che hanno una foto, nell'ordine della campagna; se sono troppe restano le più belle
static func con_foto(n: int) -> Array[StringName]:
	var r: Array[StringName] = []
	if n <= 0:
		return r
	var e: Dictionary = _elenco()
	for id: StringName in StatoCampagna.missioni(n):
		if e.has(String(id)) and FileAccess.file_exists(CARTELLA + String(id) + ".jpg"):
			r.append(id)
	while r.size() > AL_MASSIMO:
		var peggio: int = 0
		for i: int in r.size():
			if e[String(r[i])]["valore"] < e[String(r[peggio])]["valore"]:
				peggio = i
		r.remove_at(peggio)
	return r


## l'operazione è finita e c'è qualcosa da far vedere
static func pronto(n: int) -> bool:
	return n > 0 and StatoCampagna.finita(n) and not con_foto(n).is_empty()


static func visto(n: int) -> bool:
	return _elenco().has("visto-%d" % n)


# ---------------------------------------------------------------- il filmato

static func _testo(chiave: String, quale_riga: int = 0) -> String:
	Traduzioni.prepara()
	if _testi.is_empty():
		_testi = JSON.parse_string(FileAccess.get_file_as_string(TESTI))
	var x: Variant = _testi[chiave]
	var d: Dictionary = x[quale_riga % (x as Array).size()] if x is Array else x
	return d.get(Traduzioni.lingua, d["en"])


func _init(n: int) -> void:
	operazione = n


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	var fondo: ColorRect = ColorRect.new()
	fondo.color = Color(0.035, 0.035, 0.035)
	_quadro.clip_contents = true
	_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foto.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_quadro.add_child(_foto)
	_grande = _scritta(TemaUI.titoli())
	_sotto = _scritta(TemaUI.testo())
	_didascalia = _scritta(TemaUI.testo())
	_salta = _scritta(TemaUI.testo())
	_salta.text = _testo("salta")
	_salta.modulate.a = 0.55
	_nero.color = Color.BLACK
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = load("res://foto/pellicola.gdshader")
	_pellicola.material = m
	for c: Control in [fondo, _quadro, _righe[0], _righe[1], _grande, _sotto, _didascalia, _nero, _pellicola, _salta]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	for c: Control in [fondo, _nero, _pellicola]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_monta()
	if ResourceLoader.exists(MUSICA):
		BusAudio.prepara()
		_musica = AudioStreamPlayer.new()
		_musica.stream = load(MUSICA)
		_musica.bus = &"Musica"
		_musica.autoplay = true
		add_child(_musica)
		get_tree().call_group(MusicaMenu.GRUPPO, "zitta", true)      # qui suona la sua
	grab_focus.call_deferred()
	PaginaWeb.gira(true)
	_scena(0)


func _scritta(font: Font) -> Label:
	var l: Label = Label.new()
	l.add_theme_font_override(&"font", font)
	l.add_theme_color_override(&"font_color", TemaUI.CREMA)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _monta() -> void:
	var o: Dictionary = StatoCampagna.OPERAZIONI[operazione - 1]
	scene = [{"specie": "titolo", "secondi": TITOLO, "grande": _testo("testata"), "sotto": "%s\n%s" % [Traduzioni.t(o["nome"]), StatoCampagna.periodo(operazione)]}]
	var e: Dictionary = _elenco()
	var usate: Dictionary[String, int] = {}
	for id: StringName in con_foto(operazione):
		var i: Image = Image.load_from_file(CARTELLA + String(id) + ".jpg")
		if i == null or i.is_empty():
			continue
		var specie: String = e[String(id)]["specie"]
		scene.append({"specie": "foto", "secondi": FOTO, "foto": ImageTexture.create_from_image(i), "didascalia": _testo(specie, usate.get(specie, 0)),
			"sotto": StatoCampagna.titolo(id)})
		usate[specie] = usate.get(specie, 0) + 1
	scene.append({"specie": "titolo", "secondi": CHIUSA, "grande": _testo("fine"), "sotto": _testo("chiusa")})


func durata() -> float:
	var s: float = 0.0
	for x: Dictionary in scene:
		s += x["secondi"]
	return s


func _scena(n: int) -> void:
	quale = n
	_t = 0.0
	var s: Dictionary = scene[n]
	var foto: bool = s["specie"] == "foto"
	_quadro.visible = foto
	_didascalia.visible = foto
	_grande.visible = not foto
	for x: ColorRect in _righe:
		x.color = TemaUI.CREMA
		x.visible = not foto
	_sotto.text = s["sotto"]
	if foto:
		_foto.texture = s["foto"]
		_didascalia.text = s["didascalia"]
	else:
		_grande.text = s["grande"]
	_disponi()


func _process(delta: float) -> void:
	if _chiuso:
		return
	_t += delta
	_vissuto += delta
	if _t >= scene[quale]["secondi"]:
		if quale + 1 >= scene.size():
			chiudi()
			return
		_scena(quale + 1)
	_disponi()


func _disponi() -> void:
	var k: float = KitMenu.punto(get_viewport())
	var largo: float = size.x
	var alto: float = size.y
	var in_piedi: bool = alto > largo
	var fine: float = scene[quale]["secondi"]
	_nero.color.a = 1.0 - minf(smoothstep(0.0, STACCO, _t), smoothstep(fine, fine - STACCO, _t))
	(_pellicola.material as ShaderMaterial).set_shader_parameter(&"proporzione", largo / maxf(alto, 1.0))
	var banda: float = 88.0 * k
	# in piedi l'immagine è quasi un quadrato, in mezzo, con le parole sotto; di lato riempie lo schermo e le parole stanno sulla fascia in basso
	var r: Rect2 = Rect2(0.0, (alto - largo * IN_PIEDI) * 0.4, largo, largo * IN_PIEDI) if in_piedi else Rect2(0.0, 0.0, largo, alto - banda)
	_quadro.position = r.position
	_quadro.size = r.size
	var verso: float = 1.0 if quale % 2 == 0 else -1.0
	var quanto: float = clampf(_t / fine, 0.0, 1.0)
	var ingrandito: float = lerpf(1.04, 1.18, quanto if verso > 0.0 else 1.0 - quanto)      # si avvicina, poi si allontana: una foto ferma che si muove
	_foto.size = r.size * ingrandito
	_foto.position = (r.size - _foto.size) * Vector2(0.5 + 0.35 * verso * (quanto - 0.5), 0.5)
	var margine: float = 24.0 * k
	_metti(_didascalia, 19.0 * k, Rect2(margine, r.end.y + (14.0 * k if in_piedi else 6.0 * k), largo - margine * 2.0, 52.0 * k if not in_piedi else 76.0 * k))
	if _quadro.visible:
		_metti(_sotto, 12.0 * k, Rect2(margine, _didascalia.position.y + _didascalia.size.y, largo - margine * 2.0, 18.0 * k))
	else:
		_metti(_grande, (30.0 if in_piedi else 38.0) * k, Rect2(margine, alto * 0.5 - 104.0 * k, largo - margine * 2.0, 96.0 * k))
		_metti(_sotto, 17.0 * k, Rect2(margine, alto * 0.5 + 6.0 * k, largo - margine * 2.0, 84.0 * k))
		var lunga: float = minf(largo - margine * 4.0, 300.0 * k)
		for i: int in 2:
			_righe[i].size = Vector2(lunga, 2.0 * k)
			_righe[i].position = Vector2((largo - lunga) / 2.0, alto * 0.5 + (-112.0 if i == 0 else 100.0) * k)
	_metti(_salta, 11.0 * k, Rect2(margine, (10.0 + KitMenu.margini().y) * k, largo - margine * 2.0, 18.0 * k))
	_salta.visible = _vissuto > TOCCO_DOPO and _vissuto < 4.0


func _metti(l: Label, corpo: float, r: Rect2) -> void:
	l.add_theme_font_size_override(&"font_size", roundi(corpo))
	l.position = r.position
	l.size = r.size


func _input(e: InputEvent) -> void:
	if _chiuso or _vissuto < TOCCO_DOPO or not e.is_pressed() or e.is_echo():
		return
	if e is InputEventScreenTouch or e is InputEventMouseButton or e is InputEventKey or e is InputEventJoypadButton:
		get_viewport().set_input_as_handled()
		SuoniUI.suona(&"clic")
		chiudi()


func chiudi() -> void:
	if _chiuso:
		return
	_chiuso = true
	get_tree().call_group(MusicaMenu.GRUPPO, "zitta", false)
	PaginaWeb.gira(false)
	var e: Dictionary = _elenco()
	e["visto-%d" % operazione] = true
	_scrivi(e)
	finito.emit()
	queue_free()
