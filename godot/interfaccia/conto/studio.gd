class_name SchermoStudio
extends PannelloMenu
## «Missioni nuove»: le campagne e le partite fatte nella Regia e pubblicate per tutti (MissioniSalvate). Si apre dal tasto
## «Nuove» della Campagna: prima le campagne, per capitolo e numero, poi le partite singole; un tocco e si vola.

signal scelta(documento: String)      ## la missione da volare, com'è scritta (la legge Bozza)


func _init() -> void:
	super("NEW MISSIONS", _righe)


func _righe(c: VBoxContainer, p: float) -> void:
	var sotto: String = ""
	for m: Dictionary in MissioniSalvate.tutte():
		var nome: String = m["campagna"] if m["capitolo"] == "" else "%s · %s" % [m["campagna"], m["capitolo"]]
		if m["campagna"] == "":
			nome = Traduzioni.t("SINGLE GAMES")
		if nome != sotto:
			sotto = nome
			c.add_child(RigheMenu.titoletto(nome, p))
		var documento: String = m["documento"]
		var riga: Button = RigheMenu.voce(m["titolo"], Traduzioni.t("MISSION {}", [m["numero"]]) if m["numero"] > 0 else "", false,
			func() -> void: scelta.emit(documento), p)
		riga.name = "Mia" + String(m["chiave"])
		c.add_child(riga)
