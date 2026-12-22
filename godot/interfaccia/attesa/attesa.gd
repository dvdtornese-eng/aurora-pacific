class_name Attesa
extends CanvasLayer
## La schermata d'attesa dell'avvio: compare al primo fotogramma (un'immagine, il titolo, la barra), poi sotto di lei Preparazione
## carica e compila. Sta sopra il sipario: chi la mostra aspetta `pronta`, apre il menu e poi chiama `congeda`.
## La barra dice il vero: avanza solo quando un passo è finito, con i pesi misurati la volta prima (user://attesa.cfg).

signal pronta

const FILE: String = "user://attesa.cfg"
const FONDI: String = "res://interfaccia/attesa/fondo_%s.webp"
## il fondo di chi viene prima, così non c'è salto: l'immagine di avvio, o nel browser la pagina (#0a1216)
static var NOTTE_AVVIO: Color = Color8(10, 18, 22) if PaginaWeb.web else Color(0.02, 0.04, 0.07)
const GRUPPI: Dictionary[StringName, String] = {&"carica": "LOADING", &"hangar": "PREPARING THE HANGAR",
	&"volo": "PREPARING THE SKY AND THE SEA", &"armi": "PREPARING GUNS AND EXPLOSIONS", &"fine": "READY"}

const DI_NUOVO: float = 4.0          ## secondi, dalla seconda apertura in poi: poi si apre il menu, il resto è già sul disco (non nel browser)

## le prove lo spengono per comandare loro la partenza
var parte_da_sola: bool = true
var file: String = FILE
var preparazione: Preparazione
var barra: Barra
var prima_volta: bool = true

var _radice: Control = Control.new()
var _fondo: TextureRect = TextureRect.new()
var _velo: TextureRect = TextureRect.new()
var _titolo: Label = KitMenu.etichetta("AURORA PACIFIC")
var _sotto: Label = KitMenu.etichetta()
var _fase: Label = KitMenu.etichetta()
var _percento: Label = KitMenu.etichetta()
var _avviso: Label = KitMenu.etichetta()
var _gruppo: StringName = &"carica"
var _finiti: int = 0                 ## quando sono finiti i passi, in millisecondi dall'avvio del motore


## la barra: cornice d'ottone, riempimento d'ambra e un riflesso che scorre finché il gioco è vivo
class Barra:
	extends Control
	var vera: float = 0.0        ## il lavoro fatto
	var mostrata: float = 0.0    ## la insegue, senza mai superarla
	var minima: float = 0.4      ## quanto corre almeno, in barre al secondo
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		mostrata = move_toward(mostrata, vera, delta * maxf(minima, (vera - mostrata) * 4.0))
		queue_redraw()

	func _draw() -> void:
		var r: float = size.y * 0.5
		var fondo: StyleBoxFlat = KitMenu.stile(Color(TemaUI.NOTTE, 0.85), TemaUI.OTTONE, maxf(1.0, size.y * 0.1))
		fondo.set_corner_radius_all(int(r))
		draw_style_box(fondo, Rect2(Vector2.ZERO, size))
		var dentro: float = size.y * 0.22
		var largo: float = (size.x - 2.0 * dentro) * mostrata
		if largo < 1.0:
			return
		var pieno: StyleBoxFlat = KitMenu.stile(TemaUI.AMBRA, TemaUI.AMBRA, 0.0)
		pieno.set_corner_radius_all(int(r - dentro))
		var rett: Rect2 = Rect2(dentro, dentro, largo, size.y - 2.0 * dentro)
		draw_style_box(pieno, rett)
		var x: float = rett.position.x + fposmod(_t * size.x * 0.45, size.x * 1.3) - size.x * 0.15
		var luce: Rect2 = rett.intersection(Rect2(x, rett.position.y, size.x * 0.12, rett.size.y))
		if luce.size.x > 0.0:
			draw_rect(luce, Color(1.0, 1.0, 1.0, 0.35))


## senza schermo (prove, controlli) non c'è niente da compilare
static func serve() -> bool:
	return DisplayServer.get_name() != "headless"


func _init() -> void:
	layer = 101                     # sopra il sipario (100)
	process_mode = Node.PROCESS_MODE_ALWAYS
	name = "Attesa"


