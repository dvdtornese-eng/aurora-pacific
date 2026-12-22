extends Node3D
## Prove delle scie (effetti/nastri). Si usa con strumenti/scatta.sh --scena res://prove/nastri.tscn. Opzioni:
##   --inquadrature=virata,virata-lato,zero-fumo,zero-caduta,campionario,campionario-vicino,notte   quali (vuoto = tutte)
##   --foto=CARTELLA   --profilo=…   --striscia=t1,t2,…  (secondi, al posto di quelli di serie)
##   --numeri          niente foto: controlla chiamate di disegno, punti non validi, giunti e costo; esce con 1 se sbaglia
## La scia è fatta di punti con l'ora di nascita: la prova fa avanzare il tempo «a mano», senza disegnare i fotogrammi
## in mezzo, e disegna solo quelli da fotografare.

const PASSO: float = 1.0 / 30.0

var _opzioni: Dictionary[String, String] = {}
var _palco: Palco
var _camera: Camera3D
var _nastri: Nastri
var _oggetti: Array[Node3D] = []
var _profilo: ProfiloGrafico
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
	_nastri = Nastri.new()
	add_child(_nastri)
	_nastri.imposta_profilo(_profilo)
	var vp: Viewport = get_viewport()
	vp.scaling_3d_scale = _profilo.scala_3d
	vp.msaa_3d = Viewport.MSAA_2X if _profilo.antialias == 2 else Viewport.MSAA_DISABLED
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if _profilo.antialias in [1, 3] else Viewport.SCREEN_SPACE_AA_DISABLED
	if _opzioni.has("numeri"):
		await _numeri()
		print("NUMERI: ", "tutto a posto" if _errori == 0 else "%d ERRORI" % _errori)
		get_tree().quit(1 if _errori else 0)
		return
	var scelte: PackedStringArray = _opzioni.get("inquadrature", "virata,virata-lato,zero-fumo,zero-caduta,campionario,campionario-vicino,notte").split(",", false)
	for nome: String in scelte:
		await _inquadratura(nome)
	get_tree().quit()


func _inquadratura(nome: String) -> void:
	for o: Node3D in _oggetti:
		o.queue_free()
	_oggetti.clear()
	_nastri.svuota()
	_palco.imposta_suolo(Palco.Suolo.MARE)
	var tempi: PackedFloat64Array
	var passo: Callable
	var vista: Callable
	Mondo.imposta(10.0, 0.0, 0.0)
	match nome:
		"virata", "virata-lato":
			var f4u: Node3D = _modello("res://modelli/f4u.glb", 0.0, 0.0)
			passo = _passo_virata.bind(f4u)
			vista = _vista_virata.bind(f4u, nome == "virata-lato")
			tempi = [3.2]
		"zero-fumo":
			var zero: Node3D = _modello("res://modelli/zero.glb", -90.0, 12.0)
			passo = _passo_zero.bind(zero)
			vista = func(_t: float) -> void:
				var p: Vector3 = zero.position
				_guarda(p + Vector3(26.0, 9.0, 30.0), p + Vector3(-13.0, -1.0, 6.0), 55.0)
			tempi = [3.0]
		"zero-caduta":
			var zero: Node3D = _modello("res://modelli/zero.glb", -90.0, 12.0)
			passo = _passo_zero.bind(zero)
			vista = func(t: float) -> void:
				if t < 6.5:
					var p: Vector3 = zero.position
					_guarda(p + Vector3(60.0, 14.0, 75.0), p + Vector3(-20.0, 16.0, 0.0), 55.0)
				else:
					_guarda(Vector3(330.0, 140.0, 330.0), Vector3(30.0, 115.0, -10.0), 55.0)
			tempi = [5.5, 9.0]
		"campionario", "campionario-vicino":
			passo = _passo_campionario
			var vicino: bool = nome == "campionario-vicino"
			vista = func(t: float) -> void:
				var x: float = -90.0 + 40.0 * t
				if vicino:
					_guarda(Vector3(x - 20.0, 92.0, 62.0), Vector3(x - 20.0, 92.0, 0.0), 50.0)
				else:
					_guarda(Vector3(x - 75.0, 100.0, 210.0), Vector3(x - 75.0, 97.0, 0.0), 45.0)
			tempi = [4.0]
		"notte":
			Mondo.imposta(22.0, 0.0, 0.0)
			var zero: Node3D = _modello("res://modelli/zero.glb", -90.0, 12.0)
			passo = _passo_zero.bind(zero)
			vista = func(_t: float) -> void:
				var p: Vector3 = zero.position
				_guarda(p + Vector3(60.0, 14.0, 75.0), p + Vector3(-20.0, 16.0, 0.0), 55.0)
			tempi = [5.5]
		_:
			push_error("inquadratura sconosciuta: " + nome)
			return
	if _opzioni.has("striscia"):
		tempi = []
		for s: String in _opzioni["striscia"].split(",", false):
			tempi.append(float(s))
	const INIZIO: float = 30.0
	var fatto: float = 0.0
	Mondo.tempo = INIZIO
	passo.call(0.0)
	for quando: float in tempi:
		while fatto + PASSO <= quando + 1e-4:
			fatto += PASSO
			Mondo.tempo = INIZIO + fatto
			passo.call(fatto)
		vista.call(fatto)
		for i: int in 3:
			await get_tree().process_frame
		await _foto("%s-%s-%04.1fs" % [nome, _profilo.nome, quando])


