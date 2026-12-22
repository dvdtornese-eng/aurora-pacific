extends SceneTree
## Prova dell'hangar: esce 0 (verde) o 1 (rosso). Va lanciata con immagine (prova.sh), non headless: confronta i pixel.

const FORMATI: Array[Vector2i] = [Vector2i(844, 390), Vector2i(390, 844), Vector2i(1180, 820), Vector2i(1440, 900)]
# margini dell'area sicura in punti (sinistra, sopra, destra, sotto): valori tipici [DA VERIFICARE su apparecchi veri]
const INSETS: Array[Vector4] = [Vector4(47, 0, 47, 21), Vector4(0, 47, 0, 34), Vector4(0, 24, 0, 20), Vector4(0, 0, 0, 0)]

var h: Node3D
var ui: Interfaccia
var sala: Sala
var camera: Camera3D
var errori: int = 0
var controlli: int = 0

func _initialize() -> void:
	_tutto()

func ok(cosa: String, vero: bool, nota: String = "") -> void:
	controlli += 1
	if not vero:
		errori += 1
		print("  ROSSO  %s %s" % [cosa, nota])

func fotogrammi(n: int) -> void:
	for i: int in n:
		await process_frame

func aereo() -> Aereo:
	return h.get("aereo") as Aereo

func finisci_cambio() -> void:
	for i: int in 60:
		if h.get("fase") == 0:
			return
		h.call("avanza", 0.1)

func visibili() -> int:
	var n: int = 0
	for a: Node in get_nodes_in_group("aereo"):
		if (a as Node3D).is_visible_in_tree():
			n += 1
	return n

func foto() -> Image:
	await fotogrammi(3)
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()

func tocco(pos: Vector2, premuto: bool) -> void:
	var e: InputEventMouseButton = InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = premuto
	e.position = pos
	e.global_position = pos
	root.push_input(e, true)

func muovi(pos: Vector2, rel: Vector2) -> void:
	var e: InputEventMouseMotion = InputEventMouseMotion.new()
	e.position = pos
	e.global_position = pos
	e.relative = rel
	e.button_mask = MOUSE_BUTTON_MASK_LEFT
	root.push_input(e, true)

func tasto(codice: Key) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.keycode = codice
	e.pressed = true
	root.push_input(e, true)

func joy(bottone: JoyButton) -> void:
	var e: InputEventJoypadButton = InputEventJoypadButton.new()
	e.button_index = bottone
	e.pressed = true
	root.push_input(e, true)

func tasti_ui() -> Array[Button]:
	var r: Array[Button] = []
	for n: Node in ui.find_children("*", "Button", true, false):
		if not n.is_queued_for_deletion() and (n as Button).is_visible_in_tree():
			r.append(n as Button)
	return r

func _tutto() -> void:
	h = (load("res://hangar.tscn") as PackedScene).instantiate() as Node3D
	root.add_child(h)
	await fotogrammi(3)
	h.set("gira", false)
	h.set_process(false)
	ui = h.get("ui") as Interfaccia
	sala = h.get("sala") as Sala
	camera = h.get("camera") as Camera3D
	root.size = FORMATI[0]
	ui.margini_forzati = INSETS[0]
	await fotogrammi(3)
	h.call("ridisponi")
	h.call("avanza", 0.0)
	print("renderer: %s" % RenderingServer.get_current_rendering_method())
	await _modelli()
	await _comandi()
	await _camera_e_schermo()
	await _livree()
	await _carico()
	await _peso()
	print("%s: %d controlli, %d rossi" % ["VERDE" if errori == 0 else "ROSSO", controlli, errori])
	quit(0 if errori == 0 else 1)

