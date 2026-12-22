class_name OmbreTerra
extends RefCounted
## Le ombre a terra di alberi isolati, case e palazzi nel browser, dove il sole non ne fa (vedi ombra_terra.gdshader): un ordine di
## disegno per quartiere. Con gli altri renderer non servono: `servono()` dice di no e nessuno le prepara.

const ALBERI := 1100.0                    ## metri: fin dove si vedono le ombre degli alberi, più alti…
const CASE := 800.0                       ## …e quelle delle case
const MEZZO_QUARTIERE := 365.0            ## metri dal centro all'angolo di un quartiere di 512: oltre, l'ordine di disegno non parte

static var _maglia: QuadMesh


static func servono() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility" or DisplayServer.get_name() == "headless"


## `terreno`: un materiale del terreno, da cui si prendono le quote su cui stendersi
static func materiale(terreno: ShaderMaterial, chioma: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://isole/ombra_terra.gdshader")
	for nome: StringName in [&"quote", &"area_quote", &"scala_quote"]:
		m.set_shader_parameter(nome, terreno.get_shader_parameter(nome))
	m.set_shader_parameter(&"chioma", chioma)
	m.set_shader_parameter(&"sfuma", ALBERI if chioma else CASE)
	m.render_priority = -1                # sotto fumo, spuma e tutto ciò che è trasparente
	return m


## `righe`: 12 numeri l'una, la matrice come la vuole un MultiMesh (vedi `riga`), col posto rispetto al nodo
static func nodo(righe: PackedFloat32Array, veste: ShaderMaterial) -> MultiMeshInstance3D:
	if _maglia == null:
		_maglia = QuadMesh.new()
		_maglia.size = Vector2(2.0, 2.0)
		_maglia.orientation = PlaneMesh.FACE_Y
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _maglia
	mm.instance_count = righe.size() / 12
	mm.buffer = righe
	var m := MultiMeshInstance3D.new()
	m.multimesh = mm
	m.material_override = veste
	m.visibility_range_end = veste.get_shader_parameter(&"sfuma") + MEZZO_QUARTIERE
	m.extra_cull_margin = 60.0            # l'ombra cade accanto a chi la fa
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


## da una riga di MultiMesh (16 numeri da `da`) a quella della sua ombra. `misura`: mezza larghezza, altezza, mezza profondità del modello
static func riga(uscita: PackedFloat32Array, da: PackedFloat32Array, i: int, misura: Vector3) -> void:
	uscita.append_array([da[i] * misura.x, 0.0, da[i + 2] * misura.z, da[i + 3], 0.0, da[i + 5] * misura.y, 0.0, da[i + 7],
			da[i + 8] * misura.x, 0.0, da[i + 10] * misura.z, da[i + 11]])