func _ready() -> void:
	var da: int = Time.get_ticks_msec()
	Traduzioni.prepara()
	_radice.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.mouse_filter = Control.MOUSE_FILTER_STOP
	_radice.theme = TemaUI.tema()
	_radice.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	add_child(_radice)
	var base: ColorRect = ColorRect.new()
	base.color = NOTTE_AVVIO
	base.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.add_child(base)
	_fondo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_fondo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_fondo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.add_child(_fondo)
	var sfumo: Gradient = Gradient.new()
	# scuro dietro il titolo (le nuvole sono chiare) e dietro la barra, libero in mezzo dove vola l'aereo
	sfumo.offsets = PackedFloat32Array([0.0, 0.24, 0.45, 0.62, 1.0])
	sfumo.colors = PackedColorArray([Color(NOTTE_AVVIO, 0.9), Color(NOTTE_AVVIO, 0.66), Color(NOTTE_AVVIO, 0.0),
		Color(NOTTE_AVVIO, 0.0), Color(NOTTE_AVVIO, 0.92)])
	var tela: GradientTexture2D = GradientTexture2D.new()
	tela.gradient = sfumo
	tela.width = 4
	tela.height = 256
	tela.fill_to = Vector2(0.0, 1.0)
	_velo.texture = tela
	_velo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_velo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_radice.add_child(_velo)
	barra = Barra.new()
	barra.name = "Barra"
	for c: Control in [_titolo, _sotto, _fase, _percento, _avviso, barra]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_radice.add_child(c)
	preparazione = Preparazione.new()
	preparazione.avanzata.connect(_avanzata)
	add_child(preparazione)
	_ricorda()
	preparazione.tempi["avvio"] = da      # con «schermata» e «menu» dice dove va il tempo che i passi non spiegano: su iPhone si legge solo così
	get_viewport().size_changed.connect(impagina)
	impagina()
	if parte_da_sola:
		avvia()


## la preparazione vera. Aspetta che la schermata sia disegnata, poi comincia
func avvia(id_missione: StringName = &"") -> void:
	for i: int in 2:
		await get_tree().process_frame
	if solo_menu():
		preparazione.elenca(&"", true, false)
	else:
		if id_missione == &"":
			id_missione = SceltaVolo.missione_campagna if StatoCampagna.si_gioca(SceltaVolo.missione_campagna) else StatoCampagna.prossima()
		preparazione.elenca(id_missione)
	preparazione.tempi["schermata"] = Time.get_ticks_msec() - float(preparazione.tempi["avvio"])
	await preparazione.esegui(tetto())
	if not is_inside_tree():
		return
	_finiti = Time.get_ticks_msec()
	_segna()
	barra.minima = 6.0
	while barra.mostrata < 1.0:
		await get_tree().process_frame
	pronta.emit()


## dove il gioco arriva a pezzi (il browser) mappa e mezzi di una missione si scaricano quando la si sceglie: all'apertura si prepara
## solo il menu, il volo lo prepara Scarico
static func solo_menu() -> bool:
	return PaginaWeb.web or Pacchetti.a_pezzi()


## quanto può durare la preparazione; 0 = tutto. Nel browser Godot non salva gli shader sul disco: ogni apertura è come la prima
func tetto() -> float:
	return 0.0 if prima_volta or PaginaWeb.web else DI_NUOVO


## sfuma e si toglie
func congeda() -> void:
	if _finiti > 0:
		preparazione.tempi["menu"] = Time.get_ticks_msec() - _finiti
		_segna()
	_radice.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var t: Tween = create_tween().set_ignore_time_scale(true)
	t.tween_property(_radice, "modulate:a", 0.0, 0.45)
	if solo_menu():
		t.tween_callback(Preparazione.leggi_il_volo.bind(get_tree()))
	t.tween_callback(queue_free)


## la firma di ciò che è già stato preparato: cambia con motore, scheda video, renderer, versione o profilo
static func firma() -> String:
	return "|".join([Engine.get_version_info()["string"], RenderingServer.get_video_adapter_name(),
		RenderingServer.get_current_rendering_method(), ProjectSettings.get_setting("application/config/version", ""),
		Impostazioni.profilo_grafico().nome])


func _ricorda() -> void:
	var f: ConfigFile = ConfigFile.new()
	if f.load(file) != OK:
		return
	prima_volta = f.get_value("attesa", "firma", "") != firma()
	if not prima_volta:
		preparazione.tempi = f.get_value("attesa", "tempi", {})


func _segna() -> void:
	var f: ConfigFile = ConfigFile.new()
	f.set_value("attesa", "firma", firma())
	f.set_value("attesa", "tempi", preparazione.tempi)
	f.save(file)


func _avanzata(frazione: float, gruppo: StringName) -> void:
	barra.vera = frazione
	PaginaWeb.preparo(frazione)
	_gruppo = gruppo
	_scritte()


