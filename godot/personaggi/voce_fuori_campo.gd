class_name VoceFuoriCampo
extends AudioStreamPlayer
## Una battuta detta da qualcuno che non si vede: stessi comandi e stessi segnali di Personaggio, senza volto.

signal frase(chiave: StringName)
signal finito

var battuta: Battuta = null
var _prossima_frase: int = 0


func _init() -> void:
	bus = &"Voci"


func parla(quale: StringName, lingua: String = "") -> void:
	var b: Battuta = Battuta.carica(quale, lingua)
	if b == null:
		finito.emit.call_deferred()
		return
	zitto()
	battuta = b
	_prossima_frase = 0
	stream = b.voce
	play()


func zitto() -> void:
	if battuta == null:
		return
	battuta = null
	stop()
	finito.emit()


func sta_parlando() -> bool:
	return battuta != null


func _process(_delta: float) -> void:
	if battuta == null:
		return
	var ora: float = get_playback_position() if playing else battuta.durata
	while battuta != null and _prossima_frase < battuta.frasi.size() and ora >= battuta.frasi[_prossima_frase]:
		_prossima_frase += 1
		frase.emit(battuta.chiave_frase(_prossima_frase - 1))
	if battuta != null and not playing:
		zitto()
