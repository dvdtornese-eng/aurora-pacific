class_name RadioAudio
extends RefCounted
## La voce sul bus Voci: alla radio (filtro del 1942, fruscio, squelch in apertura e chiusura) o asciutta, quando
## chi parla è in scena.

const SENZA_VOCE: float = 1.6    ## s: quanto resta aperto il canale se la battuta non ha un file

var tab: TabellaSuoni
var pool: PoolVoci
var lettore: AudioStreamPlayer = AudioStreamPlayer.new()
var trasmette: bool = false
var _fruscio: StratoAudio
var _ora: float = 0.0            ## secondi veri: la radio non rallenta col rallentatore
var _fine: float = 0.0


func _init(t: TabellaSuoni, p: PoolVoci, padre: Node) -> void:
	tab = t
	pool = p
	_fruscio = StratoAudio.new(t.scheda(&"fruscio"))
	lettore.bus = &"Voci"
	lettore.volume_db = t.grezza.get("voce_db", 0.0)
	BusAudio.adatta(lettore)
	padre.add_child(lettore)


func radio(voce: AudioStream, sec: float) -> void:
	var durata: float = sec if sec > 0.0 else (voce.get_length() if voce != null else SENZA_VOCE)
	if trasmette and voce == null:
		_fine = maxf(_fine, _ora + durata)
		return
	if not trasmette:
		trasmette = true
		BusAudio.radio(true)
		var s: SchedaSuono = tab.scheda(&"squelch_apri")
		pool.avvia(s, s.db, 1.0)
		_fruscio.regola(pool, 1.0)
	_suona(voce)
	_fine = _ora + durata


func asciutta(voce: AudioStream) -> void:
	if trasmette:
		trasmette = false
		_fruscio.ferma(pool)
	BusAudio.radio(false)
	_suona(voce)


func _suona(voce: AudioStream) -> void:
	lettore.stop()
	lettore.stream = voce
	if voce != null:
		lettore.play()


func aggiorna(delta_vero: float) -> void:
	_ora += delta_vero
	if not trasmette:
		# il filtro resta acceso il tempo dello squelch di chiusura
		if BusAudio.acceso(&"Voci", "radio_alti") and _ora > _fine + 0.3:
			BusAudio.radio(false)
		return
	_fruscio.regola(pool, 1.0)
	if _ora < _fine:
		return
	trasmette = false
	_fine = _ora
	lettore.stop()
	_fruscio.ferma(pool)
	var s: SchedaSuono = tab.scheda(&"squelch_chiudi")
	pool.avvia(s, s.db, 1.0)


## qualcuno sta parlando sul bus Voci (noi, o un altro pezzo del gioco)
func attiva() -> bool:
	var i: int = AudioServer.get_bus_index(&"Voci")
	if AudioServer.is_bus_mute(i):
		return false
	return trasmette or lettore.playing or AudioServer.get_bus_peak_volume_left_db(i, 0) > -45.0


func ferma() -> void:
	trasmette = false
	_fine = _ora
	lettore.stop()
	_fruscio.ferma(pool)
	BusAudio.radio(false)
