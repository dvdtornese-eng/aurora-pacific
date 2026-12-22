class_name AscoltoErrori
extends Logger
## Raccoglie gli errori di Godot mentre gira una prova: un errore di script non ferma il programma, quindi senza questo
## ascolto una prova rotta a metà risulterebbe riuscita.

var trovati: Array[String] = []


func _log_error(_funzione: String, file: String, riga: int, codice: String, perche: String, _avvisa: bool, genere: int, tracce: Array[ScriptBacktrace]) -> void:
	if genere == ERROR_TYPE_WARNING:
		return
	# il disegno finto di --headless si lamenta di un materiale già tolto, una volta ogni tanto: con OpenGL vero la stessa missione non lo fa (22/12, op1-m4)
	if file.contains("servers/rendering/dummy/") and codice.contains("\"material\" is null"):
		return
	var dove: String = "%s:%d" % [file, riga]
	for t: ScriptBacktrace in tracce:
		if t.get_frame_count() > 0:
			dove = "%s:%d" % [t.get_frame_file(0), t.get_frame_line(0)]
			break
	trovati.append("%s %s (%s)" % [codice, perche, dove])


func _log_message(_testo: String, _errore: bool) -> void:
	pass
