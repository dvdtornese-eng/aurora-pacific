extends Node
## Disegna il fondo della schermata d'attesa: l'Hellcat sul mare di Midway al tramonto, con i pezzi veri del gioco.
## Si rifà solo se cambia il mondo o l'aereo. Uso (finestra vera, renderer mobile):
##   godot --path godot --resolution 1600x900 res://strumenti/interfaccia/fondo_attesa.tscn -- --salva=/percorso/fondo_largo.webp
## Poi il file va in interfaccia/attesa/.

var _quale: Dictionary = {"ora": 17.6, "livello": 0.8, "salva": "user://fondo.webp", "imbardata": 38.0,
	"bancata": -14.0, "distanza": 17.0, "alza": 0.0, "lato": 0.0, "quota": 120.0, "sguardo": 90.0, "fov": 46.0}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var pezzi: PackedStringArray = a.trim_prefix("--").split("=")
		if pezzi.size() == 2 and _quale.has(pezzi[0]):
			_quale[pezzi[0]] = pezzi[1] if pezzi[0] == "salva" else float(pezzi[1])
	var profilo: ProfiloGrafico = load("res://profili/high.tres") as ProfiloGrafico
	Mondo.imposta(_quale["ora"], _quale["livello"], 0.0, NAN)
	Mondo.mare_aperto()
	ScenaVolo.applica_profilo(get_viewport(), profilo)
	var schermo: Vector2 = get_viewport().get_visible_rect().size
	var in_piedi: bool = schermo.x < schermo.y
	var camera: Camera3D = Camera3D.new()
	camera.fov = _quale["fov"]
	camera.keep_aspect = Camera3D.KEEP_WIDTH if in_piedi else Camera3D.KEEP_HEIGHT
	camera.far = 40000.0
	add_child(camera)
	var occhio: Vector3 = Vector3(0.0, _quale["quota"], 0.0)
	var verso: Vector3 = Vector3(0.0, 0.0, -1.0).rotated(Vector3.UP, deg_to_rad(_quale["sguardo"]))
	camera.look_at_from_position(occhio, occhio + verso * 100.0 + Vector3(0.0, -4.0, 0.0))
	camera.make_current()
	for nome: StringName in [&"cielo", &"oceano", &"nuvole"]:
		var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
		add_child(n)
		if n.has_method(&"imposta_profilo"):
			n.call(&"imposta_profilo", profilo)
		if n.has_method(&"imposta_camera"):
			n.call(&"imposta_camera", camera)
	var scheda: SchedaMezzo = SchedaMezzo.di(&"f6f", &"aereo")
	var modello: Node3D = (load(scheda.scena) as PackedScene).instantiate() as Node3D
	Vestito.metti(modello, scheda, profilo, &"usmc-midway-1942")
	var aereo: Node3D = Node3D.new()
	aereo.add_child(modello)
	add_child(aereo)
	# le pale ferme sembrerebbero un motore spento: al loro posto il disco dell'elica, come in volo
	for n: Node in modello.find_children("Elica*", "Node3D", true, false):
		var disco: MeshInstance3D = Vestito.disco(scheda)
		if disco != null:
			n.get_parent().add_child(disco)
			disco.position = (n as Node3D).position
			(n as Node3D).visible = false
			disco.visible = true
			disco.set_instance_shader_parameter(&"forza", 1.0)
	var destra: Vector3 = verso.cross(Vector3.UP)
	aereo.position = occhio + verso * _quale["distanza"] + destra * _quale["lato"] + Vector3(0.0, _quale["alza"] - 1.6, 0.0)
	aereo.basis = Basis(Vector3.UP, deg_to_rad(_quale["sguardo"] + 180.0 + _quale["imbardata"])) * Basis(Vector3.FORWARD, deg_to_rad(_quale["bancata"]))
	for i: int in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var foto: Image = get_viewport().get_texture().get_image()
	var errore: Error = foto.save_webp(_quale["salva"], true, 0.86) if String(_quale["salva"]).ends_with(".webp") else foto.save_png(_quale["salva"])
	print("FONDO ", _quale["salva"], " ", foto.get_size(), " ", error_string(errore))
	get_tree().quit()
