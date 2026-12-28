class_name ComandiGiocatore
extends SorgenteComandi
## I comandi del giocatore: tocco, inclinazione, controller, tastiera e mouse (curve e numeri del gioco di oggi).
## Gli eventi arrivano da `ricevi` (li passa l'interfaccia di volo), a ogni passo di simulazione `leggi` scrive ComandiVolo:
## stessi eventi fra le stesse letture = stessi comandi.
##   Sessione.inizia(partita, missione, seme, ComandiGiocatore.new())

signal stick_cambiato(visibile: bool, origine: Vector2, pomello: Vector2)   ## unità dell'interfaccia
signal premuto_cambiato(nome: StringName, premuto: bool)

const Mira := preload("res://comandi/mira.gd")

const RAGGIO_STICK: float = 64.0            ## punti: spostamento del pollice per lo stick pieno
const INSEGUE_STICK: float = 80.0           ## oltre, il centro dello stick segue il pollice
const ZONA_MORTA: float = 0.06
const INCLINA_ROLLIO: float = deg_to_rad(32.0)
const INCLINA_BECCHEGGIO: float = deg_to_rad(22.0)
const DOPPIO_MS: float = 320.0
const DOPPIO_PUNTI: float = 70.0
const PASSO_MANETTA: float = 0.01           ## tenendo il tasto, per passo: da zero a tutto in 1,7 s
const TACCA_ROTELLA: float = 0.08
const SCHIVATA_PASSI: int = 66              ## rotta di evasione: 1,1 s
const SCHIVATA_TIRA: int = 14               ## prima si inclina, da qui si tira
const SCHIVATA_RICARICA: int = 150          ## 2,5 s fra una e l'altra, come oggi
## gli aerei del giocatore coi freni di picchiata: lì il comando del freno si apre e si chiude, non si tiene
const CON_FRENI_PICCHIATA: Array[StringName] = [&"sbd"]
const SGUARDO_SOGLIA: float = 10.0          ## punti: oltre, il dito libero muove lo sguardo (e non è più un tocco)
const SGUARDO_PASSO: float = 0.008          ## rad per punto trascinato
## alla torretta: quanto gira la mira (rad) per punto trascinato col dito o mosso col mouse, e quanto del giro pieno danno tasti e levette
const MIRA_DITO: float = 0.0042
const MIRA_MOUSE: float = 0.003
const MIRA_LEVA: float = 0.55
## ordini ai gregari nel giro del gioco di oggi; ComandiVolo.ordine = posto in elenco + 1
const ORDINI: Array[String] = ["COVER", "ATTACK", "FORM UP", "MY TARGET", "BREAK", "GO HOME"]
## pulsanti a tocco che restano premuti; gli altri valgono una lettura sola
const TENUTI: Array[StringName] = [&"fuoco", &"turbo", &"freno", &"bersaglio"]
const TOCCO_BREVE_MS: float = 300.0       ## sull'occhio: meno di così è un tocco (la stessa soglia dell'occhiata, VistaBersaglio.BREVE_S)
const ATTESA_ORDINE_MS: float = 450.0     ## l'ordine parte dopo, se non arriva il secondo tocco (che cambia nemico)
## guardarsi attorno senza dito: si tiene il tasto della visuale (V, R3) e si muovono le frecce o la levetta destra
const FRECCE: Array[String] = ["k%d" % KEY_LEFT, "k%d" % KEY_RIGHT, "k%d" % KEY_UP, "k%d" % KEY_DOWN]
const SGUARDO_LARGO: float = 2.6           ## rad di lato, come trascinando il dito
const SGUARDO_SU: float = 1.2
const SGUARDO_GIU: float = 0.6
const SGUARDO_SVELTO: float = 2.6          ## rad/s
const LEVA_GUARDA: float = 0.5             ## la levetta spinta oltre: non era un tocco per cambiare visuale
## azioni che esegue l'interfaccia, non l'aereo
const DELL_INTERFACCIA: Array[StringName] = [&"vola_pausa", &"vola_visuale", &"vola_mappa", &"vola_taccuino"]
const OCCHIATA_MS: float = 1800.0         ## finché l'occhiata è aperta un altro tocco cambia nemico (VistaBersaglio.OCCHIATA_S)

