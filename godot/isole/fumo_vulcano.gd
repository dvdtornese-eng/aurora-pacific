class_name FumoVulcano
extends MultiMeshInstance3D
## Il pennacchio di un vulcano: sbuffi che salgono dal cratere, si allargano e piegano col vento. Un solo ordine di disegno e
## niente conti a ogni fotogramma (si muove tutto nello shader, con l'orologio della partita). Si posa in coordinate vere.

const SBUFFI := 30
const ALTO := 850.0                        ## quanto sale sopra la bocca, metri


static func di(bocca: Vector3) -> FumoVulcano:
	var f := FumoVulcano.new()
	f.position = bocca
	var q := QuadMesh.new()
	q.size = Vector2(2.0, 2.0)
	var m := ShaderMaterial.new()
	m.shader = load("res://isole/fumo_vulcano.gdshader")
	m.set_shader_parameter(&"grana", load("res://isole/texture/rumore.png"))
	m.set_shader_parameter(&"alto", ALTO)
	m.set_shader_parameter(&"quanti", float(SBUFFI))
	q.material = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = q
	mm.instance_count = SBUFFI
	for i: int in SBUFFI:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	f.multimesh = mm
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# gli sbuffi stanno dove li mette lo shader, anche col vento forte e col mare lontano alzato
	f.custom_aabb = AABB(Vector3(-2500.0, -200.0, -2500.0), Vector3(5000.0, ALTO + 1700.0, 5000.0))
	return f
