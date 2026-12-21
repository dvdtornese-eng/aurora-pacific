class_name Aereo
extends RefCounted
## Lo stato di un aereo, uguale per giocatore, gregari e nemici. Nessun nodo di scena: la grafica legge da qui.
##
## Assi (quelli di Godot e di three.js): x destra, y alto, -z avanti. omega è in assi dell'aereo con la regola della mano
## destra: omega.x + = muso su, omega.y + = muso a sinistra, omega.z + = ala destra SU (quindi rollio a destra = -omega.z).

const GIAPPONE: int = 0
const USA: int = 1

var id: int = 0
var squadra: int = USA
var tipo: StringName = &"f4u"       ## chiave delle schede in dati/
var ruolo: StringName = &"caccia"   ## caccia, bombardiere, silurante, picchiatore, ricognitore, trasporto
var giocatore: bool = false
var vivo: bool = true
var a_terra: bool = false

var pos: Vector3 = Vector3.ZERO
var assetto: Quaternion = Quaternion.IDENTITY
var vel: Vector3 = Vector3(0.0, 0.0, -82.0)   ## velocità nel mondo, m/s
var omega: Vector3 = Vector3.ZERO             ## rad/s in assi dell'aereo

var tas: float = 82.0                ## velocità rispetto all'aria, m/s
var alfa: float = 0.0                ## incidenza, rad
var beta: float = 0.0                ## derapata, rad
var carico: float = 1.0              ## fattore di carico, g
var stallo: float = 0.0              ## 0 = flusso attaccato, 1 = stallo pieno
var bancata: float = 0.0             ## rad, + = ala destra giù
var giri: float = 0.6                ## 0..1, per elica e audio

var comandi: ComandiVolo = ComandiVolo.new()
var intento: Intento = Intento.new()
var menomazioni: Menomazioni = Menomazioni.new()
var danni: RefCounted = null         ## Danni (nucleo/combattimento/danni.gd)
var pilota: RefCounted = null        ## PilotaIA (nucleo/ia/pilota_ia.gd), null per il giocatore
var modello: RefCounted = null       ## ModelloVolo che lo fa volare


func avanti() -> Vector3:
	return assetto * Vector3.FORWARD


func sopra() -> Vector3:
	return assetto * Vector3.UP


func destra() -> Vector3:
	return assetto * Vector3.RIGHT


## energia specifica in metri: quota + v²/2g. È la moneta del combattimento aereo
func energia() -> float:
	return pos.y + vel.length_squared() / (2.0 * Numeri.G)


## mette l'aereo in volo dritto: posizione, direzione (non verticale) e velocità
func metti(p: Vector3, direzione: Vector3, velocita: float) -> void:
	pos = p
	var f: Vector3 = direzione.normalized()
	var r: Vector3 = f.cross(Vector3.UP).normalized()
	assetto = Quaternion(Basis(r, r.cross(f), -f)).normalized()
	vel = f * velocita
	tas = velocita
	omega = Vector3.ZERO
	carico = 1.0
	bancata = 0.0
