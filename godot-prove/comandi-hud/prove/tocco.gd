extends SceneTree
## (c) Eventi veri (Input.parse_input_event) sulla scena principale: due e tre dita insieme, mouse e tastiera.

## principale.gd nomina l'autoload, quindi qui si carica solo a gioco avviato (niente preload).
const Hud := preload("res://hud.gd")

var _c: Node
var _hud: Hud
var _errori: int = 0
var _fatti: int = 0
var _azioni: PackedStringArray = PackedStringArray()
var _dietro: Array[bool] = []


func _ok(nome: String, si: bool) -> void:
	_fatti += 1
	if not si:
		_errori += 1
		printerr("ROSSO " + nome)


func _manda(e: InputEvent) -> void:
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _dito(indice: int, p: Vector2, giu: bool, annullato: bool = false) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = indice
	e.position = p
	e.pressed = giu
	e.canceled = annullato
	_manda(e)


func _striscia(indice: int, p: Vector2) -> void:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = indice
	e.position = p
	_manda(e)


func _tasto(codice: Key, giu: bool) -> void:
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = codice
	e.keycode = codice
	e.pressed = giu
	_manda(e)


func _centro(nome: String) -> Vector2:
	return _hud.pezzo(nome).get_global_rect().get_center()


func _leggi() -> Dictionary:
	return _c.leggi({"id": 1, "passo": 100, "fermoFino": 0})


