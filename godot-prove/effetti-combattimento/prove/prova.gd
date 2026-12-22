extends Node3D
## La scena di prova degli effetti: sfondo (Palco), camera nelle inquadrature di prove/inquadrature.json, effetti lanciati
## a tempo, foto e misure. Si usa da riga di comando con strumenti/scatta.sh. Opzioni (dopo `--`):
##   --inquadrature=a,b   quali (vuoto = tutte)      --profilo=ultra|high|medium|low|mobile
##   --foto=CARTELLA      salva NOME-PROFILO.png     --striscia=t1,t2,…   più foto, a questi secondi dopo il via
##   --misura=SECONDI     misura ogni inquadratura   --rapporto=FILE      scrive le misure in JSON
##   --ripeti=N           lancia N volte gli effetti dell'inquadratura, sparsi (per le misure col carico)
##   --senza-bagliore     spegne il bagliore: l'effetto deve reggere anche così

const MODELLI: Dictionary[String, Dictionary] = {
	"f4u": {"via": "res://modelli/f4u.glb", "prua": Vector3.FORWARD},
	"zero": {"via": "res://modelli/zero.glb", "prua": Vector3.LEFT, "misura": 12.0},
	"fletcher": {"via": "res://modelli/fletcher.glb", "prua": Vector3.LEFT, "misura": 114.7, "pescaggio": 4.0},
}

var _opzioni: Dictionary[String, String] = {}
var _oggetti: Array[Node3D] = []
var _profilo: ProfiloGrafico
var _rapporto: Array[Dictionary] = []
var _effetti: Node
var _palco: Palco
var _camera: Camera3D
var _coda: Array[Dictionary] = []
var _via: float = 0.0


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_profilo = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	_palco = Palco.new()
	add_child(_palco)
	_camera = Camera3D.new()
	_camera.far = 30000.0
	add_child(_camera)
	_camera.make_current()
	if ResourceLoader.exists("res://effetti/effetti.tscn"):
		_effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate()
		add_child(_effetti)
		_effetti.call(&"imposta_camera", _camera)
		_effetti.call(&"imposta_profilo", _profilo)
	_palco.imposta_profilo(_profilo)
	if _opzioni.has("senza-bagliore"):
		_palco.ambiente.glow_enabled = false
	var vp: Viewport = get_viewport()
	vp.scaling_3d_scale = _profilo.scala_3d
	vp.msaa_3d = Viewport.MSAA_2X if _profilo.antialias == 2 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if _profilo.antialias in [1, 3] else Viewport.SCREEN_SPACE_AA_DISABLED
	await _giro()
	get_tree().quit()


func _process(_delta: float) -> void:
	# gli effetti con un «quando» partono al loro momento
	while not _coda.is_empty() and Mondo.tempo - _via >= float(_coda[0]["quando"]):
		_lancia(_coda.pop_front())


func _lancia(e: Dictionary) -> void:
	_effetti.call(&"lancia", StringName(e["tipo"]), _v(e["pos"]), _v(e.get("verso", [0, 1, 0])), float(e.get("scala", 1.0)))


func _giro() -> void:
	var tutte: Array = JSON.parse_string(FileAccess.get_file_as_string("res://prove/inquadrature.json"))
	var scelte: PackedStringArray = _opzioni.get("inquadrature", "").split(",", false)
	for q: Dictionary in tutte:
		if scelte.is_empty() or scelte.has(q["nome"]):
			await _inquadratura(q)
	if _opzioni.has("rapporto"):
		var f: FileAccess = FileAccess.open(_opzioni["rapporto"], FileAccess.WRITE)
		f.store_string(JSON.stringify({
			"scheda": RenderingServer.get_video_adapter_name(), "renderer": RenderingServer.get_current_rendering_method(),
			"driver": RenderingServer.get_current_rendering_driver_name(), "godot": Engine.get_version_info()["string"],
			"sistema": OS.get_name(), "profilo": _profilo.nome, "finestra": [get_window().size.x, get_window().size.y],
			"scala_3d": get_viewport().scaling_3d_scale, "misure": _rapporto,
		}, "  "))


func _inquadratura(q: Dictionary) -> void:
	for o: Node3D in _oggetti:
		o.queue_free()
	_oggetti.clear()
	_coda.clear()
	if _effetti:
		_effetti.call(&"svuota")
	Mondo.tempo = q.get("tempo", 30.0)
	Mondo.imposta(q.get("ora", 11.0), q.get("livello", 0.0), q.get("foschia", 0.0))
	_palco.imposta_suolo({"mare": Palco.Suolo.MARE, "terra": Palco.Suolo.TERRA, "niente": Palco.Suolo.NIENTE}[q.get("suolo", "mare")])
	_camera.fov = q.get("fov", 60.0)
	_camera.look_at_from_position(_v(q["da"]), _v(q["guarda"]), Vector3.UP)
	_camera.rotate_object_local(Vector3.BACK, deg_to_rad(q.get("rollio", 0.0)))
	for o: Dictionary in q.get("oggetti", []):
		_posa_oggetto(o)
	for i: int in int(_opzioni.get("attesa", "4")):
		await get_tree().process_frame
	_via = Mondo.tempo
	if _effetti:
		var tutti: Array[Dictionary] = []
		for e: Dictionary in q.get("effetti", []):
			for k: int in int(_opzioni.get("ripeti", "1")):
				var c: Dictionary = e.duplicate()
				c["quando"] = float(e.get("quando", 0.0))
				if k > 0:
					var p: Vector3 = _v(e["pos"]) + Vector3(fmod(k * 37.0, 90.0) - 45.0, fmod(k * 23.0, 40.0) - 10.0, -fmod(k * 53.0, 120.0))
					c["pos"] = [p.x, p.y if e["pos"][1] > 1.0 else 0.0, p.z]
				tutti.append(c)
		tutti.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["quando"] < b["quando"])
		_coda = tutti
	if _opzioni.has("striscia"):
		for s: String in _opzioni["striscia"].split(",", false):
			while Mondo.tempo - _via < float(s) - 1e-4:
				await get_tree().process_frame
			await _foto("%s-%s-%05.2fs" % [q["nome"], _profilo.nome, float(s)])
	else:
		while Mondo.tempo - _via < float(q.get("dopo", 0.0)):
			await get_tree().process_frame
		await _foto("%s-%s" % [q["nome"], _profilo.nome])
	if _opzioni.has("misura"):
		await _misura(q["nome"])


func _posa_oggetto(o: Dictionary) -> void:
	var m: Dictionary = MODELLI[o["modello"]]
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
		"memoria_texture_mb": snappedf(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, 0.1),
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
