extends Node3D
## Prova dei danni sulla pelle: F4U e Zero da vicino, intatti, con 8 fori, con 20 colpi e l'ala bruciata, con l'ala
## tagliata. Poi i numeri: l'aereo intatto deve sembrare quello di prima, le chiamate di disegno non devono crescere.
## Esce con errore se qualcosa non torna.
##   CHI=danni strumenti/scatta.sh --res 960x540 --scena res://prove/danni.tscn --profilo=high --foto=/tmp/fx-danni-foto
## Opzioni: --aerei=f4u,zero   --scatti=intatto,fori,colpi,taglio,vicino,coda,lontano   --senza-numeri

const MODELLI: Dictionary[String, Dictionary] = {
	"f4u": {"via": "res://modelli/f4u.glb", "giro": 0.0},
	"zero": {"via": "res://modelli/zero.glb", "giro": -90.0, "misura": 12.0},
}

var _opzioni: Dictionary[String, String] = {}
var _profilo: ProfiloGrafico
var _camera: Camera3D
var _palco: Palco
var _perno: Node3D
var _danni: DanniAereo
var _errori: int = 0


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_profilo = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	_palco = Palco.new()
	add_child(_palco)
	_palco.imposta_profilo(_profilo)
	_camera = Camera3D.new()
	_camera.far = 30000.0
	add_child(_camera)
	_camera.make_current()
	var vp: Viewport = get_viewport()
	vp.scaling_3d_scale = _profilo.scala_3d
	vp.msaa_3d = Viewport.MSAA_2X if _profilo.antialias == 2 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if _profilo.antialias in [1, 3] else Viewport.SCREEN_SPACE_AA_DISABLED
	Mondo.scorre = false
	Mondo.tempo = 30.0
	Mondo.imposta(10.0, 0.0)
	_palco.imposta_suolo(Palco.Suolo.MARE)
	print("RENDERER ", RenderingServer.get_current_rendering_method())
	for nome: String in _opzioni.get("aerei", "f4u,zero").split(",", false):
		await _prova_aereo(nome)
	if not _opzioni.has("senza-numeri"):
		await _due_righe()
	print("ERRORI ", _errori)
	get_tree().quit(1 if _errori > 0 else 0)


func _nuovo_aereo(nome: String, dove: Vector3) -> Node3D:
	var m: Dictionary = MODELLI[nome]
	var perno := Node3D.new()
	perno.set_meta("tipo", nome)
	add_child(perno)
	var n: Node3D = (load(m["via"]) as PackedScene).instantiate() as Node3D
	perno.add_child(n)
	n.rotation_degrees.y = m["giro"]
	if m.has("misura"):
		# come in prova.gd: lo Zero si porta a 12 m di apertura
		var s: AABB = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_aabb()
		n.scale = Vector3.ONE * (float(m["misura"]) / (maxf(s.size.x, s.size.z) * 0.950256))
	perno.global_position = dove
	return perno


## inquadratura: punti nel riferimento dell'aereo
func _guarda(da: Vector3, verso: Vector3, fov: float = 40.0) -> void:
	_camera.fov = fov
	_camera.look_at_from_position(_perno.global_transform * da, _perno.global_transform * verso, Vector3.UP)


func _aspetta(quanti: int = 3) -> Image:
	for i: int in quanti:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _foto(nome: String) -> Image:
	var img: Image = await _aspetta()
	if _opzioni.has("foto"):
		var via: String = _opzioni["foto"].path_join("%s-%s.png" % [nome, _profilo.nome])
		img.save_png(via)
		print("FOTO ", via)
	return img


func _vuole(s: String) -> bool:
	return not _opzioni.has("scatti") or _opzioni["scatti"].split(",").has(s)


## un colpo dall'alto (o dalla direzione data) sul punto (x, z) della pelle
func _colpisci(x: float, z: float, r: float, tipo: StringName = &"foro", verso: Vector3 = Vector3.DOWN, y: float = 0.0) -> Vector3:
	var h: Dictionary = _danni.trova_pelle(Vector3(x, y, z) - verso * 20.0, verso)
	if h.is_empty():
		push_warning("colpo a vuoto: %s %s" % [x, z])
		return Vector3.INF
	_danni.foro(h["punto"], h["normale"], r, tipo)
	return h["punto"]


func _otto_fori() -> void:
	var yf: float = -1.35 if _perno.get_meta("tipo") == "zero" else 0.0   # la fusoliera dello Zero è più bassa
	_colpisci(-1.7, -1.3, 0.11)
	_colpisci(-3.0, -1.6, 0.09)
	_colpisci(-3.5, -0.9, 0.10)
	_colpisci(-4.6, -1.3, 0.085)
	_colpisci(-0.1, 1.6, 0.10, &"foro", Vector3(1, -0.45, 0).normalized(), 0.7 + yf)
	_colpisci(0.0, 0.7, 0.09, &"foro", Vector3(1, -0.2, 0).normalized(), 1.0 + yf)
	_colpisci(2.4, -1.5, 0.10)
	_colpisci(-0.9, 3.9, 0.09)


