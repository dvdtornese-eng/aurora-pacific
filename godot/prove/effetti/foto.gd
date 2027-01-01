extends Node3D
## Le foto degli effetti: cielo e mare veri, la camera ferma, l'effetto che parte all'ora zero e una striscia di istanti.
## Si usa con strumenti/effetti/scatta.sh. Opzioni (dopo `--`):
##   --inquadrature=a,b  --profilo=ultra|high|medium|low|mobile  --foto=CARTELLA (salva NOME-PROFILO.jpg, tutti gli istanti in fila)
##   --colonne=N         istanti per riga (predefinito 3)        --larga=PX  larghezza di ogni istante nella striscia
##   --scatto            ogni istante due volte, con l'origine della scena in due posti: le immagini devono coincidere
##   --ora=21            un'altra ora del giorno             --tipo=b5n  un altro aereo al posto di quello scritto
##   --moto              i pezzi degli aerei stanno dove dicono i conti in GDScript (moto.gd)? Se no, gli spruzzi nascono altrove
##   --giudica           conta i colori: ogni inquadratura con «vede» dice in quale istante ci devono essere fuoco vivo, arancio o fumo scuro
##   --prepara           prima fa la preparazione vera del gioco (interfaccia/attesa/preparazione.gd), poi scrive «INIZIA nome» a ogni inquadratura:
##                       chi conta gli shader compilati sa se uno nasce in battaglia (strumenti/effetti/prova-browser.mjs)
##   --bagliore=1          accende il bagliore a schermo intero anche dove il profilo lo tiene spento (per vedere come cambia i colori)
##   --crudo             senza la correzione dei colori del cielo: per confrontare due renderer sugli effetti e basta
##   --solo=effetti      senza cielo, mare e nuvole (più svelto) --misura    scrive chiamate, triangoli e memoria per ogni istante
## Il tempo del mondo lo muove questa scena a passi di 1/60: fra un istante e l'altro non si disegna niente.

const PEZZI: Array[StringName] = [&"cielo", &"isole", &"oceano", &"nuvole"]
const DT: float = 1.0 / 60.0
const SCATTO_MEDIA: float = 1.2           ## differenza media ammessa fra le due origini (0..255)
## quanta parte dello schermo, in millesimi, deve avere quel colore. Un terzo di quel che si vede quando va bene (Mobile e Chrome, 22/12):
## con le esplosioni nere, la scia sparita o il fumo viola che il browser ha avuto si scende sotto
const VEDE: Dictionary[String, float] = {"fuoco vivo": 0.8, "arancio": 0.8, "fumo scuro": 2.0, "luce calda": 0.05, "cuore di fiamma": 4.0, "scia": 1.0}
const POCO: Dictionary[String, float] = {"fumo scuro": 4.0, "marrone": 25.0, "nero": 1.0, "scia": 0.5, "bianco pieno": 5.0}      ## «poco fumo scuro»: il massimo
const NIENTE: float = 0.01               ## «niente luce calda»: a fuoco finito nel cielo non deve restare neanche una riga di luce

