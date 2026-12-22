class_name Regia
extends Node3D
## La camera del gioco, una sola. Chi vuole un'inquadratura la chiede qui; nessun altro sposta la camera.
## G1: inseguimento e cabina. Le altre (ala, muso, coda, passaggio, libera, cinema, kill cam) arrivano in G2 con l'area regia.

enum Vista { INSEGUI, CABINA }

const DIETRO: float = 13.0               ## metri dietro al centro dell'aereo
const SOPRA: float = 3.4
const RITARDO: float = 6.0               ## quanto in fretta la camera segue l'assetto, 1/s

@export var vista: Vista = Vista.INSEGUI
var soggetto: VistaMezzo
var scossa: Vector3 = Vector3.ZERO       ## la scrive l'area effetti, in metri; qui si pesa con l'impostazione
var _assetto: Quaternion = Quaternion.IDENTITY

@onready var camera: Camera3D = $Camera


func inquadra(v: VistaMezzo) -> void:
	soggetto = v
	_assetto = v.mezzo.assetto


## dopo che i mezzi sono stati disegnati, prima di mare e cielo. Tutto in coordinate di scena
func aggiorna(delta: float) -> void:
	if soggetto == null:
		return
	var t: Transform3D = soggetto.global_transform
	var q: Quaternion = t.basis.get_rotation_quaternion()
	if vista == Vista.CABINA and soggetto.scheda != null:
		camera.global_transform = Transform3D(t.basis, t * soggetto.scheda.punto(&"occhi"))
	else:
		_assetto = _assetto.slerp(q, 1.0 - exp(-RITARDO * delta)).normalized()
		var k: float = maxf(1.0, soggetto.scheda.misure.x / 12.5) if soggetto.scheda != null else 1.0
		var b: Basis = Basis(_assetto)
		camera.global_transform = Transform3D(b, t.origin + b * Vector3(0.0, SOPRA, DIETRO) * k)
	camera.global_position += camera.global_basis * scossa * float(Impostazioni.leggi("accesso/scossa_camera"))