func _venti_colpi() -> void:
	var yf: float = -1.35 if _perno.get_meta("tipo") == "zero" else 0.0
	_colpisci(-2.3, -1.3, 0.33, &"squarcio")
	_colpisci(2.9, -1.4, 0.30, &"squarcio")
	_colpisci(-0.1, 1.5, 0.28, &"squarcio", Vector3(1, -0.3, 0).normalized(), 0.8 + yf)
	for c: Array in [[-1.5, -0.9], [-3.3, -1.8], [-3.9, -1.0], [-4.7, -1.2], [1.6, -1.0], [2.1, -1.9], [3.8, -0.9], [4.6, -1.3], [-1.1, 4.0], [0.9, 4.1], [0.2, 0.9], [-1.4, -1.9]]:
		_colpisci(c[0], c[1], 0.095)
	_colpisci(-2.9, -0.8, 0.2, &"graffio")
	_colpisci(1.3, -1.5, 0.22, &"graffio")
	_colpisci(0.15, -2.9, 0.34, &"olio")
	_colpisci(-0.45, -3.1, 0.24, &"olio", Vector3(1, -0.35, 0).normalized(), 0.9)
	_colpisci(1.9, -2.0, 0.2, &"olio")


func _prova_aereo(nome: String) -> void:
	_perno = _nuovo_aereo(nome, Vector3(0, 120, 0))
	var vista_da := Vector3(-8.5, 6.5, 8.0)
	var vista_a := Vector3(-0.8, 0.0, 0.2)
	_guarda(vista_da, vista_a)
	var originale: Image = await _foto(nome + "-0-originale") if _vuole("intatto") else await _aspetta()
	_danni = DanniAereo.new()
	add_child(_danni)
	_danni.prepara(_perno)
	var chiamate_prima: int = 0
	if _vuole("intatto"):
		var mio: Image = await _foto(nome + "-1-intatto")
		_confronta(nome + " intatto (mai colpito)", originale, mio, 0.25)
		chiamate_prima = _chiamate()
		# riga assegnata ma vuota: deve restare uguale anche passando dal ramo dei danni
		_danni.zona(&"coda", 0.0)
		_confronta(nome + " riga vuota", originale, await _aspetta(), 0.25)
		_danni.ripara()
	if _vuole("fori"):
		_otto_fori()
		_guarda(vista_da, vista_a)
		await _foto(nome + "-2-otto-fori")
		if chiamate_prima > 0:
			_controlla("%s chiamate con 8 fori (%d, intatto %d)" % [nome, _chiamate(), chiamate_prima], _chiamate() == chiamate_prima)
		if _vuole("vicino"):
			_guarda(Vector3(-4.0, 2.4, 1.0), Vector3(-2.6, -0.2, -1.3), 40.0)
			await _foto(nome + "-2b-fori-da-vicino")
		_danni.ripara()
	if _vuole("colpi"):
		_venti_colpi()
		_guarda(vista_da, vista_a)
		await _foto(nome + "-3-venti-colpi")
		if _vuole("vicino"):
			_guarda(Vector3(4.8, 2.6, 1.0), Vector3(2.7, -0.2, -1.4), 38.0)
			await _foto(nome + "-3c-squarcio-da-vicino")
			_guarda(Vector3(-5.0, 3.0, -4.6), Vector3(-0.3, 0.4, -1.9), 40.0)
			await _foto(nome + "-3d-muso-olio")
		_danni.zona(&"ala_sx", 0.85)
		_danni.zona(&"motore", 0.45)
		Mondo.tempo = 31.2
		_guarda(vista_da, vista_a)
		await _foto(nome + "-3f-ala-bruciata")
		if _vuole("vicino"):
			_guarda(Vector3(-5.6, 3.4, 2.4), Vector3(-2.7, -0.2, -1.2), 40.0)
			await _foto(nome + "-3g-ala-bruciata-da-vicino")
		Mondo.tempo = 45.0
		if _vuole("lontano"):
			_guarda(Vector3(-22.0, 12.0, 26.0), Vector3(0, 0, 0), 40.0)
			await _foto(nome + "-3e-da-lontano")
		_danni.ripara()
		Mondo.tempo = 30.0
	if _vuole("taglio"):
		_guarda(vista_da, vista_a)
		await _aspetta()
		var prima_taglio: int = _chiamate()
		_otto_fori()
		_danni.zona(&"ala_sx", 0.35)
		_danni.taglia(&"ala_sx", Vector3(0, 0, -6))
		Mondo.tempo = 30.55
		_guarda(Vector3(-10.5, 6.5, 8.0), Vector3(-2.6, -0.6, -0.4), 44.0)
		await _foto(nome + "-4-ala-tagliata")
		_controlla("%s chiamate col pezzo staccato (%d, prima %d)" % [nome, _chiamate(), prima_taglio], _chiamate() <= prima_taglio + 1)
		if _vuole("vicino"):
			Mondo.tempo = 30.3
			_guarda(Vector3(-6.8, 3.0, 2.8), Vector3(-2.7, -0.3, -0.8), 42.0)
			await _foto(nome + "-4b-taglio-da-vicino")
		if _vuole("coda"):
			_danni.ripara()
			Mondo.tempo = 30.0
			_danni.taglia(&"coda", Vector3(0, 0, -6))
			Mondo.tempo = 30.6
			_guarda(Vector3(-10.0, 4.5, 9.0), Vector3(0, -0.3, 3.0), 44.0)
			await _foto(nome + "-4c-coda-tagliata")
		_danni.ripara()
		Mondo.tempo = 30.0
		_guarda(vista_da, vista_a)
		_confronta(nome + " dopo la riparazione", originale, await _aspetta(), 0.25)
	_danni.queue_free()
	_perno.queue_free()
	await get_tree().process_frame


