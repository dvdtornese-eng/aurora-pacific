extends Node3D
## Prove dei traccianti e delle vampe (effetti/traccianti). strumenti/scatta.sh --scena res://prove/traccianti.tscn. Opzioni:
##   --inquadrature=sparo-dietro,sparo-fianco,vampa,contraerea,contraerea-notte,campionario,campionario-notte
##   --foto=CARTELLA   --profilo=…   --striscia=t1,t2,…
##   --numeri          niente foto: una sola chiamata di disegno, niente numeri non validi, ferma(); esce con 1 se sbaglia
## Il tempo si fa avanzare «a mano» e si disegnano solo i fotogrammi da fotografare.

const PASSO: float = 1.0 / 60.0
## le sei Browning del F4U nelle ali [DA VERIFICARE: posizioni prese dal bordo d'attacco del modello]
const ARMI_F4U: Array[Vector3] = [
	Vector3(-2.45, -0.56, -2.75), Vector3(2.45, -0.56, -2.75), Vector3(-2.75, -0.52, -2.73),
	Vector3(2.75, -0.52, -2.73), Vector3(-3.05, -0.48, -2.7), Vector3(3.05, -0.48, -2.7),
]

var _opzioni: Dictionary[String, String] = {}
var _palco: Palco
var _camera: Camera3D
var _traccianti: Traccianti
var _oggetti: Array[Node3D] = []
var _profilo: ProfiloGrafico
var _sorte := RandomNumberGenerator.new()
var _toccati: Array[Vector2] = []    # (id, ora del colpo a segno) da fermare
var _errori: int = 0


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_profilo = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	Mondo.scorre = false
	_palco = Palco.new()
	add_child(_palco)
	_palco.imposta_profilo(_profilo)
	_camera = Camera3D.new()
	_camera.far = 30000.0
	add_child(_camera)
	_camera.make_current()
	_traccianti = Traccianti.new()
	add_child(_traccianti)
	_traccianti.imposta_profilo(_profilo)
	var vp: Viewport = get_viewport()
	vp.scaling_3d_scale = _profilo.scala_3d
	vp.msaa_3d = Viewport.MSAA_2X if _profilo.antialias == 2 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if _profilo.antialias in [1, 3] else Viewport.SCREEN_SPACE_AA_DISABLED
	if _opzioni.has("numeri"):
		await _numeri()
		print("NUMERI: ", "tutto a posto" if _errori == 0 else "%d ERRORI" % _errori)
		get_tree().quit(1 if _errori else 0)
		return
	var scelte: PackedStringArray = _opzioni.get("inquadrature",
			"sparo-dietro,sparo-fianco,vampa,contraerea,contraerea-notte,campionario,campionario-notte").split(",", false)
	for nome: String in scelte:
		await _inquadratura(nome)
	get_tree().quit()


