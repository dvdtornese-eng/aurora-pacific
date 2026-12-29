extends Node3D
## Le foto del mondo: monta cielo, isole, mare e nuvole come fa ScenaVolo, mette la camera nelle inquadrature di
## prove/mondo/inquadrature.json (coordinate vere) e salva le immagini. Si usa con strumenti/mondo/scatta.sh. Opzioni (dopo `--`):
##   --inquadrature=a,b   quali (vuoto = tutte)      --profilo=ultra|high|medium|low|mobile
##   --solo=oceano,cielo  solo questi pezzi          --foto=CARTELLA   salva NOME-PROFILO.png
##   --misura=SECONDI     misura ogni inquadratura   --rapporto=FILE   scrive le misure in JSON
##   --attesa=N           fotogrammi prima della foto (predefinito 6)
##   --aa=fxaa|smaa|msaa4 un altro antialias al posto di quello del profilo, per confronto
##   --modelli=CARTELLA   dove stanno i .glb di prova (f4u, zero, fletcher, portaerei): solo per dare la scala
##   --scatto             ogni inquadratura due volte, con l'origine della scena in due posti: le immagini devono coincidere
## Nell'inquadratura, facoltativi: "mappa" (quale teatro caricare, di partenza midway) e "azimut" (azimut vero del sole),
## "qui" (0..1: quanto si è dentro un rovescio), "corre" (m/s: la camera vola in avanti con i suoi oggetti, serve alla pioggia).

const PEZZI: Array[StringName] = [&"cielo", &"isole", &"oceano", &"nuvole"]
## dove guarda il file (`prua`), misura vera e pescaggio in metri
const MODELLI: Dictionary[String, Dictionary] = {
	"f4u": {"prua": Vector3.FORWARD},
	"zero": {"prua": Vector3.LEFT, "misura": 12.0},
	"fletcher": {"prua": Vector3.LEFT, "misura": 114.7, "pescaggio": 4.0},
	"portaerei": {"prua": Vector3.LEFT, "misura": 249.0, "pescaggio": 11.2},
}
## differenza media ammessa fra due immagini della stessa scena con l'origine spostata (0..255)
const SCATTO_MEDIA: float = 1.2

var _opzioni: Dictionary[String, String] = {}
var _pezzi: Dictionary[StringName, Node] = {}
var _oggetti: Array[Node3D] = []
var _profilo: ProfiloGrafico
var _rapporto: Array[Dictionary] = []
var _falliti: int = 0
var _controprova: bool = true
var _mappa: String = "midway"          ## il teatro caricato nel pezzo «isole» (parte da midway)

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_profilo = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	Mondo.scorre = _opzioni.has("misura")
	ScenaVolo.applica_profilo(get_viewport(), _profilo)
	match _opzioni.get("aa", ""):
		"fxaa": get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
		"smaa": get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_SMAA
		"msaa4": get_viewport().msaa_3d = Viewport.MSAA_4X
	if _opzioni.has("scatto"):
		get_viewport().use_taa = false      # l'antialias temporale ricorda le immagini prima: qui si confrontano immagini singole
	var solo: PackedStringArray = _opzioni.get("solo", "").split(",", false)
	for nome: StringName in PEZZI:
		var via: String = "res://%s/%s.tscn" % [nome, nome]
		if (not solo.is_empty() and not solo.has(String(nome))) or not ResourceLoader.exists(via):
			continue
		var n: Node = (load(via) as PackedScene).instantiate()
		add_child(n)
		_pezzi[nome] = n
		if n.has_method(&"imposta_profilo"):
			n.call(&"imposta_profilo", _profilo)
		if n.has_method(&"imposta_camera"):
			n.call(&"imposta_camera", _camera)
	await _giro()
	if _opzioni.has("scatto"):
		print("SCATTO: %s" % ("FAIL" if _falliti > 0 else "PASS"))
	print("FOTO FINITE")
	get_tree().quit(1 if _falliti > 0 else 0)


func _giro() -> void:
	var tutte: Array = JSON.parse_string(FileAccess.get_file_as_string("res://prove/mondo/inquadrature.json"))
	var scelte: PackedStringArray = _opzioni.get("inquadrature", "").split(",", false)
	for q: Dictionary in tutte:
		if not scelte.is_empty() and not scelte.has(q["nome"]):
			continue
		await _inquadra(q, _v(q["da"]))
		if _opzioni.has("scatto"):
			var prima: Image = await _immagine()
			# la stessa scena, con lo zero spostato di uno scatto per asse
			await _inquadra(q, _v(q["da"]) + Vector3(1100.0, 0.0, -1100.0))
			_confronta(q["nome"], prima, await _immagine())
			if _controprova:
				# e la prova si accorge di un mare che si è mosso?
				_controprova = false
				var dopo: Dictionary = q.duplicate()
				dopo["tempo"] = float(q.get("tempo", 30.0)) + 1.5
				await _inquadra(dopo, _v(q["da"]))
				if _diversa(prima, await _immagine()).x <= SCATTO_MEDIA:
					_falliti += 1
					print("NO    controprova: un secondo e mezzo dopo l'immagine è la stessa")
		elif _opzioni.has("foto"):
			var via: String = _opzioni["foto"].path_join("%s-%s.png" % [q["nome"], _profilo.nome])
			var img: Image = await _immagine()
			if OS.has_feature("web"):
				# nel browser non c'è una cartella: la foto si scarica, e la raccoglie strumenti/mondo/browser.mjs
				JavaScriptBridge.download_buffer(img.save_png_to_buffer(), via.get_file(), "image/png")
			else:
				img.save_png(via)
			print("FOTO ", via)
		if _opzioni.has("misura"):
			await _misura(q["nome"])
	if _opzioni.has("rapporto"):
		var f: FileAccess = FileAccess.open(_opzioni["rapporto"], FileAccess.WRITE)
		f.store_string(JSON.stringify({
			"scheda": RenderingServer.get_video_adapter_name(), "api": RenderingServer.get_video_adapter_api_version(),
			"renderer": RenderingServer.get_current_rendering_method(), "driver": RenderingServer.get_current_rendering_driver_name(),
			"godot": Engine.get_version_info()["string"], "sistema": OS.get_name(), "profilo": _profilo.nome,
			"finestra": [get_window().size.x, get_window().size.y], "scala_3d": get_viewport().scaling_3d_scale,
			"misure": _rapporto,
		}, "  "))


