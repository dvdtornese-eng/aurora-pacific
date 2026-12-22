extends SceneTree
## Fotografa le piante vere (modelli/piante.glb) di lato e dall'alto e scrive le fotografie di SOGGETTI: sono gli alberi che si
## vedono da lontano, due triangoli al posto di centinaia. Da rifare se cambiano il modello, casuarina.gdshaderinc o le tinte in
## piante.gd e vegetazione_alta.gd. Senza nomi le rifà tutte:
##   xvfb-run -a godot --path . --rendering-method mobile --script res://isole/cuoci/foto_albero.gd [-- palma albero]

const LATO: int = 256              ## punti di ognuna delle due foto
const FINEZZA: int = 4             ## si scatta più grande e si rimpicciolisce
const METRI: float = 12.8          ## come FOTO_LATO in casuarina.gdshaderinc
const USCITA: String = "res://isole/texture/%s.png"
## soggetto: maglia, tinta, quanto conta la tinta, nome della foto, da quanti gradi sopra l'orizzonte si prende quella di lato (chi vola
## guarda le palme dall'alto: presa in piano si vedrebbero solo le foglie da sotto). Palma e latifoglia tengono i colori del modello: la tinta la mette
## lo shader (sugli atolli e in montagna è diversa)
const SOGGETTI: Dictionary[String, Array] = {"casuarina": ["albero", null, 0.0, "casuarina_lontana", 0.0],
	"palma": ["palma", Color.WHITE, 0.0, "palma_lontana", 22.0], "albero": ["albero", Color.WHITE, 0.0, "albero_lontano", 22.0]}


func _initialize() -> void:
	_tutti.call_deferred()


func _tutti() -> void:
	var voluti: PackedStringArray = OS.get_cmdline_user_args()
	for nome: String in SOGGETTI:
		if voluti.is_empty() or voluti.has(nome):
			await _scatta(nome, SOGGETTI[nome])
	quit()


func _scatta(nome: String, soggetto: Array) -> void:
	var vista := SubViewport.new()
	vista.size = Vector2i.ONE * LATO * FINEZZA
	vista.transparent_bg = true
	vista.own_world_3d = true
	vista.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vista)
	var modello: Node = (load("res://isole/modelli/piante.glb") as PackedScene).instantiate()
	var albero := modello.find_child(String(soggetto[0]), true, false) as MeshInstance3D
	var aspetto: Array = PianteIsole.ASPETTO[PianteIsole.CASUARINA] if soggetto[1] == null else soggetto.slice(1)
	var m := ShaderMaterial.new()
	m.shader = load("res://isole/cuoci/foto_albero.gdshader")
	m.set_shader_parameter(&"foto", (albero.mesh.surface_get_material(0) as BaseMaterial3D).albedo_texture)
	m.set_shader_parameter(&"tinta", aspetto[0])
	m.set_shader_parameter(&"quanto_tinta", aspetto[1])
	m.set_shader_parameter(&"centro", 0.0 if nome == "palma" else 5.5)
	m.set_shader_parameter(&"casuarina", nome == "casuarina")
	var in_posa := MeshInstance3D.new()
	in_posa.mesh = albero.mesh
	in_posa.material_override = m
	vista.add_child(in_posa)
	modello.free()
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = METRI
	vista.add_child(camera)
	var tutto := Image.create(LATO * 2, LATO, false, Image.FORMAT_RGBA8)
	var mezzo := Vector3(0.0, METRI * 0.5, 0.0)
	for i: int in 2:
		if i == 0:
			# il piede del tronco sta sempre in fondo alla foto
			var giro := Basis(Vector3.RIGHT, -deg_to_rad(float(soggetto[4])))
			camera.look_at_from_position(giro * (mezzo + Vector3(0.0, 0.0, 30.0)), giro * mezzo, Vector3.UP)
		else:
			camera.look_at_from_position(mezzo + Vector3(0.0, 30.0, 0.0), mezzo, Vector3.FORWARD)
		for k: int in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		tutto.blit_rect(_piccola(vista.get_texture().get_image()), Rect2i(0, 0, LATO, LATO), Vector2i(i * LATO, 0))
	vista.queue_free()
	var via: String = USCITA % soggetto[3]
	tutto.save_png(ProjectSettings.globalize_path(via))
	print("SCRITTA ", via)


## rimpicciolisce pesando con la trasparenza e allarga il colore dentro il vuoto, così i bordi non prendono un alone nero
func _piccola(foto: Image) -> Image:
	foto.convert(Image.FORMAT_RGBA8)
	var o := Image.create(LATO, LATO, false, Image.FORMAT_RGBA8)
	var media := Vector3.ZERO
	var peso: float = 0.0
	var vuoti: Array[Vector2i] = []
	for y: int in LATO:
		for x: int in LATO:
			var c := Vector3.ZERO
			var a: float = 0.0
			for j: int in FINEZZA:
				for i: int in FINEZZA:
					var p: Color = foto.get_pixel(x * FINEZZA + i, y * FINEZZA + j)
					c += Vector3(p.r, p.g, p.b) * p.a
					a += p.a
			media += c
			peso += a
			# tre punti di bordo vuoti ai lati: le due foto si toccano e la trama si ripete
			if x < 3 or x >= LATO - 3:
				a = 0.0
			if a > 0.0:
				c /= a
				o.set_pixel(x, y, Color(c.x, c.y, c.z, a / (FINEZZA * FINEZZA)))
			else:
				vuoti.append(Vector2i(x, y))
	media /= maxf(peso, 1.0)
	for v: Vector2i in vuoti:
		o.set_pixelv(v, Color(media.x, media.y, media.z, 0.0))
	return o
