extends SceneTree
## Converte i .glb del gioco (scena/modelli/sorgenti/) in scene di Godot (scena/modelli/*.scn). Lo lancia
## strumenti/prendi-modelli.sh. Non tocca la geometria: la legge e la salva.


class Quantizzata:
	extends GLTFDocumentExtension

	func _get_supported_extensions() -> PackedStringArray:
		return PackedStringArray(["KHR_mesh_quantization"])


func _init() -> void:
	GLTFDocument.register_gltf_document_extension(Quantizzata.new())
	var cartella: String = "res://scena/modelli/sorgenti/"
	var errori: int = 0
	for nome: String in DirAccess.get_files_at(cartella):
		if nome.get_extension() != "glb":
			continue
		var documento: GLTFDocument = GLTFDocument.new()
		var stato: GLTFState = GLTFState.new()
		if documento.append_from_file(ProjectSettings.globalize_path(cartella + nome), stato) != OK:
			errori += 1
			continue
		var radice: Node = documento.generate_scene(stato)
		_mipmap(radice)
		var scena: PackedScene = PackedScene.new()
		scena.pack(radice)
		if ResourceSaver.save(scena, "res://scena/modelli/%s.scn" % nome.get_basename(), ResourceSaver.FLAG_COMPRESS) != OK:
			errori += 1
		radice.free()
		print("convertito ", nome)
	quit(1 if errori > 0 else 0)


## la lettura a programma non crea le mipmap: senza, le scritte e le stelle sfarfallano da lontano
func _mipmap(radice: Node) -> void:
	var fatte: Array[Texture2D] = []
	for nodo: Node in radice.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (nodo as MeshInstance3D).mesh
		for k: int in mesh.get_surface_count():
			var m: BaseMaterial3D = mesh.surface_get_material(k) as BaseMaterial3D
			if m == null:
				continue
			for quale: int in BaseMaterial3D.TEXTURE_MAX:
				var t: ImageTexture = m.get_texture(quale) as ImageTexture
				if t == null or fatte.has(t):
					continue
				var immagine: Image = t.get_image()
				if not immagine.has_mipmaps():
					immagine.generate_mipmaps(quale == BaseMaterial3D.TEXTURE_NORMAL)
					t.set_image(immagine)
				fatte.append(t)