func _modelli() -> void:
	print("MODELLI (misure dai vertici, m)")
	var forme: Dictionary = {}
	for i: int in Dati.AEREI.size():
		var d: Dictionary = Dati.AEREI[i]
		if i > 0:
			h.call("cambia", 1)
			finisci_cambio()
		var a: Aereo = aereo()
		var mis: Vector3 = a.misure()
		ok("%s: aereo giusto in scena" % d["id"], a.dati["id"] == d["id"] and ui.nome.text == d["nome"])
		ok("%s: un solo aereo" % d["id"], visibili() == 1, str(visibili()))
		var apertura: float = d["apertura"]
		var lunga: float = d["lunghezza_vera"]
		var scarto_a: float = (mis.x / apertura - 1.0) * 100.0
		var scarto_l: float = (mis.z / lunga - 1.0) * 100.0
		print("  %s apertura %.2f (scheda %.2f, %+.1f%%)  lunghezza %.2f (vera %.2f, %+.1f%%)" % [d["id"], mis.x, apertura, scarto_a, mis.z, lunga, scarto_l])
		ok("%s: apertura entro 3%%" % d["id"], absf(scarto_a) <= 3.0, "%.1f%%" % scarto_a)
		if d["id"] == "a6m":   # difetto noto del modello nel gioco: non si nasconde, si dichiara (LEGGIMI)
			print("  AVVISO a6m: lunghezza fuori dalla tolleranza del 5%% (%+.1f%%): difetto del .glb del gioco" % scarto_l)
			ok("a6m: lunghezza non peggiorata", scarto_l < 18.0 and scarto_l > -5.0)
		else:
			ok("%s: lunghezza entro 5%%" % d["id"], absf(scarto_l) <= 5.0, "%.1f%%" % scarto_l)
		var basso: float = INF
		for p: Vector3 in a.punti_parcheggio():
			basso = minf(basso, p.y)
		ok("%s: ruote sul pavimento" % d["id"], absf(basso) < 0.2, "%.2f m" % basso)
		var tri: int = 0
		var corpo: MeshInstance3D = Aereo.mesh_di(a.corpo)[0]
		tri = corpo.mesh.surface_get_array_index_len(0) / 3
		forme[tri] = d["id"]
	ok("i tre aerei sono tre modelli diversi (triangoli diversi)", forme.size() == Dati.AEREI.size(), str(forme))

func _comandi() -> void:
	print("COMANDI")
	var parti: int = h.get("indice")
	var prova: Callable = func(nome: String, azione: Callable, passo: int) -> void:
		var prima: int = h.get("indice")
		azione.call()
		finisci_cambio()
		ok(nome, h.get("indice") == posmod(prima + passo, 3) and visibili() == 1, "indice %d -> %d" % [prima, h.get("indice")])
	prova.call("freccia a schermo destra", func() -> void: ui.destra.pressed.emit(), 1)
	prova.call("freccia a schermo sinistra", func() -> void: ui.sinistra.pressed.emit(), -1)
	prova.call("tastiera destra", func() -> void: tasto(KEY_RIGHT), 1)
	prova.call("controller croce sinistra", func() -> void: joy(JOY_BUTTON_DPAD_LEFT), -1)
	prova.call("controller dorsale destra", func() -> void: joy(JOY_BUTTON_RIGHT_SHOULDER), 1)
	var c: Vector2 = root.get_visible_rect().size * Vector2(0.5, 0.45)
	prova.call("strisciata verso sinistra", func() -> void:
		tocco(c, true)
		muovi(c + Vector2(-200, 0), Vector2(-200, 0))
		tocco(c + Vector2(-200, 0), false), 1)
	prova.call("strisciata col dito (evento di tocco)", func() -> void:
		var su: InputEventScreenTouch = InputEventScreenTouch.new()
		su.position = root.get_final_transform() * c
		su.pressed = true
		Input.parse_input_event(su)
		var tr: InputEventScreenDrag = InputEventScreenDrag.new()
		tr.position = root.get_final_transform() * (c + Vector2(200, 0))
		tr.relative = Vector2(200, 0)
		Input.parse_input_event(tr)
		var giu: InputEventScreenTouch = InputEventScreenTouch.new()
		giu.position = tr.position
		giu.pressed = false
		Input.parse_input_event(giu)
		Input.flush_buffered_events(), -1)
	# trascinamento lento: gira la camera, l'aereo resta
	var prima_i: int = h.get("indice")
	var prima_a: float = h.get("imbardata")
	tocco(c, true)
	await create_timer(0.35).timeout
	muovi(c + Vector2(150, 0), Vector2(150, 0))
	tocco(c + Vector2(150, 0), false)
	ok("trascinamento: gira la camera e non cambia aereo", h.get("indice") == prima_i and h.get("fase") == 0 and absf((h.get("imbardata") as float) - prima_a) > 0.5)
	# durante il cambio si vede un solo aereo, e quello di prima esce davvero
	var vecchio: Aereo = aereo()
	h.call("cambia", 1)
	h.call("avanza", 0.2)
	ok("a metà uscita: un solo aereo, spostato di lato", visibili() == 1 and aereo() == vecchio and vecchio.position.distance_to(vecchio.posa_base) > 1.0)
	finisci_cambio()
	# tre richieste di fila: vince l'ultima, un solo aereo
	var i0: int = h.get("indice")
	h.call("cambia", 1)
	h.call("avanza", 0.05)
	h.call("cambia", 1)
	h.call("avanza", 0.4)
	h.call("cambia", 1)
	h.call("cambia", 1)
	finisci_cambio()
	await fotogrammi(2)
	ok("richieste di fila: vince l'ultima", h.get("indice") == posmod(i0 + 4, 3), "%d" % h.get("indice"))
	ok("dopo il cambio: un solo aereo, al suo posto", visibili() == 1 and get_nodes_in_group("aereo").size() == 1 and aereo().position.distance_to(aereo().posa_base) < 0.01)
	h.call("cambia", parti - (h.get("indice") as int))
	finisci_cambio()