## due aerei uguali, stesso materiale: ognuno deve avere i suoi danni (instance uniform)
func _due_righe() -> void:
	_perno = _nuovo_aereo("f4u", Vector3(0, 120, 0))
	var altro: Node3D = _nuovo_aereo("f4u", Vector3(13, 120, 0))
	var a := DanniAereo.new()
	var b := DanniAereo.new()
	add_child(a)
	add_child(b)
	a.prepara(_perno)
	b.prepara(altro)
	_camera.fov = 40.0
	_camera.look_at_from_position(Vector3(6.5, 143, 4), Vector3(6.5, 120, 0), Vector3.UP)
	_palco.imposta_suolo(Palco.Suolo.NIENTE)      # il luccichio del mare disturberebbe il confronto
	Mondo.tempo = 50.0
	a.zona(&"ala_sx", 0.0)
	var pulito: Image = await _aspetta()
	a.zona(&"ala_sx", 0.9)
	b.zona(&"ala_dx", 0.9)
	Mondo.tempo = 50.0
	var sporco: Image = await _foto("due-righe")
	# un riquadro su ciascuna delle quattro ali: deve cambiare solo la sinistra del primo e la destra del secondo
	var q: Array[float] = []
	for centro_x: float in [-4.0, 4.0, 9.0, 17.0]:
		var c: Vector2 = _camera.unproject_position(Vector3(centro_x, 120, -1.4)) * (float(pulito.get_width()) / get_viewport().get_visible_rect().size.x)
		q.append(_diff(pulito, sporco, Rect2i(Vector2i(c) - Vector2i(20, 10), Vector2i(40, 20))))
	_controlla("instance uniform: danni diversi sui due aerei (ali %.2f %.2f %.2f %.2f)" % q, q[0] > 8.0 and q[3] > 8.0 and q[1] < 0.5 and q[2] < 0.5)
	a.queue_free()
	b.queue_free()
	altro.queue_free()
	_perno.queue_free()
	_palco.imposta_suolo(Palco.Suolo.MARE)
	Mondo.tempo = 30.0


func _chiamate() -> int:
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


## differenza media per canale, in livelli su 255
func _diff(a: Image, b: Image, dove: Rect2i = Rect2i()) -> float:
	var x: Image = a.duplicate() as Image
	var y: Image = b.duplicate() as Image
	x.convert(Image.FORMAT_RGB8)
	y.convert(Image.FORMAT_RGB8)
	if dove.size != Vector2i.ZERO:
		x = x.get_region(dove)
		y = y.get_region(dove)
	var p: PackedByteArray = x.get_data()
	var q: PackedByteArray = y.get_data()
	var s: int = 0
	for i: int in p.size():
		s += absi(p[i] - q[i])
	return float(s) / float(p.size())


func _confronta(cosa: String, a: Image, b: Image, soglia: float) -> void:
	var d: float = _diff(a, b)
	_controlla("%s: differenza media %.4f/255 (soglia %.2f)" % [cosa, d, soglia], d <= soglia)


func _controlla(cosa: String, va: bool) -> void:
	print("PROVA ", "ok    " if va else "ERRORE", "  ", cosa)
	if not va:
		_errori += 1
