class_name Isole
extends Node3D
## Le isole tropicali: vulcano con laguna e barriera, atollo. Carica i dati cotti da `cuoci/`, pubblica la
## `fondale_mappa` per il mare, monta terreno, vegetazione e la base con hangar e torre. `quota(x, z)` dà la quota del
## suolo come è disegnato.

var luoghi: Dictionary = {}
var _aree: Array[DatiIsole] = []
var _materiali: Array[ShaderMaterial] = []
var _terreno: TerrenoIsole
var _piante: PianteIsole
var _camera: Camera3D
var _fondale: Image
var _solo_acqua: MeshInstance3D


func _ready() -> void:
	luoghi = JSON.parse_string(FileAccess.get_file_as_string(DatiIsole.CARTELLA + "luoghi.json"))
	_fondale = Image.create_from_data(2048, 2048, false, Image.FORMAT_RGBAH, DatiIsole.leggi("fondale.bin.gz"))
	_pubblica_fondale(2048)
	_aree = [DatiIsole.new("isola", luoghi["isola"]), DatiIsole.new("atollo", luoghi["atollo"])]
	var shader: Shader = load("res://isole/terreno.gdshader")
	for a: DatiIsole in _aree:
		var m := ShaderMaterial.new()
		m.shader = shader
		m.set_shader_parameter(&"quote", a.quote)
		m.set_shader_parameter(&"rilievo", a.rilievo)
		m.set_shader_parameter(&"maschere", a.maschere)
		m.set_shader_parameter(&"area", a.rettangolo())
		for t: String in ["sabbia", "roccia", "terra", "erba", "chioma"]:
			m.set_shader_parameter("t_" + t, load("res://isole/texture/%s.png" % t))
		for t: String in ["sabbia", "roccia", "chioma"]:
			m.set_shader_parameter("n_" + t, load("res://isole/texture/%s_n.png" % t))
		m.set_shader_parameter(&"t_rumore", load("res://isole/texture/rumore.png"))
		_materiali.append(m)
	var p: Dictionary = luoghi["pista"]
	_materiali[0].set_shader_parameter(&"pista", Vector4(p["centro"][0], p["centro"][2], p["direzione"][0], p["direzione"][1]))
	_materiali[0].set_shader_parameter(&"pista_misure", Vector2(float(p["lunga"]) / 2.0, float(p["larga"]) / 2.0))
	_terreno = TerrenoIsole.new()
	_terreno.prepara(_aree, _materiali)
	add_child(_terreno)
	_piante = PianteIsole.new()
	add_child(_piante)
	_base()
	# solo per le foto quando il componente «oceano» non c'è: un piano d'acqua finto
	if OS.get_cmdline_user_args().has("--acqua-finta"):
		_acqua_finta()


func imposta_camera(c: Camera3D) -> void:
	_camera = c


func imposta_profilo(p: ProfiloGrafico) -> void:
	var piccolo: bool = p.renderer == &"mobile"
	_pubblica_fondale(1024 if piccolo else 2048)
	for i: int in _aree.size():
		_aree[i].risoluzione(piccolo)
		_materiali[i].set_shader_parameter(&"rilievo", _aree[i].rilievo)
		_materiali[i].set_shader_parameter(&"maschere", _aree[i].maschere)
	_terreno.imposta_profilo(p)
	_piante.imposta_profilo(p)
	for m: ShaderMaterial in _materiali:
		m.set_shader_parameter(&"alberi_fino", p.piante_raggio)
		m.set_shader_parameter(&"passi_ombra", 9.0 if piccolo else 15.0)


func _process(_delta: float) -> void:
	var c: Camera3D = _camera if _camera != null else get_viewport().get_camera_3d()
	if c != null:
		# solo per le foto di lavoro: --occhio=x,y,z,guarda_x,guarda_y,guarda_z sposta la camera
		for a: String in OS.get_cmdline_user_args():
			if a.begins_with("--occhio="):
				var v: PackedFloat64Array = a.trim_prefix("--occhio=").split_floats(",")
				c.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3.UP)
		_terreno.aggiorna(c.global_position)


