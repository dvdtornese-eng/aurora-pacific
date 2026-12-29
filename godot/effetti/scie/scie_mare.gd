class_name ScieMare
extends Node3D
## Le scie dritte sull'acqua: le bolle che un siluro lascia dietro di sé e il taglio bianco di un periscopio. Un disegno solo per tutte.
##   corre(chi, pos, vel)            un siluro è entrato in acqua in `pos` e va dritto a quella velocità: si scrive una volta sola
##   finisce(chi)                    si è fermato: la scia resta sull'acqua e svanisce
##   finisce_vicino(pos) -> bool     lo stesso, per chi sa solo il punto in cui è finito. Falso se lì non correva niente
##   periscopio(chi, pos, vel)       a ogni fotogramma, finché taglia l'acqua; più lunga e larga, l'acqua che un aereo raso muove sotto di sé
##   svuota(), imposta_profilo(p)
## Posizioni in coordinate VERE. Le onde del mare le dà chiazze.gd (`prendi_onde`).

## tenuto in memoria con lo script: liberato alla chiusura della scena, il programma della scheda si rifà in volo
const SHADER: Shader = preload("res://effetti/scie/scie_mare.gdshader")
const POSTI_PC: int = 32
const POSTI_TELEFONO: int = 14
const TRATTI_PC: int = 256
const TRATTI_TELEFONO: int = 160
## le bolle partono da tre metri sotto e ci mettono qualche secondo ad arrivare su: il siluro è già cinquanta metri più avanti
const RITARDO: float = 3.0               ## s [DA VERIFICARE con le fotografie dell'epoca]
const RESTA: float = 55.0                ## s che la scia di un siluro si vede
const LARGA: Vector2 = Vector2(2.2, 7.5) ## m, alla nascita e alla fine
const TAGLIO: float = 20.0               ## m di scia dietro un periscopio
const LARGO_TAGLIO: Vector2 = Vector2(0.45, 1.8)
const MAI: float = 262144.0              ## s: non ancora finita (una potenza di due: resta intera a 16 bit)
const FERMO: float = 0.4                 ## m/s: sotto, un periscopio non taglia niente

class Scia:
	var chi: int = -1
	var posto: int = 0
	var da: Vector3
	var vel: Vector3
	var nata: float
	var finita: float = INF

var _mm: MultiMesh = MultiMesh.new()
var _nodo: MultiMeshInstance3D = MultiMeshInstance3D.new()
var materiale: ShaderMaterial = ShaderMaterial.new()
var _siluri: Array[Scia] = []
var _periscopi: Dictionary[int, int] = {}       ## chi -> posto
var _visti: Dictionary[int, float] = {}         ## chi -> ultima volta che tagliava l'acqua


func _init() -> void:
	materiale.shader = SHADER
	materiale.render_priority = -1
	materiale.set_shader_parameter(&"schiuma_trama", load("res://oceano/dati/schiuma.png"))
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_nodo.multimesh = _mm
	_nodo.material_override = materiale
	_nodo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_nodo.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_nodo.custom_aabb = AABB(Vector3(-60000.0, -500.0, -60000.0), Vector3(120000.0, 4000.0, 120000.0))
	add_child(_nodo)
	_prepara(POSTI_PC, TRATTI_PC)


func imposta_profilo(p: ProfiloGrafico) -> void:
	var telefono: bool = p.leggero()
	_prepara(POSTI_TELEFONO if telefono else POSTI_PC, TRATTI_TELEFONO if telefono else TRATTI_PC)


func svuota() -> void:
	_siluri.clear()
	_periscopi.clear()
	_visti.clear()
	for i: int in _mm.instance_count:
		_togli(i)
	_nodo.visible = false


func quante() -> int:
	return _siluri.size() + _periscopi.size()


## se quel siluro sta ancora correndo, per quel che ne sanno le scie
func in_corsa(chi: int) -> bool:
	for s: Scia in _siluri:
		if s.chi == chi and s.finita == INF:
			return true
	return false