# --- i voli ---------------------------------------------------------------------------------------------------------

## una virata stretta a sinistra, 110 m/s, raggio 190 m, circa 6 g
func _passo_virata(t: float, aereo: Node3D) -> void:
	var raggio: float = 190.0
	var w: float = 110.0 / raggio
	var ang: float = w * t
	var p := Vector3(-raggio + raggio * cos(ang), 130.0 + 4.0 * t, -raggio * sin(ang))
	var avanti := Vector3(-sin(ang), 0.036, -cos(ang)).normalized()
	_assetto(aereo, p, avanti, deg_to_rad(-78.0))
	var forza: float = smoothstep(0.1, 0.9, t)
	_nastri.punto(1, &"condensa", aereo.transform * Vector3(-6.15, 0.02, -1.75), forza)
	_nastri.punto(2, &"condensa", aereo.transform * Vector3(6.15, 0.02, -1.75), forza)


func _vista_virata(_t: float, aereo: Node3D, di_lato: bool) -> void:
	if di_lato:
		_guarda(Vector3(-90.0, 250.0, -40.0), Vector3(-90.0, 130.0, -150.0), 60.0)
	else:
		# la camera che insegue: dietro e un po' fuori dalla virata
		var b: Basis = aereo.transform.basis
		var dietro := Vector3(b.z.x, 0.0, b.z.z).normalized()
		var fuori := dietro.cross(Vector3.UP) * -1.0
		_guarda(aereo.position + dietro * 30.0 + Vector3.UP * 8.0 + fuori * 11.0, aereo.position + Vector3(0.0, -1.0, 0.0) - dietro * 6.0, 65.0)


## lo Zero: vola dritto colpito (fumo scuro), a 3,2 s precipita a spirale con la colonna nera
func _passo_zero(t: float, aereo: Node3D) -> void:
	const COLPITO: float = 3.2
	var p: Vector3
	var avanti: Vector3
	var rollio: float
	var partenza := Vector3(-COLPITO * 85.0, 250.0, 0.0)
	if t <= COLPITO:
		p = partenza + Vector3(85.0 * t, sin(t * 2.0) * 0.6, sin(t * 1.3) * 1.5)
		avanti = Vector3(1.0, 0.0, 0.03 * cos(t * 1.3)).normalized()
		rollio = sin(t * 2.3) * 0.15
	else:
		var u: float = t - COLPITO
		var centro := Vector3(0.0, 0.0, -55.0)
		var r: float = 55.0 - 3.0 * u
		var a: float = u * 1.45
		p = Vector3(centro.x + r * sin(a), 250.0 - 9.0 * u - 2.6 * u * u, centro.z + r * cos(a))
		var p2 := Vector3(centro.x + (r - 0.3) * sin(a + 0.145), 250.0 - 9.0 * (u + 0.1) - 2.6 * pow(u + 0.1, 2.0), centro.z + (r - 0.3) * cos(a + 0.145))
		avanti = (p2 - p).normalized()
		rollio = u * 2.6
	_assetto(aereo, p, avanti, rollio)
	var motore: Vector3 = aereo.transform * Vector3(0.3, 0.1, -3.6)
	if t <= COLPITO:
		_nastri.punto(7, &"fumo_scuro", motore, 1.0)
		if t > 1.5:
			_nastri.punto(8, &"fumo_chiaro", aereo.transform * Vector3(-3.4, 0.1, -1.2), 0.8)
	else:
		_nastri.stacca(7, &"fumo_scuro")
		_nastri.stacca(8, &"fumo_chiaro")
		_nastri.punto(7, &"caduta", motore, 1.0)


