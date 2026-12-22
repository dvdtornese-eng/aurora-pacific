extends Prova
## Le frasi del gioco nelle sette lingue: dizionario, buchi, cambio in corsa, caratteri.


func prova_frasi_e_buchi() -> void:
	Traduzioni.imposta("it")
	uguale(Traduzioni.t("Guns level {} of {}", [2, 4]).contains("{"), false, "nessun buco vuoto")
	verifica(Traduzioni.t("Guns level {} of {}", [2, 4]) != "Guns level 2 of 4", "la frase coi pezzi è tradotta")
	Traduzioni.imposta("en")
	uguale(Traduzioni.t("Guns level {} of {}", [2, 4]), "Guns level 2 of 4", "inglese coi pezzi")


func prova_ogni_lingua_ha_ogni_frase() -> void:
	var base: Translation = load("res://lingue/%s.en.translation" % "testi") as Translation
	var chiavi: PackedStringArray = base.get_message_list()
	verifica(chiavi.size() > 2000, "le frasi ci sono: %d" % chiavi.size())
	for g: String in Traduzioni.GRUPPI:
		if not ResourceLoader.exists("res://lingue/%s.en.translation" % g):
			continue
		var inglese: Translation = load("res://lingue/%s.en.translation" % g) as Translation
		verifica(inglese.get_message_list().size() > 0, "%s: elenco delle frasi vuoto (nel .csv.import serve compress=0)" % g)
		for l: String in Traduzioni.LINGUE:
			var t: Translation = load("res://lingue/%s.%s.translation" % [g, l]) as Translation
			for chiave: String in inglese.get_message_list():
				var frase: String = t.get_message(chiave)
				verifica(not frase.is_empty(), "%s, %s: manca «%s»" % [g, l, chiave.left(50)])
				for i: int in chiave.count("{}"):
					verifica(frase.contains("{%d}" % i), "%s, %s: manca il pezzo %d in «%s»" % [g, l, i, chiave.left(50)])


func prova_cambio_in_corsa() -> void:
	Traduzioni.imposta("de")
	uguale(TranslationServer.get_locale(), "de", "la lingua di Godot segue")
	Traduzioni.imposta("en")
	uguale(Traduzioni.rosa(), "NESW", "rosa dei venti")


func prova_i_caratteri_ci_sono() -> void:
	for l: String in Traduzioni.LINGUE:
		Traduzioni.imposta(l)
		var mancano: Dictionary[String, bool] = {}
		for g: String in Traduzioni.GRUPPI:
			if not ResourceLoader.exists("res://lingue/%s.%s.translation" % [g, l]):
				continue
			var t: Translation = load("res://lingue/%s.%s.translation" % [g, l]) as Translation
			for frase: String in t.get_translated_message_list():
				for c: String in frase:
					if c != "\n" and not _ha(TemaUI.testo(), c.unicode_at(0)):
						mancano[c] = true
		verifica(mancano.is_empty(), "%s: caratteri senza disegno: %s" % [l, "".join(mancano.keys())])
	Traduzioni.imposta("en")


static func _ha(font: Font, codice: int) -> bool:
	if font.has_char(codice):
		return true
	for f: Font in font.fallbacks:
		if _ha(f, codice):
			return true
	return false