var _opzioni: Dictionary[String, String] = {}
var _effetti: Effetti
var _isole: Node
var _profilo: ProfiloGrafico
var _aerei: Array[Dictionary] = []
var _navi: Array[Nave] = []               ## le muove (e le affonda) la simulazione vera: nucleo/missione/navigazione.gd
var _mare: Battaglia
var _viste: Dictionary[int, VistaMezzo] = {}
var _palco: Node3D = Node3D.new()
var _falliti: int = 0
var _passo: int = 0
var _corpi: int = 0                       ## i pezzi che Jolt ha mosso insieme, al massimo
var _tempi_jolt: Array[float] = []

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_profilo = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	if _opzioni.has("bagliore"):
		_profilo = _profilo.duplicate() as ProfiloGrafico
		_profilo.bagliore = _opzioni["bagliore"] == "1"
	Mondo.scorre = false
	ScenaVolo.applica_profilo(get_viewport(), _profilo)
	get_viewport().use_taa = false      # le immagini singole: l'antialias temporale ricorda quelle prima
	add_child(_palco)
	Mondo.origine_spostata.connect(func(_s: Vector3) -> void: _palco.position = -Mondo.origine)
	if _opzioni.get("solo", "") != "effetti":
		for nome: StringName in PEZZI:
			_monta(nome)
	if _opzioni.has("crudo") and has_node(^"Cielo"):
		(get_node(^"Cielo").get(&"_ambiente") as Environment).adjustment_enabled = false
	_effetti = _monta(&"effetti") as Effetti
	_effetti.metti_viste(_viste)
	_effetti.chiazze.metti_oceano(get_node_or_null(^"Oceano"))
	_effetti._isole = _isole
	_effetti.rovesci.nuvole = get_node_or_null(^"Nuvole")
	if _opzioni.has("moto"):
		await _prova_moto()
		print("MOTO: %s" % ("FAIL" if _falliti > 0 else "PASS"))
		get_tree().quit(1 if _falliti > 0 else 0)
		return
	if _opzioni.has("prepara"):
		await _prepara_tutto()
	await _giro()
	for che: String in ["scatto", "giudica"]:
		if _opzioni.has(che):
			print("%s: %s" % [che.to_upper(), "FAIL" if _falliti > 0 else "PASS"])
	get_tree().quit(1 if _falliti > 0 else 0)


# quel che il gioco disegna di nascosto prima di far volare: solo i passi del volo, con la missione di partenza e gli aerei che qui ci sono
func _prepara_tutto() -> void:
	var p := Preparazione.new()
	add_child(p)
	p.elenca(StringName(_opzioni.get("missione", "op3-g1")), false, true)
	SchedaMezzo.ripieghi = p._missione.get("ripiego_modelli", {})
	p.passi.assign(p.passi.filter(func(x: Dictionary) -> bool:
		var cosa: PackedStringArray = (x["chiave"] as String).split(":")
		if cosa[0] == "mezzo":
			var s: SchedaMezzo = SchedaMezzo.di(StringName(cosa[1].get_slice("|", 0)), &"aereo")
			return s != null and ResourceLoader.exists(s.scena)
		return not cosa[0] in ["carica", "ordigno"] and cosa[1] != "isole"))
	await p.esegui()
	print("PREPARATI ", ", ".join(p.passi.map(func(x: Dictionary) -> String: return "%s %d ms" % [x["chiave"], p.tempi.get(x["chiave"], 0)])))
	p.queue_free()
	for i: int in 3:                    # cielo, mare e nuvole di questa scena: ci sono già prima di ogni effetto
		await RenderingServer.frame_post_draw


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


## in volo il tempo di chi sta dentro un rovescio si rifà a ogni fotogramma disegnato
func _process(_delta: float) -> void:
	if _effetti != null:
		_effetti.rovesci.fotogramma()


func _giro() -> void:
	var tutte: Array = JSON.parse_string(FileAccess.get_file_as_string("res://prove/effetti/inquadrature.json"))
	var scelte: PackedStringArray = _opzioni.get("inquadrature", "").split(",", false)
	var note: Dictionary[String, Dictionary] = {}
	for q: Dictionary in tutte:
		note[q["nome"]] = q
		if q.has("come"):                 # stessa scena, un altro punto di vista
			q.merge(note[q["come"]])
		if not scelte.is_empty() and not scelte.has(q["nome"]):
			continue
		if _opzioni.has("ora"):
			q["ora"] = _opzioni["ora"].to_float()
		for a: Dictionary in q.get("aerei", []) if _opzioni.has("tipo") else []:
			a["tipo"] = _opzioni["tipo"]
		if _opzioni.has("prepara"):
			print("INIZIA ", q["nome"])
		var foto: Array[Image] = await _striscia(q, Vector3.ZERO)
		if _opzioni.has("scatto"):
			var altre: Array[Image] = await _striscia(q, Vector3(1100.0, 0.0, -1100.0))
			for i: int in foto.size():
				var d: float = _diversa(foto[i], altre[i])
				_falliti += 0 if d <= SCATTO_MEDIA else 1
				print("%s  scatto «%s» istante %d: differenza media %.3f su 255" % ["ok  " if d <= SCATTO_MEDIA else "NO  ", q["nome"], i, d])
		if _opzioni.has("giudica"):
			_giudica(q, foto)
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
	_effetti.rovesci.prepara({"rovesci": q.get("rovesci", 0)})
	_prepara_aerei(q)
	_prepara_navi(q)
	_prepara_terra(q)
	_effetti.aerei.giocatore = int(q.get("giocatore", -1))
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
			if q.get("fisica", false):
				await _passo_di_jolt()
		if q.has("stacco") and istante >= float(q["stacco"]["t"]):         # la ripresa cambia di colpo, come quando il gioco mostra un abbattimento
			q.merge(q["stacco"], true)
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