## azione -> [tasti fisici], azione -> [pulsanti del controller]
const TASTI: Dictionary[StringName, Array] = {
	&"vola_sinistra": [KEY_A, KEY_LEFT], &"vola_destra": [KEY_D, KEY_RIGHT],
	&"vola_su": [KEY_W, KEY_UP], &"vola_giu": [KEY_S, KEY_DOWN],
	&"vola_pedale_sx": [KEY_Z], &"vola_pedale_dx": [KEY_X],
	&"vola_fuoco": [KEY_SPACE, KEY_J], &"vola_turbo": [KEY_SHIFT, KEY_K], &"vola_freno": [KEY_Q, KEY_CTRL, KEY_L],
	# parentesi quadra e barra: sulla tastiera italiana (spagnola, tedesca) lì stanno il + e il -
	&"vola_manetta_su": [KEY_EQUAL, KEY_KP_ADD, KEY_BRACKETRIGHT], &"vola_manetta_giu": [KEY_MINUS, KEY_KP_SUBTRACT, KEY_SLASH],
	&"vola_schivata": [KEY_E, KEY_R], &"vola_carrello": [KEY_G], &"vola_flap": [KEY_F], &"vola_ordine": [KEY_T],
	&"vola_sgancio": [KEY_1, KEY_2, KEY_3, KEY_KP_1, KEY_KP_2, KEY_KP_3], &"vola_postazione": [KEY_C],
	&"vola_visuale": [KEY_V], &"vola_dietro": [KEY_B], &"vola_bersaglio": [KEY_Y, KEY_TAB], &"vola_mappa": [KEY_M, KEY_N], &"vola_pausa": [KEY_ESCAPE, KEY_P],
	&"vola_taccuino": [KEY_O],      # col controller gli obiettivi stanno nella pausa (i tasti sono finiti)
}
const PULSANTI_PAD: Dictionary[StringName, Array] = {
	&"vola_fuoco": [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER], &"vola_schivata": [JOY_BUTTON_X], &"vola_carrello": [JOY_BUTTON_Y],
	&"vola_ordine": [JOY_BUTTON_LEFT_SHOULDER], &"vola_sgancio": [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT], &"vola_flap": [JOY_BUTTON_LEFT_STICK],
	&"vola_bersaglio": [JOY_BUTTON_DPAD_RIGHT],
	&"vola_visuale": [JOY_BUTTON_RIGHT_STICK], &"vola_postazione": [JOY_BUTTON_DPAD_DOWN], &"vola_dietro": [JOY_BUTTON_B], &"vola_mappa": [JOY_BUTTON_BACK], &"vola_pausa": [JOY_BUTTON_START],
}

## guida inclinando il telefono
static var inclinazione_scelta: bool:
	get: return inclinazione_possibile() and Impostazioni.leggi("comandi/inclinazione")
	set(si): Impostazioni.scrivi("comandi/inclinazione", si)

var dispositivo: StringName = &""           ## "", tocco, controller, tastiera, mouse
var schermo: Vector2 = Vector2(1280.0, 720.0)   ## in unità dell'interfaccia (lo scrive l'HUD)
var punto: float = 1.0                      ## unità per punto
var _automatico: bool = false               ## nel passo prima carrello, flap e freno li ha decisi l'aereo
var tocco_presente: bool = false            ## c'è uno schermo a tocco
var manetta: float = 0.7
var flap: float = 0.0
var carrello: bool = false
var freni_aperti: bool = false              ## freni di picchiata, solo su chi li ha
var sguardo: Vector2 = Vector2.ZERO         ## dove porta lo sguardo il dito libero: x a destra, y in alto, rad
var sguardo_tenuto: bool = false
var ordine_n: int = 0                       ## ordine in corso, posto in ORDINI
var postazione: int = 0                     ## il posto chiesto: 0 pilota, 1.. torrette e traguardo (Postazioni)
var stick_visibile: bool = false
var stick_origine: Vector2 = Vector2.ZERO
var stick_pomello: Vector2 = Vector2.ZERO
var puntatore_bloccato: bool = false        ## le prove: il mouse non si può catturare senza finestra
var orologio_ms: float = -1.0               ## >= 0: orologio finto per le prove
var gravita_finta: Vector3 = Vector3.ZERO   ## le prove: al posto del sensore
var vibrazioni: int = 0                     ## quante ne sono partite (per le prove)

var mira: Mira = Mira.new()
var _pulsanti: Dictionary[StringName, Control] = {}
var _leva: Control = null
var _dita: Dictionary[int, StringName] = {}     ## dito -> pulsante, &"stick", &"leva" o &"" (libero)
var _tocco_x: float = 0.0
var _tocco_y: float = 0.0
var _tocco_t0: float = 0.0
var _doppio_t: float = -1000.0
var _doppio_p: Vector2 = Vector2.ZERO
var _tenute: Dictionary[String, StringName] = {}   ## tasto o pulsante premuto -> azione
var _asse: PackedFloat32Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
var _pad: int = -1
var _mouse_fuoco: bool = false
var _mouse_dietro: bool = false
var _lt_giu: bool = false
var _dito_sguardo: int = -1
var _sguardo_da: Vector2 = Vector2.ZERO
var _visuale_giu: bool = false             ## il tasto della visuale è tenuto
var _visuale_usata: bool = false           ## mentre era tenuto si è guardato in giro: lasciandolo la visuale non cambia
var _prima_della_visuale: Array[String] = []   ## tasti già giù quando lo si è premuto: continuano a fare quello che facevano
var _leva_libera: bool = false             ## la levetta destra era al centro: finché si tiene R3 guarda invece di dare pedale e motore
var _sguardo_da_tasti: bool = false
var _schivata: bool = false
var _schivata_passo: int = -10000
var _schivata_verso: float = 1.0
var _sgancio: bool = false
var _ordine: bool = false
var _gregario: bool = false               ## l'ordine chiesto dal telefono: ai gregari «attacca», e di nuovo «coprimi»
var con_gregario: bool = false             ## un gregario ascolta (lo dice l'HUD): un tocco solo sull'occhio dà anche l'ordine
var _bersaglio_t: float = 0.0              ## ms, quando si è premuto il tasto con l'occhio
var _tocco_occhio_t: float = -100000.0     ## ms, l'ultimo tocco breve sull'occhio
var _secondo_tocco: bool = false           ## quello di adesso cambia nemico: non dà ordini
var _ordine_fra: float = -1.0              ## ms, quando parte l'ordine toccato; -1 nessuno
var _cambia_posto: bool = false
var _posto_di_partenza: bool = true     ## la missione può far cominciare da un posto: si chiede una volta sola
var _da_girare: Vector2 = Vector2.ZERO      ## rad ancora da dare alla mira (dito e mouse): x a destra, y in su
var _dito_mira: Dictionary[int, Vector2] = {}
var _avviato: bool = false
var _tara: bool = true
var _neutro: float = 0.0
var _passo_vibra: int = -100
var _passo: int = 0


