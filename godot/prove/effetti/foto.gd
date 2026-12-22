extends Node3D
## Le foto degli effetti: cielo e mare veri, la camera ferma, l'effetto che parte all'ora zero e una striscia di istanti.
## Si usa con strumenti/effetti/scatta.sh. Opzioni (dopo `--`):
##   --inquadrature=a,b  --profilo=ultra|high|medium|low|mobile  --foto=CARTELLA (salva NOME-PROFILO.jpg, tutti gli istanti in fila)
##   --colonne=N         istanti per riga (predefinito 3)        --larga=PX  larghezza di ogni istante nella striscia
##   --scatto            ogni istante due volte, con l'origine della scena in due posti: le immagini devono coincidere
##   --solo=effetti      senza cielo, mare e nuvole (più svelto) --misura    scrive chiamate, triangoli e memoria per ogni istante
## Il tempo del mondo lo muove questa scena a passi di 1/60: fra un istante e l'altro non si disegna niente.

const PEZZI: Array[StringName] = [&"cielo", &"isole", &"oceano", &"nuvole"]
const DT: float = 1.0 / 60.0
const SCATTO_MEDIA: float = 1.2           ## differenza media ammessa fra le due origini (0..255)

var _opzioni: Dictionary[String, String] = {}
var _effetti: Effetti
var _isole: Node
var _profilo: ProfiloGrafico
var _aerei: Array[Dictionary] = []
var _viste: Dictionary[int, VistaMezzo] = {}
var _palco: Node3D = Node3D.new()
var _falliti: int = 0
var _passo: int = 0

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_profilo = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	Mondo.scorre = false
	ScenaVolo.applica_profilo(get_viewport(), _profilo)
	get_viewport().use_taa = false      # le immagini singole: l'antialias temporale ricorda quelle prima
	add_child(_palco)
	Mondo.origine_spostata.connect(func(_s: Vector3) -> void: _palco.position = -Mondo.origine)
	if _opzioni.get("solo", "") != "effetti":
		for nome: StringName in PEZZI:
			_monta(nome)
	_effetti = _monta(&"effetti") as Effetti
	_effetti.metti_viste(_viste)
	_effetti.chiazze.metti_oceano(get_node_or_null(^"Oceano"))
	_effetti._isole = _isole
	await _giro()
	if _opzioni.has("scatto"):
		print("SCATTO: %s" % ("FAIL" if _falliti > 0 else "PASS"))
	get_tree().quit(1 if _falliti > 0 else 0)


func _monta(nome: StringName) -> Node:
	var via: String = "res://%s/%s.tscn" % [nome, nome]
	if nome == &"isole" and not _opzioni.has("mappa"):
		Mondo.mare_aperto()
		return null
	var n: Node = (load(via) as PackedScene).instantiate()
	if nome == &"isole":
		n.call(&"imposta_mappa", _opzioni["mappa"])
		_isole = n
	n.name = String(nome).capitalize()
	add_child(n)
	if n.has_method(&"imposta_profilo"):
		n.call(&"imposta_profilo", _profilo)
	if n.has_method(&"imposta_camera"):
		n.call(&"imposta_camera", _camera)
	return n


func _giro() -> void:
	var tutte: Array = JSON.parse_string(FileAccess.get_file_as_string("res://prove/effetti/inquadrature.json"))
	var scelte: PackedStringArray = _opzioni.get("inquadrature", "").split(",", false)
	for q: Dictionary in tutte:
		if not scelte.is_empty() and not scelte.has(q["nome"]):
			continue
		var foto: Array[Image] = await _striscia(q, Vector3.ZERO)
		if _opzioni.has("scatto"):
			var altre: Array[Image] = await _striscia(q, Vector3(1100.0, 0.0, -1100.0))
			for i: int in foto.size():
				var d: float = _diversa(foto[i], altre[i])
				_falliti += 0 if d <= SCATTO_MEDIA else 1
				print("%s  scatto «%s» istante %d: differenza media %.3f su 255" % ["ok  " if d <= SCATTO_MEDIA else "NO  ", q["nome"], i, d])
		if _opzioni.has("foto"):
			_salva(foto, _opzioni["foto"].path_join("%s-%s.jpg" % [q["nome"], _profilo.nome]))


func _striscia(q: Dictionary, sposta: Vector3) -> Array[Image]:
	var foto: Array[Image] = []
	var centro: Vector3 = _v(q.get("centro", [0, 0, 0]))
	Mondo.metti_origine(centro + sposta)
	_palco.position = -Mondo.origine
	Mondo.tempo = q.get("tempo", 100.0)
	Mondo.imposta(q.get("ora", 10.0), q.get("livello", 0.3), q.get("foschia", 0.0))
	_effetti.svuota()
	_prepara_aerei(q)
	_guarda(q)
	var eventi: Array = (q.get("eventi", []) as Array).duplicate()
	var t: float = 0.0
	_passo = 0
	for istante: float in q["tempi"]:
		while t < istante - 1e-6:
			var dt: float = minf(DT, istante - t)
			t += dt
			_passo += 1
			Mondo.tempo += dt
			_muovi(dt, t)
			for e: Dictionary in eventi.duplicate():
				if float(e.get("t", 0.0)) <= t:
					eventi.erase(e)
					_fai(e, centro)
			_effetti.fotogramma(dt)
		if q.get("camera_segue", false):
			_guarda(q)
		for i: int in int(_opzioni.get("attesa", "3")):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im: Image = get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		foto.append(im)
		if _opzioni.has("misura"):
			print("MISURA %s %.2f s: chiamate %d, triangoli %d, texture %.1f MB, effetti vivi %d" % [q["nome"], istante,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0, _effetti.scoppi.vivi()])
	return foto


