class_name Ritmo
extends RefCounted
## Battaglia aperta sull'iPhone: 30 fotogrammi al secondo fissi invece di un numero che va e viene (scelta di Davide, 28/12). Lo tiene
## la pagina (`ritmo` in pagina.js); qui si sa qual è, per chi conta i fotogrammi. La simulazione resta a sessanta passi al secondo

const BATTAGLIA: int = 30

static var fps: int = 0      ## il ritmo fisso in vigore, 0 = libero


## quello voluto per una missione: solo la Battaglia aperta, il resto del gioco aspetta il suo giudizio
static func per(missione: StringName) -> int:
	return BATTAGLIA if missione == &"atollo" else 0


static func metti(voluti: int) -> void:
	var pagina: Object = Pacchetti.fonte
	var puo: bool = pagina != null and (pagina is JavaScriptObject or pagina.has_method(&"ritmo"))
	fps = int(pagina.call(&"ritmo", voluti)) if puo else 0


## ogni quanti fotogrammi, per chi a sessanta al secondo lavora uno ogni `a_sessanta`
static func ogni(a_sessanta: int) -> int:
	return a_sessanta if fps == 0 else maxi(1, a_sessanta * fps / 60)
