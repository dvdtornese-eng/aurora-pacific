class_name ModelliLeggeri
extends RefCounted
## Le copie leggere dei modelli veri (una maglia e una vernice) per i mezzi della partita disegnati tutti insieme in un MultiMesh:
## carri, jeep, mezzi da sbarco. Qui non si inventa niente: chi le usa disegna solo ciò che esiste nella simulazione.

const CARTELLA: String = "res://effetti/agenti/modelli/"
const VERNICE: Shader = preload("res://mezzi/materiali/vernice.gdshader")
const SCIA: Shader = preload("res://effetti/agenti/scia.gdshader")
const GRANDI_A_TERRA: float = 1.7       ## carri e jeep più grandi del vero: a qualche centinaio di metri sarebbero puntini
const _NIENTE := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

static var _orm: ImageTexture


## un MultiMesh di `quanti` copie ferme a niente; null se il modello non ha la copia leggera
static func multimesh(modello: String, quanti: int, colore: String = "") -> MultiMesh:
	var via: String = CARTELLA + modello + ".res"
	if not ResourceLoader.exists(via):
		return null
	var m := ShaderMaterial.new()
	m.shader = VERNICE
	m.set_shader_parameter(&"colore", load(colore if colore != "" else CARTELLA + modello + "_colore.webp"))
	m.set_shader_parameter(&"orm", _neutra())
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = (load(via) as ArrayMesh).duplicate()
	mm.mesh.surface_set_material(0, m)
	mm.instance_count = quanti
	for i: int in quanti:
		mm.set_instance_transform(i, _NIENTE)
	return mm


## il quadrato della scia, da stendere sull'acqua dietro a chi corre
static func quadro_scia(shader: Shader) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, 0), Vector3(0.5, 0, 0), Vector3(0.5, 0, 1), Vector3(-0.5, 0, 1)])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var s := ShaderMaterial.new()
	s.shader = shader
	s.render_priority = -1
	m.surface_set_material(0, s)
	return m


static func _neutra() -> ImageTexture:
	if _orm == null:
		var i: Image = Image.create_empty(4, 4, false, Image.FORMAT_RGB8)
		i.fill(Color(1.0, 0.85, 0.0))
		_orm = ImageTexture.create_from_image(i)
	return _orm
