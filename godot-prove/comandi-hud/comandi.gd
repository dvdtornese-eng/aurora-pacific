extends Node
## Autoload «Comandi»: porta fedele di PAC/src/comandi.js.
##
## Contratto verso il volo: a ogni passo di fisica il volo chiama `leggi(partita)` UNA volta e riceve
## {"sx": int -100..100, "sy": int -100..100, "b": int a bit di TASTO (PAC/src/sim/volo.js)}.
## I comandi «a una lettura» (manovra, carrello, ordine, armi) si consumano lì: non chiamarla da altri posti.
##
## Il file ha due strati:
##  1. il nucleo (`superficie_giu`, `tasto_giu`, `leggi`...), che ricalca gli ascoltatori di comandi.js ed è
##     quello confrontato con il JavaScript nella prova di parità;
##  2. l'adattatore (`_unhandled_input`, `_leggi_pad`), che traduce gli eventi di Godot nel nucleo.

signal stick_cambiato(visibile: bool, origine: Vector2, pomello: Vector2)
signal pulsante_cambiato(nome: String, premuto: bool)
signal azione_interfaccia(nome: String)   # visuale, musica, pausa, posto, vista_dopo, vista_dietro
signal guarda_dietro(si: bool)

const TASTO: Dictionary = {
	"FUOCO": 1, "TURBO": 2, "FRENO": 4, "FACILE": 8, "AUTOFUOCO": 16, "MANOVRA": 32, "DIFFICILE": 64,
	"PUNTA": 128, "CARRELLO": 1024, "ORDINE": 2048, "BOMBA": 4096, "GRAPPOLO": 8192, "RAZZI": 16384,
}
const RAGGIO_STICK: float = 64.0   # pt: spostamento del pollice per avere lo stick pieno
const ZONA_MORTA: float = 0.06
const GRADI: float = PI / 180.0
const INCLINA_ROLLIO: float = 32.0 * GRADI
const INCLINA_BECCHEGGIO: float = 22.0 * GRADI
const CORSA_LIBERA: float = 0.35
const VIBRA_LIVELLO: Dictionary = {"piena": 1.0, "leggera": 0.5, "spenta": 0.0}
const TENUTI: PackedStringArray = ["FUOCO", "TURBO", "FRENO"]
const UNA_LETTURA: PackedStringArray = ["manovra", "carrello", "ordini", "bomba", "grappolo", "razzi"]
const Mira := preload("res://mira.gd")

# ---- ambiente (nel browser: window, document, matchMedia) ----
var larg: float = 390.0
var alt: float = 844.0
var in_volo: bool = true
var puntatore_bloccato: bool = false
var senza_blocco: bool = false
var grossolano: bool = false          # «pointer: coarse»: c'è uno schermo a tocco
var orologio_ms: float = -1.0         # >= 0: orologio finto per le prove
var adattatore_attivo: bool = true    # spento dalla prova di parità
var zona_morta: float = ZONA_MORTA    # cambia solo nella prova che deve diventare rossa

# ---- stato (come `stato` in comandi.js) ----
var dispositivo: String = "nessuno"   # nessuno | tocco | mouse | tastiera | gamepad
var opzioni: Dictionary = {"facile": true, "inverti": false, "aiuto": "medio", "autofuoco": true,
	"vibra": "piena", "inclina": false, "mancino": false}
var tocco_id: int = -1
var tocco_ox: float = 0.0
var tocco_oy: float = 0.0
var tocco_x: float = 0.0
var tocco_y: float = 0.0
var tocco_t0: float = 0.0
var stick_visibile: bool = false
var pomello_x: float = 0.0
var pomello_y: float = 0.0
var inclina_ok: bool = false
var inclina_x: float = 0.0
var inclina_y: float = 1.0
var inclina_z: float = 0.0
var inclina_tara: bool = true
var inclina_neutro: float = 0.0
var mouse_attivo: bool = false
var mouse_x: float = 0.0
var mouse_y: float = 0.0
var mouse_fuoco: bool = false
var mouse_mosso: bool = false
var premuti: Dictionary = {}                                  # codice (come e.code) -> true
var bottoni: Dictionary = {"FUOCO": {}, "TURBO": {}, "FRENO": {}}
var pad: Dictionary = {}                                      # {} = nessuno; {"assi": Array, "valori": Array, "premuti": Array}
var vibrazioni: int = 0                                       # quante ne sono partite (per le prove)
var mira: Mira = Mira.new()
var punta_e_vola: bool = false
var _manovra: bool = false
var _carrello: bool = false
var _ordini: bool = false
var _armi: int = 0
var _tocco2_t: float = -1.0
var _tocco2_x: float = 0.0
var _tocco2_y: float = 0.0
var _pad_x: bool = false
var _pad_y: bool = false
var _pad_b: bool = false
var _pad_croce: Array[bool] = [false, false, false]
var _partita_id: int = -1
var _ultimo_rombo: float = 0.0
var _pad_indice: int = -1