func _camera_e_schermo() -> void:
	print("CAMERA E SCHERMO (giro completo, 4 formati, 3 aerei, 3 altezze)")
	var peggio_fov: float = 0.0
	for f: int in FORMATI.size():
		root.size = FORMATI[f]
		ui.margini_forzati = INSETS[f]
		h.call("imposta_modalita", "open")   # con il tasto del carico è il caso più affollato
		await fotogrammi(3)
		h.call("ridisponi")
		var vista: Rect2 = Rect2(Vector2.ZERO, Vector2(FORMATI[f]))
		var m: Vector4 = INSETS[f]
		var sicura: Rect2 = Rect2(m.x, m.y, vista.size.x - m.x - m.z, vista.size.y - m.y - m.w)
		var tasti: Array[Button] = tasti_ui()
		for b: Button in tasti:
			var r: Rect2 = b.get_global_rect()
			ok("%s: tasto «%s» almeno 44×44" % [FORMATI[f], b.text], r.size.x >= 44.0 and r.size.y >= 44.0, str(r.size))
			ok("%s: tasto «%s» dentro l'area sicura" % [FORMATI[f], b.text], sicura.encloses(r), str(r))
		var rett: Array[Rect2] = [ui.targa.get_global_rect()]
		for b: Button in tasti:
			rett.append(b.get_global_rect())
		for i: int in rett.size():
			for j: int in range(i + 1, rett.size()):
				ok("%s: elementi sovrapposti" % FORMATI[f], not rett[i].intersects(rett[j]), "%s %s" % [rett[i], rett[j]])
		for n: int in Dati.AEREI.size():
			h.call("cambia", 1)
			finisci_cambio()
			var fuori_sala: int = 0
			var muri: int = 0
			var tagliati: int = 0
			var coperti: int = 0
			var riempie: float = 0.0
			for alt: float in [0.04, 0.14, 0.5]:
				for g: int in 72:
					h.set("imbardata", deg_to_rad(g * 5.0))
					h.set("beccheggio", alt)
					h.call("inquadra")
					var p: Vector3 = camera.position
					var lim: Vector3 = sala.limiti()
					if absf(p.x) > lim.x + 0.01 or absf(p.z - lim.z) > lim.y + 0.01 or p.y < 0.5 or p.y > sala.dimensioni.y * sala.scala * 0.9:
						fuori_sala += 1
					# nessuna parete del capannone fra l'aereo e la camera
					var inv: Transform3D = sala.edificio.global_transform.affine_inverse()
					if not sala.triangoli_edificio.intersect_segment(inv * Vector3(0.0, 2.0, 0.0), inv * p).is_empty():
						muri += 1
					var minimo: Vector2 = Vector2(INF, INF)
					var massimo: Vector2 = -minimo
					var taglia: bool = false
					var copre: bool = false
					for q: Vector3 in aereo().punti_parcheggio():
						var s: Vector2 = camera.unproject_position(q)
						minimo = minimo.min(s)
						massimo = massimo.max(s)
						if camera.is_position_behind(q) or not vista.has_point(s):
							taglia = true
						for r: Rect2 in rett:
							if r.has_point(s):
								copre = true
					tagliati += 1 if taglia else 0
					coperti += 1 if copre else 0
					riempie = maxf(riempie, (massimo.x - minimo.x) / vista.size.x)
					peggio_fov = maxf(peggio_fov, camera.fov)
			var chi: String = "%dx%d %s" % [FORMATI[f].x, FORMATI[f].y, aereo().dati["id"]]
			ok("%s: camera dentro la sala" % chi, fuori_sala == 0, "%d viste fuori" % fuori_sala)
			ok("%s: camera mai oltre una parete" % chi, muri == 0, "%d viste" % muri)
			ok("%s: aereo intero nello schermo" % chi, tagliati == 0, "%d viste" % tagliati)
			ok("%s: aereo mai sotto targa o tasti" % chi, coperti == 0, "%d viste" % coperti)
			print("  %s: l'aereo arriva a %d%% della larghezza" % [chi, roundi(riempie * 100.0)])
	print("  campo visivo verticale massimo usato: %.0f gradi" % peggio_fov)
	root.size = FORMATI[0]
	ui.margini_forzati = INSETS[0]
	h.set("imbardata", 0.7)
	h.set("beccheggio", 0.14)
	await fotogrammi(3)
	h.call("ridisponi")

