class_name LuciLampo
extends Node3D
## Le luci vere degli scoppi: poche (`luci_lampo_max` del profilo), senza ombre, che si accendono di colpo e calano. Se sono
## tutte accese un lampo nuovo prende il posto del più debole. Posizioni in coordinate vere.
## Chi soffre di epilessia fotosensibile non deve vedere più di tre lampi grandi al secondo (WCAG 2.3.1): dal quarto che illumina anche
## chi guarda, lo scoppio si vede lo stesso ma non accende la scena.
## Nel browser nessuna luce si accende davvero: le foto con e senza sono uguali, e ogni materiale che una luce tocca per la prima volta va
## compilato di nuovo in quell'istante, col gioco fermo proprio mentre scoppia. I riflessi sul mare restano: sono un disegno, non una luce.

const LAMPI_AL_SECONDO: int = 3

class Lampo:
	var luce: OmniLight3D
	var pos: Vector3
	var vel: Vector3
	var nato: float = -1.0e6
	var durata: float = 0.1
	var forza: float = 0.0

static var vere: bool = RenderingServer.get_current_rendering_method() != "gl_compatibility"
var camera: Camera3D
var _lampi: Array[Lampo] = []
var _grandi: PackedFloat64Array = []      ## ora degli ultimi lampi che hanno illuminato chi guarda


func imposta_profilo(p: ProfiloGrafico) -> void:
	for l: Lampo in _lampi:
		l.luce.queue_free()
	_lampi.clear()
	Bagliori.quante = clampi(p.luci_lampo_max * 2, 0, 2 if Schermo.e_telefono() else Bagliori.POSTI)
	for i: int in p.luci_lampo_max:
		var l := Lampo.new()
		l.luce = OmniLight3D.new()
		l.luce.visible = false
		l.luce.shadow_enabled = false
		l.luce.light_specular = 0.3
		l.luce.omni_attenuation = 1.4
		l.luce.top_level = true
		add_child(l.luce)
		_lampi.append(l)


func accendi(pos: Vector3, colore: Color, forza: float, raggio: float, secondi: float, vel: Vector3 = Vector3.ZERO) -> void:
	var scelto: Lampo = null
	var meno: float = forza
	for l: Lampo in _lampi:
		var ora: float = _forza(l)
		if ora < meno:
			meno = ora
			scelto = l
	if _addosso(pos, raggio) and not _ci_sta():
		return
	Bagliori.lampo(pos, raggio, clampf(forza / 7.0, 0.5, 1.6), secondi, vel)      # anche dove le luci vere non ci sono o sono finite
	if scelto == null:
		return
	scelto.pos = pos
	scelto.vel = vel
	scelto.nato = Mondo.tempo
	scelto.durata = secondi
	scelto.forza = forza
	scelto.luce.light_color = colore
	scelto.luce.omni_range = raggio


## il bagliore di un incendio: fioco e breve, prende solo una luce che non sta facendo niente e non conta fra i lampi grandi
func tremola(pos: Vector3, colore: Color, forza: float, raggio: float, secondi: float, vel: Vector3 = Vector3.ZERO) -> void:
	Bagliori.fuoco(pos, raggio * 1.6, 1.0, vel)
	if not vere:
		return
	for l: Lampo in _lampi:
		if _forza(l) <= 0.0:
			l.pos = pos
			l.vel = vel
			l.nato = Mondo.tempo
			l.durata = secondi
			l.forza = forza
			l.luce.light_color = colore
			l.luce.omni_range = raggio
			return


func _addosso(pos: Vector3, raggio: float) -> bool:
	return is_instance_valid(camera) and camera.is_inside_tree() and Mondo.in_simulazione(camera.global_position).distance_to(pos) < raggio


# un altro lampo grande adesso? Se sì lo segna
func _ci_sta() -> bool:
	while not _grandi.is_empty() and (Mondo.tempo - _grandi[0] >= 1.0 or Mondo.tempo < _grandi[0]):
		_grandi.remove_at(0)
	if _grandi.size() >= LAMPI_AL_SECONDO:
		return false
	_grandi.append(Mondo.tempo)
	return true


func accesi_ora() -> int:
	return _lampi.reduce(func(n: int, l: Lampo) -> int: return n + int(_forza(l) > 0.0), 0)


func svuota() -> void:
	_grandi.clear()
	Bagliori.svuota()
	for l: Lampo in _lampi:
		l.forza = 0.0
		l.luce.visible = false


func fotogramma() -> void:
	for l: Lampo in _lampi:
		var f: float = _forza(l)
		l.luce.visible = vere and f > 0.01
		if l.luce.visible:
			l.luce.light_energy = f
			l.luce.global_position = Mondo.in_scena(l.pos + l.vel * (Mondo.tempo - l.nato))


## di notte gli scoppi si specchiano nel mare finché dura il loro lampo (EffettiNotte)
func riflessi(notte: LuciNotte) -> void:
	for l: Lampo in _lampi:
		var f: float = _forza(l)
		if f > 0.01 and l.pos.y < l.luce.omni_range:
			notte.riflesso(l.pos + Vector3.UP * 4.0, l.luce.omni_range * 0.16, minf(f * 0.05, 0.16), l.luce.light_color)


func _forza(l: Lampo) -> float:
	var t: float = (Mondo.tempo - l.nato) / l.durata
	return l.forza * (1.0 - t) * (1.0 - t) if t >= 0.0 and t < 1.0 else 0.0