func _init() -> void:
	registra_azioni()


## scrive nell'InputMap le azioni di volo (project.godot non le ha). Si può chiamare quante volte si vuole
static func registra_azioni() -> void:
	for azione: StringName in TASTI:
		if InputMap.has_action(azione):
			continue
		InputMap.add_action(azione)
		for tasto: Key in TASTI[azione]:
			if tasto == KEY_CTRL and PaginaWeb.web:
				continue   # Ctrl+W chiude la scheda del browser: chi frena salendo perderebbe il volo
			var k: InputEventKey = InputEventKey.new()
			k.physical_keycode = tasto
			InputMap.action_add_event(azione, k)
		for bottone: JoyButton in PULSANTI_PAD.get(azione, []):
			var b: InputEventJoypadButton = InputEventJoypadButton.new()
			b.button_index = bottone
			b.device = -1
			InputMap.action_add_event(azione, b)


## zona morta e curva per asse: più fine vicino al centro, piena ai bordi (src/comandi.js)
static func curva(v: float) -> float:
	var a: float = absf(v)
	if a < ZONA_MORTA:
		return 0.0
	var t: float = minf(1.0, (a - ZONA_MORTA) / (1.0 - ZONA_MORTA))
	return signf(v) * (0.35 * t + 0.65 * t * t)


## i bersagli a tocco dell'HUD: li smista questo script, così più dita valgono insieme
func registra_pulsanti(mappa: Dictionary[StringName, Control], leva: Control = null) -> void:
	_pulsanti = mappa
	_leva = leva


static func ha_freni_picchiata(a: Aereo) -> bool:
	return a != null and a.tipo in CON_FRENI_PICCHIATA


## il tasto della visuale è andato giù: se è un tocco o se si vuole guardare in giro lo si sa quando torna su
func visuale_giu(e: InputEvent) -> void:
	if e is InputEventJoypadButton:
		dispositivo = &"controller"
		_pad = e.device
	elif e is InputEventKey:
		dispositivo = &"tastiera"
	_visuale_giu = true
	_visuale_usata = false
	_prima_della_visuale.assign(_tenute.keys())
	_leva_libera = Vector2(_asse[JOY_AXIS_RIGHT_X], _asse[JOY_AXIS_RIGHT_Y]).length() < LEVA_GUARDA


## vero se è stato un tocco: chi ha in mano la camera cambia visuale
func visuale_su() -> bool:
	var tocco: bool = _visuale_giu and not _visuale_usata
	_visuale_giu = false
	return tocco


## una freccia premuta col tasto della visuale già tenuto muove lo sguardo, non l'aereo
func _guarda_col_tasto(chiave: String) -> bool:
	return _visuale_giu and chiave in FRECCE and not chiave in _prima_della_visuale


## frecce e levetta destra portano lo sguardo, finché si tiene il tasto della visuale; poi torna avanti da sé
func _sguardo_coi_tasti() -> void:
	var v: Vector2 = Vector2.ZERO
	if _visuale_giu:
		for chiave: String in _tenute:
			if _guarda_col_tasto(chiave):
				v += Vector2(int(_tenute[chiave] == &"vola_destra") - int(_tenute[chiave] == &"vola_sinistra"),
						int(_tenute[chiave] == &"vola_su") - int(_tenute[chiave] == &"vola_giu"))
		if _leva_libera:
			v += Vector2(curva(_asse[JOY_AXIS_RIGHT_X]), -curva(_asse[JOY_AXIS_RIGHT_Y]))
		v = v.clampf(-1.0, 1.0)
	if _visuale_giu and (v != Vector2.ZERO or _sguardo_da_tasti):
		_sguardo_da_tasti = true
		sguardo_tenuto = true
		sguardo = sguardo.move_toward(Vector2(v.x * SGUARDO_LARGO, v.y * (SGUARDO_SU if v.y > 0.0 else SGUARDO_GIU)), SGUARDO_SVELTO * Partita.DT)
	elif _sguardo_da_tasti:
		_sguardo_da_tasti = false
		sguardo_tenuto = _dito_sguardo >= 0


