class_name Ritmo
extends RefCounted
## Sull'iPhone 30 fotogrammi al secondo fissi invece di un numero che va e viene (28/12, regola «fotogrammi» di dati/volo/regole.json). Lo tiene
## la pagina (`ritmo` in pagina.js); qui si sa qual è, per chi conta i fotogrammi. La simulazione resta a sessanta passi al secondo

static var fps: int = 0      ## il ritmo fisso in vigore, 0 = libero


## quello voluto per una partita. Senza nomi di classe della battaglia: questo si legge all'apertura del gioco (prova_attesa)
static func per(p: Partita) -> int:
	var regole: Variant = p.get(&"regole")
	return int((regole as Dictionary).get("fotogrammi", 0)) if regole is Dictionary else 0


static func metti(voluti: int) -> void:
	var pagina: Object = Pacchetti.fonte
	var puo: bool = pagina != null and (pagina is JavaScriptObject or pagina.has_method(&"ritmo"))
	fps = int(pagina.call(&"ritmo", voluti)) if puo else 0


## ogni quanti fotogrammi, per chi a sessanta al secondo lavora uno ogni `a_sessanta`
static func ogni(a_sessanta: int) -> int:
	return a_sessanta if fps == 0 else maxi(1, a_sessanta * fps / 60)