# ---- adattatore ----
var _pulsanti: Dictionary = {}    # nome -> Control (dall'HUD)
var _dita: Dictionary = {}        # indice del dito -> nome del pulsante, "" = superficie
var _vista: Dictionary = {}       # pressione in corso su VIEW
var _dietro: Dictionary = {}


static func js_round(v: float) -> int:
	# Math.round: a metà si va verso l'alto (round() di Godot va lontano da zero)
	var f: float = floorf(v)
	return int(f) + 1 if v - f >= 0.5 else int(f)


static func js_hypot(a: float, b: float) -> float:
	# come V8: si scala sul maggiore e si somma con la correzione di Kahan
	var m: float = maxf(absf(a), absf(b))
	if m == 0.0:
		return 0.0
	var somma: float = 0.0
	var comp: float = 0.0
	for v: float in [a, b]:
		var n: float = absf(v) / m
		var s: float = n * n - comp
		var p: float = somma + s
		comp = (p - somma) - s
		somma = p
	return sqrt(somma) * m


func curva(v: float) -> float:
	var a: float = absf(v)
	if a < zona_morta:
		return 0.0
	var t: float = (a - zona_morta) / (1.0 - zona_morta)
	return signf(v) * (0.35 * t + 0.65 * t * t)


func azzera() -> void:
	dispositivo = "nessuno"
	opzioni = {"facile": true, "inverti": false, "aiuto": "medio", "autofuoco": true,
		"vibra": "piena", "inclina": false, "mancino": false}
	tocco_id = -1
	tocco_ox = 0.0
	tocco_oy = 0.0
	tocco_x = 0.0
	tocco_y = 0.0
	stick_visibile = false
	pomello_x = 0.0
	pomello_y = 0.0
	inclina_ok = false
	inclina_x = 0.0
	inclina_y = 1.0
	inclina_z = 0.0
	inclina_tara = true
	inclina_neutro = 0.0
	mouse_attivo = false
	mouse_x = 0.0
	mouse_y = 0.0
	mouse_fuoco = false
	mouse_mosso = false
	premuti.clear()
	for s: Dictionary in bottoni.values():
		s.clear()
	pad = {}
	vibrazioni = 0
	mira = Mira.new()
	punta_e_vola = false
	_manovra = false
	_carrello = false
	_ordini = false
	_armi = 0
	_tocco2_t = -1.0
	_tocco2_x = 0.0
	_tocco2_y = 0.0
	_pad_x = false
	_pad_y = false
	_pad_b = false
	_pad_croce = [false, false, false]
	_partita_id = -1
	_ultimo_rombo = 0.0
	_dita.clear()
	_vista = {}
	_dietro = {}


# ======================= NUCLEO =======================

func chiedi_manovra() -> void:
	_manovra = true


func chiedi_carrello() -> void:
	_carrello = true


func chiedi_ordini() -> void:
	_ordini = true


func chiedi_arma(bit: int) -> void:
	_armi |= bit