func _inquadratura(nome: String) -> void:
	for o: Node3D in _oggetti:
		o.queue_free()
	_oggetti.clear()
	_toccati.clear()
	_traccianti.svuota()
	_sorte.seed = 1942
	_palco.imposta_suolo(Palco.Suolo.MARE)
	Mondo.imposta(10.0, 0.0, 0.0)
	Mondo.tempo = 30.0
	var tempi: PackedFloat64Array = [1.0]
	var passo: Callable
	var vista: Callable
	match nome:
		"sparo-dietro", "sparo-fianco", "vampa", "sparo-notte":
			if nome == "sparo-notte":
				Mondo.imposta(22.0, 0.0, 0.0)
			var f4u: Node3D = _modello("res://modelli/f4u.glb", 0.0, 0.0)
			var zero: Node3D = _modello("res://modelli/zero.glb", -90.0, 12.0)
			passo = _passo_sparo.bind(f4u, zero)
			vista = func(t: float) -> void:
				var p: Vector3 = f4u.position
				if nome == "sparo-fianco":
					_guarda(p + Vector3(75.0, 6.0, -40.0), p + Vector3(0.0, -2.0, -55.0), 62.0)
				elif nome == "vampa":
					_guarda(p + Vector3(9.0, 2.0, -9.0), p + Vector3(0.0, -0.4, -2.5), 55.0)
				else:
					_guarda(p + Vector3(0.5, 4.6, 17.0), p + Vector3(0.0, 0.3, -30.0), 65.0)
			tempi = [1.0]
		"contraerea", "contraerea-notte":
			if nome == "contraerea-notte":
				Mondo.imposta(22.0, 0.0, 0.0)
			var nave: Node3D = _modello("res://modelli/fletcher.glb", -90.0, 114.7)
			nave.rotation_degrees.y = 65.0
			nave.position = Vector3(0.0, 13.6, -230.0)
			passo = _passo_contraerea.bind(nave)
			vista = func(_t: float) -> void:
				_guarda(Vector3(40.0, 14.0, -20.0), Vector3(-30.0, 95.0, -290.0), 68.0)
			tempi = [2.2]
		"campionario", "campionario-notte":
			if nome == "campionario-notte":
				Mondo.imposta(22.0, 0.0, 0.0)
			passo = _passo_campionario
			vista = func(_t: float) -> void:
				_guarda(Vector3(0.0, 100.0, 45.0), Vector3(0.0, 100.0, 0.0), 55.0)
			tempi = [1.0]
		_:
			push_error("inquadratura sconosciuta: " + nome)
			return
	if _opzioni.has("striscia"):
		tempi = []
		for s: String in _opzioni["striscia"].split(",", false):
			tempi.append(float(s))
	const INIZIO: float = 30.0
	var fatto: float = 0.0
	var n: int = 0
	passo.call(0.0, 0)
	for quando: float in tempi:
		while fatto + PASSO <= quando + 1e-4:
			fatto += PASSO
			n += 1
			Mondo.tempo = INIZIO + fatto
			passo.call(fatto, n)
		vista.call(fatto)
		for i: int in 3:
			await get_tree().process_frame
		await _foto("%s-%s-%04.1fs" % [nome, _profilo.nome, quando])


## F4U a 100 m/s con le sei armi accese (circa 12 colpi al secondo per arma) sullo Zero, 210 m più avanti
func _passo_sparo(t: float, n: int, f4u: Node3D, zero: Node3D) -> void:
	f4u.position = Vector3(0.0, 120.0, -100.0 * t)
	zero.position = Vector3(4.0 + 6.0 * sin(t * 1.4), 121.0, -100.0 * t - 190.0)
	zero.rotation_degrees = Vector3(0.0, 0.0, 22.0)
	var segno: Vector3 = zero.position
	for i: int in ARMI_F4U.size():
		if (n + (i / 2) * 2) % 5 != 0:      # ogni coppia d'armi (una per ala) un colpo ogni 5 passi, coppie sfalsate
			continue
		var da: Vector3 = f4u.transform * ARMI_F4U[i]
		# le armi convergono sul bersaglio, con un poco di rosata
		var verso: Vector3 = (segno - da).normalized() + Vector3(_sorte.randf_range(-1, 1), _sorte.randf_range(-1, 1), 0.0) * 0.006
		var vel: Vector3 = verso.normalized() * 870.0 + Vector3(0.0, 0.0, -100.0)
		var id: int = _traccianti.spara(da, vel, 1.2, &"usa_50")
		_traccianti.vampa(f4u, ARMI_F4U[i] + Vector3(0.0, 0.0, -0.15), &"usa_50")
		if _sorte.randf() < 0.45:     # a segno
			_toccati.append(Vector2(id, Mondo.tempo + da.distance_to(segno) / vel.length()))
	var i2: int = _toccati.size() - 1
	while i2 >= 0:
		if Mondo.tempo >= _toccati[i2].y:
			_traccianti.ferma(int(_toccati[i2].x), _toccati[i2].y)
			_toccati.remove_at(i2)
		i2 -= 1


