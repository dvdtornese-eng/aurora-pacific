class_name PaginaWeb
extends RefCounted
## Il gioco nel browser e la pagina che lo ospita (`window.auroraPagina`, scritta in strumenti/web): tacca, schermo intero, ritorno al
## Portale, schermo che resta acceso, vibrazione del controller, pagina nascosta.
## La CSP di tornil.it vieta eval: qui si usano solo get_interface e create_callback. Fuori dal browser ogni funzione risponde «no».

const MARGINI_MS: int = 300          ## i margini si richiedono alla pagina al massimo ogni tanto: la disposizione li legge spesso

static var web: bool = OS.has_feature("web")
## gli oggetti del browser. Le prove ci mettono i loro, fatti di Dictionary e oggetti con gli stessi nomi
static var pagina: Variant = _oggetto("auroraPagina")
static var navigatore: Variant = _oggetto("navigator")
static var documento: Variant = _oggetto("document")
static var finestra_js: Variant = _oggetto("window")

static var _margini: Vector4 = Vector4.ZERO
static var _margini_di: Vector2i = Vector2i.ZERO
static var _margini_ms: int = -MARGINI_MS
static var _ascolti: Array[Callable] = []
static var _f_vista: Variant = null  ## le funzioni date al browser vivono finché qualcuno le tiene
static var _linea_ascolti: Array[Callable] = []
static var _f_linea: Variant = null
static var _f_blocco: Array = []
static var _blocco: Variant = null   ## la richiesta di tenere acceso lo schermo
static var _acceso: bool = false


static func _oggetto(nome: String) -> Variant:
	return JavaScriptBridge.get_interface(nome) if OS.has_feature("web") else null


## la pagina offre questa funzione? (una pagina più vecchia del gioco può non averla)
static func _offre(che: Variant, nome: StringName) -> bool:
	if not che is Object:
		return false
	return (che as Object).get(nome) != null if che is JavaScriptObject else (che as Object).has_method(nome)


## a che punto è la preparazione del menu: la pagina la mostra sotto il video di presentazione
static func preparo(parte: float) -> void:
	if web and _offre(pagina, &"preparo"):
		(pagina as Object).call(&"preparo", parte)


## margini dell'area sicura in punti: sinistra, alto, destra, basso
static func margini(finestra: Vector2i = Vector2i.ZERO) -> Vector4:
	if not web or not _offre(pagina, &"margini"):
		return Vector4.ZERO
	var ora: int = Time.get_ticks_msec()
	if finestra != _margini_di or ora - _margini_ms >= MARGINI_MS:
		_margini_di = finestra
		_margini_ms = ora
		var m: Variant = (pagina as Object).call(&"margini")
		_margini = Vector4(float(m.sinistra), float(m.alto), float(m.destra), float(m.basso)).maxf(0.0)
	return _margini


## quanto copre la tastiera del telefono, in punti dal fondo della pagina. Safari non rimpicciolisce la pagina: rimpicciolisce solo
## la parte che si vede (visualViewport). Sotto i 100 punti sono le barre di Safari, non una tastiera
static func tastiera() -> float:
	if not web or finestra_js == null or finestra_js.visualViewport == null:
		return 0.0
	var vista: Variant = finestra_js.visualViewport
	var coperto: float = float(finestra_js.innerHeight) - float(vista.offsetTop) - float(vista.height) * float(vista.scale)
	return coperto if coperto >= 100.0 else 0.0


## Safari su iPad si presenta come un Mac: lo distingue lo schermo a tocco (un Mac dice 0 dita)
static func e_ipad(mac: bool = OS.has_feature("web_macos"), ios: bool = OS.has_feature("web_ios")) -> bool:
	return web and mac and not ios and navigatore != null and int(navigatore.maxTouchPoints) > 1


# ---------------------------------------------------------------- schermo intero e uscita

## su iPhone Safari non lo permette: lì vale «Aggiungi alla schermata Home»
static func schermo_intero_possibile() -> bool:
	return web and documento != null and (documento.fullscreenEnabled == true or documento.webkitFullscreenEnabled == true)


static func a_schermo_intero() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN


## da chiamare dentro un tocco, un clic o un tasto: altrimenti il browser dice di no
static func schermo_intero(si: bool) -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if si else DisplayServer.WINDOW_MODE_WINDOWED)


static func si_esce() -> bool:
	return web and _offre(pagina, &"esci")


## le misure di chi gioca (strumenti/web/pagina.js): la schermata la apre chi amministra il sito, o chi ha il segno messo da ?misure=1
static func misure_visibili() -> bool:
	return web and _offre(pagina, &"misureVisibili") and bool((pagina as Object).call(&"misureVisibili"))


static func permetti_misure() -> void:
	if web and _offre(pagina, &"permettiMisure"):
		(pagina as Object).call(&"permettiMisure")


static func apri_misure() -> void:
	if web and _offre(pagina, &"misure"):
		(pagina as Object).call(&"misure")


## va alla Regia (lo studio delle missioni), accanto al gioco
static func apri_studio(file: String = "") -> void:
	var posto: Variant = _oggetto("location")
	if posto != null:
		posto.assign(ChiamateTornil.REGIA + ("" if file == "" else "?file=" + file))


## torna al Portale di tornil.it
static func esci() -> void:
	if si_esce():
		(pagina as Object).call(&"esci")


## una foto (JPEG) alla pagina: su iPhone e iPad apre il foglio di condivisione, con «Salva immagine», altrove la scarica. Da chiamare
## dentro un tocco. Falso se la pagina è più vecchia del gioco e non lo sa fare
static func salva_foto(jpeg: PackedByteArray, nome: String) -> bool:
	if not web or not _offre(pagina, &"foto"):
		return false
	(pagina as Object).call(&"foto", Marshalls.raw_to_base64(jpeg), nome)
	return true


