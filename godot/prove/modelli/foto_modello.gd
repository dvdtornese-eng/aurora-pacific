extends Node3D
## Banco fotografico dei modelli: un mezzo vestito come nel gioco (Vestito, profilo, cielo vero), fotografato da più parti.
##   --mezzo=aereo/a6m   --foto=CARTELLA   --profilo=high|mobile   --livrea=…   --carrello=0..1   --appeso=siluro_91   --lontano   --rovina   --ora=11
##   --viste=nome:azimut:alzata:distanza[:x:y:z];…   azimut 0 = da davanti, 90 = da destra; distanza in lunghezze del mezzo
## Si usa con strumenti/modelli/fotografa.sh

const VISTE: String = "trq:35:15:1.25;fianco:90:4:1.15;sopra:20:70:1.2;sotto:40:-35:1.2;coda:150:14:1.25"

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	var o: Dictionary[String, String] = {}
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		o[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var profilo: ProfiloGrafico = load("res://profili/%s.tres" % o.get("profilo", "high")) as ProfiloGrafico
	ScenaVolo.applica_profilo(get_viewport(), profilo)
	Mondo.scorre = false
	Mondo.metti_origine(Vector3(0.0, 600.0, 0.0))
	Mondo.tempo = 30.0
	var pezzi: PackedStringArray = o["mezzo"].split("/")
	var nave: bool = pezzi[0] == "nave"
	for via: String in ["res://cielo/cielo.tscn"] + (["res://oceano/oceano.tscn"] if nave else []):
		var n: Node = (load(via) as PackedScene).instantiate()
		add_child(n)
		if n.has_method(&"imposta_profilo"):
			n.call(&"imposta_profilo", profilo)
		if n.has_method(&"imposta_camera"):
			n.call(&"imposta_camera", _camera)
	Mondo.imposta(float(o.get("ora", "10.5")), 0.0, 0.0)
	var scheda: SchedaMezzo = SchedaMezzo.di(StringName(pezzi[1]), StringName(pezzi[0]))
	var modello: Node3D = (load(scheda.scena) as PackedScene).instantiate() as Node3D
	Vestito.metti(modello, scheda, profilo, o.get("livrea", ""))
	add_child(modello)
	if pezzi[0] in ["edificio", "terra"]:
		_a_terra()
	var zero: Vector3 = Mondo.in_scena(Vector3.ZERO) if nave else Vector3.ZERO
	modello.position = zero
	var scelto: String = "Rovina" if o.has("rovina") else "Lontano" if o.has("lontano") else "Vicino"
	for n: Node3D in modello.get_children():
		n.visible = n.name == scelto
		for m: Node in n.find_children("*", "GeometryInstance3D", true, false) + ([n] if n is GeometryInstance3D else []):
			(m as GeometryInstance3D).visibility_range_begin = 0.0
			(m as GeometryInstance3D).visibility_range_end = 0.0
	if o.has("appeso"):
		var portati: Array[StringName] = []
		portati.assign(Ordigno.CARICHI.get(StringName(o["appeso"]), [StringName(o["appeso"])]))
		for sotto: Node3D in VistaOrdigno.sotto(scheda, portati, portati.size(), profilo):
			sotto.position += zero
			add_child(sotto)
	var anima: AnimationPlayer = modello.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if anima != null and anima.has_animation(&"carrello"):
		anima.play(&"carrello")
		anima.seek(anima.current_animation_length * float(o.get("carrello", "0")), true)
		anima.pause()
	for v: String in o.get("viste", VISTE).split(";", false):
		var p: PackedStringArray = v.split(":")
		var az: float = deg_to_rad(float(p[1]))
		var al: float = deg_to_rad(float(p[2]))
		var verso: Vector3 = Vector3(sin(az) * cos(al), sin(al), -cos(az) * cos(al))
		var mira: Vector3 = zero + (Vector3(float(p[4]), float(p[5]), float(p[6])) if p.size() > 6 else scheda.centro)
		_camera.look_at_from_position(mira + verso * float(p[3]) * maxf(scheda.misure.z, scheda.misure.x), mira, Vector3.UP)
		for i: int in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var via: String = o["foto"].path_join("%s-%s%s.png" % [pezzi[1], p[0], o.get("nome", "")])
		get_viewport().get_texture().get_image().save_png(via)
		print("FOTO ", via)
	get_tree().quit()


## un piano di sabbia sotto a ciò che sta a terra: senza, le ombre non cadono su niente e i muri si vedono da sotto
func _a_terra() -> void:
	var suolo: MeshInstance3D = MeshInstance3D.new()
	var piano: PlaneMesh = PlaneMesh.new()
	piano.size = Vector2(2000.0, 2000.0)
	var sabbia: StandardMaterial3D = StandardMaterial3D.new()
	sabbia.albedo_color = Color(0.62, 0.57, 0.46)
	piano.material = sabbia
	suolo.mesh = piano
	add_child(suolo)