## pointerdown sulla superficie di gioco. tipo: "touch" | "mouse"; bottone: 0 sinistro, 2 destro.
func superficie_giu(tipo: String, id: int, x: float, y: float, bottone: int, t_ms: float) -> void:
	if tipo == "mouse":
		dispositivo = "mouse"
		mouse_attivo = true
		mouse_x = x
		mouse_y = y
		if bottone == 0:
			mouse_fuoco = true
		if bottone == 2:
			chiedi_manovra()
		blocca()
		return
	dispositivo = "tocco"
	if tocco_id != -1:
		return   # come nel gioco: col pollice sullo stick il doppio tocco a destra non conta
	var mancino: bool = opzioni["mancino"]
	if (x < larg * 0.4) if mancino else (x > larg * 0.6):
		if t_ms - _tocco2_t < 320.0 and js_hypot(x - _tocco2_x, y - _tocco2_y) < 70.0:
			chiedi_manovra()
			_tocco2_t = -1.0
		else:
			_tocco2_t = t_ms
			_tocco2_x = x
			_tocco2_y = y
		return
	tocco_id = id
	tocco_t0 = t_ms
	tocco_ox = x
	tocco_x = x
	tocco_oy = y
	tocco_y = y
	pomello_x = 0.0
	pomello_y = 0.0
	stick_visibile = true
	_avvisa_stick()


## pointermove: per il mouse vale tutta la finestra, per il dito solo quello dello stick.
func superficie_muovi(tipo: String, id: int, x: float, y: float, mx: float, my: float) -> void:
	if tipo == "mouse":
		mouse_x = x
		mouse_y = y
		if dispositivo != "gamepad" or absf(mx) + absf(my) > 4.0:
			dispositivo = "mouse"
			mouse_attivo = true
		if puntatore_bloccato and in_volo:
			mira.muovi(mx, my, larg, alt)
		elif senza_blocco and in_volo:
			mouse_mosso = true
		return
	if id != tocco_id:
		return
	tocco_x = x
	tocco_y = y
	var dx: float = tocco_x - tocco_ox
	var dy: float = tocco_y - tocco_oy
	var d: float = js_hypot(dx, dy)
	var massimo: float = RAGGIO_STICK * 1.25
	if d > massimo:
		tocco_ox += dx * (1.0 - massimo / d)
		tocco_oy += dy * (1.0 - massimo / d)
		dx = tocco_x - tocco_ox
		dy = tocco_y - tocco_oy
	var k: float = minf(1.0, RAGGIO_STICK / maxf(1.0, js_hypot(dx, dy)))
	pomello_x = dx * k
	pomello_y = dy * k
	_avvisa_stick()


## pointerup e pointercancel.
func superficie_su(tipo: String, id: int, bottone: int, t_ms: float) -> void:
	if tipo == "mouse":
		if bottone == 0:
			mouse_fuoco = false
		return
	if id != tocco_id:
		return
	if opzioni["inclina"] and t_ms - tocco_t0 < 250.0 and js_hypot(tocco_x - tocco_ox, tocco_y - tocco_oy) < 10.0:
		inclina_tara = true
	tocco_id = -1
	stick_visibile = false
	_avvisa_stick()


## Un pulsante a schermo premuto: FUOCO/TURBO/FRENO si tengono, gli altri valgono una lettura.
func pulsante_giu(nome: String, id: int, tipo: String) -> void:
	if nome in TENUTI:
		var insieme: Dictionary = bottoni[nome]
		insieme[id] = true
		pulsante_cambiato.emit(nome, true)
	else:
		match nome:
			"manovra": chiedi_manovra()
			"carrello": chiedi_carrello()
			"ordini": chiedi_ordini()
			"bomba": chiedi_arma(TASTO["BOMBA"])
			"grappolo": chiedi_arma(TASTO["GRAPPOLO"])
			"razzi": chiedi_arma(TASTO["RAZZI"])
	if tipo != "mouse":
		dispositivo = "tocco"
		_tic()


func pulsante_su(nome: String, id: int) -> void:
	if nome in TENUTI:
		var insieme: Dictionary = bottoni[nome]
		insieme.erase(id)
		if insieme.is_empty():
			pulsante_cambiato.emit(nome, false)


## keydown, coi nomi di e.code ("KeyW", "ArrowUp", "Space"...).
func tasto_giu(codice: String, ripetuto: bool = false) -> void:
	if ripetuto:
		return
	premuti[codice] = true
	if codice in ["ArrowUp", "ArrowDown", "ArrowLeft", "ArrowRight", "KeyW", "KeyA", "KeyS", "KeyD"]:
		dispositivo = "tastiera"
	match codice:
		"KeyE", "KeyR": chiedi_manovra()
		"KeyG": chiedi_carrello()
		"KeyT": chiedi_ordini()
		"Digit1", "Numpad1": chiedi_arma(TASTO["BOMBA"])
		"Digit2", "Numpad2": chiedi_arma(TASTO["GRAPPOLO"])
		"Digit3", "Numpad3": chiedi_arma(TASTO["RAZZI"])