func _scritte() -> void:
	var p: float = KitMenu.punto(get_viewport())
	var largo: float = barra.size.x
	if largo <= 0.0:
		return
	KitMenu.adatta(_percento, "%d%%" % floori(barra.vera * 100.0), TemaUI.titoli(), 17.0 * _grande(), largo * 0.2, p)
	_percento.size.x = largo
	KitMenu.adatta(_fase, Traduzioni.t(GRUPPI[_gruppo]), TemaUI.testo(), 14.0 * _grande(), largo * 0.8, p)


func impagina() -> void:
	if not is_inside_tree():
		return
	var v: Viewport = get_viewport()
	var p: float = KitMenu.punto(v)
	var area: Rect2 = KitMenu.area(v)
	var schermo: Vector2 = v.get_visible_rect().size
	var fondo: String = FONDI % ("alto" if schermo.x < schermo.y else "largo")
	if ResourceLoader.exists(fondo):
		_fondo.texture = load(fondo) as Texture2D
	var centro: float = area.get_center().x
	var corpo: float = clampf(minf(area.size.x / p * 0.092, area.size.y / p * 0.11), 26.0, 64.0)
	KitMenu.adatta(_titolo, "AURORA PACIFIC", TemaUI.titoli(), corpo, area.size.x - 8.0 * p, p)
	KitMenu.adatta(_sotto, Traduzioni.t("MIDWAY ATOLL · JUNE 1942"), TemaUI.testo(), clampf(corpo * 0.4, 13.0, 19.0), area.size.x - 8.0 * p, p)
	var alto_titolo: float = corpo * 1.3 * p
	var y: float = area.position.y + area.size.y * 0.05
	_posa(_titolo, Rect2(area.position.x, y, area.size.x, alto_titolo))
	_posa(_sotto, Rect2(area.position.x, y + alto_titolo, area.size.x, alto_titolo * 0.55))
	_sotto.add_theme_color_override("font_color", TemaUI.OTTONE.lightened(0.65))
	# sugli schermi grandi (tablet, Mac) la fascia della barra cresce un poco
	var g: float = _grande()
	var largo: float = minf(area.size.x - 24.0 * p, 520.0 * p * g)
	var x: float = centro - largo * 0.5
	var riga: float = 30.0 * p * g      # quanto è alta davvero una riga (il carattere di riserva è alto)
	var alto_barra: float = 14.0 * p * g
	# sotto la barra due righe per l'avviso della prima volta: il posto c'è sempre, così niente salta
	var alto_avviso: float = 46.0 * p * g
	var su: float = area.end.y - alto_avviso - 8.0 * p - alto_barra
	_posa(barra, Rect2(x, su, largo, alto_barra))
	# prima il carattere, poi il posto: senza, vale il corpo del tema, che è di tutti e può essere enorme, e la riga non rimpicciolisce più
	KitMenu.carattere(_fase, TemaUI.testo(), 14.0 * g * p)
	KitMenu.carattere(_percento, TemaUI.titoli(), 17.0 * g * p)
	_posa(_fase, Rect2(x, su - riga - 3.0 * p, largo * 0.8, riga))
	_posa(_percento, Rect2(x, su - riga - 3.0 * p, largo, riga))
	_percento.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_percento.add_theme_color_override("font_color", TemaUI.AMBRA)
	_avviso.text = Traduzioni.t("The first start takes longer. After this it is quick.") if prima_volta and not PaginaWeb.web else ""
	KitMenu.carattere(_avviso, TemaUI.testo(), 13.0 * p * g)
	_avviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_avviso.add_theme_color_override("font_color", TemaUI.SPENTO)
	_posa(_avviso, Rect2(x, su + alto_barra + 8.0 * p, largo, alto_avviso))
	for l: Label in [_titolo, _sotto, _avviso]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_avviso.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	for l: Label in [_titolo, _sotto, _fase, _percento, _avviso]:
		l.add_theme_color_override("font_outline_color", Color(TemaUI.NOTTE, 0.8))
		l.add_theme_constant_override("outline_size", int(4.0 * p))
	_scritte()


## 1 sul telefono, fino a 1,3 dove il lato corto dello schermo è grande
func _grande() -> float:
	var v: Viewport = get_viewport()
	var lato: Vector2 = KitMenu.area(v).size / KitMenu.punto(v)
	return clampf(minf(lato.x, lato.y) / 600.0, 1.0, 1.3)


static func _posa(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size
