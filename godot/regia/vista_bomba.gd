extends RefCounted
## La telecamera sul punto in cui cade la bomba (Davide, 23/12: «quando sgancio la bomba tiene fissa la telecamera sul punto in cui cade»).
## Solo occhio: non tocca la simulazione. Due tempi:
##   1. dietro l'aereo, con lo sguardo fermo sul punto: l'aereo resta nell'inquadratura, chi vola vede dove sta andando;
##   2. all'ultimo secondo, da vicino sul punto, ma solo se l'aereo ha strada libera davanti (un picchiatore non perde mai di vista il suolo).
## Qui niente nomi di classe della battaglia: la regia si legge all'apertura, la battaglia no (prova_attesa).

const PASSO: float = 0.05             ## s dei conti della caduta
const PIU_LUNGA: float = 40.0         ## s di caduta guardati
const VICINO_S: float = 1.3           ## s allo scoppio: si passa da vicino
const RESTA_S: float = 2.2            ## s dopo l'ultimo scoppio
const MASSIMO_S: float = 35.0         ## oltre si torna comunque al gioco
const LIBERA_S: int = 7               ## s di volo liberi davanti all'aereo per potersi staccare da lui
const LIBERA_M: float = 45.0          ## m dal suolo sotto cui la strada non è libera
const STESSA_M: float = 90.0          ## una fila di bombe frenate è un punto solo: chi cade qui vicino non sposta lo sguardo
## camera dietro l'aereo: distanza in aperture alari, mai meno; quanto sta sopra; il campo si stringe con la distanza del punto
const DIETRO: float = 2.2
const DIETRO_MINIMO: float = 24.0
const DIETRO_IN_PIEDI: float = 1.7     ## col telefono dritto si sta più indietro: di largo ci si vede poco, l'aereo riempirebbe lo schermo
const SOPRA: float = 0.25
const AEREO_SOTTO: float = 0.55       ## di mezzo schermo: più in basso di così l'aereo non sta (finirebbe sotto la barra della salute)
const PUNTO_SU: float = 0.45          ## di mezzo schermo: per tenerlo lì il punto sale dal centro al massimo di così
const FOV_VICINO: float = 58.0
const FOV_LONTANO: float = 36.0
const LONTANO_DA: float = 250.0
const LONTANO_A: float = 1600.0
## camera da vicino sul punto: indietro, in su, campo (col telefono in piedi più largo)
const PRESSO_INDIETRO: float = 135.0
const PRESSO_SOPRA: float = 52.0
const PRESSO_FOV: float = 44.0
const PRESSO_FOV_IN_PIEDI: float = 62.0

var attiva: bool = false
var punto: Vector3 = Vector3.ZERO     ## dove cade, coordinate vere
var bomba: int = -1                   ## id dell'ultima lasciata: la riga fino al punto parte da lei
var vicina: bool = false              ## siamo nel secondo tempo
var _voluto: Vector3 = Vector3.ZERO   ## il punto verso cui si sta andando
var _manca: float = 0.0               ## s allo scoppio dell'ultima
var _dopo: float = -1.0               ## s dall'ultimo scoppio, -1 = non ancora
var _durata: float = 0.0
var _verso: Vector3 = Vector3.FORWARD ## dove andava l'aereo allo sgancio, sul piano
var _yaw: float = 0.0
var _pronta: bool = false


func chiudi() -> void:
	attiva = false
	vicina = false
	bomba = -1


## vero per le bombe: siluri e razzi no (il siluro corre mezzo minuto a pelo d'acqua, il razzo va dove si guarda già)
static func e_bomba(m: Mezzo) -> bool:
	return m.has_method(&"siluro") and not m.call(&"siluro") and not m.call(&"razzo")


static func _sue(p: Partita, padrone: int) -> Array[Mezzo]:
	var r: Array[Mezzo] = []
	for m: Mezzo in p.altri:
		if m.vivo and e_bomba(m) and int(m.get(&"padrone")) == padrone:
			r.append(m)
	return r


## il giocatore ha appena lasciato una bomba
func sganciata(p: Partita, io: Aereo) -> void:
	var sue: Array[Mezzo] = _sue(p, io.id)
	if sue.is_empty():
		return
	var o: Mezzo = sue[-1]
	var a: Array = arrivo(p, o)
	if not attiva:
		attiva = true
		vicina = false
		_pronta = false
		_durata = 0.0
		punto = a[0]
		_voluto = a[0]
	elif (a[0] as Vector3).distance_to(_voluto) > STESSA_M:
		_voluto = a[0]
		vicina = false
	bomba = o.id
	_manca = a[1]
	_dopo = -1.0
	var v: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z)
	if v.length_squared() > 1.0:
		_verso = v.normalized()


## una sua bomba è scoppiata: il punto giusto è quello
func scoppio(dove: Vector3) -> void:
	if not attiva:
		return
	_voluto = dove
	_dopo = 0.0


