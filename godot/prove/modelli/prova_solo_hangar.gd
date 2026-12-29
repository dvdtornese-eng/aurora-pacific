extends Prova
## Davide, 28/12: Shinden e T-28 «in hangar». Il primo non è mai entrato in servizio, il secondo è del dopoguerra: li vola solo chi li
## sceglie, mai una missione della campagna né un aereo del computer. In dati/aerei lo dice «solo_hangar».


func _soli() -> Array[StringName]:
	return DatiAerei.tipi().filter(func(t: StringName) -> bool: return DatiAerei.di(t).get("solo_hangar", false))


func prova_quelli_dell_hangar_non_stanno_nelle_missioni() -> void:
	var soli: Array[StringName] = _soli()
	verifica(soli.has(&"j7w"), "lo Shinden è solo per l'hangar")
	verifica(soli.has(&"t28"), "il T-28 è solo per l'hangar")
	var file: PackedStringArray = []
	for cartella: String in ["res://dati/campagna", "res://dati/campagna/missioni", "res://dati/campagna/filmati", "res://dati/modi"]:
		for f: String in ResourceLoader.list_directory(cartella):
			if f.ends_with(".json"):
				file.append(cartella.path_join(f))
	verifica(file.size() > 80, "file delle missioni letti (%d)" % file.size())
	for via: String in file:
		var testo: String = FileAccess.get_file_as_string(via)
		for t: StringName in soli:
			verifica(not testo.contains("\"%s\"" % t), "%s: c'è il %s" % [via, t])
	for t: StringName in soli:
		for parte: String in ScritturaModi.CACCIA:
			verifica(not ScritturaModi.CACCIA[parte].has(String(t)), "%s fra i caccia di %s" % [t, parte])
		verifica(RegoleOfficina.prezzo("aereo:%s" % t) > 0, "%s si compra in hangar" % t)


## in volo libero chi lo possiede lo vola, con un compagno che non è un secondo prototipo
func prova_in_volo_libero_il_compagno_e_un_caccia_di_serie() -> void:
	var soli: Array[StringName] = _soli()
	for t: StringName in soli:
		for modo: StringName in [&"dogfight", &"libera", &"sopravvivenza", &"atollo"]:
			var m: Dictionary = Modi.missione(modo, {"aereo": String(t), "seme": 3})
			uguale(m["giocatore"]["tipo"], String(t), "%s in %s: si vola quello" % [t, modo])
			for g: Dictionary in m["gruppi"]:
				verifica(not soli.has(StringName(g["tipo"])), "%s in %s: il gruppo %s vola un aereo dell'hangar" % [t, modo, g["id"]])
