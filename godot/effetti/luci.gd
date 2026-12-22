class_name LuciLampo
extends Node3D
## Le luci vere degli scoppi: poche (`luci_lampo_max` del profilo), senza ombre, che si accendono di colpo e calano. Se sono
## tutte accese un lampo nuovo prende il posto del più debole. Posizioni in coordinate vere.

class Lampo:
	var luce: OmniLight3D
	var pos: Vector3
	var vel: Vector3
	var nato: float = -1.0e6
	var durata: float = 0.1
	var forza: float = 0.0

var _lampi: Array[Lampo] = []


func imposta_profilo(p: ProfiloGrafico) -> void:
	for l: Lampo in _lampi:
		l.luce.queue_free()
	_lampi.clear()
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
	if scelto == null:
		return
	scelto.pos = pos
	scelto.vel = vel
	scelto.nato = Mondo.tempo
	scelto.durata = secondi
	scelto.forza = forza
	scelto.luce.light_color = colore
	scelto.luce.omni_range = raggio


func svuota() -> void:
	for l: Lampo in _lampi:
		l.forza = 0.0
		l.luce.visible = false


func fotogramma() -> void:
	for l: Lampo in _lampi:
		var f: float = _forza(l)
		l.luce.visible = f > 0.01
		if l.luce.visible:
			l.luce.light_energy = f
			l.luce.global_position = Mondo.in_scena(l.pos + l.vel * (Mondo.tempo - l.nato))


func _forza(l: Lampo) -> float:
	var t: float = (Mondo.tempo - l.nato) / l.durata
	return l.forza * (1.0 - t) * (1.0 - t) if t >= 0.0 and t < 1.0 else 0.0
