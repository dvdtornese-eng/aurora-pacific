@tool
extends EditorScenePostImport
## Passo di importazione per i .glb che arrivano SENZA normali (Zero e Fletcher): in Godot prendevano una normale uguale
## per tutti i vertici, cioè luce piatta, e la mappa delle normali non funzionava. Qui si calcolano (spigoli vivi
## rispettati) insieme a tangenti e livelli di dettaglio. Si attiva con import_script/path nel .import del modello.

const Maglia := preload("res://strumenti/frantuma_maglia.gd")


func _post_import(scena: Node) -> Object:
	for f: Node in scena.find_children("*", "MeshInstance3D", true, false):
		var mi := f as MeshInstance3D
		var vecchia := mi.mesh as ArrayMesh
		if vecchia == null:
			continue
		var serve: bool = false
		for s: int in vecchia.get_surface_count():
			if not (vecchia.surface_get_format(s) & Mesh.ARRAY_FORMAT_NORMAL):
				serve = true
		if not serve:
			continue
		var im := ImporterMesh.new()
		for s: int in vecchia.get_surface_count():
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, Maglia.con_normali(vecchia.surface_get_arrays(s)), [], {},
				vecchia.surface_get_material(s), vecchia.surface_get_name(s))
		im.generate_lods(25.0, 60.0, [])
		var nuova: ArrayMesh = im.get_mesh()
		nuova.resource_name = vecchia.resource_name
		mi.mesh = nuova
	return scena
