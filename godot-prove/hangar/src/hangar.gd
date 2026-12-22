extends Node3D
## L'hangar come scena 3D: camera che orbita (dito, mouse, levetta), aereo che esce e quello nuovo che entra,
## vernice sul posto. «modalita» decide se il carico è previsto: "dogfight" no, "open" e "attacco" sì.

const ANGOLO_PARTENZA: float = 0.7
const ESCE: float = 0.34
const ENTRA: float = 0.6
const GIRO: float = 0.12      # rad/s quando gira da sola
const PAUSA: float = 2.6      # s fermi dopo un tocco

@export var modalita: String = "dogfight"

var sala: Sala
var camera: Camera3D
var ui: Interfaccia
var aereo: Aereo
var indice: int = 0
var voluto: int = 0
var livree: Array[int] = [0, 0, 0]   # una scelta per aereo
var carico_scelto: int = 0
var imbardata: float = ANGOLO_PARTENZA
var beccheggio: float = 0.14
var gira: bool = true
var verso: int = 1
var fase: int = 0             # 0 fermo, 1 esce, 2 entra
var _t: float = 0.0
var _scarto: float = 0.0      # spostamento laterale durante il cambio
var _fuori: float = 40.0
var _pausa: float = 0.0
var _premuto: bool = false
var _inizio: Vector2
var _inizio_ms: int = 0
var _imbardata_prima: float = 0.0

func _ready() -> void:
	get_window().content_scale_factor = maxf(1.0, DisplayServer.screen_get_scale())
	sala = Sala.new()
	add_child(sala)
	camera = Camera3D.new()
	camera.near = 0.3
	camera.far = 900.0
	add_child(camera)
	var strato: CanvasLayer = CanvasLayer.new()
	add_child(strato)
	ui = Interfaccia.new()
	strato.add_child(ui)
	ui.cambia.connect(cambia)
	ui.vernice.connect(scegli_livrea)
	ui.vola.connect(func() -> void: print("VOLA: %s, vernice %d, carico %s" % [Dati.AEREI[indice]["id"], livree[indice], Dati.CARICHI[carico_scelto] if carico_previsto() else "nessuno"]))
	ui.carico.connect(prossimo_carico)
	get_viewport().size_changed.connect(ridisponi)
	_monta(0)
	ui.carico_previsto(carico_previsto())
	ridisponi()

func carico_previsto() -> bool:
	return modalita == "open" or modalita == "attacco"

func imposta_modalita(m: String) -> void:
	modalita = m
	ui.carico_previsto(carico_previsto())
	inquadra()

func prossimo_carico() -> void:
	if not carico_previsto():
		return
	carico_scelto = (carico_scelto + 1) % Dati.CARICHI.size()
	ui.tasto_carico.text = Dati.CARICHI[carico_scelto]

func ridisponi() -> void:
	ui.impagina()
	inquadra()

## Chiede l'aereo accanto. Vince sempre l'ultima richiesta: il modello si monta quando quello di prima è uscito.
func cambia(dove: int) -> void:
	verso = 1 if dove > 0 else -1
	voluto = posmod(voluto + dove, Dati.AEREI.size())
	_pausa = PAUSA
	if fase != 1:
		fase = 1
		_t = 0.0

func scegli_livrea(i: int) -> void:
	livree[indice] = posmod(i, Dati.LIVREE.size())
	aereo.vesti(livree[indice])
	ui.mostra(aereo.dati, livree[indice])
	_pausa = PAUSA

func _monta(i: int) -> void:
	if aereo != null:
		aereo.visible = false
		remove_child(aereo)
		aereo.queue_free()
	indice = i
	aereo = Aereo.new()
	aereo.prepara(Dati.AEREI[i])
	add_child(aereo)
	aereo.vesti(livree[i])
	ui.mostra(aereo.dati, livree[i])
	sala.posa_pedana(maxf(aereo.misure().x, aereo.misure().z) * 1.12)