func _initialize() -> void:
	await process_frame
	create_timer(30.0).timeout.connect(func() -> void: quit(2))
	root.size = Vector2i(390, 844)
	var scena: Node = (load("res://principale.tscn") as PackedScene).instantiate()
	root.add_child(scena)
	for i: int in 3:
		await process_frame
	_c = root.get_node("Comandi")
	_hud = scena.get_node("Hud")
	_c.azione_interfaccia.connect(func(n: String) -> void: _azioni.append(n))
	_c.guarda_dietro.connect(func(s: bool) -> void: _dietro.append(s))
	_ok("la vista è 390x844", root.get_visible_rect().size == Vector2(390, 844))

	# il contratto: il volo legge a ogni passo di fisica
	var prima: int = scena.get("passo")
	for i: int in 4:
		await physics_frame
	_ok("una lettura a ogni passo di fisica", int(scena.get("passo")) > prima and (scena.get("ultimo_comando") as Dictionary).has("sx") and (scena.get("ultimo_comando") as Dictionary).has("b"))
	scena.set_physics_process(false)

	var base: int = 8 | 16   # facile, autofuoco
	var r: Dictionary = _leggi()
	_ok("a riposo", r["sx"] == 0 and r["sy"] == 0 and r["b"] == base)

	# pollice sinistro: lo stick nasce dove si appoggia
	var p: Vector2 = Vector2(90, 450)
	_dito(0, p, true)
	_ok("stick visibile sotto il pollice", _hud.stick.visible and _hud.stick.get_global_rect().get_center().distance_to(p) < 0.1)
	_striscia(0, p + Vector2(32, -32))
	r = _leggi()
	_ok("metà stick in alto a destra = 31, 31 (%s)" % r, r["sx"] == 31 and r["sy"] == 31 and r["b"] == base)

	# secondo e terzo dito: fuoco e turbo insieme allo stick
	_dito(1, _centro("FUOCO"), true)
	r = _leggi()
	_ok("due pollici: stick e fuoco", r["sx"] == 31 and r["b"] == base | 1)
	_dito(2, _centro("TURBO"), true)
	r = _leggi()
	_ok("tre dita: stick, fuoco, turbo", r["sx"] == 31 and r["b"] == base | 1 | 2)
	_striscia(0, p + Vector2(64, 0))
	_striscia(1, _centro("FUOCO") + Vector2(-150, -200))   # il dito del fuoco scivola fuori: resta suo
	r = _leggi()
	_ok("il dito sul pulsante scivola e continua a sparare", r["sx"] == 100 and r["sy"] == 0 and r["b"] == base | 1 | 2)
	_dito(1, Vector2(100, 100), false)
	_dito(2, _centro("TURBO"), false)
	r = _leggi()
	_ok("lasciati i pulsanti, lo stick resta", r["sx"] == 100 and r["b"] == base)
	_dito(1, _centro("FRENO"), true)
	_ok("freno tenuto", _leggi()["b"] == base | 4 and _leggi()["b"] == base | 4)
	_dito(1, _centro("FRENO"), false, true)
	_ok("tocco annullato dal sistema = lasciato", _leggi()["b"] == base)

	# comandi a una lettura
	for voce: Array in [["manovra", 32], ["carrello", 1024], ["ordini", 2048], ["bomba", 4096], ["grappolo", 8192], ["razzi", 16384], ["posto", 0]]:
		_dito(1, _centro(voce[0]), true)
		var uno: int = _leggi()["b"]
		var due: int = _leggi()["b"]
		_ok("%s vale una lettura sola" % voce[0], uno == base | int(voce[1]) and due == base)
		_dito(1, _centro(voce[0]), false)

	# oltre il raggio lo stick segue il pollice
	_striscia(0, p + Vector2(200, 0))
	_ok("lo stick insegue il pollice", _leggi()["sx"] == 100 and absf(_hud.stick.get_global_rect().get_center().x - (p.x + 120.0)) < 0.1)
	_dito(0, p + Vector2(200, 0), false)
	r = _leggi()
	_ok("pollice alzato: stick via", r["sx"] == 0 and not _hud.stick.visible)

	# doppio tocco a destra nello spazio libero
	var libero: Vector2 = Vector2(300, 250)
	for i: int in 2:
		_dito(3, libero, true)
		_dito(3, libero, false)
	_ok("doppio tocco = acrobazia", _leggi()["b"] == base | 32 and _leggi()["b"] == base)

	# pausa, visuale, guarda dietro (non entrano nel comando)
	_dito(1, _centro("pausa"), true)
	_dito(1, _centro("pausa"), false)
	_dito(1, _centro("vista"), true)
	_dito(1, _centro("vista"), false)
	_dito(1, _centro("vista"), true)
	await create_timer(0.7).timeout
	_dito(1, _centro("vista"), false)
	_dito(1, _centro("dietro"), true)
	_dito(1, _centro("dietro"), false)
	_ok("pausa, VIEW breve e lunga (%s)" % _azioni, _azioni == PackedStringArray(["posto", "pausa", "vista_dopo", "vista_dietro"]))
	_ok("LOOK BACK finché si tiene", _dietro == [true, false])
	_ok("e il comando resta pulito", _leggi()["b"] == base)

	# tastiera vera
	_tasto(KEY_LEFT, true)
	_tasto(KEY_SPACE, true)
	r = _leggi()
	_ok("tastiera: freccia e spazio", r["sx"] == -100 and r["b"] == base | 1)
	_tasto(KEY_LEFT, false)
	_tasto(KEY_SPACE, false)
	_ok("tastiera lasciata", _leggi() == {"sx": 0, "sy": 0, "b": base})

	# mouse come cloche (puntatore libero, come dove non si può bloccare)
	_c.senza_blocco = true
	var mm: InputEventMouseMotion = InputEventMouseMotion.new()
	mm.position = Vector2(195, 422)
	_manda(mm)
	_leggi()
	mm = InputEventMouseMotion.new()
	mm.position = Vector2(390, 422)
	mm.relative = Vector2(195, 0)
	_manda(mm)
	r = _leggi()
	_ok("mouse tutto a destra (%s)" % r, r["sx"] == 100 and r["sy"] == 0 and r["b"] == base | 128)
	var mb: InputEventMouseButton = InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	mb.position = Vector2(100, 250)   # spazio libero
	mb.pressed = true
	_manda(mb)
	_ok("clic = fuoco", _leggi()["b"] == base | 128 | 1)
	mb = mb.duplicate()
	mb.pressed = false
	_manda(mb)
	_c.senza_blocco = false

	# mancino: tutto specchiato
	_c.azzera()
	_hud.mancino = true
	_hud.disponi()
	_c.opzioni["mancino"] = true
	_c.registra_pulsanti(_hud.pulsanti())
	await process_frame
	_ok("mancino: FIRE a sinistra", _centro("FUOCO").x < 195.0)
	_dito(0, Vector2(300, 450), true)
	_striscia(0, Vector2(236, 450))
	_dito(1, _centro("FUOCO"), true)
	r = _leggi()
	_ok("mancino: stick a destra e fuoco a sinistra", r["sx"] == -100 and r["b"] == base | 1)
	_dito(0, Vector2(236, 450), false)
	_dito(1, _centro("FUOCO"), false)

	print("tocco: %d controlli, %d errori" % [_fatti, _errori])
	quit(0 if _errori == 0 else 1)
