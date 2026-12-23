extends Node
## Ogni aereo di fianco con le scritte dell'officina, per guardare dove cadono:
##   godot --path godot res://prove/interfaccia/foto_scritte.tscn -- [--aerei=f4f,a6m] [--cartella=/tmp/foto-scritte] [--destra] [--ora=12]
## Senza --ora è la luce dell'hangar; con --ora c'è il cielo del mondo a quell'ora, come in volo nel browser.

var _cartella: String = "/tmp/foto-scritte"
var _destra: bool = false
var _ora: float = -1.0


func _ready() -> void:
	var aerei: PackedStringArray = DirAccess.get_directories_at("res://mezzi/aerei")
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--aerei="):
			aerei = a.get_slice("=", 1).split(",")
		elif a.begins_with("--cartella="):
			_cartella = a.get_slice("=", 1)
		elif a.begins_with("--ora="):
			_ora = a.get_slice("=", 1).to_float()
		elif a == "--destra":
			_destra = true
	DirAccess.make_dir_recursive_absolute(_cartella)
	Impostazioni.salva_su_disco = false
	var v: SubViewport = SubViewport.new()
	v.size = Vector2i(1200, 420)
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	var cielo: Node = null
	if _ora >= 0.0:
		cielo = (load("res://cielo/cielo.tscn") as PackedScene).instantiate()
		v.add_child(cielo)
		cielo.call(&"imposta_profilo", load("res://profili/web.tres"))
		Mondo.imposta(_ora, 0.0)
		cielo.call(&"aggiorna")
	var ambiente: WorldEnvironment = WorldEnvironment.new()
	ambiente.environment = Environment.new()
	ambiente.environment.background_mode = Environment.BG_COLOR
	ambiente.environment.background_color = Color(0.32, 0.36, 0.4)
	ambiente.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ambiente.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	if cielo == null:
		v.add_child(ambiente)
	else:
		ambiente.free()
	var sole: DirectionalLight3D = DirectionalLight3D.new()
	sole.rotation = Vector3(-0.6, -1.2 if _destra else 1.2, 0.0)
	if cielo == null:
		v.add_child(sole)
	else:
		sole.free()
	var camera: Camera3D = Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(camera)
	for id: String in aerei:
		var s: SchedaMezzo = CatalogoHangar.scheda(StringName(id))
		var modello: Node3D = (load(s.scena) as PackedScene).instantiate() as Node3D
		Vestito.metti(modello, s, Impostazioni.profilo_grafico(), "", _ora < 0.0)
		v.add_child(modello)
		var giap: bool = ScritturaModi.parte_di(StringName(id)) == "giappone"
		ScritteAereo.metti(modello, s, {"pilota": "DAVIDE", "nome": "BELLA LINA", "dedica": "PER MAMMA", "numero": "27", "emblema": "squalo",
			"fascia": "gialla", "bandierine": 13}, Mezzo.GIAPPONE if giap else Mezzo.USA, _ora < 0.0)
		var lungo: float = s.grezza["misure"][2]
		var centro: Vector3 = Vector3(0.0, 0.4, (s.grezza["punti"].get("coda", [[0, 0, lungo * 0.6]])[0][2] + s.grezza["punti"].get("muso", [[0, 0, -2.0]])[0][2]) * 0.5)
		camera.size = maxf(lungo * 0.44, 4.2)   # tutto il muso dentro
		camera.position = centro + Vector3(40.0 if _destra else -40.0, 0.0, 0.0)
		camera.look_at_from_position(camera.position, centro)
		for i: int in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		v.get_texture().get_image().save_png("%s/%s.png" % [_cartella, id])
		if modello.has_node("Scritte"):
			(modello.get_node("Scritte") as SubViewport).get_texture().get_image().save_png("%s/%s-tela.png" % [_cartella, id])
		modello.queue_free()
		await get_tree().process_frame
	get_tree().quit()