# i pezzi che toccano li muove Jolt: un suo passo per ogni passo di qui, senza disegnare, e quanto ci mette (contano i passi uno dietro
# l'altro nello stesso fotogramma)
func _passo_di_jolt() -> void:
	RenderingServer.render_loop_enabled = false
	PhysicsServer3D.set_active(true)
	Engine.physics_ticks_per_second = 480
	Engine.max_physics_steps_per_frame = 32
	Engine.time_scale = 8.0
	var prima: Array[int] = [Engine.get_process_frames(), Time.get_ticks_usec()]
	await get_tree().physics_frame
	if _effetti.rottami.fisica.corpi.size() >= 4 and Engine.get_process_frames() == prima[0]:
		_tempi_jolt.append((Time.get_ticks_usec() - prima[1]) / 1000.0)
	_corpi = maxi(_corpi, _effetti.rottami.fisica.corpi.size())
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 4
	Engine.time_scale = 1.0
	PhysicsServer3D.set_active(false)
	RenderingServer.render_loop_enabled = true


func _giudica(q: Dictionary, foto: Array[Image]) -> void:
	if q.get("fisica", false):
		var media: float = 0.0
		for t: float in _tempi_jolt:
			media += t / _tempi_jolt.size()
		_falliti += 0 if _corpi > 0 else 1        # un motore senza Jolt lascerebbe i pezzi attraversare tutto, in silenzio
		print("%s  %s: Jolt muove %d pezzi insieme, %.2f ms a passo in media" % ["ok  " if _corpi > 0 else "NO  ", q["nome"], _corpi, media])
		_corpi = 0
		_tempi_jolt.clear()
	var vede: Dictionary = q.get("vede", {})
	for i: String in vede:
		var cosa: String = vede[i]
		var via: bool = cosa.begins_with("niente ")
		var poco: bool = cosa.begins_with("poco ")
		cosa = cosa.trim_prefix("niente ").trim_prefix("poco ")
		var tetto: float = POCO[cosa] if poco else NIENTE
		var quanto: float = _scia(foto[int(i)], foto.back()) if cosa == "scia" else _colore(foto[int(i)], cosa)
		var basta: bool = quanto <= tetto if via or poco else quanto >= VEDE[cosa]
		_falliti += 0 if basta else 1
		if via or poco:
			print("%s  %s, dopo %.2f s: %s su %.3f millesimi dello schermo (al massimo %.2f)" % ["ok  " if basta else "NO  ", q["nome"], q["tempi"][int(i)], cosa, quanto, tetto])
			continue
		print("%s  %s, dopo %.2f s: %s su %.1f millesimi dello schermo (almeno %.1f)" % ["ok  " if basta else "NO  ", q["nome"], q["tempi"][int(i)], cosa, quanto, VEDE[cosa]])


# quanti punti su mille sono più chiari che nell'ultima foto, a cielo pulito: è il fumo lasciato dai colpi. Si guarda la metà alta e i primi tre
# quarti della larghezza: sotto si muove il mare, a destra l'elica
func _scia(im: Image, pulito: Image) -> float:
	var quanti: int = 0
	var l: int = im.get_width() * 3 / 4
	var h: int = im.get_height() / 2
	for y: int in h:
		for x: int in l:
			quanti += int(im.get_pixel(x, y).r - pulito.get_pixel(x, y).r > 0.06)
	return quanti * 1000.0 / (im.get_width() * im.get_height())