## tutti gli stili in fila, visti di lato: dall'alto in basso, nell'ordine della tabella
func _passo_campionario(t: float) -> void:
	var x: float = -90.0 + 40.0 * t
	var i: int = 0
	for r: Dictionary in Nastri.STILI:
		var y: float = 128.0 - 10.5 * i
		if r["nome"] == &"caduta":
			y = 52.0
		_nastri.punto(100 + i, r["nome"], Vector3(x, y, 0.0), 1.0)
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


func _assetto(o: Node3D, p: Vector3, avanti: Vector3, rollio: float) -> void:
	var b: Basis = Basis.looking_at(avanti, Vector3.UP)
	o.transform = Transform3D(b * Basis(Vector3.BACK, -rollio), p)


func _guarda(da: Vector3, verso: Vector3, fov: float) -> void:
	_camera.fov = fov
	_camera.look_at_from_position(da, verso, Vector3.UP)


func _foto(nome: String) -> void:
	if not _opzioni.has("foto"):
		return
	await RenderingServer.frame_post_draw
	var via: String = _opzioni["foto"].path_join(nome + ".png")
	get_viewport().get_texture().get_image().save_png(via)
	print("FOTO ", via, "  chiamate=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		" tratti=", _nastri.tratti(), " scie=", _nastri.vive())


# --- la prova coi numeri ---------------------------------------------------------------------------------------------

func _controlla(vero: bool, testo: String) -> void:
	print(("ok     " if vero else "ERRORE ") + testo)
	if not vero:
		_errori += 1


func chiave_di(m: Color) -> String:
	# stile e seme restano uguali per tutta la scia (i bit dei capi no)
	return "%d %.5f" % [int(m.b) & 7, fposmod(m.b, 1.0)]


func _numeri() -> void:
	_palco.imposta_suolo(Palco.Suolo.NIENTE)
	_guarda(Vector3(0.0, 150.0, 400.0), Vector3(0.0, 100.0, 0.0), 70.0)
	# 40 scie che virano, di tutti gli stili, con stacchi, salti e tempo fermo
	Mondo.tempo = 100.0
	var stili: Array[StringName] = []
	for r: Dictionary in Nastri.STILI:
		stili.append(r["nome"])
	for passo: int in 90:
		var t: float = passo * PASSO
		Mondo.tempo = 100.0 + t
		for c: int in 40:
			var a: float = t * (0.6 + 0.02 * c) + c
			var p := Vector3(cos(a) * (60.0 + 3.0 * c), 60.0 + 2.0 * c + 5.0 * sin(a * 2.0), sin(a) * (60.0 + 3.0 * c))
			if c == 3 and passo > 45:
				p += Vector3(5000.0, 0.0, 0.0)      # teletrasporto
			if c == 4 and passo > 30 and passo < 60:
				continue                             # buco nelle chiamate
			if c == 5:
				p = Vector3(20.0, 40.0, 0.0)         # fermo
			_nastri.punto(c, stili[c % stili.size()], p, 0.9, 1.0 + 0.3 * sin(t))
			if passo % 7 == 0:
				_nastri.punto(c, stili[c % stili.size()], p, 0.9)   # due volte nello stesso istante
		if passo == 70:
			_nastri.stacca(9, stili[9 % stili.size()])
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var con: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_nastri.visible = false
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var senza: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	_nastri.visible = true
	_controlla(con - senza == 1, "chiamate di disegno delle scie: %d (scena con %d, senza %d), %d tratti, %d scie vive" % [con - senza, con, senza, _nastri.tratti(), _nastri.vive()])

	# punti non validi e giunti
	var per_scia: Dictionary = {}
	var cattivi: int = 0
	for i: int in _nastri.tratti():
		var d: Array = _nastri.dati_tratto(i)
		var x: Transform3D = d[0]
		var c: Color = d[1]
		var m: Color = d[2]
		if not (x.basis.x.is_finite() and x.basis.y.is_finite() and x.basis.z.is_finite() and x.origin.is_finite()
				and is_finite(c.r) and is_finite(c.g) and is_finite(c.b) and is_finite(c.a) and is_finite(m.r) and is_finite(m.g)):
			cattivi += 1
		if not per_scia.has(chiave_di(m)):
			per_scia[chiave_di(m)] = []
		(per_scia[chiave_di(m)] as Array).append(d)
	_controlla(cattivi == 0, "tratti con numeri non validi: %d su %d" % [cattivi, _nastri.tratti()])
	var giunti: int = 0
	var staccati: int = 0
	for chiave: String in per_scia:
		var lista: Array = per_scia[chiave]
		lista.sort_custom(func(a: Array, b: Array) -> bool:
			var ca: Color = a[1]
			var cb: Color = b[1]
			return ca.r < cb.r if ca.r != cb.r else ca.g < cb.g)
		for i: int in range(1, lista.size()):
			giunti += 1
			var xa: Transform3D = lista[i - 1][0]
			var xb: Transform3D = lista[i][0]
			var ca: Color = lista[i - 1][1]
			var cb: Color = lista[i][1]
			var ma: Color = lista[i - 1][2]
			var mb: Color = lista[i][2]
			# il capo nuovo di un tratto e il capo vecchio del successivo: posizione, velocità, ora, forza e curva uguali,
			# e i metri di scia ricostruiti come fa lo shader
			var sale: float = float(Nastri.STILI[int(mb.b) & 7]["sale"])
			var metri0: float = mb.r - xb.basis.x.distance_to(xb.basis.z) - sale * (cb.g - cb.r) * 0.6
			if xa.basis.z != xb.basis.x or xa.origin != xb.basis.y or ca.g != cb.r or ca.a != cb.b or ma.a != mb.g or absf(ma.r - metri0) > 0.01:
				staccati += 1
	_controlla(staccati == 0 and giunti > 200, "giunti staccati: %d su %d (%d scie)" % [staccati, giunti, per_scia.size()])

	# il costo di punto() non deve crescere col numero di scie vive
	var poche: float = _costo(1)
	var tante: float = _costo(600)
	_controlla(tante < poche * 1.8 + 1.0, "costo di punto(): %.2f µs con 1 scia viva, %.2f µs con 600 (processore del cloud)" % [poche, tante])
	_nastri.svuota()
	_controlla(_nastri.tratti() == 0 and _nastri.vive() == 0, "svuota() lascia 0 tratti e 0 scie")


# microsecondi per chiamata, la migliore di 5 serie, con «altre» scie vive accanto a quella misurata
func _costo(altre: int) -> float:
	_nastri.svuota()
	Mondo.tempo = 200.0
	for c: int in range(1, altre):
		_nastri.punto(1000 + c, &"fumo_scuro", Vector3(c, 100.0, 0.0))
	var migliore: float = 1e9
	var passo: int = 0
	for serie: int in 5:
		var inizio: int = Time.get_ticks_usec()
		for i: int in 4000:
			passo += 1
			Mondo.tempo = 200.0 + passo * 0.00001
			_nastri.punto(1, &"fumo_scuro", Vector3(passo * 0.001, 90.0, 0.0))
		migliore = minf(migliore, (Time.get_ticks_usec() - inizio) / 4000.0)
	return migliore