func tasto_su(codice: String) -> void:
	premuti.erase(codice)


## La finestra perde il fuoco.
func sfoca() -> void:
	premuti.clear()
	mouse_fuoco = false
	for nome: String in bottoni:
		(bottoni[nome] as Dictionary).clear()
		pulsante_cambiato.emit(nome, false)


## deviceorientation: beta e gamma in gradi, angolo = rotazione dello schermo.
func orientamento(beta: float, gamma: float, angolo: float) -> void:
	var b: float = beta * GRADI
	var g: float = gamma * GRADI
	var ux: float = -cos(b) * sin(g)
	var uy: float = sin(b)
	var uz: float = cos(b) * cos(g)
	var a: float = angolo * GRADI
	inclina_x = ux * cos(a) - uy * sin(a)
	inclina_y = ux * sin(a) + uy * cos(a)
	inclina_z = uz
	inclina_ok = true


## La lettura del passo corrente. partita: {} se non c'è, altrimenti {"id", "passo", "fermoFino"}.
func leggi(partita: Dictionary = {}) -> Dictionary:
	var sx: float = 0.0
	var sy: float = 0.0
	var fuoco: bool = false
	var turbo: bool = false
	var freno: bool = false

	if adattatore_attivo:
		_leggi_pad()
	if not pad.is_empty():
		var assi: Array = pad["assi"]
		var ax: float = curva(float(assi[0]))
		var ay: float = curva(float(assi[1]))
		if ax != 0.0 or ay != 0.0 or _bt(0) or _bt(5) or _bt(6) or _bt(7):
			dispositivo = "gamepad"
		if dispositivo == "gamepad":
			sx = ax
			sy = ay
			fuoco = _bt(0) or _bt(5)
			turbo = _bt(7)
			freno = _bt(6)
		var bx: bool = _bt(2)
		if bx and not _pad_x:
			chiedi_manovra()
		_pad_x = bx
		var by: bool = _bt(3)
		if by and not _pad_y:
			chiedi_carrello()
		_pad_y = by
		var lb: bool = _bt(4)
		if lb and not _pad_b:
			chiedi_ordini()
		_pad_b = lb
		if dispositivo == "gamepad" and (_bt(0) or _bt(5)) and _adesso() - _ultimo_rombo > 120.0:
			_ultimo_rombo = _adesso()
			vibra(0.12, 50, true)
		var croce: PackedInt32Array = [12, 14, 15]
		var armi_croce: Array[int] = [TASTO["BOMBA"], TASTO["GRAPPOLO"], TASTO["RAZZI"]]
		for n: int in 3:
			var c: bool = _bt(croce[n])
			if c and not _pad_croce[n]:
				chiedi_arma(armi_croce[n])
			_pad_croce[n] = c

	var tocca: bool = dispositivo == "tocco" or (dispositivo == "nessuno" and grossolano)
	if tocca:
		if tocco_id != -1:
			sx = curva(clampf((tocco_x - tocco_ox) / RAGGIO_STICK, -1.0, 1.0))
			sy = curva(clampf(-(tocco_y - tocco_oy) / RAGGIO_STICK, -1.0, 1.0))
		elif opzioni["inclina"] and inclina_ok:
			if inclina_tara or not in_volo:
				inclina_neutro = asin(clampf(inclina_z, -1.0, 1.0))
				inclina_tara = false
			var piatto: bool = js_hypot(inclina_x, inclina_y) < 0.3
			var rollio: float = 0.0 if piatto else atan2(-inclina_x, inclina_y)
			var beccheggio: float = asin(clampf(inclina_z, -1.0, 1.0)) - inclina_neutro
			sx = curva(clampf(rollio / INCLINA_ROLLIO, -1.0, 1.0))
			sy = curva(clampf(-beccheggio / INCLINA_BECCHEGGIO, -1.0, 1.0))
	if dispositivo == "mouse" and mouse_attivo:
		fuoco = mouse_fuoco
	var kx: int = (1 if _k("ArrowRight") or _k("KeyD") else 0) - (1 if _k("ArrowLeft") or _k("KeyA") else 0)
	var ky: int = (1 if _k("ArrowUp") or _k("KeyW") else 0) - (1 if _k("ArrowDown") or _k("KeyS") else 0)
	punta_e_vola = not partita.is_empty() and dispositivo == "mouse"
	if punta_e_vola:
		if int(partita["id"]) != _partita_id or int(partita["passo"]) <= int(partita["fermoFino"]):
			_partita_id = int(partita["id"])
			mira.centra()
			mouse_mosso = false
		elif senza_blocco and mouse_mosso and not puntatore_bloccato:
			var r: float = maxf(120.0, minf(larg, alt) * CORSA_LIBERA)
			mira.x = clampf((mouse_x - larg / 2.0) / r, -1.0, 1.0)
			mira.y = clampf((mouse_y - alt / 2.0) / r, -1.0, 1.0)
		var c_st: PackedFloat64Array = mira.stick()
		sx = c_st[0]
		sy = c_st[1]
	if kx != 0:
		sx = kx
	if ky != 0:
		sy = ky
	if _k("Space") or _k("KeyJ"):
		fuoco = true
	if _k("ShiftLeft") or _k("ShiftRight") or _k("KeyK"):
		turbo = true
	if _k("ControlLeft") or _k("KeyQ") or _k("KeyL"):
		freno = true
	if not (bottoni["FUOCO"] as Dictionary).is_empty():
		fuoco = true
	if not (bottoni["TURBO"] as Dictionary).is_empty():
		turbo = true
	if not (bottoni["FRENO"] as Dictionary).is_empty():
		freno = true

	if opzioni["inverti"]:
		sy = -sy
	var b: int = 0
	if fuoco:
		b |= int(TASTO["FUOCO"])
	if turbo:
		b |= int(TASTO["TURBO"])
	if freno and not turbo:
		b |= int(TASTO["FRENO"])
	if opzioni["facile"]:
		b |= int(TASTO["FACILE"])
	if opzioni["autofuoco"]:
		b |= int(TASTO["AUTOFUOCO"])
	if punta_e_vola:
		b |= int(TASTO["PUNTA"])
	if _manovra:
		b |= int(TASTO["MANOVRA"])
		_manovra = false
	if _carrello:
		b |= int(TASTO["CARRELLO"])
		_carrello = false
	if _ordini:
		b |= int(TASTO["ORDINE"])
		_ordini = false
	if _armi != 0:
		b |= _armi
		_armi = 0
	return {"sx": js_round(sx * 100.0), "sy": js_round(sy * 100.0), "b": b}


