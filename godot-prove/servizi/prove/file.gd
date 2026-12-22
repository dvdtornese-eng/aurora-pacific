# (c) file locale rotto → recupero; scrittura; indirizzi e cookie. Uso: ... -s res://prove/file.gd -- <cartella vuota>
extends "res://prove/comune.gd"

const Salvataggio = preload("res://salvataggio.gd")


func _rompi(file: String, testo: String) -> void:
	var f: FileAccess = FileAccess.open(file, FileAccess.WRITE)
	f.store_string(testo)
	f.close()


func _init() -> void:
	var cartella: String = OS.get_cmdline_user_args()[0]
	var s: Salvataggio = Salvataggio.new(cartella)
	var c: Dictionary = s.leggi()
	verifica("senza file: carriera nuova, scritta su disco", s.origine_lettura == "nuova" and FileAccess.file_exists(s.percorso))
	c["vittorie"] = 3
	s.scrivi(c)
	c["vittorie"] = 4
	s.scrivi(c)
	verifica("rilettura uguale a ciò che si è scritto", Carriera.testo_json(Salvataggio.new(cartella).leggi()) == Carriera.testo_json(c))
	verifica("la riserva è la versione di prima", int(Salvataggio._leggi_file(s.percorso + ".bak")["vittorie"]) == 3)
	verifica("nessun file provvisorio rimasto", not FileAccess.file_exists(s.percorso + ".tmp"))
	var buono: String = FileAccess.get_file_as_string(s.percorso)

	for caso: Array in [["troncato", buono.left(buono.length() / 2)], ["vuoto", ""], ["spazzatura", "\u0001\u0002 non è json"], ["JSON di altro", "[1,2,3]"], ["oggetto senza versione", "{\"x\":1}"]]:
		_rompi(s.percorso, caso[1])
		var altro: Salvataggio = Salvataggio.new(cartella)
		var letta: Dictionary = altro.leggi()
		verifica("principale %s → si riprende dalla riserva" % caso[0], altro.origine_lettura == "riserva" and letta["vittorie"] == 3, altro.origine_lettura)
		verifica("  … il file rotto resta come .rotto e il principale torna buono", FileAccess.file_exists(altro.percorso + ".rotto") and Salvataggio._leggi_file(altro.percorso) != null)
		verifica("  … la riserva non è stata sovrascritta", Salvataggio._leggi_file(altro.percorso + ".bak") != null)

	# interruzione tra la scrittura del provvisorio e il cambio di nome
	_rompi(s.percorso + ".tmp", buono)
	_rompi(s.percorso, "{")
	_rompi(s.percorso + ".bak", "{")
	var t: Salvataggio = Salvataggio.new(cartella)
	verifica("principale e riserva rotti → si riprende dal provvisorio", t.leggi()["vittorie"] == 4 and t.origine_lettura == "temporaneo", t.origine_lettura)

	_rompi(s.percorso, "{")
	_rompi(s.percorso + ".bak", "{")
	DirAccess.remove_absolute(s.percorso + ".tmp")
	var n: Salvataggio = Salvataggio.new(cartella)
	verifica("tutto rotto → carriera nuova, nessun blocco, il rotto resta", n.leggi()["vittorie"] == 0 and n.origine_lettura == "nuova" and FileAccess.file_exists(n.percorso + ".rotto"))

	var o: Salvataggio = Salvataggio.new(cartella)
	o.scrivi(c)
	o.modo_ospite(true)
	var og: Dictionary = o.leggi()
	og["vittorie"] = 99
	o.scrivi(og)
	verifica("da ospite il file non si tocca", int(Salvataggio._leggi_file(o.percorso)["vittorie"]) == 4)

	verifica("https ammesso", Servizi.indirizzo_ammesso("https://example.org"))
	verifica("http su questo computer ammesso", Servizi.indirizzo_ammesso("http://127.0.0.1:8000") and Servizi.indirizzo_ammesso("http://localhost"))
	for brutto: String in ["http://example.org", "http://127.0.0.1.example.org", "http://localhost@example.org", "https://a:b@example.org", "ftp://localhost", "https://example.org/p", "example.org"]:
		verifica("rifiutato: " + brutto, not Servizi.indirizzo_ammesso(brutto))

	var d: Servizi = dispositivo("https://example.org", cartella.path_join("biscotti"))
	d._leggi_biscotti(PackedStringArray(["Set-Cookie: A=1; path=/; secure; HttpOnly", "Set-Cookie: B=2; Domain=altrove.example", "Content-Type: x"]))
	verifica("cookie: preso il proprio, scartato quello di un altro dominio", d._biscotti.keys() == ["A"])
	d._leggi_biscotti(PackedStringArray(["set-cookie: A=deleted; expires=Thu, 01 Jan 1970 00:00:01 GMT; Max-Age=0; path=/"]))
	verifica("cookie: la cancellazione lo toglie", d._biscotti.is_empty())
	chiudi()
