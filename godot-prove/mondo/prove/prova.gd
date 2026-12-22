extends Node3D
## La scena di prova: monta i componenti che ci sono (cielo, nuvole, mare, isole, effetti), mette la camera nelle
## inquadrature di prove/inquadrature.json, salva le foto e, se richiesto, misura il fotogramma. Si usa da riga di
## comando con strumenti/scatta.sh. Opzioni (dopo `--`):
##   --inquadrature=a,b   quali (vuoto = tutte)      --profilo=ultra|high|medium|low|mobile
##   --solo=oceano,cielo  solo questi componenti     --foto=CARTELLA   salva NOME-PROFILO.png
##   --misura=SECONDI     misura ogni inquadratura   --rapporto=FILE   scrive le misure in JSON
##   --attesa=N           fotogrammi prima della foto (predefinito 6)
##   --striscia=t1,t2,…   più foto della stessa inquadratura a questi secondi dopo il via degli effetti
##   --filmato            il filmato di prove/filmato.gd (con strumenti/scatta.sh --uscita FILE.avi)
##   --pilota             volo libero col mouse e WASD per guardare a mano (senza foto)

const COMPONENTI: Array[StringName] = [&"cielo", &"isole", &"oceano", &"nuvole", &"effetti"]
## modelli già esistenti del gioco, solo per dare la scala (misure e pescaggio da grafica/flotta.js): `prua` dice dove guarda il file
const MODELLI: Dictionary[String, Dictionary] = {
	"f4u": {"via": "res://modelli/f4u.glb", "prua": Vector3.FORWARD},
	"zero": {"via": "res://modelli/zero.glb", "prua": Vector3.LEFT, "misura": 12.0},
	"fletcher": {"via": "res://modelli/fletcher.glb", "prua": Vector3.LEFT, "misura": 114.7, "pescaggio": 4.0},
	"portaerei": {"via": "res://modelli/portaerei.glb", "prua": Vector3.LEFT, "misura": 249.0, "pescaggio": 11.2},
}

var _opzioni: Dictionary[String, String] = {}
var _componenti: Dictionary[StringName, Node] = {}
var _oggetti: Array[Node3D] = []
var _profilo: ProfiloGrafico
var _rapporto: Array[Dictionary] = []

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_profilo = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	_monta()
	if _opzioni.has("pilota"):
		$Camera.set_script(load("res://prove/camera_libera.gd"))
		Mondo.imposta(float(_opzioni.get("ora", "10")), float(_opzioni.get("livello", "0")))
		return
	if _opzioni.has("filmato"):
		var f := Filmato.new()
		add_child(f)
		await f.gira(self, _camera)
	else:
		await _giro()
	get_tree().quit()


func _monta() -> void:
	var solo: PackedStringArray = _opzioni.get("solo", "").split(",", false)
	for nome: StringName in COMPONENTI:
		var via: String = "res://%s/%s.tscn" % [nome, nome]
		if (not solo.is_empty() and not solo.has(String(nome))) or not ResourceLoader.exists(via):
			continue
		var n: Node = (load(via) as PackedScene).instantiate()
		add_child(n)
		_componenti[nome] = n
	# senza il componente «cielo» serve comunque una luce, o le foto degli altri sono nere
	if not _componenti.has(&"cielo"):
		add_child((load("res://prove/luce_ripiego.tscn") as PackedScene).instantiate())
	_applica_profilo()


func _applica_profilo() -> void:
	var vp: Viewport = get_viewport()
	vp.scaling_3d_scale = _profilo.scala_3d
	vp.msaa_3d = Viewport.MSAA_2X if _profilo.antialias == 2 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if _profilo.antialias == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.use_taa = _profilo.antialias == 3 and RenderingServer.get_current_rendering_method() == "forward_plus"
	for n: Node in _componenti.values():
		if n.has_method(&"imposta_camera"):
			n.call(&"imposta_camera", _camera)
		if n.has_method(&"imposta_profilo"):
			n.call(&"imposta_profilo", _profilo)


func _giro() -> void:
	var tutte: Array = JSON.parse_string(FileAccess.get_file_as_string("res://prove/inquadrature.json"))
	var scelte: PackedStringArray = _opzioni.get("inquadrature", "").split(",", false)
	for q: Dictionary in tutte:
		if scelte.is_empty() or scelte.has(q["nome"]):
			await _inquadratura(q)
	if _opzioni.has("rapporto"):
		var f: FileAccess = FileAccess.open(_opzioni["rapporto"], FileAccess.WRITE)
		f.store_string(JSON.stringify({
			"scheda": RenderingServer.get_video_adapter_name(), "api": RenderingServer.get_video_adapter_api_version(),
			"renderer": RenderingServer.get_current_rendering_method(), "driver": RenderingServer.get_current_rendering_driver_name(),
			"godot": Engine.get_version_info()["string"], "sistema": OS.get_name(), "profilo": _profilo.nome,
			"finestra": [get_window().size.x, get_window().size.y], "scala_3d": get_viewport().scaling_3d_scale,
			"misure": _rapporto,
		}, "  "))