## Vibrazione (gamepad o telefono): solo effetto, non entra nella simulazione.
func vibra(forte: float, ms: int, piano: bool = false) -> void:
	var k: float = VIBRA_LIVELLO.get(opzioni["vibra"], 1.0)
	if k == 0.0:
		return
	forte = minf(1.0, forte * k)
	if dispositivo == "gamepad" and not pad.is_empty():
		vibrazioni += 1
		if _pad_indice >= 0:
			Input.start_joy_vibration(_pad_indice, forte if piano else forte * 0.6, 0.0 if piano else forte, ms / 1000.0)
	elif dispositivo == "tocco" or (dispositivo == "nessuno" and grossolano):
		vibrazioni += 1
		Input.vibrate_handheld(js_round(ms * forte))


func _tic() -> void:
	if float(VIBRA_LIVELLO.get(opzioni["vibra"], 1.0)) > 0.0:
		vibrazioni += 1
		Input.vibrate_handheld(8)


## Chiede il puntatore bloccato (Esc lo libera). Nella prova di parità non tocca il sistema.
func blocca() -> void:
	if adattatore_attivo and in_volo and not senza_blocco:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _k(codice: String) -> bool:
	return premuti.has(codice)


func _bt(i: int) -> bool:
	var p: Array = pad["premuti"]
	var v: Array = pad["valori"]
	return i < p.size() and (bool(p[i]) or float(v[i]) > 0.4)


func _adesso() -> float:
	return orologio_ms if orologio_ms >= 0.0 else float(Time.get_ticks_msec())


func _avvisa_stick() -> void:
	stick_cambiato.emit(stick_visibile, Vector2(tocco_ox, tocco_oy), Vector2(pomello_x, pomello_y))


# ======================= ADATTATORE DI GODOT =======================

