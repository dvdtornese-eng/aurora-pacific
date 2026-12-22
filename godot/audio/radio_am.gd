class_name RadioAM
extends RefCounted
## La radio a onde medie che il pilota ascolta in volo (op1-s1: una stazione di Honolulu). Segue le fasi della
## missione, secondo «radio_am» in audio/suoni.json: si sente, tace senza fermarsi, o si spegne di colpo.

var lettore: AudioStreamPlayer = AudioStreamPlayer.new()
var spenta: bool = false         ## dopo lo stacco non torna più
var _tabella: Dictionary = {}
var _cartella: String = ""
var _db: float = 0.0
var _voluto: float = 0.0         ## 0..1
var _volume: float = 0.0


func _init(t: TabellaSuoni, padre: Node) -> void:
	_tabella = t.grezza.get("radio_am", {})
	_cartella = t.grezza["cartella"]
	lettore.bus = &"Musica"
	BusAudio.adatta(lettore)
	padre.add_child(lettore)


func fase(missione: StringName, nome: StringName) -> void:
	var d: Dictionary = _tabella.get(String(missione), {})
	if spenta or d.is_empty() or not (d["fasi"] as Dictionary).has(String(nome)):
		return
	var livello: Variant = d["fasi"][String(nome)]
	if livello is String:        # «stacco»: la stazione sparisce a metà nota
		ferma()
		spenta = true
		return
	_voluto = 0.0 if livello == null else db_to_linear(float(livello))
	if _voluto > 0.0 and not lettore.playing:
		var s: AudioStreamOggVorbis = (load(_cartella + d["file"] + ".ogg") as AudioStreamOggVorbis).duplicate()
		s.loop = true
		_db = d["db"]
		_volume = _voluto
		lettore.stream = s
		lettore.volume_db = _db + linear_to_db(_volume)
		lettore.play()


func aggiorna(delta: float) -> void:
	_volume = move_toward(_volume, _voluto, delta / 1.5)
	lettore.volume_db = _db + linear_to_db(maxf(_volume, 0.0001))


## finché si sente, e dopo lo stacco (il silenzio è della storia), l'orchestra non entra
func copre_la_musica() -> bool:
	return spenta or (lettore.playing and _voluto > 0.0)


func ferma() -> void:
	lettore.stop()
	_voluto = 0.0
	_volume = 0.0


func azzera() -> void:
	ferma()
	spenta = false