## la pagina fa un video di ciò che si vede e si sente, da qui a `gira(false)`. Dove il browser non sa farlo non succede niente
static func gira(si: bool) -> void:
	if web and _offre(pagina, &"gira"):
		(pagina as Object).call(&"gira", si)


## l'ultimo video è finito e si può condividere
static func ha_video() -> bool:
	return web and _offre(pagina, &"haVideo") and bool((pagina as Object).call(&"haVideo"))


## come `salva_foto`: il foglio di condivisione, o lo scarico. Da chiamare dentro un tocco
static func condividi_video(nome: String) -> void:
	if ha_video():
		(pagina as Object).call(&"condividiVideo", nome)


static func butta_video() -> void:
	if web and _offre(pagina, &"buttaVideo"):
		(pagina as Object).call(&"buttaVideo")


# ---------------------------------------------------------------- pagina nascosta, schermo acceso

## `chi` riceve vero quando la pagina torna in vista e falso quando si nasconde (altra app, altra scheda, telefono bloccato).
## Godot nel browser non lo dice da solo: il disegno si ferma e al ritorno il volo riprenderebbe di colpo
static func ascolta(chi: Callable) -> void:
	if not web or documento == null:
		return
	if _f_vista == null:
		_f_vista = _funzione(func(_argomenti: Array) -> void: _cambiata(documento.hidden != true))
		(documento as Object).call(&"addEventListener", "visibilitychange", _f_vista)
	if not _ascolti.has(chi):
		_ascolti.append(chi)


static func non_ascoltare(chi: Callable) -> void:
	_ascolti.erase(chi)
	_linea_ascolti.erase(chi)


## `chi` è chiamato quando il telefono ritrova la linea (evento «online» della finestra)
static func ascolta_linea(chi: Callable) -> void:
	if not web or finestra_js == null:
		return
	if _f_linea == null:
		_f_linea = _funzione(func(_argomenti: Array) -> void: _linea_tornata())
		(finestra_js as Object).call(&"addEventListener", "online", _f_linea)
	if not _linea_ascolti.has(chi):
		_linea_ascolti.append(chi)


static func _linea_tornata() -> void:
	_linea_ascolti = _linea_ascolti.filter(func(c: Callable) -> bool: return c.is_valid())
	for c: Callable in _linea_ascolti.duplicate():
		c.call()


static func _cambiata(in_vista: bool) -> void:
	_ascolti = _ascolti.filter(func(c: Callable) -> bool: return c.is_valid())
	for c: Callable in _ascolti.duplicate():
		c.call(in_vista)
	if in_vista and _acceso:             # il browser lascia andare il blocco quando la pagina si nasconde
		_chiedi_blocco()


## in volo col controller nessuno tocca lo schermo, e un telefono dopo mezzo minuto si spegne
static func schermo_acceso(si: bool) -> void:
	if si == _acceso:
		return
	_acceso = si
	if si:
		_chiedi_blocco()
	elif _blocco != null:
		(_blocco as Object).call(&"release")
		_blocco = null


static func _chiedi_blocco() -> void:
	if not web or navigatore == null or navigatore.wakeLock == null:
		return
	var promessa: Variant = (navigatore.wakeLock as Object).call(&"request", "screen")
	if not promessa is Object:
		return
	var preso: Variant = _funzione(func(a: Array) -> void:
		_blocco = a[0] if not a.is_empty() else null
		if not _acceso and _blocco != null:   # nel frattempo il volo è finito
			(_blocco as Object).call(&"release")
			_blocco = null)
	var negato: Variant = _funzione(func(_a: Array) -> void: _blocco = null)   # risparmio energetico: pazienza
	_f_blocco = [preso, negato]
	(promessa as Object).call(&"then", preso, negato)


# ---------------------------------------------------------------- controller

## il controller come lo descrive il browser, null se non c'è
static func _controller(quale: int) -> Variant:
	if not web or not _offre(navigatore, &"getGamepads") or quale < 0:
		return null
	var tutti: Variant = (navigatore as Object).call(&"getGamepads")
	return null if tutti == null or quale >= int(tutti.length) else tutti[quale]


## «DualSense Wireless Controller…»: Godot nel browser li chiama tutti «Standard Gamepad Mapping»
static func nome_controller(quale: int) -> String:
	var pad: Variant = _controller(quale)
	return Input.get_joy_name(quale) if pad == null else String(pad.id)


## Godot 4.8 nel browser non fa vibrare i controller. Su iPhone e iPad Safari non lo permette ancora: lì non succede niente
static func vibra_controller(quale: int, forte: float, debole: float, ms: int) -> void:
	var pad: Variant = _controller(quale)
	if pad == null or not _offre(pad.vibrationActuator, &"playEffect"):
		return
	var come: Variant = JavaScriptBridge.create_object("Object") if OS.has_feature("web") else {}
	come.duration = ms
	come.strongMagnitude = clampf(forte, 0.0, 1.0)
	come.weakMagnitude = clampf(debole, 0.0, 1.0)
	(pad.vibrationActuator as Object).call(&"playEffect", "dual-rumble", come)


## il telefono sa vibrare? Safari su iPhone no, e Godot lo scriverebbe nella console a ogni colpo
static func vibra_telefono() -> bool:
	return not web or _offre(navigatore, &"vibrate")


static func _funzione(f: Callable) -> Variant:
	return JavaScriptBridge.create_callback(f) if OS.has_feature("web") else f
