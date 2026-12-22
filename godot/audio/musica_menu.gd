class_name MusicaMenu
extends Node
## La musica delle schermate: basta `add_child(MusicaMenu.new())` in un menu; entra piano e se ne va con la schermata.
## Il brano è quello di «musica.menu» in audio/suoni.json; il volume è il cursore «Musica» delle Impostazioni.

var lettore: AudioStreamPlayer = AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	BusAudio.prepara()
	var t: TabellaSuoni = TabellaSuoni.unica()
	var d: Dictionary = t.grezza["musica"]
	var s: AudioStreamOggVorbis = (load(t.grezza["cartella"] + d["menu"]["file"] + ".ogg") as AudioStreamOggVorbis).duplicate()
	s.loop = true
	lettore.stream = s
	lettore.bus = &"Musica"
	lettore.volume_db = -40.0
	BusAudio.adatta(lettore)
	add_child(lettore)
	lettore.play()
	create_tween().tween_property(lettore, "volume_db", float(d["menu"]["db"]), 1.5)
