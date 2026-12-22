class_name RottaNave
extends RefCounted
## La rotta recente di una nave, per disegnarne la scia anche in virata: un punto ogni PASSO secondi di mondo, ultimo
## minuto. Coordinate vere (x, z), quindi lo scatto dell'origine non c'entra. I punti cadono sempre agli stessi istanti
## (multipli di PASSO): la stessa partita dà la stessa scia. Se il tempo torna indietro o la nave salta, si ricomincia.

const PASSO := 4.0
## punti mandati allo shader (come ROTTA_PUNTI in scie.gdshaderinc)
const PUNTI := 16
## un punto più vicino di così al precedente non aggiunge niente (nave ferma o quasi)
const MINIMO := 10.0
## se la rotta si scosta meno di così da una retta, lo shader la tratta come dritta (costa molto meno)
const DRITTA := 4.0

var _storia: Array[Vector3] = []     # x, z, strada percorsa; il primo è il più recente
var _ora: float = -1.0
var _qui := Vector2.ZERO
var _strada: float = 0.0             # metri percorsi: la trama della schiuma è legata a questa, quindi all'acqua


## posizione e prua della nave al tempo di mondo `t`: da chiamare a ogni fotogramma
func segui(p: Vector2, prua: Vector2, t: float) -> void:
	if _ora < 0.0 or t < _ora or t - _ora > 2.0 * PASSO or p.distance_to(_qui) > 40.0 * (t - _ora) + 60.0:
		_storia.clear()
		_strada = p.dot(prua)      # su una rotta dritta la strada è la distanza lungo la prua, da quando si è cominciato o no
		_ora = t
		_qui = p
		return
	var strada: float = _strada + (p - _qui).dot(prua)
	var scatto: float = floorf(t / PASSO) * PASSO
	if scatto > _ora:
		var f: float = (scatto - _ora) / (t - _ora)
		var q: Vector2 = _qui.lerp(p, f)
		_storia.push_front(Vector3(q.x, q.y, lerpf(_strada, strada, f)))
		if _storia.size() > PUNTI:
			_storia.pop_back()
	_ora = t
	_qui = p
	_strada = strada


## una scia già curva per una nave appena messa in scena (menu, filmati, foto): virata in radianti al secondo,
## positiva verso dritta, velocità in m/s. La nave sta in `p` con la prua `prua` al tempo `t`
func arco(p: Vector2, prua: Vector2, vel: float, virata: float, t: float) -> void:
	_storia.clear()
	_ora = t
	_qui = p
	_strada = p.dot(prua)
	var q: Vector2 = p
	var verso: Vector2 = prua
	for i: int in PUNTI:
		verso = verso.rotated(-virata * PASSO * 0.5)
		q -= verso * vel * PASSO
		verso = verso.rotated(-virata * PASSO * 0.5)
		_storia.append(Vector3(q.x, q.y, _strada - vel * PASSO * (i + 1)))


func strada() -> float:
	return _strada


## i punti dietro la nave per lo shader: x, z, metri di rotta dal centro della nave. Vuoto se la scia è dritta
func punti() -> PackedVector3Array:
	var fuori := PackedVector3Array()
	var prima: Vector2 = _qui
	var lontano: float = 0.0
	for s: Vector3 in _storia:
		var q := Vector2(s.x, s.y)
		var d: float = prima.distance_to(q)
		if d < MINIMO:
			continue
		lontano += d
		fuori.append(Vector3(q.x, q.y, lontano))
		prima = q
	return PackedVector3Array() if _dritta(fuori) else fuori


func _dritta(v: PackedVector3Array) -> bool:
	if v.is_empty():
		return true
	var ultimo := Vector2(v[v.size() - 1].x, v[v.size() - 1].y)
	var asse: Vector2 = (ultimo - _qui).normalized()
	for s: Vector3 in v:
		if absf(asse.cross(Vector2(s.x, s.y) - _qui)) > DRITTA:
			return false
	return true