## finché è vero si guarda la coda (tasto B, B del controller, rotella premuta; a tocco si trascina il dito libero)
func guarda_dietro() -> bool:
	return _mouse_dietro or _ha(&"vola_dietro")


## finché è vero si guarda il nemico agganciato (il tasto con l'occhio; Y o Tab sulla tastiera, croce a destra sul controller)
func guarda_bersaglio() -> bool:
	return tenuto(&"bersaglio") or _ha(&"vola_bersaglio")


## vero se lì c'è un tasto del volo: toccare altrove, mentre si guarda la bomba che cade, riporta all'aereo
func su_un_tasto(p: Vector2) -> bool:
	return _pulsante_sotto(p) != &""


func mancino() -> bool:
	return Impostazioni.leggi("comandi/disposizione_tocco") == "sinistra"


func ricevi(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		var t: InputEventScreenTouch = e
		if t.pressed:
			_dito_giu(t.index, t.position)
		else:
			_dito_su(t.index, t.canceled)
	elif e is InputEventScreenDrag:
		_dito_muovi((e as InputEventScreenDrag).index, (e as InputEventScreenDrag).position)
	elif e is InputEventKey:
		var k: InputEventKey = e
		if not k.echo:
			var codice: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
			if _azione(e, "k%d" % codice, k.pressed):
				dispositivo = &"tastiera"
	elif e is InputEventJoypadButton:
		var b: InputEventJoypadButton = e
		_pad = b.device
		if b.pressed:
			dispositivo = &"controller"
		_azione(e, "j%d" % b.button_index, b.pressed)
	elif e is InputEventJoypadMotion:
		var m: InputEventJoypadMotion = e
		if m.axis < _asse.size():
			_asse[m.axis] = m.axis_value
			if absf(m.axis_value) > (0.4 if m.axis >= JOY_AXIS_TRIGGER_LEFT else 0.2):
				_pad = m.device
				dispositivo = &"controller"
			if _visuale_giu and _leva_libera and (m.axis == JOY_AXIS_RIGHT_X or m.axis == JOY_AXIS_RIGHT_Y) and absf(m.axis_value) > LEVA_GUARDA:
				_visuale_usata = true
			if m.axis == JOY_AXIS_TRIGGER_LEFT:
				var tirato: bool = m.axis_value > (0.3 if _lt_giu else 0.4)
				if tirato and not _lt_giu:
					_cambia_freni()
				_lt_giu = tirato
	elif e is InputEventMouse and e.device != InputEvent.DEVICE_ID_EMULATION:
		_mouse(e as InputEventMouse)


func _azione(e: InputEvent, chiave: String, giu: bool) -> bool:
	if not giu:
		_tenute.erase(chiave)
		if e.is_action(&"vola_visuale"):
			_visuale_giu = false      # lasciato durante un filmato: qui non si cambia visuale
		return false   # lasciare un tasto non cambia il dispositivo in uso
	for azione: StringName in TASTI:
		if azione in DELL_INTERFACCIA or not e.is_action(azione):
			continue
		_tenute[chiave] = azione
		_prima_della_visuale.erase(chiave)      # ripremuto adesso: vale come nuovo
		if _guarda_col_tasto(chiave):
			_visuale_usata = true
		match azione:
			&"vola_schivata": _schivata = true
			&"vola_carrello": carrello = not carrello
			&"vola_flap": _cambia_flap()
			&"vola_ordine": _ordine = true
			&"vola_sgancio": _sgancio = true
			&"vola_postazione": _cambia_posto = true
			&"vola_freno": _cambia_freni()
		return true
	return false


func _mouse(e: InputEventMouse) -> void:
	if e is InputEventMouseMotion:
		var m: InputEventMouseMotion = e
		var mosso: Vector2 = m.screen_relative / TemaUI.pixel_per_punto()
		if dispositivo != &"controller" or absf(mosso.x) + absf(mosso.y) > 4.0:
			if puntatore_bloccato or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				dispositivo = &"mouse"
				var sens: float = Impostazioni.leggi("comandi/sensibilita")
				if postazione > 0:
					_da_girare += Vector2(mosso.x, -mosso.y) * MIRA_MOUSE * sens
					return
				mira.muovi(mosso.x * sens, mosso.y * sens, schermo.x / punto, schermo.y / punto)
		return
	var b: InputEventMouseButton = e
	match b.button_index:
		MOUSE_BUTTON_LEFT:
			_mouse_fuoco = b.pressed
		MOUSE_BUTTON_RIGHT:
			if b.pressed:
				_schivata = true
		MOUSE_BUTTON_MIDDLE:
			_mouse_dietro = b.pressed
		MOUSE_BUTTON_WHEEL_UP:
			if b.pressed:
				manetta = minf(1.0, manetta + TACCA_ROTELLA)
		MOUSE_BUTTON_WHEEL_DOWN:
			if b.pressed:
				manetta = maxf(0.0, manetta - TACCA_ROTELLA)
		_:
			return
	if b.pressed:
		dispositivo = &"mouse"


# ---------------------------------------------------------------- tocco

func _pulsante_sotto(p: Vector2) -> StringName:
	for nome: StringName in _pulsanti:
		var c: Control = _pulsanti[nome]
		if not is_instance_valid(c) or not c.is_visible_in_tree():
			continue
		var r: Rect2 = c.get_global_rect()
		if p.distance_to(r.get_center()) <= r.size.x / 2.0:
			return nome
	return &""


func _dito_giu(dito: int, p: Vector2) -> void:
	dispositivo = &"tocco"
	var nome: StringName = _pulsante_sotto(p)
	if nome != &"":
		_dita[dito] = nome
		_premi(nome)
		return
	if _leva != null and is_instance_valid(_leva) and _leva.is_visible_in_tree() and _leva.get_global_rect().has_point(p):
		_dita[dito] = &"leva"
		_tira_leva(p)
		return
	# alla torretta e al traguardo non c'è cloche: ogni dito libero trascinato gira la mira
	if postazione > 0:
		_dita[dito] = &"mira"
		_dito_mira[dito] = p
		return
	# la metà dello stick: il 60% dal lato del pollice che vola
	var di_stick: bool = p.x > schermo.x * 0.4 if mancino() else p.x < schermo.x * 0.6
	if di_stick and not _dita.values().has(&"stick"):
		_dita[dito] = &"stick"
		_tocco_t0 = _adesso()
		_tocco_x = p.x
		_tocco_y = p.y
		stick_origine = p
		stick_pomello = Vector2.ZERO
		stick_visibile = true
		stick_cambiato.emit(true, stick_origine, stick_pomello)
		return
	# doppio tocco nello spazio libero = schivata. Vale anche col pollice sullo stick (oggi nel gioco web non va)
	_dita[dito] = &""
	if _dito_sguardo < 0:
		_dito_sguardo = dito
		_sguardo_da = p
	var ora: float = _adesso()
	if ora - _doppio_t < DOPPIO_MS and p.distance_to(_doppio_p) < DOPPIO_PUNTI * punto:
		_schivata = true
		_doppio_t = -1000.0
		_vibra_tocco()
	else:
		_doppio_t = ora
		_doppio_p = p


func _premi(nome: StringName) -> void:
	# un tasto spento (carico finito) tiene il dito ma non fa niente
	if _pulsanti[nome].get(&"spento") == true:
		return
	if nome == &"sgancio":
		_sgancio = true
	elif nome == &"bersaglio":
		_bersaglio_t = _adesso()
		_secondo_tocco = _bersaglio_t - _tocco_occhio_t < OCCHIATA_MS
		if _secondo_tocco:
			_ordine_fra = -1.0              # era un doppio tocco: l'ordine del primo non parte
	elif nome == &"posto":
		_cambia_posto = true
	premuto_cambiato.emit(nome, true)
	_vibra_tocco()


## il tasto con l'occhio: tenuto guarda; un tocco solo guarda e, col gregario in ascolto, gli dà l'ordine; due tocchi cambiano
## nemico e basta (un tasto in più per l'ordine non ci sta)
func _lascia_occhio(annullato: bool) -> void:
	var breve: bool = not annullato and _adesso() - _bersaglio_t < TOCCO_BREVE_MS
	_tocco_occhio_t = _bersaglio_t if breve else -100000.0
	if breve and con_gregario and not _secondo_tocco:
		_ordine_fra = _adesso() + ATTESA_ORDINE_MS


func _premi_gregario() -> void:
	_gregario = true


func _dito_muovi(dito: int, p: Vector2) -> void:
	match _dita.get(dito, &""):
		&"stick":
			_tocco_x = p.x
			_tocco_y = p.y
			var d: Vector2 = p - stick_origine
			var massimo: float = INSEGUE_STICK * punto
			if d.length() > massimo:
				stick_origine += d * (1.0 - massimo / d.length())
			stick_pomello = (p - stick_origine).limit_length(RAGGIO_STICK * punto)
			stick_cambiato.emit(true, stick_origine, stick_pomello)
		&"leva":
			_tira_leva(p)
		&"mira":
			var d: Vector2 = (p - _dito_mira.get(dito, p)) / punto
			_dito_mira[dito] = p
			_da_girare += Vector2(d.x, -d.y) * MIRA_DITO * float(Impostazioni.leggi("comandi/sensibilita"))
		&"":
			if dito == _dito_sguardo:
				_guarda(p)


func _guarda(p: Vector2) -> void:
	var d: Vector2 = (p - _sguardo_da) / punto
	if not sguardo_tenuto and d.length() < SGUARDO_SOGLIA:
		return
	sguardo_tenuto = true
	_doppio_t = -1000.0   # chi trascina non sta facendo un doppio tocco
	sguardo = Vector2(clampf(d.x * SGUARDO_PASSO, -2.6, 2.6), clampf(-d.y * SGUARDO_PASSO, -0.6, 1.2))


func _dito_su(dito: int, annullato: bool) -> void:
	if not _dita.has(dito):
		return
	var nome: StringName = _dita[dito]
	_dita.erase(dito)
	if dito == _dito_sguardo:
		_dito_sguardo = -1
		sguardo_tenuto = false
	if nome == &"stick":
		# un tocco breve e fermo ricentra l'inclinazione
		var fermo: bool = Vector2(_tocco_x, _tocco_y).distance_to(stick_origine) < 10.0 * punto
		if inclinazione_scelta and not annullato and fermo and _adesso() - _tocco_t0 < 250.0:
			_tara = true
		stick_visibile = false
		stick_cambiato.emit(false, stick_origine, Vector2.ZERO)
	elif nome != &"" and nome != &"leva" and nome != &"mira" and not _dita.values().has(nome):
		if nome == &"bersaglio":
			_lascia_occhio(annullato)
		premuto_cambiato.emit(nome, false)


## la manetta segue il dito sulla leva e resta dove la si lascia
func _tira_leva(p: Vector2) -> void:
	var r: Rect2 = _leva.get_global_rect()
	var margine: float = 14.0 * punto
	manetta = clampf((r.end.y - margine - p.y) / maxf(1.0, r.size.y - margine * 2.0), 0.0, 1.0)


func _cambia_flap() -> void:
	flap = 0.0 if flap >= 1.0 else flap + 0.5


func _cambia_freni() -> void:
	if ha_freni_picchiata(Sessione.partita.giocatore if Sessione.partita != null else null):
		freni_aperti = not freni_aperti


func tenuto(nome: StringName) -> bool:
	return _dita.values().has(nome)


## il controller in uso si è scollegato (batteria, fuori portata): si torna al tocco, o a ciò che si toccherà. Falso se era un altro
func controller_perso(quale: int) -> bool:
	if dispositivo != &"controller" or quale != _pad:
		return false
	dispositivo = &""
	_pad = -1
	return true


## lascia tutto: pausa, app in secondo piano, finestra che perde il fuoco. Manetta, flap e carrello restano dove sono
func rilascia() -> void:
	for nome: StringName in _dita.values():
		if nome != &"stick" and nome != &"leva" and nome != &"" and nome != &"mira":
			premuto_cambiato.emit(nome, false)
	_dita.clear()
	_tenute.clear()
	_asse.fill(0.0)
	_mouse_fuoco = false
	_mouse_dietro = false
	_lt_giu = false
	_dito_sguardo = -1
	sguardo_tenuto = false
	sguardo = Vector2.ZERO
	_visuale_giu = false
	_sguardo_da_tasti = false
	_schivata = false
	_sgancio = false
	_ordine = false
	_gregario = false
	_ordine_fra = -1.0
	_tocco_occhio_t = -100000.0
	_cambia_posto = false
	_da_girare = Vector2.ZERO
	_dito_mira.clear()
	_schivata_passo = -10000
	_doppio_t = -1000.0
	_tara = true
	mira.centra()
	if stick_visibile:
		stick_visibile = false
		stick_cambiato.emit(false, stick_origine, Vector2.ZERO)


# ---------------------------------------------------------------- la lettura

func _ha(azione: StringName) -> bool:
	for chiave: String in _tenute:
		if _tenute[chiave] == azione and not _guarda_col_tasto(chiave):
			return true
	return false


## si vola col dito: chi prende tastiera, mouse o controller torna a decidere tutto lui
func a_dito() -> bool:
	return dispositivo == &"tocco" or (dispositivo == &"" and tocco_presente)


func leggi(c: ComandiVolo, passo: int) -> void:
	_passo = passo
	var col_dito: bool = a_dito()
	var aereo: Aereo = Sessione.partita.giocatore if Sessione.partita != null else null
	if not _avviato:
		_avviato = true
		if aereo != null and aereo.a_terra:
			manetta = 0.0
			carrello = true
	var sens: float = Impostazioni.leggi("comandi/sensibilita")
	var sx: float = 0.0
	var sy: float = 0.0
	var pedale: float = 0.0
	var fuoco: bool = _mouse_fuoco or tenuto(&"fuoco") or _ha(&"vola_fuoco")
	var turbo: bool = tenuto(&"turbo") or _ha(&"vola_turbo")
	var freno: bool = _ha(&"vola_freno")

	if dispositivo == &"controller":
		sx = curva(_asse[JOY_AXIS_LEFT_X] * sens)
		sy = curva(_asse[JOY_AXIS_LEFT_Y] * sens)   # levetta avanti = muso giù
		if not (_visuale_giu and _leva_libera):      # con R3 tenuto la levetta destra guarda in giro
			pedale = curva(_asse[JOY_AXIS_RIGHT_X])
			manetta = clampf(manetta - curva(_asse[JOY_AXIS_RIGHT_Y]) * PASSO_MANETTA, 0.0, 1.0)
		turbo = turbo or _asse[JOY_AXIS_TRIGGER_RIGHT] > 0.4
		freno = freno or _asse[JOY_AXIS_TRIGGER_LEFT] > 0.4
	elif col_dito:
		if stick_visibile:
			var pieno: float = RAGGIO_STICK * punto
			sx = curva(clampf((_tocco_x - stick_origine.x) / pieno * sens, -1.0, 1.0))
			sy = curva(clampf(-(_tocco_y - stick_origine.y) / pieno * sens, -1.0, 1.0))
		elif inclinazione_scelta:
			var i: Vector2 = _inclinazione(sens)
			sx = i.x
			sy = i.y
	elif dispositivo == &"mouse":
		var m: Vector2 = mira.stick()
		sx = m.x
		sy = m.y

	_sguardo_coi_tasti()

	# coi freni di picchiata il comando resta inserito (aperto o chiuso); il turbo li richiude
	if ha_freni_picchiata(aereo):
		if turbo:
			freni_aperti = false
		freno = freni_aperti   # quando ComandiVolo avrà il campo: c.freni_picchiata = freni_aperti
	freno = freno or tenuto(&"freno")     # il tasto a tocco frena finché lo si tiene, su ogni aereo

	# la tastiera vince sugli assi
	var kx: int = int(_ha(&"vola_destra")) - int(_ha(&"vola_sinistra"))
	var ky: int = int(_ha(&"vola_su")) - int(_ha(&"vola_giu"))
	if kx != 0:
		sx = kx
	if ky != 0:
		sy = ky
	var kp: int = int(_ha(&"vola_pedale_dx")) - int(_ha(&"vola_pedale_sx"))
	if kp != 0:
		pedale = kp
	manetta = clampf(manetta + (int(_ha(&"vola_manetta_su")) - int(_ha(&"vola_manetta_giu"))) * PASSO_MANETTA, 0.0, 1.0)
	if Impostazioni.leggi("comandi/inverti_beccheggio"):
		sy = -sy

	# schivata: come nel gioco web, ogni pressione fa la manovra successiva del giro (tonneau, Immelmann, scarto): la vola il
	# modello arcade, che ha anche la ricarica. Il volo realistico quelle manovre non le ha: lì resta la sfuggita di lato scritta
	# sui comandi di sempre (ala giù, poi si tira)
	var realistico: bool = aereo != null and aereo.modello is VoloFisico
	c.manovra = _schivata and not realistico
	if _schivata and realistico and passo - _schivata_passo >= SCHIVATA_RICARICA:
		_schivata_passo = passo
		_schivata_verso = -1.0 if sx < -0.1 else 1.0
	_schivata = false
	var da: int = passo - _schivata_passo
	if da >= 0 and da < SCHIVATA_PASSI:
		sx = _schivata_verso
		if da >= SCHIVATA_TIRA:
			sy = 1.0
		turbo = true

	# col dito l'aereo fa da sé: carrello, flap e freno li decide il nucleo, e se si vuole spara lui quando il nemico è nel mirino.
	# Si tiene il conto di com'è messo, così chi prende in mano un controller a metà volo non se lo ritrova col carrello giù
	if _automatico and aereo != null:
		carrello = aereo.comandi.carrello
		flap = aereo.comandi.flap
	_automatico = col_dito
	c.automatico = col_dito
	c.fuoco_automatico = col_dito and Impostazioni.leggi("comandi/fuoco_automatico")

	c.rollio = sx
	c.beccheggio = sy
	c.imbardata = pedale
	c.manetta = manetta
	c.emergenza = turbo
	c.freno = freno and not turbo
	c.flap = flap
	c.carrello = carrello
	c.fuoco = fuoco
	c.fuoco_cannone = fuoco
	c.sgancio = _sgancio
	_sgancio = false
	c.ordine = 0
	if _ordine:
		_ordine = false
		ordine_n = (ordine_n + 1) % ORDINI.size()
		c.ordine = ordine_n + 1
	if _ordine_fra >= 0.0 and _adesso() >= _ordine_fra:
		_ordine_fra = -1.0
		_premi_gregario()
	if _gregario:
		_gregario = false
		c.ordine = Ordini.TASTO            # attacca o copri lo decide la battaglia, guardando che cosa sta facendo il gregario
	_posto_chiesto(c, aereo)


## il cambio di posto, e con un posto preso la barra: non muove l'aereo ma la mira (dito e mouse la girano di quanto si sono mossi)
func _posto_chiesto(c: ComandiVolo, aereo: Aereo) -> void:
	# senza nomi di classe: questo file si legge all'apertura, la battaglia no (prova_attesa)
	var b: Partita = Sessione.partita
	var posti: Object = b.get(&"postazioni") if b != null else null
	var quanti: int = posti.quanti() if posti != null else 0
	var prima: int = postazione
	if _posto_di_partenza and quanti > 0 and aereo != null and not aereo.a_terra:
		_posto_di_partenza = false
		postazione = b.call(&"posto_iniziale")
	if _cambia_posto and quanti > 0:
		postazione = (postazione + 1) % (quanti + 1)
	_cambia_posto = false
	if postazione > quanti or aereo == null or aereo.a_terra or not aereo.vivo or (postazione > 0 and not posti.si_puo_alzare(b, aereo)):
		postazione = 0
	if postazione != prima:
		_lascia_la_cloche()
	c.postazione = postazione
	if postazione == 0:
		_da_girare = Vector2.ZERO
		return
	# lo stick di tastiera e controller gira la torretta più piano di quanto muoverebbe la barra
	if not a_dito() and dispositivo != &"mouse":
		c.rollio *= MIRA_LEVA
		c.beccheggio *= MIRA_LEVA
	else:
		var passo: float = float(posti.giro()) * Partita.DT
		var tasti_x: float = c.rollio * MIRA_LEVA if _ha(&"vola_destra") or _ha(&"vola_sinistra") else 0.0
		var tasti_y: float = c.beccheggio * MIRA_LEVA if _ha(&"vola_su") or _ha(&"vola_giu") else 0.0
		c.rollio = clampf(_da_girare.x / passo + tasti_x, -1.0, 1.0)
		c.beccheggio = clampf(_da_girare.y / passo + tasti_y, -1.0, 1.0)
		_da_girare -= Vector2(c.rollio - tasti_x, c.beccheggio - tasti_y) * passo
	c.imbardata = 0.0


## cambiando posto lo stick sotto il pollice non vale più
func _lascia_la_cloche() -> void:
	_da_girare = Vector2.ZERO
	for dito: int in _dita.keys():
		if _dita[dito] == &"stick" or _dita[dito] == &"mira" or _dita[dito] == &"":
			_dita.erase(dito)
	_dito_mira.clear()
	_dito_sguardo = -1
	sguardo_tenuto = false
	sguardo = Vector2.ZERO
	mira.centra()
	if stick_visibile:
		stick_visibile = false
		stick_cambiato.emit(false, stick_origine, Vector2.ZERO)


## rollio e beccheggio dal telefono inclinato: 32° e 22° per il massimo, ricentrabile. [DA VERIFICARE sul telefono]
func _inclinazione(sens: float) -> Vector2:
	var g: Vector3 = gravita_finta if gravita_finta != Vector3.ZERO else Input.get_gravity()
	if g.length() < 1.0:
		return Vector2.ZERO
	var su: Vector3 = -g.normalized()
	if _tara:
		_neutro = asin(clampf(su.z, -1.0, 1.0))
		_tara = false
	var piatto: bool = Vector2(su.x, su.y).length() < 0.3
	var rollio: float = 0.0 if piatto else atan2(-su.x, su.y)
	var beccheggio: float = asin(clampf(su.z, -1.0, 1.0)) - _neutro
	return Vector2(curva(clampf(rollio / INCLINA_ROLLIO * sens, -1.0, 1.0)), curva(clampf(-beccheggio / INCLINA_BECCHEGGIO * sens, -1.0, 1.0)))


## nel browser Godot 4.8 non legge i sensori: lì la voce non si offre, e se è accesa dall'app si guida lo stesso col dito
static func inclinazione_possibile(web: bool = OS.has_feature("web")) -> bool:
	return not web


# ---------------------------------------------------------------- vibrazione

## un colpetto per gli spari, più forte per i colpi presi e il tocco a terra. `io` = id del giocatore
func evento(e: Evento, io: int) -> void:
	match e.tipo:
		Evento.Tipo.SPARO:
			if e.chi == io and e.passo - _passo_vibra >= 8:   # non a ogni colpo: sarebbe un ronzio continuo
				_passo_vibra = e.passo
				vibra(0.2, 14)
		Evento.Tipo.COLPO_AEREO:
			if e.chi == io:
				vibra(0.6, 80)
		Evento.Tipo.TOCCO:
			if e.chi == io:
				if e.forza > 3.0:
					vibra(0.9, 160)
				else:
					vibra(0.5, 80)
		Evento.Tipo.ABBATTUTO:
			if e.chi == io:
				vibra(1.0, 400)


func vibra(forte: float, ms: int) -> void:
	if not Impostazioni.leggi("comandi/vibrazione"):
		return
	if dispositivo == &"controller":
		vibrazioni += 1
		var debole: float = forte * 0.6 if forte >= 0.3 else 0.0
		if PaginaWeb.web:
			PaginaWeb.vibra_controller(_pad, debole, forte, ms)   # nel browser «strong» è il motore grosso: in Godot è il secondo numero
		else:
			Input.start_joy_vibration(_pad, forte, debole, ms / 1000.0)
	elif a_dito() and PaginaWeb.vibra_telefono():
		vibrazioni += 1
		Input.vibrate_handheld(ms, forte)


func _vibra_tocco() -> void:
	vibra(0.3, 8)


func _adesso() -> float:
	return orologio_ms if orologio_ms >= 0.0 else float(Time.get_ticks_msec())
