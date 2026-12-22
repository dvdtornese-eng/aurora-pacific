extends MultiMeshInstance3D
## I traccianti, da due array del nucleo (posizioni e velocità) e dal numero di colpi vivi, che stanno in testa agli array.

const OMBRA: Shader = preload("res://scena/traccianti.gdshader")
const CAPIENZA: int = 1024
const LUNGHEZZA: float = 15.0


func _ready() -> void:
	var quad: QuadMesh = QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = OMBRA
	quad.material = m
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quad
	multimesh.instance_count = CAPIENZA
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)


## indietro = secondi da togliere alla posizione dell'ultimo passo, per stare in pari con gli aerei interpolati
func aggiorna(pos: PackedVector3Array, vel: PackedVector3Array, vivi: int, indietro: float) -> void:
	var n: int = mini(mini(vivi, pos.size()), CAPIENZA)
	for i: int in n:
		var v: Vector3 = vel[i]
		var asse: Vector3 = v.normalized()
		var x: Vector3 = asse.cross(Vector3.UP if absf(asse.y) < 0.9 else Vector3.RIGHT).normalized()
		var testa: Vector3 = pos[i] - v * indietro
		multimesh.set_instance_transform(i, Transform3D(Basis(x, asse * LUNGHEZZA, x.cross(asse)), testa - asse * LUNGHEZZA * 0.5))
	multimesh.visible_instance_count = n