## La camera: tiene l'aereo intero nel rettangolo libero, ingrandisce la sala se serve, non ne esce mai
func inquadra() -> void:
	if aereo == null:
		return
	var d: Vector2 = camera.get_viewport().get_visible_rect().size
	var punti: PackedVector3Array = aereo.punti_parcheggio()
	var centro: AABB = AABB(punti[0], Vector3.ZERO)
	for p: Vector3 in punti:
		centro = centro.expand(p)
	var mira: Vector3 = centro.get_center()
	var muso: float = Aereo.DIREZIONE + PI
	var a: float = muso + imbardata
	var indietro: Vector3 = Vector3(sin(a) * cos(beccheggio), sin(beccheggio), cos(a) * cos(beccheggio))
	var destra: Vector3 = Vector3.UP.cross(indietro).normalized()
	var su: Vector3 = indietro.cross(destra)
	# quanta parte di mezzo schermo è libera in ogni direzione (l'interfaccia sta fuori)
	var r: Rect2 = ui.libero
	var sx: float = maxf(0.2, 1.0 - 2.0 * r.position.x / d.x)
	var dx: float = maxf(0.2, 2.0 * r.end.x / d.x - 1.0)
	var alto: float = maxf(0.2, 1.0 - 2.0 * r.position.y / d.y)
	var basso: float = maxf(0.2, 2.0 * r.end.y / d.y - 1.0)
	var fov: float = 40.0 if d.x >= d.y else 56.0
	var tv: float = tan(deg_to_rad(fov) * 0.5)
	var th: float = tv * d.x / d.y
	var dist: float = 8.0
	for p: Vector3 in punti:
		var q: Vector3 = p - mira
		var lato: float = q.dot(destra)
		var vert: float = q.dot(su)
		var vicino: float = q.dot(indietro)
		dist = maxf(dist, vicino + absf(lato) / (th * (dx if lato > 0.0 else sx) * 0.97))
		dist = maxf(dist, vicino + absf(vert) / (tv * (alto if vert > 0.0 else basso) * 0.95))
	# la sala si sceglie sull'aereo: un po' più grande se lo schermo stretto chiede distanza, mai oltre 1,5 volte
	var base: float = maxf(Sala.SCALA_MIN, (aereo.dati["apertura"] as float) * 0.075)
	var serve: float = dist / (Sala.MARGINE * 0.5 * sala.dimensioni.x)
	var k: float = clampf(serve, base, base * 1.5)
	if not is_equal_approx(k, sala.scala):
		sala.imposta_scala(k)
	var lim: Vector3 = sala.limiti()
	var massimo: float = INF
	if absf(indietro.x) > 1e-4:
		massimo = minf(massimo, (lim.x - signf(indietro.x) * mira.x) / absf(indietro.x))
	if absf(indietro.z) > 1e-4:
		var muro: float = lim.z + signf(indietro.z) * lim.y
		massimo = minf(massimo, (muro - mira.z) * signf(indietro.z) / absf(indietro.z))
	var reale: float = minf(dist, massimo)
	if reale < dist - 0.01:   # parete vicina: la camera si ferma lì e allarga il campo
		var serve_tv: float = tv
		for p: Vector3 in punti:
			var q: Vector3 = p - mira
			var fondo: float = maxf(1.0, reale - q.dot(indietro))
			var lato: float = q.dot(destra)
			var vert: float = q.dot(su)
			serve_tv = maxf(serve_tv, absf(vert) / (fondo * (alto if vert > 0.0 else basso) * 0.95))
			serve_tv = maxf(serve_tv, absf(lato) / (fondo * (dx if lato > 0.0 else sx) * 0.97) * d.y / d.x)
		tv = serve_tv
	camera.fov = minf(100.0, rad_to_deg(atan(tv)) * 2.0)
	camera.position = mira + indietro * reale
	camera.look_at(mira)
	_fuori = 1.3 * (reale * tv * d.x / d.y + maxf(aereo.misure().x, aereo.misure().z) * 0.5)

