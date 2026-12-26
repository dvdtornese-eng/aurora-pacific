extends SceneTree
## L'ingombro di ogni pezzo degli aerei tagliati, per la fisica dei rottami (effetti/rottami/fisica.gd): x, y, z e lati in centimetri, nelle
## coordinate del modello. Da rifare dopo frantuma.gd: se non corrisponde, si ferma prova_rottami.
##   godot --headless --path godot -s res://strumenti/effetti/scatole.gd

const DOVE: String = "res://effetti/rottami/maglie/"
const FILE: String = "res://effetti/rottami/scatole.json"


func _init() -> void:
	var righe: PackedStringArray = []
	for f: String in DirAccess.get_files_at(DOVE):
		if f.ends_with("_telefono.res"):
			righe.append("\"%s\": %s" % [f.trim_suffix("_telefono.res"), JSON.stringify(misura(load(DOVE + f) as ArrayMesh))])
	var a: FileAccess = FileAccess.open(FILE, FileAccess.WRITE)
	a.store_string("{\n%s\n}\n" % ",\n".join(righe))
	a.close()
	print("scatole: %d modelli" % righe.size())
	quit()


static func misura(m: ArrayMesh) -> Array[Array]:
	var dati: Array = m.surface_get_arrays(0)
	var punti: PackedVector3Array = dati[Mesh.ARRAY_VERTEX]
	var c0: PackedFloat32Array = dati[Mesh.ARRAY_CUSTOM0]
	var scatole: Array[AABB] = []
	var visti: Array[bool] = []
	var quanti: int = (m.get_meta(&"nomi") as PackedStringArray).size()
	scatole.resize(quanti)
	visti.resize(quanti)
	for i: int in punti.size():
		var n: int = roundi(c0[i * 4 + 3])
		scatole[n] = scatole[n].expand(punti[i]) if visti[n] else AABB(punti[i], Vector3.ZERO)
		visti[n] = true
	var esce: Array[Array] = []
	for s: AABB in scatole:
		esce.append([roundi(s.position.x * 100.0), roundi(s.position.y * 100.0), roundi(s.position.z * 100.0),
				ceili(s.size.x * 100.0), ceili(s.size.y * 100.0), ceili(s.size.z * 100.0)])
	return esce