func _inquadratura(q: Dictionary) -> void:
	for o: Node3D in _oggetti:
		o.queue_free()
	_oggetti.clear()
	Mondo.tempo = q.get("tempo", 30.0)
	Mondo.imposta(q.get("ora", 11.0), q.get("livello", 0.0), q.get("foschia", 0.0))
	_camera.fov = q.get("fov", 60.0)
	_camera.look_at_from_position(_v(q["da"]), _v(q["guarda"]), Vector3.UP)
	_camera.rotate_object_local(Vector3.BACK, deg_to_rad(q.get("rollio", 0.0)))
	for o: Dictionary in q.get("oggetti", []):
		_posa_oggetto(o)
	for i: int in int(_opzioni.get("attesa", "6")):
		await get_tree().process_frame
	if _componenti.has(&"effetti"):
		for e: Dictionary in q.get("effetti", []):
			_componenti[&"effetti"].call(&"lancia", StringName(e["tipo"]), _v(e["pos"]), _v(e.get("verso", [0, 1, 0])), float(e.get("scala", 1.0)))
	if _opzioni.has("striscia"):
		var passato: float = 0.0
		for s: String in _opzioni["striscia"].split(",", false):
			while passato < float(s):
				await get_tree().process_frame
				passato += get_process_delta_time()
			await _foto("%s-%s-%05.2fs" % [q["nome"], _profilo.nome, float(s)])
	else:
		var attesa: float = q.get("dopo", 0.0)
		while attesa > 0.0:
			await get_tree().process_frame
			attesa -= get_process_delta_time()
		await _foto("%s-%s" % [q["nome"], _profilo.nome])
	if _opzioni.has("misura"):
		await _misura(q["nome"])


func _posa_oggetto(o: Dictionary) -> void:
	if not MODELLI.has(o["modello"]):
		return
	var m: Dictionary = MODELLI[o["modello"]]
	if not ResourceLoader.exists(m["via"]):
		return
	# il perno guarda verso -Z (come tutto in Godot), con la chiglia alla quota giusta
	var perno := Node3D.new()
	add_child(perno)
	var n: Node3D = (load(m["via"]) as PackedScene).instantiate() as Node3D
	perno.add_child(n)
	if m["prua"] == Vector3.LEFT:
		n.rotation_degrees.y = -90.0
	if m.has("misura"):
		var s: AABB = _scatola(n)
		var k: float = float(m["misura"]) / maxf(s.size.x, s.size.z)
		n.scale = Vector3.ONE * k
		if m.has("pescaggio"):
			n.position.y = -s.position.y * k - float(m["pescaggio"])
	perno.global_position = _v(o["pos"])
	perno.rotation_degrees = _v(o.get("rot", [0, 0, 0]))
	_oggetti.append(perno)
	# le navi galleggiano e lasciano la scia, se il mare c'è
	if o.get("galleggia", false) and _componenti.has(&"oceano"):
		_componenti[&"oceano"].call(&"aggiungi_scafo", perno, float(o.get("lungo", 114.0)), float(o.get("largo", 12.0)), float(o.get("nodi", 25.0)))


func _scatola(radice: Node3D) -> AABB:
	var tutto := AABB()
	var primo: bool = true
	for f: Node in radice.find_children("*", "MeshInstance3D", true, false):
		var m := f as MeshInstance3D
		var t: Transform3D = Transform3D.IDENTITY
		var p: Node3D = m
		while p != radice:
			t = p.transform * t
			p = p.get_parent() as Node3D
		var a: AABB = t * m.get_aabb()
		tutto = a if primo else tutto.merge(a)
		primo = false
	return tutto


func _foto(nome: String) -> void:
	if not _opzioni.has("foto"):
		return
	await RenderingServer.frame_post_draw
	var via: String = _opzioni["foto"].path_join(nome + ".png")
	get_viewport().get_texture().get_image().save_png(via)
	print("FOTO ", via)


func _misura(nome: String) -> void:
	var rid: RID = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var durata: float = float(_opzioni["misura"])
	var gpu: PackedFloat64Array = []
	var cpu: PackedFloat64Array = []
	var giro: PackedFloat64Array = []
	for i: int in 20:
		await get_tree().process_frame
	var inizio: int = Time.get_ticks_usec()
	var prima: int = inizio
	while Time.get_ticks_usec() - inizio < int(durata * 1e6):
		await get_tree().process_frame
		var ora_us: int = Time.get_ticks_usec()
		giro.append((ora_us - prima) / 1000.0)
		prima = ora_us
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(rid))
		cpu.append(RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu())
	_rapporto.append({
		"inquadratura": nome, "fotogrammi": giro.size(),
		"ms_mediano": _perc(giro, 0.5), "ms_p95": _perc(giro, 0.95), "ms_p99": _perc(giro, 0.99),
		"gpu_ms_mediano": _perc(gpu, 0.5), "gpu_ms_p95": _perc(gpu, 0.95), "cpu_ms_mediano": _perc(cpu, 0.5),
		"chiamate": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		"triangoli": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		"memoria_video_mb": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1048576.0,
		"memoria_texture_mb": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0,
	})
	print("MISURA ", JSON.stringify(_rapporto[-1]))


func _perc(v: PackedFloat64Array, p: float) -> float:
	if v.is_empty():
		return 0.0
	var o: PackedFloat64Array = v.duplicate()
	o.sort()
	return snappedf(o[mini(o.size() - 1, int(p * o.size()))], 0.001)


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
