class_name Ponte
extends RefCounted
## Una striscia su cui un aereo sta con le ruote: il ponte di volo di una portaerei, che si muove con la nave (rotta, rollio,
## beccheggio e sussulto), oppure una pista a terra, che è un ponte fermo. Dice dov'è il piano, quanto corre un suo punto, dove stanno
## i cavi e l'isola. Chi ci corre sopra è Rullaggio; chi decide decolli, tocchi e partenze è Portaerei.
## Coordinate della striscia: x a dritta, z verso poppa (la prua è a z negative), y = metri sopra il piano.

## La classe Yorktown, misurata sul modello: quota, prua, poppa, corsia, mezza larghezza e cavi sono quelli di mezzi/navi/yorktown/scheda.json
## (la prova controlla che restino uguali). L'isola viene dalla ricetta dello stesso modello. Il punto di contatto è 10 m più a poppa di quello della
## scheda (65): col mare mosso anche un pilota perfetto arriva lungo, e così ha cavi davanti e dietro [scelta di gioco, misurata]
const YORKTOWN: Dictionary = {"quota": 17.18, "prua": -114.43, "poppa": 122.59, "corsia": -1.0, "mezza": 12.8, "contatto": 75.0,
	"cavi": [98.5, 93.0, 87.5, 82.0, 76.5, 62.0, 56.0, 50.0], "isola": [6.0, 16.0, -30.5, 16.0]}
## Le portaerei di scorta classe Casablanca, dalla scheda e dallo scafo di mezzi/navi/casablanca: ponte corto e stretto, l'isola tutta fuori bordo
const CASABLANCA: Dictionary = {"quota": 12.243, "prua": -68.5, "poppa": 76.0, "corsia": 0.0, "mezza": 12.0, "contatto": 57.0,
	"cavi": [68.5, 64.0, 59.5, 55.0, 50.5, 34.0, 29.0, 24.0], "isola": [12.4, 16.0, -30.0, -14.0]}
const MISURATI: Dictionary[StringName, Dictionary] = {&"yorktown": YORKTOWN, &"enterprise": YORKTOWN, &"hornet": YORKTOWN, &"casablanca": CASABLANCA}
const PENDENZA: float = 0.0612         ## tangente di 3,5 gradi: la discesa verso il punto di contatto (pista.js)
## Le altre usano le misure di Nave, e i cavi del gioco web: 42, 54, 66 e 78 m dalla poppa, con il punto di contatto sul terzo (mondo.js) [DA VERIFICARE]
const CAVI_DA_POPPA: Array[float] = [42.0, 54.0, 66.0, 78.0]

var nome: StringName = &""             ## l'id della nave nella missione, o il nome della pista
var nave: Nave = null                  ## null = pista a terra
var quota: float = 0.0                 ## del piano: sul galleggiamento per una nave, sul mare per una pista
var prua: float = 0.0
var poppa: float = 0.0
var corsia: float = 0.0                ## x della mezzeria dipinta: l'isola toglie spazio a dritta
var mezza: float = 0.0                 ## mezza larghezza
var contatto: float = 0.0              ## z a cui mira chi atterra
var pendenza: float = 0.0             ## metri che si salgono per ogni metro verso la prua: solo le piste in salita, come Wau
var cavi: PackedFloat64Array = PackedFloat64Array()   ## z di ogni cavo, dal primo che si incontra
var isola: Rect2 = Rect2()             ## x, z

var rotta: float = 0.0                 ## rad, 0 = nord, + = est
var _centro: Vector3 = Vector3.ZERO
var _giro: Quaternion = Quaternion.IDENTITY
var _rotta_prima: float = 0.0          ## la posa del passo prima: da qui la velocità di ogni punto
var _centro_prima: Vector3 = Vector3.ZERO
var _giro_prima: Quaternion = Quaternion.IDENTITY


static func di_nave(n: Nave) -> Ponte:
	var p: Ponte = Ponte.new()
	p.nome = n.nome
	p.nave = n
	var m: Dictionary = MISURATI.get(n.tipo, {})
	if m.is_empty():
		var l: float = n.lunga() * 0.5
		var s: float = n.larga() * 0.5
		m = {"quota": n.ponte(), "prua": -l, "poppa": l, "corsia": -1.0, "mezza": s, "contatto": l - 60.0,
			"cavi": CAVI_DA_POPPA.map(func(d: float) -> float: return l - d), "isola": [s * 0.5, s, -l * 0.15, l * 0.12]}
	p.quota = m["quota"]
	p.prua = m["prua"]
	p.poppa = m["poppa"]
	p.corsia = m["corsia"]
	p.mezza = m["mezza"]
	p.contatto = m["contatto"]
	p.cavi = PackedFloat64Array(m["cavi"] as Array)
	var i: Array = m["isola"]
	p.isola = Rect2(i[0], i[2], float(i[1]) - float(i[0]), float(i[3]) - float(i[2]))
	p.aggiorna()
	p.aggiorna()               # due volte: anche la posa «di prima» è questa
	return p


