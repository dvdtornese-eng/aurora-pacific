class_name Riconoscimenti
extends RefCounted
## La scheda dei riconoscimenti si scrive da sé: legge ogni RISORSE.json del progetto e le licenze che Godot porta con sé.

const SALTA: Array[String] = ["res://.godot", "res://uscite"]


## ogni voce di ogni RISORSE.json, con la cartella da cui viene
static func risorse(cartella: String = "res://") -> Array[Dictionary]:
	var t: Array[Dictionary] = []
	if cartella.trim_suffix("/") in SALTA:
		return t
	var via: String = cartella.path_join("RISORSE.json")
	if FileAccess.file_exists(via):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(via))
		if d is Dictionary:
			for r: Variant in (d as Dictionary).get("risorse", []):
				if r is Dictionary and (r as Dictionary).has("file"):
					var v: Dictionary = (r as Dictionary).duplicate()
					v["cartella"] = cartella.trim_prefix("res://")
					t.append(v)
	for sotto: String in DirAccess.get_directories_at(cartella):
		if not sotto.begins_with("."):
			t.append_array(risorse(cartella.path_join(sotto)))
	return t


## le risorse in chiaro: chi le ha fatte, con che licenza, da dove
static func testo_risorse() -> String:
	var righe: PackedStringArray = []
	for r: Dictionary in risorse():
		var chi: String = str(r.get("autore", ""))
		var testa: String = str(r["cartella"]).path_join(str(r["file"]))
		var sotto: String = str(r.get("licenza", ""))
		if not chi.is_empty():
			sotto = Traduzioni.t("by {}", [chi]) + " · " + sotto
		righe.append("%s\n%s\n%s" % [testa, sotto, str(r.get("origine", ""))])
	return "\n\n".join(righe)


static func testo_motore() -> String:
	var righe: PackedStringArray = ["Godot Engine", "", Engine.get_license_text().strip_edges()]
	for c: Dictionary in Engine.get_copyright_info():
		var licenze: Dictionary[String, bool] = {}
		var diritti: Dictionary[String, bool] = {}
		for parte: Dictionary in c["parts"]:
			licenze[str(parte["license"])] = true
			for d: String in parte["copyright"]:
				diritti[d] = true
		righe.append("\n%s · %s\n© %s" % [c["name"], ", ".join(licenze.keys()), "\n© ".join(diritti.keys())])
	var testi: Dictionary = Engine.get_license_info()
	for nome: String in testi:
		righe.append("\n—— %s ——\n%s" % [nome, str(testi[nome]).strip_edges()])
	return "\n".join(righe)


static func tutto() -> String:
	return "%s\n\n%s\n\n\n%s\n\n%s" % [Traduzioni.t("Models, fonts and sounds").to_upper(), testo_risorse(), Traduzioni.t("Game engine").to_upper(), testo_motore()]