## la nave tira in alto: due impianti da 40 mm (a destra e a sinistra) e due da 25
func _passo_contraerea(_t: float, n: int, nave: Node3D) -> void:
	var posti: Array[Vector3] = [Vector3(0.0, 1.0, 22.0), Vector3(0.0, 1.0, -25.0), Vector3(0.0, 3.0, 8.0), Vector3(0.0, 0.0, -40.0)]
	var mire: Array[Vector3] = [Vector3(-190.0, 260.0, -200.0), Vector3(-120.0, 230.0, -330.0), Vector3(30.0, 250.0, -180.0), Vector3(110.0, 150.0, -300.0)]
	for i: int in 4:
		var tipo: StringName = &"contraerea_40" if i < 2 else &"contraerea_25"
		var ogni: int = 9 if i < 2 else 5
		if (n + i * 3) % ogni != 0:
			continue
		# una «canna» di comodo per impianto, figlia della nave (le si assegna il nome per ritrovarla)
		var canna := nave.get_node_or_null("canna%d" % i) as Node3D
		if canna == null:
			canna = Node3D.new()
			canna.name = "canna%d" % i
			nave.add_child(canna)
			canna.global_position = nave.global_position + Vector3(posti[i].z * 0.9, posti[i].y, -posti[i].z * 0.42)
		var verso: Vector3 = (mire[i] + Vector3(_sorte.randf_range(-9, 9), _sorte.randf_range(-9, 9), _sorte.randf_range(-9, 9)) - canna.global_position).normalized()
		canna.look_at(canna.global_position + verso, Vector3.UP)
		for bocca: float in [-0.6, 0.6]:
			_traccianti.spara(canna.global_transform * Vector3(bocca, 0.0, -1.5), verso * (850.0 if i < 2 else 800.0), 1.6, tipo)
			_traccianti.vampa(canna, Vector3(bocca, 0.0, -1.5), tipo)


## tutti i tipi: per ognuno un colpo vicino, uno di media distanza e uno lontano, che attraversano l'inquadratura
func _passo_campionario(t: float, n: int) -> void:
	if absf(t - (1.0 - 0.05)) > PASSO * 0.5:
		return
	var i: int = 0
	for r: Dictionary in Traccianti.TIPI:
		var y: float = 116.0 - 8.0 * i
		_traccianti.spara(Vector3(-50.0, y, 0.0), Vector3(800.0, 0.0, 0.0), 2.0, r["nome"])
		_traccianti.spara(Vector3(10.0, y - 2.5, -120.0), Vector3(800.0, 60.0, -150.0), 2.0, r["nome"])
		_traccianti.spara(Vector3(-140.0, y + 40.0 - i * 6.0, -700.0), Vector3(800.0, 40.0, 0.0), 2.0, r["nome"])
		i += 1


# --- aiuti ----------------------------------------------------------------------------------------------------------

func _modello(via: String, gira: float, misura: float) -> Node3D:
	var perno := Node3D.new()
	add_child(perno)
	var n := (load(via) as PackedScene).instantiate() as Node3D
	perno.add_child(n)
	n.rotation_degrees.y = gira
	if misura > 0.0:
		var scatola := AABB()
		var primo: bool = true
		for f: Node in n.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (f as MeshInstance3D).get_aabb()
			scatola = a if primo else scatola.merge(a)
			primo = false
		n.scale = Vector3.ONE * (misura / maxf(scatola.size.x, scatola.size.z))
	_oggetti.append(perno)
	return perno


func _guarda(da: Vector3, verso: Vector3, fov: float) -> void:
	_camera.fov = fov
	_camera.look_at_from_position(da, verso, Vector3.UP)