# quanti punti su mille hanno quel colore. Nuvole, cielo e mare non ne hanno nessuno: sono grigi chiari o blu
func _colore(im: Image, cosa: String) -> float:
	var d: PackedByteArray = im.get_data()
	var quanti: int = 0
	var passo: int = 3 if cosa == "luce calda" else 12       # un punto su quattro; un tracciante è sottile, e si contano tutti
	for i: int in range(0, d.size(), passo):
		var r: int = d[i]
		var g: int = d[i + 1]
		var b: int = d[i + 2]
		match cosa:
			"fuoco vivo": quanti += int(r > 225 and g > 190 and b < r - 25)
			"arancio": quanti += int(r > 190 and g > 60 and g < 170 and b < 90)
			"fumo scuro": quanti += int(maxi(maxi(r, g), b) < 110 and absi(b - r) < 35)   # 23/12: col cielo nuovo il sole batte di più sul fumo (era 95)
			"nero": quanti += int(maxi(maxi(r, g), b) < 45)     # una zolla ritagliata, non fumo
			"bianco pieno": quanti += int(mini(mini(r, g), b) > 224)     # una colonna d'acqua senza pieghe: prima del 28/12 erano 22-33 millesimi, ora 1
			"cuore di fiamma": quanti += int(r > 235 and g > 150 and b < 190 and b < r - 50)
			"marrone": quanti += int(r > 45 and r < 170 and r > b * 1.9 and g < r * 0.62)     # i fili scuri nel fuoco, che da vicino lo fanno sembrare marmo
			"luce calda": quanti += int(r > 150 and r > b + 20)          # contro il cielo: più rosso che azzurro
	return quanti * 1000.0 * passo / d.size()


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
		if ev.tipo == Evento.Tipo.ESPLOSIONE and m is Installazione:
			m.vivo = false
		if ev.tipo == Evento.Tipo.NAVE_AFFONDA:
			(m as Nave).affonda = true
			(m as Nave).affonda_da = _passo
			(m as Nave).affonda_come = ev.nome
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


func _prepara_navi(q: Dictionary) -> void:
	_navi.clear()
	_mare = Battaglia.new()
	for d: Dictionary in q.get("navi", []):
		var n := Nave.new()
		n.id = int(d["id"])
		n.tipo = StringName(d["tipo"])
		n.squadra = int(d.get("squadra", Mezzo.USA))
		n.classe = StringName(d.get("classe", "portaerei"))
		n.rotta = deg_to_rad(d.get("rotta", 0.0))
		n.rotta_ordinata = n.rotta
		n.nodi = d.get("nodi", 0.0)
		n.nodi_ordinati = n.nodi
		n.illuminata = d.get("illuminata", false)
		n.pos = _v(q.get("centro", [0, 0, 0])) + _v(d["pos"])
		Navigazione.posa(n, 0.0, _mare.mare_mosso)
		var v := VistaNave.new()
		_palco.add_child(v)
		v.prepara(n, _profilo)
		v.disegna(1.0, DT)
		_viste[n.id] = v
		_navi.append(n)
		var oceano: Node = get_node_or_null(^"Oceano")
		if oceano != null:
			oceano.call(&"aggiungi_scafo", v, n.lunga(), n.larga(), n.nodi)


# bersagli a terra e batterie contraeree: gli stessi oggetti della simulazione, fermi
func _prepara_terra(q: Dictionary) -> void:
	for d: Dictionary in q.get("terra", []):
		var m: Mezzo
		if d.has("arma"):
			m = Batteria.new()
			(m as Batteria).arma = StringName(d["arma"])
			(m as Batteria).a_tutti = true
			(m as Batteria).accesa = d.get("accesa", false)
		else:
			m = Installazione.new()
			m.tipo = StringName(d["tipo"])
			m.vivo = d.get("in_piedi", false)
			(m as Installazione).brucia = StringName(d.get("brucia", "nero"))
		m.id = int(d["id"])
		m.pos = _v(q.get("centro", [0, 0, 0])) + _v(d["pos"])
		m.assetto = Quaternion(Vector3.UP, -deg_to_rad(d.get("rotta", 0.0)))
		var v := VistaTerra.new()
		_palco.add_child(v)
		v.prepara(m, _profilo)
		_viste[m.id] = v