func _diversi(a: Image, b: Image, maschera: PackedByteArray, dentro: bool) -> float:
	var n: int = 0
	var tot: int = 0
	for y: int in range(0, a.get_height(), 2):
		for x: int in range(0, a.get_width(), 2):
			var i: int = y * a.get_width() + x
			if (maschera[i] == 1) != dentro:
				continue
			tot += 1
			var p: Color = a.get_pixel(x, y)
			var q: Color = b.get_pixel(x, y)
			if absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.03:
				n += 1
	return float(n) / maxf(1.0, float(tot))

func _livree() -> void:
	print("VERNICE (pixel)")
	h.call("imposta_modalita", "dogfight")
	(sala.polvere.material_override as ShaderMaterial).set_shader_parameter("fermo", 1.0)
	sala.polvere.visible = false
	for n: int in Dati.AEREI.size():
		h.call("cambia", 1)
		finisci_cambio()
		h.call("scegli_livrea", 0)
		h.call("avanza", 0.0)
		ui.visible = false
		var base: Image = await foto()
		# maschera delle parti dipinte: si colorano di magenta piatto (così l'ombra, che non cambia vernice, resta fuori)
		var magenta: StandardMaterial3D = StandardMaterial3D.new()
		magenta.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		magenta.albedo_color = Color(1.0, 0.0, 1.0)
		magenta.disable_fog = true
		magenta.cull_mode = BaseMaterial3D.CULL_DISABLED
		var dipinte: Array[MeshInstance3D] = Aereo.mesh_di(aereo().corpo)
		for m: MeshInstance3D in dipinte:
			m.material_override = magenta
		var segnata: Image = await foto()
		for m: MeshInstance3D in dipinte:
			m.material_override = null
		var maschera: PackedByteArray = PackedByteArray()
		maschera.resize(base.get_width() * base.get_height())
		for y: int in base.get_height():
			for x: int in base.get_width():
				var p: Color = base.get_pixel(x, y)
				var q: Color = segnata.get_pixel(x, y)
				var viola: bool = q.r > 0.5 and q.b > 0.5 and q.g < 0.35
				maschera[y * base.get_width() + x] = 1 if viola and absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.06 else 0
		var id: String = aereo().dati["id"]
		for v: int in range(1, Dati.LIVREE.size()):
			# la vernice si sceglie toccando il campione, come farebbe il giocatore
			ui.campioni[v].pressed.emit()
			var tinta: Image = await foto()
			var su: float = _diversi(base, tinta, maschera, true)
			var fuori: float = _diversi(base, tinta, maschera, false)
			print("  %s %s: cambia il %d%% dei pixel dipinti, l'%.1f%% del resto" % [id, ui.nome_vernice.text, roundi(su * 100.0), fuori * 100.0])
			ok("%s livrea %d cambia l'aereo" % [id, v], su > 0.5, "%.2f" % su)
			ok("%s livrea %d non cambia la sala" % [id, v], fuori < 0.02, "%.3f" % fuori)
		h.call("scegli_livrea", 0)
		var dopo: Image = await foto()
		ok("%s: STANDARD rimette la vernice di partenza" % id, _diversi(base, dopo, maschera, true) < 0.02)
		ui.visible = true
	sala.polvere.visible = true

func _carico() -> void:
	print("CARICO")
	for modo: String in ["dogfight", "open", "attacco", "dogfight"]:
		h.call("imposta_modalita", modo)
		await fotogrammi(2)
		var c_e: int = 0
		for b: Button in tasti_ui():
			if b.is_in_group("tasto_carico") or Dati.CARICHI.has(b.text):
				c_e += 1
		var prima: int = h.get("carico_scelto")
		tasto(KEY_C)
		joy(JOY_BUTTON_X)
		var mosso: bool = h.get("carico_scelto") != prima
		if modo == "dogfight":
			ok("Dogfight: nessun tasto del carico", c_e == 0 and get_nodes_in_group("tasto_carico").is_empty(), str(c_e))
			ok("Dogfight: tastiera e controller non toccano il carico", not mosso)
		else:
			ok("%s: il tasto del carico c'è e funziona" % modo, c_e == 1 and mosso)

func _peso() -> void:
	print("PESO (un fotogramma, ombre comprese; 844x390, interfaccia compresa)")
	for n: int in Dati.AEREI.size():
		h.call("cambia", 1)
		finisci_cambio()
		h.call("avanza", 0.0)
		await foto()
		var tri: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var chiamate: int = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var video: float = Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0
		print("  %s: %d triangoli, %d chiamate di disegno, %.0f MB di memoria video" % [aereo().dati["id"], tri, chiamate, video])
		ok("peso letto", tri > 0 and chiamate > 0)
