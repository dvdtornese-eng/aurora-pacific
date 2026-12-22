extends Prova
## Il salvataggio sul dispositivo: scrittura atomica, riserva, file rovinati, formato futuro, due account.

const Comune: GDScript = preload("res://prove/interfaccia/comune_conto.gd")


static func _volato(s: ServizioLocale, vittorie: int) -> void:
	var c: Dictionary = s.leggi_carriera()
	c["vittorie"] = vittorie
	s.scrivi_carriera(c)


func prova_scrive_rilegge_e_tiene_la_riserva() -> void:
	var d: String = Comune.cartella("file")
	var s: ServizioLocale = ServizioLocale.new(d)
	uguale(s.origine, "nuova", "prima volta")
	uguale(s.avviso(), "", "niente da dire")
	_volato(s, 3)
	_volato(s, 4)
	uguale(ServizioLocale.new(d).leggi_carriera()["vittorie"], 4, "rilettura")
	uguale(int(JSON.parse_string(FileAccess.get_file_as_string(s.percorso + ".bak"))["carriera"]["vittorie"]), 3, "la riserva è la versione di prima")
	verifica(not FileAccess.file_exists(s.percorso + ".tmp"), "nessun provvisorio rimasto")
	var copia: Dictionary = s.leggi_carriera()
	copia["vittorie"] = 99
	uguale(s.leggi_carriera()["vittorie"], 4, "leggi dà una copia")
	Comune.svuota(d)


func prova_file_rovinato() -> void:
	var d: String = Comune.cartella("rotto")
	var s: ServizioLocale = ServizioLocale.new(d)
	_volato(s, 3)
	_volato(s, 4)
	var buono: String = FileAccess.get_file_as_string(s.percorso)
	for caso: String in [buono.left(buono.length() / 2), "", "\u0001\u0002 non è json", "[1,2,3]", "{\"x\":1}", "{\"formato\":1,\"carriera\":5}"]:
		Comune.scrivi_file(s.percorso, caso)
		var t: ServizioLocale = ServizioLocale.new(d)
		uguale([t.origine, t.leggi_carriera()["vittorie"], t.avviso()], ["riserva", 3, "riserva"], "dalla riserva, e si dice (%s)" % caso.left(20))
		verifica(FileAccess.file_exists(t.percorso + ".rotto"), "il file rotto resta")
		uguale(ServizioLocale.new(d).origine, "principale", "il principale torna buono")
	Comune.svuota(d)


func prova_spegnimento_a_meta_scrittura() -> void:
	var d: String = Comune.cartella("meta")
	var s: ServizioLocale = ServizioLocale.new(d)
	_volato(s, 3)
	_volato(s, 4)
	var buono: String = FileAccess.get_file_as_string(s.percorso)
	# spento mentre scriveva il provvisorio: il principale è intatto
	Comune.scrivi_file(s.percorso + ".tmp", buono.left(40))
	var t: ServizioLocale = ServizioLocale.new(d)
	uguale([t.origine, t.leggi_carriera()["vittorie"], t.avviso()], ["principale", 4, ""], "il provvisorio a metà non conta")
	# principale e riserva rotti, provvisorio intero
	Comune.scrivi_file(s.percorso + ".tmp", buono)
	Comune.scrivi_file(s.percorso, "{")
	Comune.scrivi_file(s.percorso + ".bak", "{")
	t = ServizioLocale.new(d)
	uguale([t.origine, t.leggi_carriera()["vittorie"]], ["temporaneo", 4], "dal provvisorio")
	# tutto rotto: si gioca lo stesso, e il file rotto non si butta
	for f: String in ["", ".bak"]:
		Comune.scrivi_file(s.percorso + f, "{")
	DirAccess.remove_absolute(s.percorso + ".tmp")
	t = ServizioLocale.new(d)
	uguale([t.origine, t.avviso(), t.leggi_carriera()["vittorie"]], ["nuova", "persa", 0], "si riparte e si dice")
	_volato(t, 1)
	uguale(ServizioLocale.new(d).leggi_carriera()["vittorie"], 1, "si continua a salvare")
	verifica(FileAccess.file_exists(t.percorso + ".rotto"), "resta il file rotto")
	Comune.svuota(d)


func prova_disco_che_non_accetta() -> void:
	var d: String = Comune.cartella("disco")
	var s: ServizioLocale = ServizioLocale.new(d)
	_volato(s, 2)
	DirAccess.make_dir_absolute(s.percorso + ".tmp")
	var c: Dictionary = s.leggi_carriera()
	c["vittorie"] = 9
	uguale(s.scrivi_carriera(c), false, "scrittura rifiutata")
	uguale(s.avviso(), "non_salvata", "si dice")
	uguale(s.leggi_carriera()["vittorie"], 9, "in memoria resta")
	uguale(ServizioLocale.new(d).leggi_carriera()["vittorie"], 2, "sul disco resta quella di prima")
	DirAccess.remove_absolute(s.percorso + ".tmp")
	verifica(s.scrivi_carriera(c) and s.avviso() == "", "appena si può, si salva")
	Comune.svuota(d)


func prova_versione_futura_del_formato() -> void:
	var d: String = Comune.cartella("futuro")
	var c: Dictionary = DocumentoCarriera.vuoto()
	c["vittorie"] = 7
	c["novita"] = [1, 2]
	var originale: String = JSON.stringify({"formato": 2, "conto": "", "carriera": c, "altro_nuovo": true})
	Comune.scrivi_file(d.path_join("carriera.json"), originale)
	var s: ServizioLocale = ServizioLocale.new(d)
	uguale([s.avviso(), s.leggi_carriera()["vittorie"]], ["futura", 7], "si legge e si dice")
	_volato(s, 8)
	uguale(JSON.parse_string(FileAccess.get_file_as_string(d.path_join("carriera.formato2.json"))), JSON.parse_string(originale), "l'originale resta da parte, intatto")
	uguale(ServizioLocale.new(d).leggi_carriera()["novita"], [1, 2], "i campi nuovi sopravvivono")
	Comune.svuota(d)


func prova_due_account_sullo_stesso_dispositivo() -> void:
	var d: String = Comune.cartella("conti")
	var s: ServizioLocale = ServizioLocale.new(d)
	_volato(s, 3)
	verifica(not s.passa_a("anna"), "la carriera dell'ospite diventa del primo account")
	uguale([s.nome(), s.leggi_carriera()["vittorie"]], ["anna", 3], "di anna")
	verifica(s.passa_a("bruno"), "un altro account cambia carriera")
	uguale(s.leggi_carriera()["vittorie"], 0, "bruno non eredita quella di anna")
	_volato(s, 1)
	Comune.scrivi_file(s.percorso, "{")
	var t: ServizioLocale = ServizioLocale.new(d)
	verifica(t.nome() != "anna" and t.leggi_carriera()["vittorie"] < 3, "un file rotto non riporta la carriera dell'altro")
	t.passa_a("bruno")
	t.passa_a("anna")
	uguale(t.leggi_carriera()["vittorie"], 3, "anna ritrova la sua")
	t.segna_uscito()
	var u: ServizioLocale = ServizioLocale.new(d)
	verifica(u.uscito and u.nome() == "anna", "chi è uscito resta segnato")
	verifica(not Array(DirAccess.get_files_at(d)).any(func(f: String) -> bool: return f.contains("anna") or f.contains("bruno")), "i nomi non finiscono nei nomi dei file")
	Comune.svuota(d)