## una pista della mappa: {nome, centro [x, z], direzione [dx, dz], lunghezza, larghezza, quota, pendenza}. La quota è quella del centro
static func di_pista(m: Dictionary) -> Ponte:
	var p: Ponte = Ponte.new()
	p.nome = StringName(m["nome"])
	p.quota = m["quota"]
	p.poppa = float(m["lunghezza"]) * 0.5
	p.prua = -p.poppa
	p.mezza = float(m["larghezza"]) * 0.5
	p.contatto = p.poppa - 150.0
	p.rotta = Numeri.arcotan2(m["direzione"][0], -float(m["direzione"][1]))
	p._centro = Vector3(m["centro"][0], 0.0, m["centro"][1])
	p._giro = verso(p.rotta)
	p.pendenza = m.get("pendenza", 0.0)
	if p.pendenza != 0.0:                 # il piano gira attorno al centro della pista, non attorno al mare che le sta sotto
		p._giro = p._giro * Quaternion(Vector3.RIGHT, Numeri.arcotan2(p.pendenza, 1.0))
		p._centro = Vector3(p._centro.x, p.quota, p._centro.z) - p._giro * Vector3(0.0, p.quota, 0.0)
	p._rotta_prima = p.rotta
	p._centro_prima = p._centro
	p._giro_prima = p._giro
	return p


## l'assetto in piano di chi guarda verso una rotta
static func verso(r: float) -> Quaternion:
	return Quaternion(0.0, Numeri.sen(-r * 0.5), 0.0, Numeri.coseno(-r * 0.5))


## una volta per passo, dopo che la nave si è mossa
func aggiorna() -> void:
	if nave == null:
		return
	_rotta_prima = rotta
	_centro_prima = _centro
	_giro_prima = _giro
	rotta = nave.rotta
	_centro = nave.pos
	_giro = nave.assetto


## nel mondo, il punto a x, z della striscia e tanti metri sopra il piano (che col rollio pende)
func punto(x: float, z: float, sopra: float = 0.0) -> Vector3:
	return _centro + _giro * Vector3(x, quota + sopra, z)


## un punto del mondo visto dalla striscia
func dentro(p: Vector3) -> Vector3:
	return _giro.inverse() * (p - _centro) - Vector3(0.0, quota, 0.0)


func assetto() -> Quaternion:
	return _giro


## a quanto corre quel punto del ponte, m/s: la nave che avanza, che vira e che balla
func velocita(x: float, z: float) -> Vector3:
	if nave == null:
		return Vector3.ZERO
	var r: Vector3 = _giro * Vector3(x, quota, z)
	var gira: float = Navigazione._giro(rotta - _rotta_prima) / Partita.DT
	var sale: float = (_centro.y + r.y - _centro_prima.y - (_giro_prima * Vector3(x, quota, z)).y) / Partita.DT
	return Vector3(nave.vel.x - gira * r.z, sale, nave.vel.z + gira * r.x)


## se x, z sta sulla striscia, con un margine oltre i capi e oltre i lati
func sopra(x: float, z: float, testa: float = 0.0, lato: float = 0.0) -> bool:
	return z >= prua - testa and z <= poppa + testa and absf(x) <= mezza + lato


## dove stanno le ruote rispetto al sentiero di discesa: x = metri a destra della corsia, y = metri sopra la linea, z = metri che mancano al bordo di
## poppa. Si misura in piano: col rollio e il beccheggio della nave, a un chilometro, la linea ballerebbe di dieci metri
func sentiero(p: Vector3) -> Vector3:
	var d: Vector3 = p - _centro
	if pendenza != 0.0:                   # il centro vero della pista, e la quota del punto di contatto
		d = p - punto(0.0, 0.0) + Vector3(0.0, quota + pendenza * contatto, 0.0)
	var fx: float = Numeri.sen(rotta)
	var fz: float = -Numeri.coseno(rotta)
	var dietro: float = -(d.x * fx + d.z * fz)
	return Vector3(d.z * fx - d.x * fz - corsia, d.y - quota - PENDENZA * (dietro - contatto), dietro - poppa)


## chiuso = nessun cavo ferma nessuno (azione «ponte»). Una pista non ha cavi
func aperto() -> bool:
	return nave != null and not nave.ponte_chiuso
