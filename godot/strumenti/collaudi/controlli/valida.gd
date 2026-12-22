extends SceneTree
## Script iniettato nella COPIA del progetto da controlla-progetto.mjs: carica senza disegnare.
## Le righe «@@CTL fase via» vanno sullo stesso canale degli errori, così ogni errore ha il suo file.

var _fatto: bool = false


func _process(_delta: float) -> bool:
	# Si lavora al primo fotogramma: gli autoload del progetto sono già pronti.
	if _fatto:
		return true
	_fatto = true
	var elenco: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://__controlli/elenco.json"))
	var shader: Array = elenco["shader"]
	var inclusi: Array = elenco["inclusi"]
	var script: Array = elenco["script"]
	var risorse: Array = elenco["risorse"]
	var uid: Array = elenco["uid"]
	for via: String in shader:
		_segna("shader", via)
		_compila(load(via) as Shader)
	for via: String in inclusi:
		_incluso(via)
	for via: String in script:
		_segna("script", via)
		var s: GDScript = load(via) as GDScript
		if s == null or (not s.can_instantiate() and not s.is_abstract()):
			_segna("nonva", via)
	for via: String in risorse:
		_segna("risorsa", via)
		_carica(via)
	for testo: String in uid:
		var id: int = ResourceUID.text_to_id(testo)
		if id == ResourceUID.INVALID_ID or not ResourceUID.has_id(id):
			_segna("uid", testo)
	_segna("fine", "-")
	return true


func _segna(fase: String, via: String) -> void:
	printerr("@@CTL %s %s" % [fase, via])


func _compila(sh: Shader) -> void:
	# Godot compila lo shader solo quando qualcuno lo usa: chiedere l'identificativo lo obbliga.
	if sh != null:
		sh.get_rid()
		sh.get_shader_uniform_list()


## Un .gdshaderinc che nessuno include si prova dentro ogni tipo di shader: basta che uno vada.
func _incluso(via: String) -> void:
	for tipo: String in ["spatial", "canvas_item", "particles", "sky", "fog"]:
		_segna("incluso-" + tipo, via)
		var sh: Shader = Shader.new()
		sh.code = "shader_type %s;\n#include \"%s\"\n" % [tipo, via]
		_compila(sh)


func _carica(via: String) -> void:
	if via.get_extension() == "csv":
		# una tabella di traduzioni non si apre da sola: Godot ne ricava un file per lingua, e devono aprirsi quelli
		var scheda: ConfigFile = ConfigFile.new()
		scheda.load(via + ".import")
		for lingua: String in scheda.get_value("deps", "files", []) as Array:
			if load(lingua) == null:
				_segna("nonva", via)
		return
	for d: String in ResourceLoader.get_dependencies(via):
		var dipende: String = d.get_slice("::", 2) if d.contains("::") else d
		if dipende != "" and not ResourceLoader.exists(dipende):
			_segna("manca", via + " -> " + dipende)
	var r: Resource = load(via)
	if r == null:
		_segna("nonva", via)
		return
	var binario: bool = via.get_extension() in ["scn", "res"]
	if r is PackedScene:
		var n: Node = (r as PackedScene).instantiate()
		if n == null:
			_segna("nonva", via)
			return
		if binario:
			_cerca_solidi(n, via)
		n.free()
	elif binario and (r is PrimitiveMesh or r is ArrayMesh):
		_segna("solido", via + " " + r.get_class())


## Solo per scene binarie: quelle di testo le legge già il controllo in Node.
func _cerca_solidi(n: Node, via: String) -> void:
	if n is CSGShape3D:
		_segna("solido", via + " " + n.get_class())
	if n is MeshInstance3D:
		var m: Mesh = (n as MeshInstance3D).mesh
		if m is PrimitiveMesh:
			_segna("solido", via + " " + m.get_class())
	for f: Node in n.get_children():
		_cerca_solidi(f, via)
