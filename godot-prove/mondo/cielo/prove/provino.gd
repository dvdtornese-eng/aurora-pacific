extends Node3D
## Provino del cielo: monta cielo, un mare di comodo, un aereo, una nave e dei cubi a varie distanze (per vedere che
## la foschia dei materiali standard combaci con quella degli shader). --modo=ore | toni | uno (--ora= --livello=).

const ORE: Array[float] = [5.4, 6.3, 8.5, 12.0, 15.5, 17.9, 18.7, 21.0]
const TONI: Array[Environment.ToneMapper] = [Environment.TONE_MAPPER_AGX, Environment.TONE_MAPPER_ACES, Environment.TONE_MAPPER_FILMIC]

var _o: Dictionary[String, String] = {}
var _cielo: Cielo
var _camera := Camera3D.new()
var _scena := Node3D.new()


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_camera.near = 0.5
	_camera.far = 60000.0
	_camera.fov = 58.0
	add_child(_camera)
	add_child(_scena)
	_cielo = (load("res://cielo/cielo.tscn") as PackedScene).instantiate() as Cielo
	add_child(_cielo)
	var p := load("res://profili/%s.tres" % _o.get("profilo", "high")) as ProfiloGrafico
	_cielo.imposta_camera(_camera)
	_cielo.imposta_profilo(p)
	get_viewport().msaa_3d = Viewport.MSAA_2X
	_monta()
	Mondo.scorre = false
	Mondo.tempo = float(_o.get("tempo", "30"))
	var modo: String = _o.get("modo", "ore")
	if modo == "ore":
		var foto: Array[Image] = []
		for ora: float in ORE:
			foto.append(await _scatto(ora, float(_o.get("livello", "0.2"))))
		_componi(foto, 2)
	elif modo == "toni":
		var foto: Array[Image] = []
		for ora: float in [12.0, 17.9, 6.3]:
			for t: Environment.ToneMapper in TONI:
				_cielo.toni_modo = t
				foto.append(await _scatto(ora, 0.2))
		_componi(foto, 3)
	else:
		_componi([await _scatto(float(_o.get("ora", "11")), float(_o.get("livello", "0")))], 1)
	get_tree().quit()


func _scatto(ora: float, livello: float) -> Image:
	Mondo.imposta(ora, livello)
	# la camera guarda un po' di lato rispetto al sole (di notte alla luna)
	var s: Vector3 = Cielo.LUNA_DIR if Mondo.buio() > 0.6 else Cielo.sole_vero()
	var az: float = atan2(s.x, -s.z) + deg_to_rad(float(_o.get("lato", "20")))
	_camera.position = Vector3(0, float(_o.get("quota", "22")), 0)
	_camera.rotation = Vector3(deg_to_rad(float(_o.get("alzo", "9"))), -az, 0)
	_scena.rotation = Vector3(0, -az, 0)
	for i: int in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _componi(foto: Array, colonne: int) -> void:
	var w: int = foto[0].get_width()
	var h: int = foto[0].get_height()
	var tutto := Image.create(w * colonne + 2 * (colonne - 1), h * ceili(foto.size() / float(colonne)) + 2 * (ceili(foto.size() / float(colonne)) - 1), false, foto[0].get_format())
	for i: int in foto.size():
		tutto.blit_rect(foto[i], Rect2i(0, 0, w, h), Vector2i((i % colonne) * (w + 2), (i / colonne) * (h + 2)))
	tutto.save_png(_o.get("foto", "/tmp/cielo/provino.png"))
	print("FOTO ", _o.get("foto", "/tmp/cielo/provino.png"))


func _monta() -> void:
	var mare := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = Vector2(80000, 80000)
	mare.mesh = piano
	var m := ShaderMaterial.new()
	m.shader = load("res://cielo/prove/mare_provino.gdshader")
	mare.material_override = m
	add_child(mare)
	_modello("res://modelli/f4u.glb", Vector3(-9, 24, -30), Vector3(4, 140, -10), 0.0)
	_modello("res://modelli/fletcher.glb", Vector3(130, -1, -560), Vector3(0, 60, 0), 114.7)
	# cubi scuri (materiale standard) da 1,5 a 12 km
	var scuro := StandardMaterial3D.new()
	scuro.albedo_color = Color(0.18, 0.22, 0.18)
	for i: int in 4:
		var cubo := MeshInstance3D.new()
		var b := BoxMesh.new()
		var d: float = [1500.0, 3500.0, 7000.0, 12000.0][i]
		b.size = Vector3(d * 0.05, d * 0.035, d * 0.05)
		cubo.mesh = b
		cubo.material_override = scuro
		cubo.position = Vector3(-d * (0.52 - 0.09 * i), d * 0.015, -d)
		_scena.add_child(cubo)


func _modello(via: String, pos: Vector3, rot: Vector3, lungo: float) -> void:
	if not ResourceLoader.exists(via):
		return
	var perno := Node3D.new()
	perno.position = pos
	perno.rotation_degrees = rot
	var n := (load(via) as PackedScene).instantiate() as Node3D
	perno.add_child(n)
	if lungo > 0.0:
		var s := AABB()
		var primo: bool = true
		for f: Node in n.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (f as MeshInstance3D).get_aabb()
			s = a if primo else s.merge(a)
			primo = false
		n.scale = Vector3.ONE * (lungo / maxf(s.size.x, s.size.z))
	_scena.add_child(perno)