func _muovi(dt: float, t: float) -> void:
	_mare.passo_n = _passo
	for n: Nave in _navi:
		Navigazione.passo(_mare, n, dt)
		_viste[n.id].passo_fatto()
		_viste[n.id].disegna(1.0, dt)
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


# lo shader e moto.gd fanno gli stessi conti due volte: si disegna un pezzo solo, rimpicciolito attorno al suo perno, e si guarda se cade
# sul punto dove lo mette moto.gd
func _prova_moto() -> void:
	var centro: Vector3 = Vector3(9000.0, 420.0, -7000.0)
	Mondo.metti_origine(centro)
	_palco.position = -Mondo.origine
	_prepara_aerei({"centro": [centro.x, centro.y, centro.z], "aerei": [{"tipo": "a6m", "squadra": 0, "pos": [0, 0, 0], "vel": [30, 0, -100]}]})
	_palco.visible = false
	var fondo := Environment.new()
	fondo.background_mode = Environment.BG_COLOR
	fondo.background_color = Color(0.0, 1.0, 0.0)
	_camera.environment = fondo
	_camera.fov = 45.0
	var t: Rottami.Tipo = _effetti.rottami.tipo_di(_viste[1])
	(t.nodo.material_override as ShaderMaterial).set_shader_parameter(&"solo_perni", 0.25)
	for quale: String in ["ala_dx", "deriva", "motore_sx", "punta_sx"]:
		for eta: float in [0.4, 2.5, 6.0]:
			for insieme: bool in [false, true]:
				_effetti.svuota()
				Mondo.tempo = 100.0
				var pezzi: int = t.maschera([quale])
				var posa: Transform3D = Transform3D((_viste[1].mezzo as Aereo).assetto, centro)
				var id: int = _effetti.rottami.stacca(t, posa, Vector3(30.0, 0.0, -100.0), 11, pezzi) if insieme else _effetti.rottami.esplodi(t, posa, Vector3(30.0, 0.0, -100.0), 11, pezzi)
				Mondo.tempo = 100.0 + eta
				_effetti.fotogramma(DT)
				var dove: Vector3 = Mondo.in_scena(_effetti.rottami.dove(id, t.nomi.find(quale), Mondo.tempo))
				# la camera guarda un punto di fianco: se il pezzo fosse sempre al centro la prova passerebbe per caso
				_camera.look_at_from_position(dove + Vector3(5.0, 3.0, 9.0), dove + Vector3(1.2, -0.7, 0.0), Vector3.UP)
				for i: int in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				var im: Image = get_viewport().get_texture().get_image()
				# l'interfaccia ha le sue misure, la foto le sue: si confrontano le frazioni di schermo
				var atteso: Vector2 = _camera.unproject_position(dove) / get_viewport().get_visible_rect().size * Vector2(im.get_size())
				var scarto: float = _macchia(im).distance_to(atteso) / im.get_height()
				_falliti += 0 if scarto < 0.05 else 1
				print("%s  moto %s dopo %.1f s%s: scarto %.3f dell'altezza" % ["ok  " if scarto < 0.05 else "NO  ", quale, eta, " (col gruppo)" if insieme else "", scarto])


# il centro di ciò che non è fondo verde
func _macchia(im: Image) -> Vector2:
	var somma: Vector2 = Vector2.ZERO
	var quanti: int = 0
	for y: int in range(0, im.get_height(), 2):
		for x: int in range(0, im.get_width(), 2):
			var c: Color = im.get_pixel(x, y)
			if c.g < 0.6 or c.r > 0.4 or c.b > 0.4:
				somma += Vector2(x, y)
				quanti += 1
	return somma / quanti if quanti > 0 else Vector2(INF, INF)


func _diversa(a: Image, b: Image) -> float:
	var pa: PackedByteArray = a.get_data()
	var pb: PackedByteArray = b.get_data()
	var somma: int = 0
	for i: int in range(0, pa.size(), 5):
		somma += absi(pa[i] - pb[i])
	return float(somma) / (pa.size() / 5.0)


func _v(a: Array) -> Vector3:
	return Vector3(a[0], a[1], a[2])
