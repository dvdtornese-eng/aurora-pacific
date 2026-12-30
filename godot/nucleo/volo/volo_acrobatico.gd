class_name VoloAcrobatico
extends ModelloVolo
## Il volo di chi combatte da vicino con chi gioca. VoloLontano gira piano e perde l'assetto quando il muso passa dalla verticale: qui
## ci sono barra e assetto veri, quindi botti, gran volte, rovesciamenti e forbici riescono, e si vedono riuscire.
##
## Due modi di comandarlo, da Aereo.intento:
##  - `barra` vero: rollio e muso li dà DuelloVicino, in rad/s;
##  - se no, `dir`: si inclina finché la portanza guarda là, e tira. Con poco da correggere torna ad ali livellate.
## Non è fisica: raggio e velocità sono scelte di gioco (dati/volo/manovre.json). Lo stato sta negli assi, mai negli angoli.

const PRONTO: float = 11.0           ## 1/s: quanto in fretta la barra fa effetto
const LIVELLA_DA: float = 0.05       ## rad fuori dal punto: sotto, ali livellate
const LIVELLA_A: float = 0.22        ## sopra, tutta la bancata che serve
const PEDALIERA: float = 0.5         ## rad/s
const PESO: float = 0.45             ## quanto conta la gravità sulla velocità
const ACCELERA: float = 22.0         ## m/s²
const FRENA: float = 26.0

var virata: float = 1.5              ## rad/s di muso, il massimo
var rollio: float = 4.5              ## rad/s d'ali
var suolo_m: float = 45.0            ## m sopra terra e mare sotto cui non scende
var bancata_max: float = 4.0         ## rad: i grandi non si rovesciano

var legge: VoloArcade = null         ## l'aereo di chi gioca: allora vira, accelera e perde velocità come lui (i numeri qui sopra non contano)
var parte: float = 1.0               ## …e quanta di quella virata sa usare questo pilota
var perde_in_curva: float = 1.0      ## …e quanto rallenta in curva: 1 = come lui
var libera: bool = false             ## strappo rapido: la barra vale così com'è, come in VoloArcade._passo_manovra

var f: Vector3 = Vector3.FORWARD     ## muso
var su: Vector3 = Vector3.UP         ## sopra l'aereo
var v: float = 90.0
var _wr: float = 0.0
var _wp: float = 0.0
var _wy: float = 0.0
var _scritta_pos: Vector3 = Vector3(INF, INF, INF)


## riparte da com'è l'aereo adesso
func carica(a: Aereo) -> void:
	f = a.vel.normalized() if a.vel.length_squared() > 1.0 else a.avanti()
	su = a.sopra()
	v = a.vel.length()
	_raddrizza_assi()


## la virata massima adesso, rad/s: con una legge è quella di chi gioca alla stessa velocità (più stretta da lenti, più larga da veloci)
func virata_ora() -> float:
	if legge == null:
		return virata
	var croc: float = legge.crociera()
	return legge._virata * clampf(1.0 + VoloArcade.AGILITA * (croc - v) / croc, VoloArcade.AGILE_MIN, VoloArcade.AGILE_MAX) * parte