func _guarda(q: Dictionary) -> void:
	var centro: Vector3 = _v(q.get("centro", [0, 0, 0]))
	if q.get("camera_segue", false):
		centro = (_aerei[0]["mezzo"] as Aereo).pos
	_camera.fov = q.get("fov", 60.0)
	_camera.look_at_from_position(Mondo.in_scena(centro + _v(q["da"])), Mondo.in_scena(centro + _v(q["guarda"])), Vector3.UP)


func _fai(e: Dictionary, centro: Vector3) -> void:
	var pos: Vector3 = centro + _v(e.get("pos", [0, 0, 0]))
	if e.has("lancia"):
		_effetti.lancia(StringName(e["lancia"]), pos, _v(e.get("verso", [0, 1, 0])), e.get("scala", 1.0), _v(e.get("vel", [0, 0, 0])))
		return
	var ev := Evento.new(Evento.Tipo.keys().find(e["evento"]) as Evento.Tipo, pos)
	ev.passo = _passo
	ev.chi = int(e.get("chi", -1))
	ev.da = int(e.get("da", -1))
	ev.nome = StringName(e.get("nome", ""))
	ev.forza = e.get("forza", 1.0)
	ev.verso = _v(e.get("verso", [0, 1, 0]))
	ev.vel = _v(e.get("vel", [0, 0, 0]))
	if _viste.has(ev.chi):
		var m: Mezzo = _viste[ev.chi].mezzo
		# «locale» è un punto del modello; gli eventi veri parlano in metri dalla sagoma dei conti
		ev.pos = m.pos + m.assetto * (_v(e.get("locale", [0, 0, 0])) - SulModello.scarto(_viste[ev.chi]))
		ev.vel = m.vel
	_effetti.evento(ev)
	if e.get("sparisce", false) and _viste.has(ev.chi):
		_viste[ev.chi].queue_free()
		_viste.erase(ev.chi)


func _prepara_aerei(q: Dictionary) -> void:
	for v: VistaMezzo in _viste.values():
		v.queue_free()
	_viste.clear()
	_aerei.clear()
	for d: Dictionary in q.get("aerei", []):
		var a := Aereo.new()
		a.id = _aerei.size() + 1
		a.tipo = StringName(d["tipo"])
		a.squadra = int(d.get("squadra", Mezzo.USA))
		var vel: Vector3 = _v(d["vel"])
		a.metti(_v(q.get("centro", [0, 0, 0])) + _v(d["pos"]), vel, vel.length())
		a.assetto = (a.assetto * Quaternion(Vector3.BACK, -deg_to_rad(d.get("rollio", 0.0)))).normalized()
		a.carico = d.get("carico", 1.0)
		a.giri = d.get("giri", 0.9)
		var v := VistaAereo.new()
		_palco.add_child(v)
		v.prepara(a, _profilo)
		v.disegna(1.0, DT)
		_viste[a.id] = v
		_aerei.append({"mezzo": a, "dati": d, "conto": 0.0, "colpo": 0})


func _muovi(dt: float, t: float) -> void:
	for r: Dictionary in _aerei:
		var a: Aereo = r["mezzo"]
		var d: Dictionary = r["dati"]
		if not _viste.has(a.id):
			continue
		a.vel += _v(d.get("accelera", [0, 0, 0])) * dt
		if d.has("accelera"):
			a.metti(a.pos, a.vel, a.vel.length())
			a.carico = d.get("carico", 1.0)
		a.pos += a.vel * dt
		_viste[a.id].passo_fatto()
		_viste[a.id].disegna(1.0, dt)
		if d.has("spara") and t >= float(d.get("spara_da", 0.0)) and t <= float(d.get("spara_a", 1.0e9)):
			_spara(r, a, d, dt)


func _spara(r: Dictionary, a: Aereo, d: Dictionary, dt: float) -> void:
	var bocche: Array = _viste[a.id].scheda.punti.get(&"bocche", [])
	r["conto"] = float(r["conto"]) + dt * bocche.size() * 200.0 / 60.0
	while float(r["conto"]) >= 1.0:
		r["conto"] = float(r["conto"]) - 1.0
		r["colpo"] = int(r["colpo"]) + 1
		var bocca: Vector3 = bocche[int(r["colpo"]) % bocche.size()]
		var e := Evento.new(Evento.Tipo.SPARO, a.pos + a.assetto * (bocca - SulModello.scarto(_viste[a.id])))
		e.passo = _passo
		e.chi = a.id
		e.nome = StringName(d["spara"])
		e.verso = a.assetto * (Vector3(0.0, 0.4, -250.0) - bocca).normalized()
		e.vel = a.vel
		e.forza = 1.0 if int(r["colpo"]) % 2 == 0 else 0.0
		_effetti.evento(e)


func _salva(foto: Array[Image], via: String) -> void:
	print("FOTO ", via, " " if FoglioFoto.salva(foto, via, int(_opzioni.get("colonne", "3")), int(_opzioni.get("larga", str(foto[0].get_width())))) == OK else " NON SCRITTA")


func _diversa(a: Image, b: Image) -> float:
	var pa: PackedByteArray = a.get_data()
	var pb: PackedByteArray = b.get_data()
	var somma: int = 0
	for i: int in range(0, pa.size(), 5):
		somma += absi(pa[i] - pb[i])
	return float(somma) / (pa.size() / 5.0)


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