func corre(chi: int, pos: Vector3, vel: Vector3) -> void:
	var v: float = Vector2(vel.x, vel.z).length()
	if v < 1.0 or not pos.is_finite():
		return
	var s := Scia.new()
	s.chi = chi
	s.posto = _libero()
	s.da = Vector3(pos.x, 0.0, pos.z)
	s.vel = Vector3(vel.x, 0.0, vel.z)
	s.nata = Mondo.tempo
	_siluri.append(s)
	_scrivi(s.posto, s.da, s.vel / v, v, RITARDO, LARGA, RESTA, 0.95, s.nata, INF)


func finisce(chi: int) -> void:
	for s: Scia in _siluri:
		if s.chi == chi and s.finita == INF:
			_ferma(s)


func finisce_vicino(pos: Vector3, entro: float = 45.0) -> bool:
	for s: Scia in _siluri:
		if s.finita == INF:
			var qui: Vector3 = s.da + s.vel * (Mondo.tempo - s.nata)
			if Vector2(qui.x - pos.x, qui.z - pos.z).length() < entro:
				_ferma(s)
				return true
	return false


func periscopio(chi: int, pos: Vector3, vel: Vector3, lungo: float = TAGLIO, larga: Vector2 = LARGO_TAGLIO, bianca: float = 1.0) -> void:
	var v: float = Vector2(vel.x, vel.z).length()
	if v < FERMO:
		return
	if not _periscopi.has(chi):
		_periscopi[chi] = _libero()
	_visti[chi] = Mondo.tempo
	var d: Vector3 = Vector3(vel.x, 0.0, vel.z) / v
	# venti metri e basta, sempre dietro al palo: la riga si riscrive a ogni fotogramma
	_scrivi(_periscopi[chi], Vector3(pos.x, 0.0, pos.z) - d * lungo, d, v, 0.0, larga, lungo / v, bianca, Mondo.tempo - lungo / v, INF)


func fotogramma() -> void:
	for s: Scia in _siluri.duplicate():
		if Mondo.tempo > s.finita + RITARDO + RESTA:
			_togli(s.posto)
			_siluri.erase(s)
	for chi: int in _periscopi.keys():
		if Mondo.tempo > _visti[chi] + 0.1:           # è sceso
			_togli(_periscopi[chi])
			_periscopi.erase(chi)
			_visti.erase(chi)
	_nodo.visible = quante() > 0


func _ferma(s: Scia) -> void:
	s.finita = Mondo.tempo
	_mm.set_instance_custom_data(s.posto, ore(s.nata, s.finita))


func _scrivi(i: int, da: Vector3, verso: Vector3, v: float, ritardo: float, larga: Vector2, resta: float, bianca: float, nata: float, finita: float) -> void:
	var seme: float = fposmod(da.x * 0.0137 + da.z * 0.0291, 1.0) if ritardo > 0.0 else 0.31
	_mm.set_instance_transform(i, Transform3D(Vector3(verso.x, verso.z, v), Vector3(ritardo, larga.x, larga.y), Vector3(resta, bianca, seme), da))
	_mm.set_instance_custom_data(i, ore(nata, finita))
	_nodo.visible = true


## i dati liberi di una scia: quando parte e quando finisce
static func ore(nata: float, finita: float) -> Color:
	var a: Vector2 = SediciBit.ora(nata)
	var b: Vector2 = SediciBit.ora(minf(finita, MAI))
	return Color(a.x, a.y, b.x, b.y)


func _togli(i: int) -> void:
	_mm.set_instance_transform(i, Traccianti.NIENTE)


# il primo posto vuoto; se non ce n'è, quello del siluro partito per primo
func _libero() -> int:
	var presi: Dictionary[int, bool] = {}
	for s: Scia in _siluri:
		presi[s.posto] = true
	for chi: int in _periscopi:
		presi[_periscopi[chi]] = true
	for i: int in _mm.instance_count:
		if not presi.has(i):
			return i
	if _siluri.is_empty():
		return 0
	return (_siluri.pop_front() as Scia).posto


func _prepara(posti: int, tratti: int) -> void:
	var maglia := PlaneMesh.new()
	maglia.size = Vector2(2.0, 2.0)
	maglia.subdivide_width = 1
	maglia.subdivide_depth = tratti - 1
	_mm.instance_count = 0
	_mm.mesh = maglia
	_mm.instance_count = posti
	materiale.set_shader_parameter(&"tratti", float(tratti))
	svuota()