func _foto(nome: String) -> void:
	if not _opzioni.has("foto"):
		return
	await RenderingServer.frame_post_draw
	var via: String = _opzioni["foto"].path_join(nome + ".png")
	get_viewport().get_texture().get_image().save_png(via)
	print("FOTO ", via, "  chiamate=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " posti=", _traccianti.posti())


# --- la prova coi numeri ---------------------------------------------------------------------------------------------

func _controlla(vero: bool, testo: String) -> void:
	print(("ok     " if vero else "ERRORE ") + testo)
	if not vero:
		_errori += 1


func _numeri() -> void:
	_palco.imposta_suolo(Palco.Suolo.NIENTE)
	_guarda(Vector3(0.0, 100.0, 300.0), Vector3(0.0, 100.0, 0.0), 70.0)
	var perno := Node3D.new()
	add_child(perno)
	perno.position = Vector3(0.0, 100.0, 0.0)
	Mondo.tempo = 50.0
	var ids: PackedInt32Array = []
	for i: int in 300:
		var tipo: StringName = Traccianti.TIPI[i % Traccianti.TIPI.size()]["nome"]
		ids.append(_traccianti.spara(Vector3(i % 20 - 10, 100.0, 0.0), Vector3(30.0, 40.0, -800.0), 1.5, tipo))
		if i % 3 == 0:
			_traccianti.vampa(perno, Vector3(i % 7 - 3, 0.0, -2.0), tipo)
	_traccianti.ferma(ids[10], 50.1)
	_traccianti.ferma(ids[11], 49.0)      # prima di nascere: fermo alla bocca
	_traccianti.ferma(-1, 50.1)
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var con: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_traccianti.visible = false
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var senza: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_traccianti.visible = true
	_controlla(con - senza == 1, "chiamate di disegno di colpi, vampe e sbuffi insieme: %d, %d posti in uso" % [con - senza, _traccianti.posti()])
	var cattivi: int = 0
	for i: int in _traccianti.posti():
		var x: Transform3D = _traccianti.dati(i)
		if not (x.basis.x.is_finite() and x.basis.y.is_finite() and x.basis.z.is_finite() and x.origin.is_finite()):
			cattivi += 1
	_controlla(cattivi == 0, "posti con numeri non validi: %d" % cattivi)
	var doppio: PackedInt32Array = ids.duplicate()
	doppio.sort()
	var ripetuti: int = 0
	for i: int in range(1, doppio.size()):
		ripetuti += int(doppio[i] == doppio[i - 1])
	_controlla(ripetuti == 0 and ids[0] >= 0, "ogni colpo ha un id suo")
	var primo: int = Traccianti.VAMPE + Traccianti.SBUFFI
	_controlla(is_equal_approx(_traccianti.dati(primo + ids[10] % Traccianti.COLPI).basis.z.y, 0.1), "ferma() scrive quando fermarsi (%.3f s)" % _traccianti.dati(primo + ids[10] % Traccianti.COLPI).basis.z.y)
	_controlla(_traccianti.dati(primo + ids[11] % Traccianti.COLPI).basis.z.y == 0.0, "ferma() prima della nascita resta alla bocca")
	# la vampa segue l'aereo
	_traccianti.svuota()
	_traccianti.vampa(perno, Vector3(1.0, 0.0, -2.0), &"usa_50")
	perno.position += Vector3(0.0, 0.0, -5.0)
	for i: int in 2:
		await get_tree().process_frame
	_controlla(_traccianti.dati(0).basis.x.is_equal_approx(Vector3(1.0, 100.0, -7.0)), "la vampa resta sulla canna mentre l'aereo si muove: %s" % _traccianti.dati(0).basis.x)
	_traccianti.svuota()
	_controlla(_traccianti.posti() == 0, "svuota() lascia il disegno vuoto")
	# dopo svuota() si riparte dal primo posto: i colpi di prima non ricompaiono
	_traccianti.spara(Vector3.ZERO, Vector3(0.0, 0.0, -800.0), 1.0, &"usa_50")
	_controlla(_traccianti.posti() == primo + 1, "dopo svuota() il primo colpo riparte dal primo posto (%d)" % _traccianti.posti())
