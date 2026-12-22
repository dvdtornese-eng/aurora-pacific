class_name PianteIsole
extends Node3D
## La vegetazione, presa da `modelli/piante.glb` (gli stessi alberi, cespugli, palme e rocce del gioco), in MultiMesh
## per specie, cella e livello di dettaglio. I posti sono cotti da `cuoci/cuoci_piante.py`; le distanze le decide il
## profilo, e a mostrare o nascondere ci pensa la scheda (visibility_range): niente conti a ogni fotogramma.

const CELLA := 192.0
enum { ALBERO, CESPUGLIO, PALMA, ROCCIA, ERBA }
const NODI: Array[String] = ["albero", "cesp", "palma", "roccia", "cesp"]

var _gruppi: Array[Dictionary] = []      # specie, cella x e z, numero, righe del MultiMesh
var _maglie: Dictionary[String, Mesh] = {}
var _materiali: Dictionary[String, ShaderMaterial] = {}
var _chioma_lontana: Mesh


func _ready() -> void:
	var radice: Node = (load("res://modelli/piante.glb") as PackedScene).instantiate()
	var shader: Shader = load("res://isole/pianta.gdshader")
	for f: Node in radice.find_children("*", "MeshInstance3D", true, false):
		var m: Mesh = (f as MeshInstance3D).mesh
		_maglie[String(f.name)] = m
		var base: String = String(f.name).trim_suffix("-media")
		if not _materiali.has(base):
			var mat := ShaderMaterial.new()
			mat.shader = shader
			mat.set_shader_parameter(&"foto", (m.surface_get_material(0) as BaseMaterial3D).albedo_texture)
			mat.set_shader_parameter(&"vento_forza", 0.0 if base == "roccia" else (1.0 if base == "palma" else 0.6))
			mat.set_shader_parameter(&"gonfia", 0.0 if base == "roccia" else 1.0)
			# in sRGB: le foto di albero e cespuglio sono verde oliva, la palma è già verde
			mat.set_shader_parameter(&"tono_foglie", Color(1.08, 1.06, 1.0) if base == "palma" else Color(1.0, 1.24, 1.3))
			_materiali[base] = mat
	radice.free()
	_chioma_lontana = _batuffolo()
	var lontano := ShaderMaterial.new()
	lontano.shader = shader
	lontano.set_shader_parameter(&"foto", load("res://isole/texture/chioma.png"))
	lontano.set_shader_parameter(&"batuffolo", 1.0)
	_materiali["lontano"] = lontano
	_leggi()


func _leggi() -> void:
	var dati: PackedByteArray = DatiIsole.leggi("piante.bin.gz")
	var o: int = 0
	while o < dati.size():
		var quante: int = dati.decode_s32(o + 12)
		_gruppi.append({
			"specie": dati.decode_s32(o), "cx": dati.decode_s32(o + 4), "cz": dati.decode_s32(o + 8), "n": quante,
			"righe": dati.slice(o + 16, o + 16 + quante * 64).to_float32_array(),
		})
		o += 16 + quante * 64


func imposta_profilo(p: ProfiloGrafico) -> void:
	for f: Node in get_children():
		f.queue_free()
	var raggio: float = p.piante_raggio
	var vicino: float = clampf(raggio * 0.13, 90.0, 320.0)
	var medio: float = clampf(raggio * 0.4, 280.0, 900.0)
	var erba: float = p.erba_raggio
	for g: Dictionary in _gruppi:
		var specie: int = g["specie"]
		var nome: String = NODI[specie]
		var n: int = maxi(1, int(g["n"] * (1.0 if specie == ROCCIA else p.piante_densita)))
		if specie == ERBA:
			if erba > 0.0:
				_gruppo(g, n, _maglie["cesp-media"], "cesp", 0.0, erba, false)
			continue
		var fine_media: float = raggio if specie == PALMA or specie == ROCCIA else medio
		_gruppo(g, n, _maglie[nome], nome, 0.0, vicino, true)
		_gruppo(g, n, _maglie[nome + "-media"], nome, vicino, medio if specie == CESPUGLIO else fine_media, p.nome == &"ultra")
		if specie == ALBERO:
			# lontano: un batuffolo di chioma al posto dell'albero, uno ogni due
			_gruppo(g, maxi(1, n >> 1), _chioma_lontana, "lontano", medio, raggio, false)


func _gruppo(g: Dictionary, n: int, maglia: Mesh, materiale: String, da: float, a: float, ombre: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = maglia
	mm.instance_count = g["n"]
	mm.buffer = g["righe"]
	mm.visible_instance_count = n
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = _materiali[materiale]
	i.position = Vector3((int(g["cx"]) + 0.5) * CELLA, 0.0, (int(g["cz"]) + 0.5) * CELLA)
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ombre else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.visibility_range_begin = da
	i.visibility_range_end = a
	add_child(i)


## la chioma vista da lontano: venti facce, irregolare
func _batuffolo() -> ArrayMesh:
	var f: float = (1.0 + sqrt(5.0)) / 2.0
	var p: Array[Vector3] = [
		Vector3(-1, f, 0), Vector3(1, f, 0), Vector3(-1, -f, 0), Vector3(1, -f, 0), Vector3(0, -1, f), Vector3(0, 1, f),
		Vector3(0, -1, -f), Vector3(0, 1, -f), Vector3(f, 0, -1), Vector3(f, 0, 1), Vector3(-f, 0, -1), Vector3(-f, 0, 1)]
	var facce: PackedInt32Array = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2,
		10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
	var caso := RandomNumberGenerator.new()
	caso.seed = 7
	var v := PackedVector3Array()
	var nn := PackedVector3Array()
	var uv := PackedVector2Array()
	for q: Vector3 in p:
		var d: Vector3 = q.normalized()
		var r: float = caso.randf_range(0.75, 1.3)
		v.append(d * r * Vector3(5.6, 4.4, 5.6) + Vector3(0.0, 5.0, 0.0))
		nn.append((d + Vector3(0.0, 0.35, 0.0)).normalized())
		uv.append(Vector2(d.x + d.y * 0.5, d.z + d.y * 0.5) * 0.09)
	var idx := PackedInt32Array()
	for t: int in range(0, facce.size(), 3):
		idx.append_array([facce[t], facce[t + 2], facce[t + 1]])
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = v
	dati[Mesh.ARRAY_NORMAL] = nn
	dati[Mesh.ARRAY_TEX_UV] = uv
	dati[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return am