## L'HUD consegna qui i suoi pulsanti: il tocco si smista a mano, così due pollici valgono insieme.
func registra_pulsanti(mappa: Dictionary) -> void:
	_pulsanti = mappa


func _pulsante_sotto(p: Vector2) -> String:
	for nome: String in _pulsanti:
		var c: Control = _pulsanti[nome]
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var r: Rect2 = c.get_global_rect()
		var dentro: bool = r.has_point(p)
		if bool(c.get("tondo")):
			dentro = p.distance_to(r.get_center()) <= r.size.x / 2.0
		if dentro:
			return nome
	return ""


func _premi(nome: String, id: int, tipo: String, p: Vector2) -> void:
	if nome in TENUTI or nome in UNA_LETTURA:
		pulsante_giu(nome, id, tipo)
		if nome in UNA_LETTURA:
			pulsante_cambiato.emit(nome, true)
	elif nome == "vista":
		_vista = {"id": id, "t": _adesso(), "x": p.x, "y": p.y, "fatto": false}
		pulsante_cambiato.emit(nome, true)
	elif nome == "dietro":
		_dietro[id] = true
		guarda_dietro.emit(true)
		pulsante_cambiato.emit(nome, true)
	else:
		azione_interfaccia.emit(nome)
		pulsante_cambiato.emit(nome, true)


func _lascia(nome: String, id: int, p: Vector2, annullato: bool) -> void:
	if nome in TENUTI:
		pulsante_su(nome, id)
		return
	if nome == "dietro":
		_dietro.erase(id)
		if _dietro.is_empty():
			guarda_dietro.emit(false)
			pulsante_cambiato.emit(nome, false)
		return
	if nome == "vista" and not _vista.is_empty() and int(_vista["id"]) == id:
		# come in main.js: tocco breve = visuale dopo; con un altro pulsante tenuto non cambia niente
		var tenuto: float = _adesso() - float(_vista["t"])
		var breve: bool = not bool(_vista["fatto"]) and tenuto < 350.0 \
			and p.distance_to(Vector2(_vista["x"], _vista["y"])) < 14.0
		if not annullato and not bool(_vista["fatto"]) and tenuto >= 600.0:
			azione_interfaccia.emit("vista_dietro")
		var altro: bool = false
		for n: String in TENUTI:
			altro = altro or not (bottoni[n] as Dictionary).is_empty()
		if breve and not annullato and not altro:
			azione_interfaccia.emit("vista_dopo")
		_vista = {}
	pulsante_cambiato.emit(nome, false)


func _process(_dt: float) -> void:
	if not _vista.is_empty() and not bool(_vista["fatto"]) and _adesso() - float(_vista["t"]) >= 600.0:
		_vista["fatto"] = true
		azione_interfaccia.emit("vista_dietro")


func _unhandled_input(e: InputEvent) -> void:
	if not adattatore_attivo:
		return
	if e is InputEventScreenTouch:
		var t: InputEventScreenTouch = e
		if t.pressed:
			var nome: String = _pulsante_sotto(t.position)
			_dita[t.index] = nome
			if nome == "":
				superficie_giu("touch", t.index, t.position.x, t.position.y, 0, _adesso())
			else:
				_premi(nome, t.index, "touch", t.position)
		elif _dita.has(t.index):
			var chi: String = _dita[t.index]
			_dita.erase(t.index)
			if chi == "":
				superficie_su("touch", t.index, 0, _adesso())
			else:
				_lascia(chi, t.index, t.position, t.canceled)
	elif e is InputEventScreenDrag:
		var d: InputEventScreenDrag = e
		# il dito preso da un pulsante resta suo anche se scivola fuori (setPointerCapture)
		if _dita.get(d.index, "-") == "":
			superficie_muovi("touch", d.index, d.position.x, d.position.y, d.relative.x, d.relative.y)
	elif e is InputEventMouseButton:
		var m: InputEventMouseButton = e
		if m.button_index != MOUSE_BUTTON_LEFT and m.button_index != MOUSE_BUTTON_RIGHT:
			return
		var bottone: int = 0 if m.button_index == MOUSE_BUTTON_LEFT else 2
		if m.pressed:
			var nome_m: String = _pulsante_sotto(m.position)
			if nome_m != "" and not puntatore_bloccato:
				_dita[-2] = nome_m
				_premi(nome_m, -2, "mouse", m.position)
			else:
				superficie_giu("mouse", -2, m.position.x, m.position.y, bottone, _adesso())
		elif _dita.has(-2) and bottone == 0:
			_lascia(_dita[-2], -2, m.position, false)
			_dita.erase(-2)
		else:
			superficie_su("mouse", -2, bottone, _adesso())
	elif e is InputEventMouseMotion:
		var mm: InputEventMouseMotion = e
		puntatore_bloccato = Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
		superficie_muovi("mouse", -2, mm.position.x, mm.position.y, mm.relative.x, mm.relative.y)
	elif e is InputEventKey:
		var k: InputEventKey = e
		var codice: String = codice_js(k)
		if codice == "":
			return
		if k.pressed:
			tasto_giu(codice, k.echo)
		else:
			tasto_su(codice)


