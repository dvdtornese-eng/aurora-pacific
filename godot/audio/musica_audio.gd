class_name MusicaAudio
extends RefCounted
## La musica della partita in un AudioStreamInteractive, che cambia brano alla battuta dopo. Quale ci vuole lo dice RegiaMusica. Il silenzio (kill cam) non aspetta: sfuma subito. «coperta» = la radio di bordo suona e l'orchestra tace.

const STATI: Array[StringName] = [&"calma", &"tensione", &"ingaggio", &"respiro", &"ripresa", &"ingaggio2", &"respiro2",
		&"vittoria", &"sconfitta"]

var flusso: AudioStreamInteractive = AudioStreamInteractive.new()
var lettore: AudioStreamPlayer = AudioStreamPlayer.new()
var stato: StringName = &""      ## l'ultimo chiesto
var finale: bool = false
var silenzio: bool = false
var coperta: bool = false
var _db: float = -10.0
var _volume: float = 1.0


func _init(t: TabellaSuoni, padre: Node) -> void:
	var d: Dictionary = t.grezza.get("musica", {})
	_db = d.get("db", _db)
	flusso.clip_count = STATI.size()
	for i: int in STATI.size():
		var r: Dictionary = d["stati"][String(STATI[i])]
		var s: AudioStreamOggVorbis = (load(t.grezza["cartella"] + r["file"] + ".ogg") as AudioStreamOggVorbis).duplicate()
		s.loop = r["anello"]
		s.bpm = r["bpm"]
		s.bar_beats = int(r.get("misura", 4))
		s.beat_count = int(roundf(s.get_length() * s.bpm / 60.0)) if s.loop else 0
		flusso.set_clip_name(i, STATI[i])
		flusso.set_clip_stream(i, s)
	flusso.add_transition(AudioStreamInteractive.CLIP_ANY, AudioStreamInteractive.CLIP_ANY,
			AudioStreamInteractive.TRANSITION_FROM_TIME_NEXT_BAR, AudioStreamInteractive.TRANSITION_TO_TIME_START,
			AudioStreamInteractive.FADE_CROSS, 2.0)
	lettore.bus = &"Musica"
	lettore.stream = flusso
	BusAudio.adatta(lettore)
	padre.add_child(lettore)


func chiedi(nuovo: StringName) -> void:
	if finale or nuovo == stato:
		return
	stato = nuovo
	if not lettore.playing:
		flusso.initial_clip = STATI.find(nuovo)
		_volume = 0.0 if coperta else _volume
		lettore.volume_db = _db + linear_to_db(maxf(_volume, 0.0001))
		lettore.play()
	else:
		(lettore.get_stream_playback() as AudioStreamPlaybackInteractive).switch_to_clip(STATI.find(nuovo))


func chiudi_con(vinta: bool) -> void:
	chiedi(&"vittoria" if vinta else &"sconfitta")
	finale = true


func aggiorna(delta: float) -> void:
	var zitta: bool = silenzio or coperta
	_volume = move_toward(_volume, 0.0 if zitta else 1.0, delta / (0.35 if zitta else 1.2))
	lettore.volume_db = _db + linear_to_db(maxf(_volume, 0.0001))


func clip_in_corso() -> StringName:
	if not lettore.playing:
		return &""
	return STATI[(lettore.get_stream_playback() as AudioStreamPlaybackInteractive).get_current_clip_index()]


func ferma() -> void:
	lettore.stop()
	stato = &""
	finale = false
	silenzio = false
	coperta = false
	_volume = 1.0
