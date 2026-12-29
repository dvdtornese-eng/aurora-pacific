class_name Piazzole
extends RefCounted
## Le macchie sul terreno (piazzola.gdshader): chi le usa ne fa un MultiMesh solo, un comando di disegno per tutte.

const OMBREGGIO: Shader = preload("res://effetti/agenti/piazzola.gdshader")
const TERRA := Color(0.5, 0.35, 0.2, 0.9)       ## terra battuta sotto gli aerei fermi: bruna, o da lontano è un bollino bianco
const POSTAZIONE := Color(0.6, 0.45, 0.28, 0.9) ## la piazzola di un cannone
const OMBRA := Color(0.006, 0.006, 0.005, 0.6)    ## sotto carri e jeep
const SU: float = 0.15                            ## m sopra il suolo: le ali di un aereo fermo stanno sotto il metro e non vanno coperte


static func nuove(quante: int) -> MultiMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3(-0.5, 0, -0.5), Vector3(0.5, 0, -0.5), Vector3(0.5, 0, 0.5), Vector3(-0.5, 0, 0.5)])
	a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
	a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
	a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
	var maglia := ArrayMesh.new()
	maglia.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var s := ShaderMaterial.new()
	s.shader = OMBREGGIO
	s.render_priority = -2
	maglia.surface_set_material(0, s)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = maglia
	mm.instance_count = quante
	mm.visible_instance_count = 0
	return mm


## la macchia `i`: larga `lati` (x, z) metri, attorno a `dove`, girata come `verso`
static func metti(mm: MultiMesh, i: int, dove: Vector3, verso: Basis, lati: Vector2, tinta: Color) -> void:
	var base := Basis(Vector3.UP, verso.get_euler().y) * Basis.from_scale(Vector3(lati.x, 1.0, lati.y))
	mm.set_instance_transform(i, Transform3D(base, dove + Vector3.UP * SU))
	mm.set_instance_custom_data(i, tinta)


## sotto ogni fila di aerei e ogni cannone fermo di questa partita. Restituisce quante
static func del_campo(mm: MultiMesh, mezzi: Array) -> int:
	var n: int = 0
	for m: Mezzo in mezzi:
		if n >= mm.instance_count:
			break
		if VistaParcheggio.ha(m.tipo):
			var come: Array = VistaParcheggio.TIPI[m.tipo]
			var grande: float = VistaParcheggio.scala(m.tipo, (m as Installazione).grandezza)
			var lungo: float = (int(come[1]) - 1) * float(come[2])
			metti(mm, n, m.pos, Basis(m.assetto), Vector2(lungo + 26.0, 30.0) * grande, TERRA)
			n += 1
		elif m is Batteria and (m as Batteria).a_bordo == null:
			metti(mm, n, m.pos, Basis(m.assetto), Vector2.ONE * 30.0 * (m as Batteria).grandezza, POSTAZIONE)
			n += 1
	mm.visible_instance_count = n
	return n
