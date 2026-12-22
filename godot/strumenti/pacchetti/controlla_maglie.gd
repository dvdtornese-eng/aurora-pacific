extends SceneTree
## Nella copia per il browser ogni modello è nel formato stretto? Se Godot ha tenuto un'importazione di prima, o maglie_strette.gd si è fermato
## a metà, qui esce 1 con i nomi. Si lancia su quella copia, dove i modelli sono già importati:
##   godot --headless --path godot-prove/.lavoro/gioco-web -s <questo file>


func _initialize() -> void:
	var strette: GDScript = load((get_script() as GDScript).resource_path.get_base_dir().path_join("maglie_strette.gd"))
	var larghe: PackedStringArray = []
	var quanti: int = 0
	for via: String in _modelli("res://"):
		var scena: PackedScene = load(via) as PackedScene
		if scena == null:
			larghe.append(via + " non si apre")
			continue
		quanti += 1
		var n: Node = scena.instantiate()
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			if m.mesh is ArrayMesh and strette.stretta(m.mesh) != m.mesh:
				larghe.append("%s (%s)" % [via.trim_prefix("res://"), m.name])
				break
		n.free()
	if larghe.is_empty() and quanti > 0:
		print("MAGLIE: PASS · %d modelli nel formato stretto" % quanti)
		quit(0)
		return
	printerr("MAGLIE: FAIL · %d modelli, nel formato largo: %s" % [quanti, ", ".join(larghe)])
	quit(1)


func _modelli(cartella: String) -> PackedStringArray:
	var r: PackedStringArray = []
	for f: String in DirAccess.get_files_at(cartella):
		if f.ends_with(".glb"):
			r.append(cartella.path_join(f))
	for c: String in DirAccess.get_directories_at(cartella):
		r.append_array(_modelli(cartella.path_join(c)))
	return r
