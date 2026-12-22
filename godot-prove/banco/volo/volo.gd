extends Node3D
## Scena del banco: un Corsair vero vola basso sul mare, la camera lo segue, si può virare con la leva e sparare.

const VELOCITA: float = 110.0
const DIETRO: Vector3 = Vector3(0.0, 2.6, 15.0)

var colpi: int = 0
var virata: float = 0.0
var _tempo: float = 0.0
var _direzione: float = 0.0

@onready var aereo: Node3D = $Aereo
@onready var _camera: Camera3D = $Camera
@onready var _mare: MeshInstance3D = $Mare
@onready var _mitraglia: AudioStreamPlayer = $Mitraglia
@onready var _onde: AudioStreamPlayer = $Onde


func _ready() -> void:
	# il mare dura 8 secondi: senza giro continuo dopo un po' c'è silenzio (l'ha trovato il collaudo)
	(_onde.stream as AudioStreamMP3).loop = true
	_inquadra()


func _process(delta: float) -> void:
	_tempo += delta
	_direzione -= virata * 0.35 * delta
	aereo.rotation = Vector3(sin(_tempo * 0.7) * 0.02, _direzione, -virata * 0.8 + sin(_tempo * 0.9) * 0.05)
	aereo.position += Basis(Vector3.UP, _direzione) * Vector3.FORWARD * VELOCITA * delta
	# il mare segue l'aereo a passi interi: le onde stanno ferme nel mondo
	_mare.position = Vector3(snappedf(aereo.position.x, 100.0), 0.0, snappedf(aereo.position.z, 100.0))
	if Input.is_action_just_pressed(&"fuoco"):
		spara()
	_inquadra()


func spara() -> void:
	colpi += 1
	_mitraglia.play()


func fumo(acceso: bool) -> void:
	var f: GPUParticles3D = $Aereo/Fumo
	f.visible = acceso
	f.emitting = acceso


func _inquadra() -> void:
	var giro: Basis = Basis(Vector3.UP, _direzione)
	# in piedi il campo è stretto di lato: la camera si allontana finché l'apertura alare ci sta
	var schermo: Vector2 = get_viewport().get_visible_rect().size
	var lontano: float = maxf(1.0, 1.35 / (schermo.x / schermo.y))
	_camera.position = aereo.position + giro * (DIETRO * lontano)
	_camera.look_at(aereo.position + giro * Vector3(0.0, 0.8, -12.0))
