extends "res://prove/prestazioni/battaglia_continua.gd"
## Le missioni del menu una dopo l'altra, intere: quale costa di più? Va con --lunga e missioni.json; la risoluzione del 3D resta ferma,
## altrimenti il confronto sarebbe fra scale diverse. La traccia al secondo porta il nome della missione.

const MASSIMO: float = 240.0         ## secondi di partita: se il pilota finto non la chiude si passa alla prossima

var _elenco: Array[StringName] = []
var _ora: int = -1


func stato() -> Dictionary:
	var s: Dictionary = super()
	if not s.is_empty():
		s["missione"] = _elenco[_ora]
		if s["partita_s"] > MASSIMO and in_gioco:
			_un_altra()
	return s


func _un_altra() -> void:
	if _elenco.is_empty():
		_elenco = AmbienteMissione.giocabili()
	_ora = (_ora + 1) % _elenco.size()
	_principale.scegli(_elenco[_ora])
	await super()
