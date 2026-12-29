extends Node3D
## Il carrello di ogni aereo, in studio: giù di fronte, di lato (con la riga del suolo), da sotto e di tre quarti; su di lato e da sotto.
## Con --numeri (anche senza schermo) niente fogli; con --vicino un primo piano del carrello su. Un foglio per tipo, e a video dove stanno le ruote (assi del suolo: x a destra, y in su, z indietro).
##   SCENA=res://prove/modelli/foto_carrello.tscn strumenti/mondo/scatta.sh --res 640x440 --foto=CARTELLA [--tipi=a6m,p38]

var _numeri: bool = false
var _vicino: bool = false
var _profilo: String = "high"           ## --profilo=web: le texture e il disegno del browser
var _camera: Camera3D
var _suolo: MeshInstance3D


func _ready() -> void:
	var opzioni: Dictionary[String, String] = {}
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_numeri = opzioni.has("numeri") or opzioni.has("vicino")
	_vicino = opzioni.has("vicino")             ## solo <tipo>-su.png
	_profilo = opzioni.get("profilo", _profilo)
	Mondo.scorre = false
	Risoluzione.viva = false
	var amb: Environment = Environment.new()
	amb.background_mode = Environment.BG_COLOR
	amb.background_color = Color(0.55, 0.65, 0.75)
	amb.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	amb.ambient_light_color = Color(0.75, 0.75, 0.78)
	_camera = Camera3D.new()
	_camera.environment = amb
	add_child(_camera)
	for giro: Vector3 in [Vector3(-50, -35, 0), Vector3(40, 140, 0)]:
		var sole: DirectionalLight3D = DirectionalLight3D.new()
		sole.rotation_degrees = giro
		sole.light_energy = 0.9
		add_child(sole)
	_suolo = MeshInstance3D.new()
	var lastra: BoxMesh = BoxMesh.new()
	lastra.size = Vector3(60.0, 0.02, 60.0)
	var nero: StandardMaterial3D = StandardMaterial3D.new()
	nero.albedo_color = Color(0.8, 0.1, 0.1)
	nero.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lastra.material = nero
	_suolo.mesh = lastra
	add_child(_suolo)
	var tipi: PackedStringArray = opzioni.get("tipi", "").split(",", false)
	if tipi.is_empty():
		tipi = DirAccess.get_directories_at("res://mezzi/aerei/")
	for t: String in tipi:
		await _tipo(t, opzioni.get("foto", "user://"))
	get_tree().quit()


func _tipo(t: String, cartella: String) -> void:
	var a: Aereo = Aereo.new()
	a.tipo = StringName(t)
	a.giri = 0.0
	a.secondi_carrello = SchedeVolo.scheda(a.tipo).carrello_s
	a.comandi.carrello = true
	a.metti(Vector3.ZERO, Vector3.FORWARD, 0.0)
	Mondo.metti_origine(Vector3.ZERO)
	var v: VistaAereo = VistaAereo.new()
	add_child(v)
	v.prepara(a, load("res://profili/%s.tres" % _profilo) as ProfiloGrafico)
	v.disegna(1.0, 0.03)
	# la retta su cui poggia, come prova_aerei.prova_ruote_a_terra (qui anche per chi ha le ruote fisse dentro il Corpo)
	var profilo: PackedVector2Array = PackedVector2Array()
	for n: Node in v.find_children("*", "MeshInstance3D", true, false):
		var genere: String = String(n.name).get_slice("_", 0)
		if genere == "Corpo" or genere == "Carrello":
			for p: Vector3 in _punti(v, n as MeshInstance3D):
				profilo.append(Vector2(p.z, p.y))
	var giu: Vector2 = _appoggio(profilo)      # x = muso su (rad), y = quanto sotto lo zero
	var suoi: Array = Rullaggio.TERRA.get(a.tipo, Rullaggio.TERRA_ALTRI)
	print("== %s · misurato: ruote %.2f m, muso %.3f rad · Rullaggio %.2f %.3f%s" % [t, giu.y + 0.05, giu.x, suoi[0], suoi[1], "" if Rullaggio.TERRA.has(a.tipo) else " (ALTRI)"])
	a.assetto = Quaternion.from_euler(Vector3(giu.x, 0.0, 0.0))
	v.stacca()
	v.disegna(1.0, 0.0)
	var corpo: PackedVector3Array = PackedVector3Array()
	for n: Node in v.find_children("Corpo", "MeshInstance3D", true, false):
		corpo = _punti(v, n as MeshInstance3D)
	for n: Node in v.find_children("*", "MeshInstance3D", true, false):
		var nome: String = n.name
		if nome.begins_with("Carrello") or nome.begins_with("Portello"):
			var punti: PackedVector3Array = _punti(v, n as MeshInstance3D)
			var zona: AABB = AABB(punti[0], Vector3.ZERO)
			var basso: Vector3 = punti[0]
			var stacco: float = INF
			for p: Vector3 in punti:
				zona = zona.expand(p)
				if p.y < basso.y:
					basso = p
			for i: int in range(0, punti.size(), maxi(1, punti.size() / 300)):
				for q: Vector3 in corpo:
					stacco = minf(stacco, punti[i].distance_squared_to(q))
			print("   %s: basso x %.2f z %.2f, %.2f m dal suolo · largo %.2f alto %.2f lungo %.2f · dal corpo %.2f m" % [nome, basso.x, basso.z, basso.y + giu.y, zona.size.x, zona.size.y, zona.size.z, sqrt(stacco)])
	var scatola: AABB = v.scheda.scatola if "scatola" in v.scheda else AABB()
	var apertura: float = v.misure().x
	var lunga: float = v.misure().z
	var mezzo_z: float = v.centro().z
	_suolo.position = Vector3(0.0, -giu.y - 0.01, 0.0)
	var largo: float = apertura * 0.75
	var foglio: Image = Image.create_empty(1920, 880, false, Image.FORMAT_RGB8)
	var alto: float = -giu.y * 0.35
	await _scatto(foglio, 0, Vector3(0, alto, -60), Vector3(0, alto, 0), Vector3.UP, largo, true)
	await _scatto(foglio, 1, Vector3(-60, alto, mezzo_z), Vector3(0, alto, mezzo_z), Vector3.UP, maxf(lunga * 1.15, 8.0), true)
	await _scatto(foglio, 2, Vector3(0, -60, mezzo_z), Vector3(0, 0, mezzo_z), Vector3.FORWARD, maxf(lunga * 1.6, largo), false)
	await _scatto(foglio, 3, Vector3(-lunga * 0.75, -giu.y + 0.9, -lunga * 0.75), Vector3(0, -giu.y * 0.6, mezzo_z * 0.3), Vector3.UP, 0.0, true)
	a.comandi.carrello = false
	for i: int in int(a.secondi_carrello * 10.0) + 10:
		v.disegna(1.0, 0.1)
	a.assetto = Quaternion.IDENTITY
	v.stacca()
	v.disegna(1.0, 0.0)
	_sporgenze(v)
	if _vicino:                                  # un foglio solo, grande: carrello su, visto da sotto di sbieco
		_suolo.visible = false
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.fov = 40.0
		_camera.look_at_from_position(Vector3(-5.0, -6.0, -6.0), Vector3(0.0, -0.4, 0.3), Vector3.UP)
		for i: int in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(cartella.path_join("%s-su.png" % t))
		v.queue_free()
		return
	await _scatto(foglio, 4, Vector3(-60, 0, mezzo_z), Vector3(0, 0, mezzo_z), Vector3.UP, maxf(lunga * 1.15, 8.0), false)
	await _scatto(foglio, 5, Vector3(0, -60, mezzo_z), Vector3(0, 0, mezzo_z), Vector3.FORWARD, maxf(lunga * 1.6, largo), false)
	if not _numeri:
		foglio.save_png(cartella.path_join("%s.png" % t))
	v.queue_free()
	await get_tree().process_frame