func _process(dt: float) -> void:
	if _pausa > 0.0:
		_pausa -= dt
	elif gira and not _premuto and fase == 0:
		imbardata += GIRO * dt
	var levetta: Vector2 = Vector2.ZERO
	for p: int in Input.get_connected_joypads():
		for asse: int in [JOY_AXIS_LEFT_X, JOY_AXIS_RIGHT_X]:
			if absf(Input.get_joy_axis(p, asse)) > 0.2:
				levetta.x += Input.get_joy_axis(p, asse)
		if absf(Input.get_joy_axis(p, JOY_AXIS_RIGHT_Y)) > 0.2:
			levetta.y += Input.get_joy_axis(p, JOY_AXIS_RIGHT_Y)
	if levetta != Vector2.ZERO:
		orbita(-levetta.x * 1.8 * dt, levetta.y * 0.9 * dt)
	avanza(dt)

## il cambio d'aereo (usata anche dalle prove, con dt scelto)
func avanza(dt: float) -> void:
	if fase == 1:
		_t += dt
		var u: float = minf(1.0, _t / ESCE)
		_scarto = -verso * _fuori * u * u * u
		if u >= 1.0:
			if voluto != indice:
				_monta(voluto)
			fase = 2
			_t = 0.0
	elif fase == 2:
		_t += dt
		var u: float = minf(1.0, _t / ENTRA)
		_scarto = verso * _fuori * pow(1.0 - u, 3.0)
		if u >= 1.0:
			_scarto = 0.0
			fase = 0
	inquadra()
	var lato: Vector3 = camera.global_basis.x
	lato.y = 0.0
	aereo.position = aereo.posa_base + lato.normalized() * _scarto

func orbita(d_imbardata: float, d_beccheggio: float) -> void:
	imbardata = wrapf(imbardata + d_imbardata, -PI, PI)
	beccheggio = clampf(beccheggio + d_beccheggio, 0.04, 0.5)
	_pausa = PAUSA

func _unhandled_input(e: InputEvent) -> void:
	# il tocco arriva come mouse (emulate_mouse_from_touch): una strada sola per dito e mouse
	if e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var b: InputEventMouseButton = e
		if b.pressed:
			_premuto = true
			_inizio = b.position
			_inizio_ms = Time.get_ticks_msec()
			_imbardata_prima = imbardata
		elif _premuto:
			_premuto = false
			_pausa = PAUSA
			var s: Vector2 = b.position - _inizio
			# strisciata secca e orizzontale = cambia aereo; trascinamento lento = gira la camera
			if Time.get_ticks_msec() - _inizio_ms < 240 and absf(s.x) > 90.0 and absf(s.x) > absf(s.y) * 1.5:
				imbardata = _imbardata_prima
				cambia(-int(signf(s.x)))
	elif e is InputEventMouseMotion and _premuto:
		var m: InputEventMouseMotion = e
		orbita(-m.relative.x * 0.008, m.relative.y * 0.005)
	elif e is InputEventKey and (e as InputEventKey).pressed and not (e as InputEventKey).echo:
		match (e as InputEventKey).keycode:
			KEY_LEFT: cambia(-1)
			KEY_RIGHT: cambia(1)
			KEY_UP: scegli_livrea(livree[indice] + 1)
			KEY_DOWN: scegli_livrea(livree[indice] - 1)
			KEY_ENTER: ui.vola.emit()
			KEY_C: prossimo_carico()
	elif e is InputEventJoypadButton and (e as InputEventJoypadButton).pressed:
		match (e as InputEventJoypadButton).button_index:
			JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_LEFT_SHOULDER: cambia(-1)
			JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_RIGHT_SHOULDER: cambia(1)
			JOY_BUTTON_DPAD_UP: scegli_livrea(livree[indice] + 1)
			JOY_BUTTON_DPAD_DOWN: scegli_livrea(livree[indice] - 1)
			JOY_BUTTON_A: ui.vola.emit()
			JOY_BUTTON_X: prossimo_carico()