## dove toccherà e fra quanti secondi: [Vector3, float]. Gli stessi conti di come cade nella simulazione
static func arrivo(p: Partita, o: Mezzo) -> Array:
	var q: Vector3 = o.pos
	var v: Vector3 = o.vel
	var regole: Script = o.get_script()
	if o.get(&"frenata"):
		var suolo: float = p.mondo.quota_suolo(q.x, q.z)
		var li: Vector3 = regole.call(&"dove_frenata", q, v, o.get(&"deriva"), suolo)
		return [li, maxf(0.0, q.y - li.y) / float(regole.get_script_constant_map()[&"SCENDE"])]
	if o.get(&"ritardata"):
		var archi: Array = regole.call(&"archi", q, v)
		var ultimo: Array = archi[-1]
		if archi.size() > 2 and p.mondo.quota_suolo((archi[1][1] as Vector3).x, (archi[1][1] as Vector3).z) <= 0.3:
			return [ultimo[1], float(ultimo[0])]
	var t: float = 0.0
	while t < PIU_LUNGA:
		var prima: Vector3 = q
		q += v * PASSO + Vector3(0.0, -0.5 * Numeri.G * PASSO * PASSO, 0.0)
		v.y -= Numeri.G * PASSO
		t += PASSO
		var suolo: float = maxf(0.0, p.mondo.quota_suolo(q.x, q.z))
		if q.y <= suolo:
			var k: float = clampf((prima.y - suolo) / maxf(prima.y - q.y, 0.001), 0.0, 1.0)
			q = prima.lerp(q, k)
			q.y = suolo
			break
	return [q, t]


## l'aereo ha strada libera: ci si può staccare da lui per qualche secondo. Al posto di un mitragliere vola il secondo pilota
static func libera(p: Partita, io: Aereo) -> bool:
	var posti: Object = p.get(&"postazioni")
	if posti != null and int(posti.get(&"attivo")) > 0:
		return true
	if io.a_terra:
		return false
	for i: int in range(0, LIBERA_S + 1):
		var q: Vector3 = io.pos + io.vel * float(i)
		if q.y - maxf(0.0, p.mondo.quota_suolo(q.x, q.z)) < LIBERA_M:
			return false
	return true


func da_quanto() -> float:
	return _durata


## un passo di tempo. Falso quando è ora di tornare al gioco
func avanza(p: Partita, delta: float) -> bool:
	var io: Aereo = p.giocatore
	if not attiva or io == null or not io.vivo or io.a_terra or p.finita:
		return false
	_durata += delta
	_manca = maxf(0.0, _manca - delta)
	punto = punto.lerp(_voluto, 1.0 - exp(-6.0 * delta))
	if _dopo >= 0.0:
		_dopo += delta
	elif _sue(p, io.id).is_empty():
		_dopo = 0.0
	if _dopo > RESTA_S or _durata > MASSIMO_S:
		return false
	# si va da vicino solo con la strada libera; se intanto si chiude, si torna sull'aereo
	var presso: bool = (_dopo >= 0.0 or _manca <= VICINO_S) and libera(p, io)
	vicina = presso
	return true


## dove mettere la camera, in coordinate di scena: [Transform3D, campo]. `aereo` è il giocatore in scena, `apertura` la sua ala
func inquadratura(aereo: Vector3, apertura: float, in_piedi: bool, delta: float) -> Array:
	var p: Vector3 = Mondo.in_scena(punto)
	if vicina:
		var da: Vector3 = p - _verso * PRESSO_INDIETRO + Vector3(0.0, PRESSO_SOPRA, 0.0)
		return [Transform3D(Basis.looking_at(p + Vector3(0.0, 6.0, 0.0) - da, Vector3.UP), da), PRESSO_FOV_IN_PIEDI if in_piedi else PRESSO_FOV]
	var d: Vector3 = p - aereo
	var piatto: Vector2 = Vector2(d.x, d.z)
	# l'imbardata segue il punto con un attimo di ritardo: passandoci sopra la camera gira attorno all'aereo invece di saltare
	var yaw: float = atan2(-d.x, -d.z) if piatto.length() > 3.0 else _yaw
	_yaw = yaw if not _pronta else lerp_angle(_yaw, yaw, 1.0 - exp(-5.0 * delta))
	_pronta = true
	var lontana: float = maxf(DIETRO_MINIMO, apertura * DIETRO) * (DIETRO_IN_PIEDI if in_piedi else 1.0)
	var giro: Basis = Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, atan2(d.y, maxf(piatto.length(), 1.0)))
	var occhio: Vector3 = aereo + giro * Vector3(0.0, lontana * SOPRA, lontana)
	# dall'occhio al punto: sopra l'aereo di poco, il punto resta al centro e l'aereo sotto
	var e: Vector3 = p - occhio
	var campo: float = remap(clampf(d.length(), LONTANO_DA, LONTANO_A), LONTANO_DA, LONTANO_A, FOV_VICINO, FOV_LONTANO)
	var al_punto: float = atan2(e.y, maxf(Vector2(e.x, e.z).length(), 1.0))
	var q: Vector3 = aereo - occhio
	var al_aereo: float = atan2(q.y, maxf(Vector2(q.x, q.z).length(), 1.0))
	var mezzo: float = deg_to_rad(campo) * 0.5
	var giu: float = clampf(al_punto - al_aereo - mezzo * AEREO_SOTTO, 0.0, mezzo * PUNTO_SU)
	return [Transform3D(Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, al_punto - giu), occhio), campo]
