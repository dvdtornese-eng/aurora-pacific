# (a) parità con carriera.js. Uso: godot --headless --path . -s res://prove/parita.gd -- casi.json
extends SceneTree

const Carriera = preload("res://carriera.gd")


func _leggi(testo: String) -> Variant:
	var j: JSON = JSON.new()
	if j.parse(testo) != OK:
		push_error("JSON non letto: " + testo.left(80))
		return null
	return j.data


func _init() -> void:
	var file: String = OS.get_cmdline_user_args()[0]
	var dati: Dictionary = _leggi(FileAccess.get_file_as_string(file))
	Carriera.oggi_fisso = dati["oggi"]
	var errati: int = 0
	var confronti: int = 0
	for i: int in (dati["casi"] as Array).size():
		var caso: Dictionary = dati["casi"][i]
		var prove: Array = [
			["pa", Carriera.pulisci(_leggi(caso["a"]))],
			["pb", Carriera.pulisci(_leggi(caso["b"]))],
			["ab", Carriera.unisci(_leggi(caso["a"]), _leggi(caso["b"]))],
			["ba", Carriera.unisci(_leggi(caso["b"]), _leggi(caso["a"]))],
		]
		for p: Array in prove:
			confronti += 1
			var mio: String = Carriera.testo_json(p[1])
			var atteso: String = caso[p[0]]
			if mio != atteso:
				errati += 1
				if errati <= 5:
					var k: int = 0
					while k < mio.length() and k < atteso.length() and mio[k] == atteso[k]:
						k += 1
					print("DIVERSO caso %d %s al carattere %d\n  atteso: %s\n  godot : %s" % [i, p[0], k, atteso.substr(maxi(0, k - 80), 160), mio.substr(maxi(0, k - 80), 160)])
	print("parità: %d coppie, %d confronti di testo, %d diversi" % [(dati["casi"] as Array).size(), confronti, errati])
	quit(1 if errati > 0 else 0)
