class_name SuoniUI
extends RefCounted
## I clic di menu e pannelli, in volo e fuori: SuoniUI.suona(&"conferma"). Nomi: clic, conferma, indietro, errore.
## Suonano anche in pausa. Senza autoload: ogni clic è un lettore sotto la radice, che poi se ne va.

const INSIEME: int = 2

static var vivi: Array[AudioStreamPlayer] = []


static func suona(nome: StringName = &"clic") -> AudioStreamPlayer:
	BusAudio.prepara()
	var s: SchedaSuono = TabellaSuoni.unica().scheda(StringName("ui_" + nome))
	if s == null:
		return null
	vivi = vivi.filter(func(l: Variant) -> bool: return is_instance_valid(l) and not (l as Node).is_queued_for_deletion())
	while vivi.size() >= INSIEME:
		vivi.pop_front().queue_free()
	var l: AudioStreamPlayer = AudioStreamPlayer.new()
	l.stream = s.flussi[0]
	l.bus = s.bus
	l.volume_db = s.db
	l.pitch_scale = 1.0 + randf_range(-s.tono_var, s.tono_var)
	l.process_mode = Node.PROCESS_MODE_ALWAYS
	l.autoplay = true
	BusAudio.adatta(l)
	l.finished.connect(l.queue_free)
	vivi.append(l)
	# rimandato: chi chiama può essere un menu che sta ancora montando i suoi nodi
	(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(l)
	return l