## quota del suolo (e del fondale) in metri; il mare è a 0
func quota(x: float, z: float) -> float:
	for a: DatiIsole in _aree:
		if a.contiene(x, z):
			return a.quota(x, z)
	return DatiIsole.FONDO


func _pubblica_fondale(lato: int) -> void:
	var i: Image = _fondale
	if lato != i.get_width():
		i = _fondale.duplicate() as Image
		i.resize(lato, lato, Image.INTERPOLATE_BILINEAR)
	Mondo.mappa(&"fondale_mappa", ImageTexture.create_from_image(i))
	RenderingServer.global_shader_parameter_set(&"fondale_rettangolo", Vector4(-8000, -8000, 16000, 16000))
	var q: Array = luoghi["quote_fondale"]
	RenderingServer.global_shader_parameter_set(&"fondale_quote", Vector2(q[0], q[1]))


## hangar e torre veri del gioco, alle misure vere, sul lato interno della pista
func _base() -> void:
	var p: Dictionary = luoghi["pista"]
	var centro := Vector3(p["centro"][0], p["centro"][1], p["centro"][2])
	var avanti := Vector3(p["direzione"][0], 0.0, p["direzione"][1])
	var monte := Vector3(p["verso_monte"][0], 0.0, p["verso_monte"][1])
	for t: float in [40.0, 100.0, 160.0]:
		# hangar di 34 m di fronte, con la porta verso la pista
		_posa("res://modelli/hangar.glb", 34.0, false, centro + avanti * t + monte * 138.0, -monte)
	_posa("res://modelli/torre.glb", 18.0, true, centro - avanti * 30.0 + monte * 122.0, -monte)


func _posa(via: String, misura: float, in_alto: bool, dove: Vector3, verso: Vector3) -> void:
	var n: Node3D = (load(via) as PackedScene).instantiate() as Node3D
	_spigoli(n)
	var perno := Node3D.new()
	add_child(perno)
	perno.add_child(n)
	var tutto := AABB()
	var primo: bool = true
	for f: Node in n.find_children("*", "MeshInstance3D", true, false):
		var mi := f as MeshInstance3D
		var t := Transform3D.IDENTITY
		var su: Node3D = mi
		while su != n:
			t = su.transform * t
			su = su.get_parent() as Node3D
		var a: AABB = t * mi.get_aabb()
		tutto = a if primo else tutto.merge(a)
		primo = false
	var k: float = misura / (tutto.size.y if in_alto else maxf(tutto.size.x, tutto.size.z))
	n.scale = Vector3.ONE * k
	n.position = Vector3(-tutto.get_center().x, -tutto.position.y, -tutto.get_center().z) * k
	perno.position = dove
	# i file guardano verso +Z
	perno.rotation.y = atan2(verso.x, verso.z)


## i due edifici arrivano senza normali: si calcolano a facce piatte (come nel gioco), con le tangenti
func _spigoli(radice: Node3D) -> void:
	for f: Node in radice.find_children("*", "MeshInstance3D", true, false):
		var mi := f as MeshInstance3D
		var st := SurfaceTool.new()
		st.create_from(mi.mesh, 0)
		st.deindex()
		st.generate_normals()
		st.generate_tangents()
		var nuova: ArrayMesh = st.commit()
		# vernice verde oliva dei campi del 1942 (nel file sono grigio-azzurri)
		var mat: BaseMaterial3D = (mi.mesh.surface_get_material(0) as BaseMaterial3D).duplicate() as BaseMaterial3D
		mat.albedo_color = Color(1.0, 0.93, 0.7)
		nuova.surface_set_material(0, mat)
		mi.mesh = nuova


func _acqua_finta() -> void:
	var m := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = Vector2(60000, 60000)
	piano.subdivide_width = 120
	piano.subdivide_depth = 120
	m.mesh = piano
	var mat := ShaderMaterial.new()
	mat.shader = load("res://isole/acqua_finta.gdshader")
	m.material_override = mat
	add_child(m)
