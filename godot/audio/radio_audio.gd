class_name RadioAudio
extends RefCounted
## Il canale che suona: una voce per volta, col suo timbro. Alla radio (filtro del 1942, squelch in apertura e
## chiusura, fruscio, motore sotto) o all'interfono di bordo (niente filtro né squelch, vento dietro). Chi parla e
## quando lo decide CodaRadio. I numeri dei timbri stanno in audio/suoni.json, «radio» → «timbri».

const CODA_SQUELCH: float = 0.3   ## s: il filtro resta acceso il tempo dello squelch di chiusura

var tab: TabellaSuoni
var pool: PoolVoci
var lettore: AudioStreamPlayer = AudioStreamPlayer.new()
var aperto: bool = false          ## c'è una chiamata in corso, per radio o all'interfono
var trasmette: bool = false       ## la chiamata in corso è per radio: canale aperto
var timbro: StringName = &""      ## quello della chiamata in corso
var _strati: Array[StratoAudio] = []
var _fruscio_db: float = 0.0
var _voce_db: float = 0.0
var _volume: float = 1.0          ## scende a zero nello stacco di chi viene interrotto
var _chiuso_da: float = 0.0


func _init(t: TabellaSuoni, p: PoolVoci, padre: Node) -> void:
	tab = t
	pool = p
	lettore.bus = &"Voci"
	BusAudio.adatta(lettore)
	padre.add_child(lettore)


## apre il canale col timbro dato. Senza voce (battuta non registrata) alla radio restano squelch e fruscio
func apri(quale: StringName, voce: AudioStream) -> void:
	chiudi()
	var d: Dictionary = (tab.grezza["radio"]["timbri"] as Dictionary)[String(quale)]
	timbro = quale
	aperto = true
	trasmette = d["radio"]
	_volume = 1.0
	_voce_db = float(tab.grezza.get("voce_db", 0.0)) + float(d.get("voce_db", 0.0))
	BusAudio.radio(trasmette)
	if trasmette:
		BusAudio.banda(d["alti_hz"], d["bassi_hz"], d["sporco"])
		var s: SchedaSuono = tab.scheda(&"squelch_apri")
		pool.avvia(s, s.db, 1.0)
		_fruscio_db = d["fruscio_db"]
		_strati.append(StratoAudio.new(tab.scheda(&"fruscio")))
	if voce != null:
		for nome: String in d.get("sotto", []):
			_strati.append(StratoAudio.new(tab.scheda(StringName(nome))))
	_suona(voce)
	_regola_strati()


func chiudi() -> void:
	if not aperto:
		return
	aperto = false
	lettore.stop()
	for s: StratoAudio in _strati:
		s.ferma(pool)
	_strati.clear()
	_chiuso_da = 0.0
	if trasmette:
		trasmette = false
		var fine: SchedaSuono = tab.scheda(&"squelch_chiudi")
		pool.avvia(fine, fine.db, 1.0)


## da 1 a 0: la voce interrotta si sfuma prima di chiudere, senza schiocchi
func sfuma(volume: float) -> void:
	_volume = clampf(volume, 0.0, 1.0)
	lettore.volume_db = _voce_db + linear_to_db(maxf(_volume, 0.001))
	_regola_strati()


## la voce asciutta, di un personaggio che è in scena
func asciutta(voce: AudioStream) -> void:
	chiudi()
	BusAudio.radio(false)
	_voce_db = tab.grezza.get("voce_db", 0.0)
	_volume = 1.0
	_suona(voce)


func _suona(voce: AudioStream) -> void:
	lettore.stop()
	lettore.stream = voce
	lettore.volume_db = _voce_db
	if voce != null:
		lettore.play()


func _regola_strati() -> void:
	for s: StratoAudio in _strati:
		s.regola(pool, _volume, 1.0, Vector3.ZERO, _fruscio_db if s.scheda.chiave == &"fruscio" else 0.0)


func aggiorna(delta_vero: float) -> void:
	if aperto:
		_regola_strati()
		return
	_chiuso_da += delta_vero
	if _chiuso_da > CODA_SQUELCH and BusAudio.acceso(&"Voci", "radio_alti") and not lettore.playing:
		BusAudio.radio(false)


## qualcuno sta parlando sul bus Voci (noi, o un altro pezzo del gioco)
func attiva() -> bool:
	var i: int = AudioServer.get_bus_index(&"Voci")
	if AudioServer.is_bus_mute(i):
		return false
	return aperto or lettore.playing or AudioServer.get_bus_peak_volume_left_db(i, 0) > -45.0


func ferma() -> void:
	aperto = false
	trasmette = false
	lettore.stop()
	for s: StratoAudio in _strati:
		s.ferma(pool)
	_strati.clear()
	BusAudio.radio(false)
