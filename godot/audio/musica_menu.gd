class_name MusicaMenu
extends Node
## La musica delle schermate: la tiene Principale, una sola per menu, hangar, briefing e rapporto; in volo lascia il posto.
## Il brano è quello di «musica.menu» in audio/suoni.json; il volume è il cursore «Musica» delle Impostazioni.

const GRUPPO: StringName = &"musica_schermate"

var lettore: AudioStreamPlayer = AudioStreamPlayer.new()
var _db: float = 0.0
var _indietro: float = 0.0                 ## dB tolti nel briefing, dove parla qualcuno
var _zitta: bool = false                   ## chi ha la sua musica (il cinegiornale) la fa tacere
var _sfumatura: Tween = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(GRUPPO)
	BusAudio.prepara()
	var t: TabellaSuoni = TabellaSuoni.unica()
	var d: Dictionary = t.grezza["musica"]
	var s: AudioStreamOggVorbis = (load(t.grezza["cartella"] + d["menu"]["file"] + ".ogg") as AudioStreamOggVorbis).duplicate()
	s.loop = true
	lettore.stream = s
	lettore.bus = &"Musica"
	lettore.volume_db = -20.0              # subito presente: il video di apertura si sta spegnendo adesso
	BusAudio.adatta(lettore)
	add_child(lettore)
	lettore.play()
	_db = float(d["menu"]["db"])
	_porta(_voluta(), 0.8)


## nel briefing parla qualcuno: la musica resta, un passo indietro
func sotto_le_voci(si: bool) -> void:
	_indietro = 8.0 if si else 0.0
	if is_inside_tree():
		_porta(_voluta(), 0.8)


func zitta(si: bool) -> void:
	_zitta = si
	if is_inside_tree():
		_porta(_voluta(), 0.4)


func _voluta() -> float:
	return -60.0 if _zitta else _db - _indietro


## si va in volo: sfuma e se ne va
func lascia() -> void:
	if not is_inside_tree():
		queue_free()
		return
	_porta(-40.0, 0.8)
	_sfumatura.tween_callback(queue_free)


func _porta(db: float, secondi: float) -> void:
	if _sfumatura != null:
		_sfumatura.kill()
	_sfumatura = create_tween()
	_sfumatura.tween_property(lettore, "volume_db", db, secondi)
