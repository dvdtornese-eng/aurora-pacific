class_name Fulmini
extends Node3D
## I fulmini del temporale, decisi solo dal tempo del mondo: stesso `Mondo.tempo`, stesso fulmine. La funzione del
## lampo è la gemella di `aria_fulmine()` in comune/aria.gdshaderinc (cielo, mare e foschia si accendono da lì); qui ci
## sono la saetta che si vede e la luce che batte sui modelli.

const FINESTRA := 4.0
const NUBE_Y := 1150.0

var camera: Camera3D
var _luce: DirectionalLight3D
var _saetta: MeshInstance3D
var _disegnata: int = -1
var luce_ora: float = 0.0


static func _mescola(x: int) -> int:
	x = (x * 747796405 + 2891336453) & 0xFFFFFFFF
	var w: int = (((x >> ((x >> 28) + 4)) ^ x) * 277803737) & 0xFFFFFFFF
	return (w >> 22) ^ w


static func caso(n: int, k: int) -> float:
	return float(_mescola((n * 97 + k) & 0xFFFFFFFF) >> 8) / 16777216.0


## x = luce del lampo (0..1), yz = verso il fulmine sul piano (x, z), w = distanza in metri
static func stato(tempo: float, tempesta: float) -> Vector4:
	if tempesta < 0.55:
		return Vector4.ZERO
	var n: int = int(floor(tempo / FINESTRA))
	if caso(n, 0) > 0.8 * smoothstep(0.55, 1.0, tempesta):
		return Vector4.ZERO
	var t0: float = n * FINESTRA + 0.2 + caso(n, 1) * 2.8
	var luce: float = 0.0
	for k: int in 3:
		if k > 0 and caso(n, 2 + k) > 0.6:
			continue
		var dt: float = tempo - t0 - k * (0.09 + caso(n, 5 + k) * 0.12)
		if dt >= 0.0:
			luce = maxf(luce, (1.0 if k == 0 else 0.7) * exp(-dt * 11.0))
	var a: float = caso(n, 8) * TAU
	return Vector4(luce, cos(a), sin(a), 1500.0 + caso(n, 9) * 5000.0)


func _ready() -> void:
	_luce = DirectionalLight3D.new()
	_luce.light_color = Color(0.74, 0.80, 1.0)
	_luce.shadow_enabled = false
	_luce.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	_luce.visible = false
	add_child(_luce)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(3.2, 3.5, 4.6)
	_saetta = MeshInstance3D.new()
	_saetta.material_override = m
	_saetta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_saetta.visible = false
	add_child(_saetta)
	Mondo.origine_spostata.connect(func(salto: Vector3) -> void: _saetta.position -= salto)


func aggiorna(tempo: float, tempesta: float) -> void:
	var s: Vector4 = stato(tempo, tempesta)
	luce_ora = s.x
	_luce.visible = s.x > 0.01
	_saetta.visible = s.x > 0.12
	if not _luce.visible or camera == null:
		return
	_luce.light_energy = s.x * 1.6
	var verso := Vector3(s.y, 0.0, s.z)
	_luce.basis = Basis.looking_at(-(verso * 0.8 + Vector3.UP * 0.6).normalized(), Vector3.UP)
	var n: int = int(floor(tempo / FINESTRA))
	if _saetta.visible and n != _disegnata:
		_disegnata = n
		_saetta.position = Vector3.ZERO
		var c: Vector3 = camera.global_position
		_disegna(n, Vector3(c.x, 0.0, c.z) + verso * s.w, Vector3(-s.z, 0.0, s.y), s.w)


## una saetta spezzata dalla nuvola al mare, con qualche ramo
func _disegna(n: int, piede: Vector3, lato: Vector3, distanza: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = n * 7919 + 13
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cima: Vector3 = piede + lato * rng.randf_range(-260.0, 260.0) + Vector3.UP * NUBE_Y
	var punti: PackedVector3Array = _spezzata(rng, cima, piede, lato, 24, 55.0)
	var largo: float = distanza * 0.0011
	_nastro(st, punti, lato, largo * 1.5, 1.0)
	_nastro(st, punti, lato, largo * 7.0, 0.07)     # il chiarore intorno
	for r: int in 3:
		var i: int = rng.randi_range(3, 15)
		var fine: Vector3 = punti[i] + lato * rng.randf_range(-330.0, 330.0) + Vector3.DOWN * rng.randf_range(120.0, 330.0)
		_nastro(st, _spezzata(rng, punti[i], fine, lato, 9, 30.0), lato, largo * 0.6, 0.55)
	_saetta.mesh = st.commit()


func _spezzata(rng: RandomNumberGenerator, da: Vector3, a: Vector3, lato: Vector3, passi: int, scarto: float) -> PackedVector3Array:
	var p: PackedVector3Array = [da]
	var deriva: float = 0.0
	for i: int in range(1, passi):
		var f: float = float(i) / passi
		deriva = deriva * 0.7 + rng.randf_range(-scarto, scarto)
		p.append(da.lerp(a, f) + lato * deriva * sin(f * PI) + Vector3.UP * rng.randf_range(-18.0, 18.0))
	p.append(a)
	return p


func _nastro(st: SurfaceTool, p: PackedVector3Array, lato: Vector3, largo: float, forza: float) -> void:
	for i: int in p.size() - 1:
		var w0: float = largo * (1.0 - 0.55 * float(i) / p.size())
		var w1: float = largo * (1.0 - 0.55 * float(i + 1) / p.size())
		var quad: Array[Vector3] = [p[i] - lato * w0, p[i] + lato * w0, p[i + 1] + lato * w1, p[i] - lato * w0, p[i + 1] + lato * w1, p[i + 1] - lato * w1]
		for v: Vector3 in quad:
			# in alto si perde dentro la nube
			st.set_color(Color(1.0, 1.0, 1.0, forza * (1.0 - smoothstep(NUBE_Y * 0.62, NUBE_Y, v.y))))
			st.add_vertex(v)