func _inquadra(q: Dictionary, centro: Vector3) -> void:
	for o: Node3D in _oggetti:
		o.queue_free()
	_oggetti.clear()
	Mondo.metti_origine(centro)
	var mappa: String = q.get("mappa", "midway")
	var contorno: String = q.get("contorno", "")
	if mappa + contorno != _mappa and _pezzi.has(&"isole"):
		_mappa = mappa + contorno
		(_pezzi[&"isole"] as Isole).imposta_mappa(mappa)
		(_pezzi[&"isole"] as Isole).imposta_contorno(contorno)
	Mondo.tempo = q.get("tempo", 30.0)
	Mondo.imposta(q.get("ora", 11.0), q.get("livello", 0.0), q.get("foschia", 0.0), q.get("azimut", NAN))
	Mondo.tempo_qui(q.get("qui", 0.0), 2.0, 20.0)
	_camera.fov = q.get("fov", 60.0)
	_camera.look_at_from_position(Mondo.in_scena(_v(q["da"])), Mondo.in_scena(_v(q["guarda"])), Vector3.UP)
	_camera.rotate_object_local(Vector3.BACK, deg_to_rad(q.get("rollio", 0.0)))
	for o: Dictionary in q.get("oggetti", []):
		_posa_oggetto(o)
	# da un'inquadratura all'altra la camera salta: piante e case si costruiscono tutte prima della foto, non un poco per fotogramma
	if _pezzi.has(&"isole"):
		(_pezzi[&"isole"] as Isole).tutto_subito()
	for i: int in int(_opzioni.get("attesa", "6")):
		var passo: Vector3 = -_camera.global_basis.z * float(q.get("corre", 0.0)) * get_process_delta_time()
		_camera.global_position += passo
		for o: Node3D in _oggetti:
			o.global_position += passo
		await get_tree().process_frame


func _immagine() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _confronta(nome: String, a: Image, b: Image) -> void:
	var d: Vector2 = _diversa(a, b)
	var bene: bool = d.x <= SCATTO_MEDIA
	_falliti += 0 if bene else 1
	print("%s  scatto «%s»: differenza media %.3f su 255, punti molto diversi %.2f%%" % ["ok  " if bene else "NO  ", nome, d.x, d.y])
	if _opzioni.has("foto") and not bene:
		a.save_png(_opzioni["foto"].path_join(nome + "-scatto-a.png"))
		b.save_png(_opzioni["foto"].path_join(nome + "-scatto-b.png"))


## x = differenza media fra i canali (0..255), y = quanti punti sono molto diversi (%)
func _diversa(a: Image, b: Image) -> Vector2:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var pa: PackedByteArray = a.get_data()
	var pb: PackedByteArray = b.get_data()
	var somma: int = 0
	var forti: int = 0
	for i: int in pa.size():
		var d: int = absi(pa[i] - pb[i])
		somma += d
		forti += 1 if d > 24 else 0
	return Vector2(float(somma) / pa.size(), 100.0 * forti / pa.size())


func _posa_oggetto(o: Dictionary) -> void:
	var via: String = _opzioni.get("modelli", "").path_join(String(o["modello"]) + ".glb")
	if not _opzioni.has("modelli") or not MODELLI.has(o["modello"]) or not FileAccess.file_exists(via):
		return
	var m: Dictionary = MODELLI[o["modello"]]
	var letto := GLTFDocument.new()
	var stato := GLTFState.new()
	if letto.append_from_file(via, stato) != OK:
		return
	# il perno guarda verso -Z (come tutto in Godot), con la chiglia alla quota giusta
	var perno := Node3D.new()
	add_child(perno)
	var n := letto.generate_scene(stato) as Node3D
	perno.add_child(n)
	if m["prua"] == Vector3.LEFT:
		n.rotation_degrees.y = -90.0
	if m.has("misura"):
		var s: AABB = _scatola(n)
		var k: float = float(m["misura"]) / maxf(s.size.x, s.size.z)
		n.scale = Vector3.ONE * k
		if m.has("pescaggio"):
			n.position.y = -s.position.y * k - float(m["pescaggio"])
	perno.global_position = Mondo.in_scena(_v(o["pos"]))
	perno.rotation_degrees = _v(o.get("rot", [0, 0, 0]))
	_oggetti.append(perno)
	if o.get("galleggia", false) and _pezzi.has(&"oceano"):
		(_pezzi[&"oceano"] as Oceano).aggiungi_scafo(perno, float(o["lungo"]), float(o["largo"]), float(o["nodi"]), true)


func _scatola(base: Node3D) -> AABB:
	var tutto := AABB()
	var primo: bool = true
	for f: Node in base.find_children("*", "MeshInstance3D", true, false):
		var m := f as MeshInstance3D
		var t: Transform3D = Transform3D.IDENTITY
		var p: Node3D = m
		while p != base:
			t = p.transform * t
			p = p.get_parent() as Node3D
		var a: AABB = t * m.get_aabb()
		tutto = a if primo else tutto.merge(a)
		primo = false
	return tutto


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
