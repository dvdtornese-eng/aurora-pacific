extends RefCounted
## Il banco delle prove dell'interfaccia: una partita finta, l'interfaccia vera, una finestra del formato voluto e le dita.
## Nella finestra di prova un pixel è un punto dello schermo. Chi monta, smonta.

const FintaVolo := preload("res://prove/interfaccia/finta_volo.gd")
const INTERFACCIA: PackedScene = preload("res://interfaccia/interfaccia.tscn")

## formato -> [punti, margini sicuri (alto, destra, basso, sinistra), a tocco]
const FORMATI: Dictionary = {
	"iphone-in-piedi": [Vector2i(390, 844), [47.0, 0.0, 34.0, 0.0], 1],
	"iphone-di-lato": [Vector2i(844, 390), [0.0, 47.0, 21.0, 47.0], 1],
	"ipad-in-piedi": [Vector2i(820, 1180), [24.0, 0.0, 20.0, 0.0], 1],
	"ipad-di-lato": [Vector2i(1180, 820), [24.0, 0.0, 20.0, 0.0], 1],
	"mac": [Vector2i(1440, 900), [0.0, 0.0, 0.0, 0.0], 0],
	"mac-quadrato": [Vector2i(899, 925), [0.0, 0.0, 0.0, 0.0], 0],   # la finestra di Safari sul Mac di Davide
}

var radice: Node
var finestra: Window
var ui: InterfacciaVolo
var hud: HudVolo
var partita: FintaVolo
var comandi: ComandiGiocatore
var camera: Camera3D
var _prima: Vector2i


func _init(r: Node, formato: String = "iphone-di-lato", p: FintaVolo = null, tocco: int = -1) -> void:
	radice = r
	Sessione.set_physics_process(false)
	finestra = r.get_tree().root
	_prima = finestra.size
	partita = p if p != null else FintaVolo.new()
	comandi = ComandiGiocatore.new()
	formato_schermo(formato)
	if tocco >= 0:
		HudVolo.tocco_prova = tocco
	Sessione.inizia(partita, {}, 1, comandi)
	ui = INTERFACCIA.instantiate() as InterfacciaVolo
	radice.add_child(ui)
	hud = ui.hud
	camera = Camera3D.new()
	radice.add_child(camera)
	ui.imposta_camera(camera)
	inquadra()
	ui.fotogramma(1.0 / 60.0)


func formato_schermo(formato: String) -> void:
	var f: Array = FORMATI[formato]
	var punti: Vector2 = Vector2(f[0] as Vector2i)
	HudVolo.punto_prova = 1.0 / minf(punti.x / 1280.0, punti.y / 720.0)
	HudVolo.sicura_prova.assign(f[1])
	HudVolo.tocco_prova = f[2]
	finestra.size = f[0]


## la carta coi suoi quadranti: un pezzo solo
func strumento() -> Array[Control]:
	return [hud.carta, hud.kmh, hud.motore, hud.quota]


## dopo un «ricomincia» o un «menu»: la partita si è chiusa, se ne comincia un'altra
func riparti() -> void:
	partita = FintaVolo.new()
	Sessione.inizia(partita, {}, 1, comandi)


## la camera dietro al giocatore, come quella d'inseguimento
func inquadra() -> void:
	Mondo.metti_origine(partita.giocatore.pos)
	camera.global_position = Mondo.in_scena(partita.giocatore.pos) + Vector3(0.0, 3.0, 14.0)
	camera.make_current()


func smonta() -> void:
	Sessione.chiudi()
	ui.free()   # subito: due interfacce vive riceverebbero gli stessi eventi
	camera.free()
	HudVolo.punto_prova = 0.0
	HudVolo.sicura_prova.clear()
	HudVolo.tocco_prova = -1
	finestra.size = _prima
	Sessione.set_physics_process(true)


## passi di simulazione e fotogrammi dell'interfaccia
func passi(quanti: int = 1) -> ComandiVolo:
	for i: int in quanti:
		Sessione.un_passo()
		ui.fotogramma(1.0 / 60.0)
	return Sessione.comandi


func manda(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func dito(i: int, p: Vector2, giu: bool) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = giu
	manda(e)


func trascina(i: int, p: Vector2) -> void:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = i
	e.position = p
	manda(e)


func tasto(codice: Key, giu: bool) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = codice
	e.keycode = codice
	e.pressed = giu
	manda(e)


func bottone_pad(b: JoyButton, giu: bool) -> void:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = b
	e.pressed = giu
	manda(e)


func asse(a: JoyAxis, v: float) -> void:
	var e: InputEventJoypadMotion = InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	manda(e)


## il centro di un elemento, in punti della finestra
func centro(c: Control) -> Vector2:
	return c.get_global_rect().get_center() / hud.k
