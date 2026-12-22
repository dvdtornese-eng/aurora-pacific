extends Camera3D
## Le camere: inseguimento morbido, fianco di formazione, passaggio da un punto fisso, dalla coda dell'inseguitore.
## Guarda le figure (già interpolate), mai il nucleo per cambiarlo.

## [camera, durata in secondi]
var scaletta: Array = [["fianco", 4.0], ["passaggio", 3.4], ["insegui", 2.8], ["coda", 4.8]]
## se non vuota, resta sempre questa camera (prove)
var fissa: StringName = &""
## chi si segue e chi è il suo bersaglio
var soggetto: Node3D = null
var bersaglio: Node3D = null

var _indice: int = -1
var _da: float = 0.0
var _tempo: float = 0.0
var _occhio: Vector3 = Vector3.ZERO
var _guarda: Vector3 = Vector3.ZERO
var _su: Vector3 = Vector3.UP
var _ferma: Vector3 = Vector3.ZERO


func _ready() -> void:
	near = 0.5
	far = 70000.0
	current = true


## t = secondi dall'inizio del copione; vel = velocità del soggetto
func aggiorna(t: float, delta: float, vel: Vector3) -> void:
	if soggetto == null:
		return
	_tempo = t
	var i: int = 0
	var inizio: float = 0.0
	while i < scaletta.size() - 1 and t >= inizio + float(scaletta[i][1]):
		inizio += float(scaletta[i][1])
		i += 1
	var stacco: bool = i != _indice
	_indice = i
	_da = t - inizio
	var nome: StringName = fissa if fissa != &"" else StringName(str(scaletta[i][0]))

	var b: Basis = soggetto.global_transform.basis
	var p: Vector3 = soggetto.global_position
	var avanti: Vector3 = -b.z
	var piano: Vector3 = Vector3(avanti.x, 0.0, avanti.z).normalized()
	var destra: Vector3 = piano.cross(Vector3.UP)
	var occhio: Vector3 = _occhio
	var guarda: Vector3 = p
	var su: Vector3 = Vector3.UP
	var apertura: float = 50.0
	var scossa: float = 0.0
	var morbido: float = 0.0  # 0 = segue esatto

	if nome == &"fianco":
		# di lato e un po' avanti, sfila piano lungo la formazione
		occhio = p + destra * 27.0 + piano * (17.0 - _da * 3.5) + Vector3.UP * (6.0 - _da * 0.7)
		guarda = p - destra * 4.0 - piano * 3.0
		apertura = 40.0
		scossa = 0.05
	elif nome == &"passaggio":
		# ferma in aria: gli aerei le sfilano accanto
		if stacco:
			_ferma = p + vel * 1.7 + destra * 36.0 + Vector3.UP * -8.0
		occhio = _ferma
		guarda = p - piano * 4.0
		var d: float = occhio.distance_to(p)
		apertura = clampf(rad_to_deg(2.0 * atan(19.0 / d)), 24.0, 62.0)
		scossa = 0.35 * clampf(1.0 - d / 90.0, 0.0, 1.0) + 0.04
	elif nome == &"insegui":
		occhio = p - avanti * 19.0 + b.y * 4.2 + Vector3.UP * 1.2
		guarda = p + avanti * 26.0
		su = Vector3.UP.lerp(b.y, 0.45).normalized()
		apertura = 56.0
		morbido = 7.0
		scossa = 0.07
	else:  # coda: sopra la spalla dell'inseguitore, con il bersaglio davanti
		var meta: Vector3 = bersaglio.global_position if bersaglio != null else p + avanti * 100.0
		var linea: Vector3 = (meta - p).normalized()
		occhio = p - linea * 21.0 + b.y * 4.6 + b.x * 2.5
		guarda = p.lerp(meta, 0.5)
		su = Vector3.UP.lerp(b.y, 0.7).normalized()
		apertura = 46.0
		morbido = 9.0
		scossa = 0.10

	if morbido > 0.0 and not stacco:
		# si ammorbidisce lo scostamento dal soggetto, non la posizione: a 100 m/s resterebbe indietro
		var k: float = 1.0 - exp(-morbido * delta)
		occhio = p + (_occhio - soggetto_prima).lerp(occhio - p, k)
		guarda = p + (_guarda - soggetto_prima).lerp(guarda - p, k)
		su = _su.lerp(su, k).normalized()
	soggetto_prima = p
	_occhio = occhio
	_guarda = guarda
	_su = su
	var tremo: Vector3 = Vector3(sin(t * 23.0) + sin(t * 37.0 + 1.0), sin(t * 29.0 + 2.0) + sin(t * 41.0), 0.0) * scossa * 0.12
	look_at_from_position(occhio, guarda, su)
	rotate_object_local(Vector3.RIGHT, deg_to_rad(tremo.y * 0.6))
	rotate_object_local(Vector3.UP, deg_to_rad(tremo.x * 0.6))
	fov = apertura


var soggetto_prima: Vector3 = Vector3.ZERO