## a carrello su: quanto ogni gamba resta sotto la pelle che ha sopra (si tira un filo in giù e uno in su da ogni punto)
func _sporgenze(v: VistaAereo) -> void:
	var facce: PackedVector3Array = PackedVector3Array()
	for n: Node in v.find_children("Corpo", "MeshInstance3D", true, false) + v.find_children("Portello_*", "MeshInstance3D", true, false):
		var dove: Transform3D = (n as MeshInstance3D).global_transform
		facce.append_array(dove * (n as MeshInstance3D).mesh.get_faces())
	var pelle: TriangleMesh = TriangleMesh.new()
	pelle.create_from_faces(facce)
	for n: Node in v.find_children("Carrello_*", "MeshInstance3D", true, false):
		var peggio: float = 0.0
		var fuori: int = 0
		var punti: PackedVector3Array = _punti(v, n as MeshInstance3D)
		for p: Vector3 in punti:
			if not pelle.intersect_segment(p + Vector3.DOWN * 0.005, p + Vector3.DOWN * 8.0).is_empty():
				continue
			var su: Dictionary = pelle.intersect_segment(p + Vector3.UP * 0.005, p + Vector3.UP * 1.5)
			var d: float = (su["position"] as Vector3).y - p.y if not su.is_empty() else INF
			if d > 0.05:
				fuori += 1
				if d != INF:
					peggio = maxf(peggio, d)
		print("   su, %s: %d%% dei punti sotto la pelle di oltre 5 cm, al più %.2f m" % [n.name, 100 * fuori / punti.size(), peggio])


## `ampio` > 0: ortografica, larga tanti metri
func _scatto(foglio: Image, quale: int, da: Vector3, verso: Vector3, su: Vector3, ampio: float, col_suolo: bool) -> void:
	_suolo.visible = col_suolo
	if ampio > 0.0:
		_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		_camera.keep_aspect = Camera3D.KEEP_WIDTH
		_camera.size = ampio
	else:
		_camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		_camera.keep_aspect = Camera3D.KEEP_HEIGHT
		_camera.fov = 40.0
	_camera.look_at_from_position(da, verso, su)
	if _numeri:
		return
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(640, 440)
	foglio.blit_rect(img, Rect2i(0, 0, 640, 440), Vector2i(quale % 3 * 640, quale / 3 * 440))


func _punti(v: Node3D, n: MeshInstance3D) -> PackedVector3Array:
	var dove: Transform3D = v.global_transform.affine_inverse() * n.global_transform
	var fuori: PackedVector3Array = PackedVector3Array()
	for s: int in n.mesh.get_surface_count():
		fuori.append_array(dove * (n.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX] as PackedVector3Array))
	if v.global_transform.basis != Basis.IDENTITY:
		fuori = v.global_transform * fuori
	return fuori


func _appoggio(profilo: PackedVector2Array) -> Vector2:
	var giro: PackedVector2Array = Geometry2D.convex_hull(profilo)
	for i: int in giro.size() - 1:
		var a: Vector2 = giro[i] if giro[i].x < giro[i + 1].x else giro[i + 1]
		var b: Vector2 = giro[i + 1] if giro[i].x < giro[i + 1].x else giro[i]
		var y: float = a.y if is_equal_approx(a.x, b.x) else lerpf(a.y, b.y, -a.x / (b.x - a.x))
		if a.x > 0.0 or b.x < 0.0 or y > 0.0:
			continue
		var assetto: float = atan2(b.y - a.y, b.x - a.x)
		return Vector2(assetto, -y * cos(assetto))
	return Vector2.ZERO