## Il tasto fisico di Godot col nome che ha in JavaScript (e.code).
static func codice_js(k: InputEventKey) -> String:
	var c: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
	var destro: bool = k.location == KEY_LOCATION_RIGHT
	match c:
		KEY_UP: return "ArrowUp"
		KEY_DOWN: return "ArrowDown"
		KEY_LEFT: return "ArrowLeft"
		KEY_RIGHT: return "ArrowRight"
		KEY_SPACE: return "Space"
		KEY_SHIFT: return "ShiftRight" if destro else "ShiftLeft"
		KEY_CTRL: return "ControlRight" if destro else "ControlLeft"
		KEY_1: return "Digit1"
		KEY_2: return "Digit2"
		KEY_3: return "Digit3"
		KEY_KP_1: return "Numpad1"
		KEY_KP_2: return "Numpad2"
		KEY_KP_3: return "Numpad3"
	if c >= KEY_A and c <= KEY_Z:
		return "Key" + char(c)
	return ""


## Il primo gamepad collegato, nell'ordine dei pulsanti «standard» del browser (0 A ... 15 croce destra).
func _leggi_pad() -> void:
	var elenco: Array[int] = Input.get_connected_joypads()
	if elenco.is_empty():
		pad = {}
		_pad_indice = -1
		return
	_pad_indice = elenco[0]
	var mappa: Dictionary = {0: JOY_BUTTON_A, 1: JOY_BUTTON_B, 2: JOY_BUTTON_X, 3: JOY_BUTTON_Y,
		4: JOY_BUTTON_LEFT_SHOULDER, 5: JOY_BUTTON_RIGHT_SHOULDER, 10: JOY_BUTTON_LEFT_STICK,
		11: JOY_BUTTON_RIGHT_STICK, 12: JOY_BUTTON_DPAD_UP, 13: JOY_BUTTON_DPAD_DOWN,
		14: JOY_BUTTON_DPAD_LEFT, 15: JOY_BUTTON_DPAD_RIGHT}
	var su: Array = []
	var valori: Array = []
	for i: int in 16:
		var giu: bool = mappa.has(i) and Input.is_joy_button_pressed(_pad_indice, mappa[i])
		su.append(giu)
		valori.append(1.0 if giu else 0.0)
	valori[6] = Input.get_joy_axis(_pad_indice, JOY_AXIS_TRIGGER_LEFT)
	valori[7] = Input.get_joy_axis(_pad_indice, JOY_AXIS_TRIGGER_RIGHT)
	pad = {"assi": [Input.get_joy_axis(_pad_indice, JOY_AXIS_LEFT_X), Input.get_joy_axis(_pad_indice, JOY_AXIS_LEFT_Y)],
		"valori": valori, "premuti": su}


## Sui telefoni (dove Godot dà la gravità): stessa terna di `orientamento`. [DA VERIFICARE] sul dispositivo vero:
## verso degli assi e rotazione dello schermo di Input.get_gravity().
func leggi_gravita() -> void:
	var g: Vector3 = Input.get_gravity()
	if g.length() < 1.0:
		return
	var su: Vector3 = -g.normalized()
	inclina_x = su.x
	inclina_y = su.y
	inclina_z = su.z
	inclina_ok = true


func _physics_process(_dt: float) -> void:
	if adattatore_attivo and opzioni["inclina"]:
		leggi_gravita()


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_APPLICATION_FOCUS_OUT or cosa == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		if adattatore_attivo:
			sfoca()