func passo(a: Aereo, dt: float, mondo: MondoSim) -> void:
	if not a.vivo or a.a_terra:
		return
	if a.pos != _scritta_pos:
		carica(a)
	var it: Intento = a.intento
	var m: Menomazioni = a.menomazioni
	var destra: Vector3 = f.cross(su)
	var regge: float = 0.6 + 0.4 * m.beccheggio * minf(m.portanza_sx, m.portanza_dx)
	var tira_max: float = virata_ora() * regge
	var rolla_max: float = rollio * (0.6 + 0.4 * m.rollio)
	var dir: Vector3 = it.dir
	var barra: bool = it.barra
	if m.pilota <= 0.0:
		dir = Vector3(f.x, -0.7, f.z).normalized()
		barra = false
	# terra, mare e montagne hanno l'ultima parola
	var suolo: float = maxf(mondo.quota_suolo(a.pos.x, a.pos.z), mondo.quota_suolo(a.pos.x + f.x * v * 1.5, a.pos.z + f.z * v * 1.5))
	var perde: float = 0.0
	if f.y < 0.0:
		perde = v / tira_max * (1.0 - sqrt(maxf(0.0, 1.0 - f.y * f.y))) - f.y * v * (0.35 + Numeri.PIG / rolla_max * (0.5 - 0.5 * su.y))
	var piano: float = sqrt(f.x * f.x + f.z * f.z)
	var h: Vector3 = Vector3(f.x / piano, 0.0, f.z / piano) if piano > 0.05 else Vector3(su.x, 0.0, su.z).normalized()
	if m.pilota > 0.0:
		if a.pos.y - perde < suolo + suolo_m:
			barra = false
			dir = Vector3(h.x, 0.55, h.z).normalized()
		elif not barra and a.pos.y < suolo + suolo_m * 2.0:
			dir = Vector3(dir.x, maxf(dir.y, 0.05), dir.z).normalized()
		var via: Vector2 = mondo.aggira(a.pos.x, a.pos.y, a.pos.z, h.x, h.z, v)
		if via != Vector2.ZERO:
			barra = false
			dir = Vector3(via.x, clampf(dir.y, 0.1, 0.35), via.y).normalized()
	var cr: float = it.barra_rollio
	var cp: float = it.barra_tira
	var cy: float = 0.0
	if not barra:
		var x: float = dir.dot(destra)
		var y: float = dir.dot(su)
		var z: float = dir.dot(f)
		var fuori: float = Numeri.arcotan2(sqrt(x * x + y * y), z)
		var k: float = clampf((fuori - LIVELLA_DA) / (LIVELLA_A - LIVELLA_DA), 0.0, 1.0)
		var gira: float = Numeri.arcotan2(x, y) if fuori > 1e-3 else 0.0
		var ora: float = _inclinata()
		if bancata_max < 3.0:
			# un bombardiere si inclina fin dove può e gira quanto quella bancata permette; il muso su e giù lo tiene a parte
			var sbaglia: float = Numeri.arcotan2(h.x * dir.z - h.z * dir.x, h.x * dir.x + h.z * dir.z)
			cr = clampf((clampf(sbaglia * 3.0, -bancata_max, bancata_max) - ora) * 3.0, -rolla_max, rolla_max)
			var giro: float = tira_max * Numeri.sen(ora) / Numeri.sen(bancata_max)
			var alza: float = clampf((dir.y - f.y) * 1.5, -0.4 * tira_max, 0.6 * tira_max)
			cp = giro * Numeri.sen(ora) + alza * Numeri.coseno(ora)
			cy = giro * Numeri.coseno(ora) - alza * Numeri.sen(ora)
		else:
			cr = clampf(lerpf(-ora, gira, k) * 6.0, -rolla_max, rolla_max)
			cp = clampf(lerpf(y * 5.0, minf(fuori * 4.0, tira_max) * maxf(Numeri.coseno(gira), 0.0), k), -0.35 * tira_max, tira_max)
			cy = clampf(x * 3.0, -PEDALIERA, PEDALIERA) * (1.0 - 0.6 * k)
	var pronto: float = minf(1.0, PRONTO * dt)
	if not libera or not barra:
		cr = clampf(cr, -rolla_max, rolla_max)
		cp = clampf(cp, -tira_max, tira_max)
	_wr += (cr - _wr) * pronto
	_wp += (cp - _wp) * pronto
	_wy += (cy - _wy) * pronto
	# prima le ali, poi il muso: ognuno attorno al suo asse
	su = _gira(su, destra, _wr * dt)
	destra = f.cross(su)
	var f0: Vector3 = f
	f = _gira(f0, su, _wp * dt)
	su = _gira(su, -f0, _wp * dt)
	f = _gira(f, destra, _wy * dt)
	_raddrizza_assi()
	var voluta: float = clampf(it.vel, 38.0, 185.0)
	if legge != null:
		v += ((voluta * (0.62 + 0.38 * m.spinta) - v) * VoloArcade.SPINTA - 9.8 * f.y * VoloArcade.GRAVITA - VoloArcade.ATTRITO * perde_in_curva * (_wp * _wp + _wy * _wy)) * dt
	else:
		v += (clampf((voluta - v) * 2.2, -FRENA, ACCELERA * maxf(m.spinta, 0.55)) - Numeri.G * f.y * PESO) * dt
	v = clampf(v, 34.0, 190.0)
	var q: Vector3 = a.pos + f * (v * dt)
	q.y = maxf(q.y, mondo.quota_suolo(q.x, q.z) + 1.0)
	destra = f.cross(su)
	a.assetto = Basis(destra, su, -f).orthonormalized().get_rotation_quaternion()
	a.pos = q
	_scritta_pos = q
	a.vel = f * v
	a.tas = v
	a.bancata = _inclinata()
	a.carico = clampf(v * _wp / Numeri.G + su.y, -3.0, 9.0)
	a.giri = clampf(0.6 + (voluta - v) * 0.03, 0.3, 1.0)
	a.omega = Vector3(_wp, -_wy, -_wr)


## u girato verso w (perpendicolare) dell'angolo g
static func _gira(u: Vector3, w: Vector3, g: float) -> Vector3:
	return u * Numeri.coseno(g) + w * Numeri.sen(g)


func _raddrizza_assi() -> void:
	f = f.normalized()
	su = su - f * su.dot(f)
	su = su.normalized() if su.length_squared() > 1e-6 else Vector3(f.z, 0.0, -f.x).cross(f).normalized()


## rad rispetto all'orizzonte, + = ala destra giù
func _inclinata() -> float:
	var r: Vector3 = Vector3(-f.z, 0.0, f.x)
	if r.length_squared() < 1e-6:
		return 0.0
	r = r.normalized()
	return Numeri.arcotan2(su.dot(r), su.dot(r.cross(f)))


func sposta(a: Aereo, di: Vector3) -> void:
	a.pos += di
	_scritta_pos = a.pos
