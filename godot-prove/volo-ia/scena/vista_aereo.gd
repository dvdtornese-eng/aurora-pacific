extends Node3D
## La figura di un Aereo del nucleo: legge lo stato, non lo cambia. Posizione e assetto sono interpolati fra gli ultimi due
## passi fissi. Misure di eliche e ali dalle schede del gioco (src/aerei/*.js).

const ELICA: Shader = preload("res://scena/elica.gdshader")
## g sopra cui compaiono le scie alle estremità, e sotto cui si spengono
const SCIA: Shader = preload("res://scena/scia.gdshader")
const CARICO_SCIE: float = 3.0
const CARICO_FINE_SCIE: float = 2.6

## tipo del nucleo -> modello, eliche [x, z, raggio, pale, verso], estremità dell'ala destra
const TIPI: Dictionary = {
	&"f4u": {"file": "giocatore-f4u", "eliche": [[0.0, -4.462, 2.0, 3, 1]]},
	&"zero": {"file": "giocatore-a6m", "eliche": [[0.0, -4.96, 1.88, 4, 1]]},
	&"a6m": {"file": "giocatore-a6m", "eliche": [[0.0, -4.96, 1.88, 4, 1]]},
	&"f6f": {"file": "giocatore-f6f", "eliche": [[0.0, -4.782, 2.0, 3, 1]]},
	&"b25": {"file": "giocatore-b25", "eliche": [[2.87, -4.15, 1.8, 3, 1], [-2.87, -4.15, 1.8, 3, -1]]},
	&"g3m": {"file": "giocatore-g3m", "eliche": [[3.32, -6.6, 1.75, 3, 1], [-3.32, -6.6, 1.75, 3, -1]]},
	&"g4m": {"file": "giocatore-g3m", "eliche": [[3.32, -6.6, 1.75, 3, 1], [-3.32, -6.6, 1.75, 3, -1]]},
}

var aereo: Aereo = null
## scatola del modello nel suo riferimento (per le prove e per la regia)
var ingombro: AABB = AABB()
var estremita: PackedVector3Array = PackedVector3Array()

var _prima_pos: Vector3 = Vector3.ZERO
var _ora_pos: Vector3 = Vector3.ZERO
var _prima_ass: Quaternion = Quaternion.IDENTITY
var _ora_ass: Quaternion = Quaternion.IDENTITY
var _dischi: Array[ShaderMaterial] = []
var _scie: Array[Trail3D] = []  ## due per estremità, usate a turno: riaccendere una Trail3D ne cancella la coda
var _turno: int = 0
var _con_scie: bool = false


func monta(a: Aereo) -> void:
	aereo = a
	var scheda: Dictionary = TIPI.get(a.tipo, TIPI[&"f4u"])
	var scena: PackedScene = load("res://scena/modelli/%s.scn" % str(scheda["file"])) as PackedScene
	if scena == null:
		push_error("Modello mancante: eseguire strumenti/prendi-modelli.sh")
		return
	var modello: Node3D = scena.instantiate() as Node3D
	add_child(modello)
	_misura(modello)
	for e: Array in scheda["eliche"]:
		_elica(float(e[0]), float(e[1]), float(e[2]), float(e[3]), float(e[4]))
	for lato: int in 2:
		for k: int in 2:
			var s: Trail3D = _scia()
			s.position = estremita[lato]
			add_child(s)
			_scie.append(s)
	registra()
	registra()
	aggiorna(1.0)


## chiamata dopo ogni passo del nucleo
func registra() -> void:
	_prima_pos = _ora_pos
	_prima_ass = _ora_ass
	_ora_pos = aereo.pos
	_ora_ass = aereo.assetto.normalized()


## chiamata a ogni fotogramma; q = quanto si è già avanti fra un passo e l'altro (0..1)
func aggiorna(q: float) -> void:
	transform = Transform3D(Basis(_prima_ass.slerp(_ora_ass, q)), _prima_pos.lerp(_ora_pos, q))
	visible = true
	for d: ShaderMaterial in _dischi:
		d.set_shader_parameter(&"giri", aereo.giri)
	var carico: float = absf(aereo.carico)
	var vuole: bool = aereo.vivo and carico > (CARICO_FINE_SCIE if _con_scie else CARICO_SCIE)
	if vuole != _con_scie:
		_con_scie = vuole
		if vuole:
			_turno = 1 - _turno
		for lato: int in 2:
			_scie[lato * 2 + _turno].emitting = vuole
	danni_visibili()


## AGGANCIO per fumo e fiamma: quando il nucleo avrà il riassunto dei danni (a.danni / a.menomazioni) si leggono qui e si
## accendono gli effetti, figli di questo nodo. Per ora non disegna niente.
func danni_visibili() -> void:
	pass


func _elica(x: float, z: float, raggio: float, pale: float, verso: float) -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(raggio, raggio) * 2.0
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = ELICA
	m.set_shader_parameter(&"pale", pale)
	m.set_shader_parameter(&"verso", verso)
	var disco: MeshInstance3D = MeshInstance3D.new()
	disco.mesh = quad
	disco.material_override = m
	disco.position = Vector3(x, 0.0, z)
	disco.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(disco)
	_dischi.append(m)


func _scia() -> Trail3D:
	var s: Trail3D = Trail3D.new()
	s.emitting = false
	s.limit_mode = Trail3D.LIMIT_MODE_LIFETIME
	s.lifetime = 0.45
	s.material_mode = LineBase3D.MATERIAL_MODE_CUSTOM
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = SCIA
	s.material = m
	s.tiling_mode = LineBase3D.TILING_MODE_TILE
	s.pin_uv = true
	s.width = 0.42
	s.min_section_length = 0.5
	var sfuma: Gradient = Gradient.new()
	sfuma.offsets = PackedFloat32Array([0.0, 0.12, 1.0])
	sfuma.colors = PackedColorArray([Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.5), Color(1, 1, 1, 0.0)])
	s.color_gradient = sfuma
	s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return s


## ingombro del modello e punte delle ali (il vertice più a sinistra e più a destra)
func _misura(modello: Node3D) -> void:
	var minimo: Vector3 = Vector3.ONE * 1e9
	var massimo: Vector3 = -minimo
	var sinistra: Vector3 = Vector3.ZERO
	var destra: Vector3 = Vector3.ZERO
	for nodo: Node in modello.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = nodo as MeshInstance3D
		var t: Transform3D = mi.transform
		var su: Node = mi.get_parent()
		while su != self:
			t = (su as Node3D).transform * t
			su = su.get_parent()
		for k: int in mi.mesh.get_surface_count():
			var punti: PackedVector3Array = mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]
			for p0: Vector3 in punti:
				var p: Vector3 = t * p0
				minimo = minimo.min(p)
				massimo = massimo.max(p)
				if p.x < sinistra.x:
					sinistra = p
				if p.x > destra.x:
					destra = p
	ingombro = AABB(minimo, massimo - minimo)
	estremita = PackedVector3Array([sinistra, destra])
