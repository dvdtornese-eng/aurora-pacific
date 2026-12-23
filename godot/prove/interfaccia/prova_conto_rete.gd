extends Prova
## L'account contro un sito finto su questo computer: accesso, unione fra dispositivi, errori, sessione scaduta, segreti.

const Comune: GDScript = preload("res://prove/interfaccia/comune_conto.gd")
const Finto: GDScript = preload("res://prove/interfaccia/server_finto.gd")


class Registro extends Logger:
	var righe: PackedStringArray = []

	func _log_message(testo: String, _errore: bool) -> void:
		righe.append(testo)

	func _log_error(_f: String, _file: String, _riga: int, codice: String, perche: String, _a: bool, _g: int, _t: Array[ScriptBacktrace]) -> void:
		righe.append(codice + " " + perche)


var sito: RefCounted
var base: String
var segreta: String = "parola di prova %d" % randi()
var cartelle: Array[String] = []
var servizi: Array[ServizioTornil] = []


func _apri() -> void:
	sito = Finto.new()
	base = sito.apri()
	sito.utenti = {"anna": segreta, "bruno": segreta}


func _chiudi() -> void:
	for s: ServizioTornil in servizi:
		s.chiudi()
	for d: String in cartelle:
		Comune.svuota(d)
	sito.chiudi()


func _dispositivo(d: String = "") -> ServizioTornil:
	if d == "":
		d = Comune.cartella("rete")
		cartelle.append(d)
	var s: ServizioTornil = ServizioTornil.new(d, base)
	s.attesa_s = 0.05
	s.riprova_s = 0.25
	s.riguarda_s = 0.0
	s.chiamate.scadenza_s = 5.0          # il sito finto gira in questo stesso processo: con la macchina carica risponde anche dopo un secondo
	servizi.append(s)
	return s


func _attendi(s: ServizioTornil, stato: ServizioConto.Stato, nome: String) -> void:
	await Comune.aspetta(func() -> bool: return s.stato == stato)
	uguale(s.stato, stato, nome)


func _nel_sito(chi: String = "anna") -> Dictionary:
	return DocumentoCarriera.pulisci(sito.carriere[chi]["dati"])


func _stesse(s: ServizioTornil, chi: String = "anna") -> bool:
	return sito.carriere.has(chi) and DocumentoCarriera.uguali(_nel_sito(chi), DocumentoCarriera.pulisci(s.leggi_carriera()))


func prova_accesso_e_due_dispositivi() -> void:
	_apri()
	var a: ServizioTornil = _dispositivo()
	uguale(a.stato, ServizioConto.Stato.OSPITE, "senza account: ospite")
	verifica(Engine.get_main_loop().root.get_node_or_null("ReteTornil") == null, "finché non serve, nessun nodo di rete")
	Comune.vola(a, "op3-m1")
	uguale(sito.richieste.size(), 0, "l'ospite non chiama nessuno")
	var no: Dictionary = await a.accedi("anna", segreta + "x")
	uguale([no["ok"], no["codice"], a.stato], [false, 401, ServizioConto.Stato.OSPITE], "password sbagliata")
	await Comune.pausa(0.6)
	uguale(sito.quante("accesso.php"), 1, "la password non si ritenta da sola")
	var si: Dictionary = await a.accedi("Anna", segreta)
	uguale([si["ok"], a.nome()], [true, "anna"], "accesso")
	await _attendi(a, ServizioConto.Stato.CONNESSO, "connesso")
	verifica(_stesse(a), "la carriera dell'ospite è arrivata nell'account")
	uguale(sito.carriere["anna"]["giro"], 1, "una scrittura")
	var b: ServizioTornil = _dispositivo()
	await b.accedi("anna", segreta)
	await _attendi(b, ServizioConto.Stato.CONNESSO, "secondo dispositivo")
	uguale(RegoleCarriera.missioni(b.leggi_carriera()).keys(), ["op3-m1"], "ritrova la carriera")
	Comune.vola(b, "op3-m2")
	await Comune.aspetta(func() -> bool: return b.stato == ServizioConto.Stato.CONNESSO and _stesse(b))
	# A è indietro: la sua scrittura trova il giro nuovo
	var avvisato: Array[int] = [0]
	a.carriera_cambiata.connect(func() -> void: avvisato[0] += 1)
	Comune.vola(a, "op3-m3")
	await Comune.aspetta(func() -> bool: return a.stato == ServizioConto.Stato.CONNESSO and RegoleCarriera.missioni(_nel_sito()).size() == 3)
	uguale(RegoleCarriera.missioni(_nel_sito()).size(), 3, "nell'account ci sono tutte")
	uguale(RegoleCarriera.missioni(a.leggi_carriera()).size(), 3, "e anche su A")
	verifica(avvisato[0] > 0, "A viene avvisato")
	var giro: int = sito.carriere["anna"]["giro"]
	a.sincronizza()
	await _attendi(a, ServizioConto.Stato.CONNESSO, "riallineato")
	uguale(sito.carriere["anna"]["giro"], giro, "se non c'è niente di nuovo non riscrive")
	_chiudi()


func prova_il_secondo_dispositivo_non_riscrive_senza_motivo() -> void:
	_apri()
	var a: ServizioTornil = _dispositivo()
	Comune.vola(a, "op3-m1")          # due abbattimenti: c'è già un traguardo da datare
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "primo")
	var b: ServizioTornil = _dispositivo()
	await b.accedi("anna", segreta)
	await _attendi(b, ServizioConto.Stato.CONNESSO, "secondo")
	uguale([sito.carriere["anna"]["giro"], sito.quante("giochi.salva$")], [1, 1], "chi arriva dopo legge e basta")
	_chiudi()


func prova_scrittura_di_un_altro_fra_lettura_e_scrittura() -> void:
	_apri()
	var a: ServizioTornil = _dispositivo()
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "connesso")
	Comune.vola(a, "op3-m1")
	# dopo che A ha letto, un altro scrive: A scrive col giro vecchio e riceve la sua carriera
	var altra: Dictionary = DocumentoCarriera.vuoto()
	RegoleCarriera.fine_missione(altra, Comune.volo("op3-m4"))
	await Comune.aspetta(func() -> bool: return sito.quante("giochi.salvataggio") == 2)
	sito.carriere["anna"] = {"dati": altra, "giro": 7}
	await Comune.aspetta(func() -> bool: return a.stato == ServizioConto.Stato.CONNESSO and sito.carriere["anna"]["giro"] == 8)
	uguale(RegoleCarriera.missioni(_nel_sito()).keys().size(), 2, "unione senza perdite")
	uguale(sito.quante("giochi.salva$"), 3, "la scrittura col giro vecchio è stata rifiutata e rifatta")
	_chiudi()


func prova_il_gioco_web_cancella_e_qui_si_rimette() -> void:
	_apri()
	var a: ServizioTornil = _dispositivo()
	Comune.vola(a, "op3-m1")
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "connesso")
	# il gioco web legge, gioca e riscrive senza ciò che non conosce
	var web: Dictionary = Carriera.pulisci(sito.carriere["anna"]["dati"])
	web["punti"] += 500
	sito.carriere["anna"] = {"dati": web, "giro": 5}
	a.sincronizza()
	await _attendi(a, ServizioConto.Stato.CONNESSO, "riallineato")
	verifica(sito.carriere["anna"]["dati"].has("godot") and RegoleCarriera.missioni(_nel_sito()).has("op3-m1"), "il blocco nuovo torna nell'account")
	uguale(_nel_sito()["punti"], web["punti"], "con i punti fatti sul web")
	_chiudi()


func prova_errori_del_sito() -> void:
	_apri()
	var registro: Registro = Registro.new()
	OS.add_logger(registro)
	var a: ServizioTornil = _dispositivo()
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "connesso")
	# gettone vecchio: si richiede e si riprova una volta
	a.chiamate._csrf = "vecchio"
	var scritture: int = sito.quante("giochi.salva$")
	Comune.vola(a, "op3-m1")
	await Comune.aspetta(func() -> bool: return a.stato == ServizioConto.Stato.CONNESSO and _stesse(a))
	verifica(_stesse(a), "419: nuovo gettone e la scrittura passa")
	uguale(sito.quante("giochi.salva$") - scritture, 2, "419: rifiutata e rifatta una volta")
	# guasti che passano da soli: si riprova, rado, e alla fine arriva
	var n: int = 2
	for codice: int in [500, 429, 302, 0]:
		sito.guarisci()
		sito.forza("giochi.salvataggio", codice, 1)
		Comune.vola(a, "op3-m%d" % n)
		n += 1
		await _attendi(a, ServizioConto.Stato.ERRORE, "guasto %d" % codice)
		var subito: int = sito.quante("giochi.salvataggio")
		await Comune.pausa(0.12)
		uguale(sito.quante("giochi.salvataggio"), subito, "guasto %d: nessuna raffica" % codice)
		await _attendi(a, ServizioConto.Stato.CONNESSO, "guasto %d: ritentato" % codice)
		verifica(_stesse(a), "guasto %d: niente perso" % codice)
	uguale(sito.quante("altrove"), 0, "il rimando non si segue")
	# rifiuti che non cambiano: nessun ritentativo da soli
	for codice: int in [413, 404, 403]:
		sito.guarisci()
		sito.forza("giochi.salva$", codice)
		Comune.vola(a, "op2-m%d" % (codice % 4 + 1))
		await _attendi(a, ServizioConto.Stato.ERRORE, "rifiuto %d" % codice)
		var subito: int = sito.richieste.size()
		await Comune.pausa(0.8)
		uguale(sito.richieste.size(), subito, "rifiuto %d: nessun ritentativo" % codice)
		sito.guarisci()
		a.sincronizza()
		await _attendi(a, ServizioConto.Stato.CONNESSO, "rifiuto %d: a mano riparte" % codice)
	OS.remove_logger(registro)
	var tutto: String = "\n".join(registro.righe)
	verifica(tutto.contains("sincronizzata"), "il registro ha raccolto i messaggi")
	verifica(not tutto.contains(segreta), "la password non è in nessun messaggio")
	verifica(sito.cookie_dati.all(func(c: String) -> bool: return not tutto.contains(c)), "nessun cookie nei messaggi")
	var con_password: Array = sito.richieste.filter(func(r: Dictionary) -> bool: return JSON.stringify(r).contains(segreta))
	uguale(con_password.map(func(r: Dictionary) -> String: return r["percorso"]), ["/api/accesso.php"], "la password parte una volta sola")
	for f: String in DirAccess.get_files_at(cartelle[0]):
		var dentro: String = FileAccess.get_file_as_string(cartelle[0].path_join(f))
		verifica(not dentro.contains(segreta) and sito.cookie_dati.all(func(c: String) -> bool: return not dentro.contains(c)), "niente segreti in " + f)
	_chiudi()


func prova_il_sito_non_risponde_e_il_gioco_va_avanti() -> void:
	_apri()
	var a: ServizioTornil = _dispositivo()
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "connesso")
	a.chiamate.scadenza_s = 0.6
	sito.muto = true
	var t0: int = Time.get_ticks_msec()
	Comune.vola(a, "op3-m1")
	Comune.vola(a, "op3-m2")
	verifica(Time.get_ticks_msec() - t0 < 200, "scrivere non aspetta la rete")
	uguale(ServizioLocale.new(cartelle[0]).leggi_carriera()["voli"], 2, "già sul disco")
	await _attendi(a, ServizioConto.Stato.ERRORE, "nessuna risposta: errore dopo la scadenza")
	Comune.vola(a, "op3-m3")
	uguale(a.leggi_carriera()["voli"], 3, "si continua a giocare")
	sito.guarisci()
	await _attendi(a, ServizioConto.Stato.CONNESSO, "risponde di nuovo: la coda si svuota da sola")
	verifica(_stesse(a), "arriva tutto")
	# app chiusa con la coda piena: si perde il cookie, non la carriera
	sito.muto = true
	Comune.vola(a, "op3-m4")
	a.chiudi()
	var dopo: ServizioTornil = _dispositivo(cartelle[0])
	uguale([dopo.stato, dopo.nome(), dopo.leggi_carriera()["voli"]], [ServizioConto.Stato.SCADUTO, "anna", 4], "riaperta: bisogna rientrare, la carriera c'è")
	sito.guarisci()
	await dopo.accedi("anna", segreta)
	await _attendi(dopo, ServizioConto.Stato.CONNESSO, "rientrato")
	verifica(_stesse(dopo), "la coda arriva nell'account")
	_chiudi()


func prova_sessione_scaduta_uscita_e_secondo_account() -> void:
	_apri()
	var a: ServizioTornil = _dispositivo()
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "connesso")
	sito.scadi_sessioni()
	Comune.vola(a, "op3-m1")
	await _attendi(a, ServizioConto.Stato.SCADUTO, "401: scaduto")
	uguale([a.collegato(), a.leggi_carriera()["voli"]], [false, 1], "la carriera resta")
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "nuovo accesso")
	verifica(_stesse(a), "la modifica in sospeso arriva")
	var uscite: int = sito.quante("esci.php")
	a.esci()
	uguale([a.stato, a.collegato()], [ServizioConto.Stato.OSPITE, false], "uscito subito, senza aspettare")
	await Comune.aspetta(func() -> bool: return sito.quante("esci.php") > uscite)
	var ultima: Dictionary = sito.richieste.back()
	verifica(str(ultima["intestazioni"].get("cookie", "")).begins_with("S="), "il sito sa quale sessione chiudere")
	uguale(a.leggi_carriera()["voli"], 1, "uscire non cancella la carriera")
	uguale(_dispositivo(cartelle[0]).stato, ServizioConto.Stato.OSPITE, "chi è uscito riapre da ospite")
	await a.accedi("bruno", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "bruno")
	uguale([a.leggi_carriera()["voli"], _nel_sito("bruno")["voli"]], [0, 0], "non eredita la carriera di anna")
	a.esci()
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "di nuovo anna")
	uguale(a.leggi_carriera()["voli"], 1, "ritrova la sua")
	_chiudi()


func prova_uscire_mentre_si_aspetta() -> void:
	_apri()
	var a: ServizioTornil = _dispositivo()
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "connesso")
	a.chiamate.scadenza_s = 0.6
	sito.muto = true
	a.sincronizza()
	a.esci()
	await Comune.pausa(0.9)
	uguale([a.stato, a.collegato()], [ServizioConto.Stato.OSPITE, false], "la risposta rimasta per strada non conta")
	_chiudi()


func prova_versione_nuova_nell_account() -> void:
	_apri()
	var futura: Dictionary = DocumentoCarriera.vuoto()
	futura["v"] = 2
	futura["punti"] = 900
	sito.carriere["anna"] = {"dati": futura, "giro": 3}
	var a: ServizioTornil = _dispositivo()
	Comune.vola(a, "op3-m1")
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.ERRORE, "non si allinea")
	uguale([a.avviso(), sito.quante("giochi.salva$"), sito.carriere["anna"]["giro"]], ["futura", 0, 3], "non si riscrive ciò che non si capisce")
	verifica(a.leggi_carriera()["punti"] >= 900, "qui si legge lo stesso")
	_chiudi()


func prova_indirizzo_del_sito() -> void:
	uguale(ChiamateTornil.new().base, "https://www.tornil.it", "quello vero")
	for buono: String in ["http://127.0.0.1:80", "http://localhost", "https://localhost:8443", "http://[::1]:9"]:
		uguale(ChiamateTornil.new(buono).base, buono, "ammesso nelle prove")
	for brutto: String in ["https://example.org", "http://127.0.0.1.example.org", "http://localhost@example.org", "http://127.0.0.1/p", "ftp://localhost"]:
		uguale(ChiamateTornil.new(brutto).base, "", "rifiutato, e non si ripiega sul sito vero: " + brutto)
	var c: ChiamateTornil = ChiamateTornil.new("http://127.0.0.1:1")
	c._leggi_biscotti(PackedStringArray(["Set-Cookie: A=1; path=/; HttpOnly", "Set-Cookie: B=2; Domain=example.org", "Set-Cookie: C=3; Secure"]))
	uguale(c._biscotti.keys(), ["A"], "solo i cookie di questa origine")
	c._leggi_biscotti(PackedStringArray(["set-cookie: A=deleted; Max-Age=0; path=/"]))
	uguale(c._biscotti.size(), 0, "la cancellazione lo toglie")


func prova_la_classifica() -> void:
	_apri()
	sito.record = {"carlo": 900.0, "<b>dino</b>": 50.0}
	var s: ServizioTornil = _dispositivo()
	uguale((await s.classifica())["codice"], 401, "senza accesso bisogna entrare")
	uguale(sito.richieste.size(), 0, "e il sito non viene chiamato")
	await s.accedi("anna", segreta)
	await _attendi(s, ServizioConto.Stato.CONNESSO, "collegata")
	uguale(sito.quante("giochi.punteggio"), 0, "entrare non mette nessuno in classifica")
	var vuota: Dictionary = await s.classifica()
	uguale([vuota["codice"], vuota["mio"], sito.quante("giochi.punteggio")], [200, null, 0], "zero punti non si segnano")
	Comune.vola(s, "op3-m1")
	var punti: int = s.leggi_carriera()["punti"]
	var r: Dictionary = await s.classifica()
	uguale(r["mio"], punti, "i miei punti di carriera")
	verifica(r["righe"].any(func(x: Dictionary) -> bool: return x["nome"] == "Anna" and x["punti"] == punti), "ci sono anch'io: %s" % [r["righe"]])
	verifica(r["righe"].all(func(x: Dictionary) -> bool: return not x["nome"].contains("<")), "nomi ripuliti")
	await s.classifica()
	uguale(sito.quante("giochi.punteggio"), 1, "senza punti nuovi non si scrive un'altra volta")
	for codice: int in [0, 404, 500]:
		sito.forza("giochi.classifica", codice)
		var g: Dictionary = await s.classifica()
		verifica(g["codice"] != 200 and not g.has("righe"), "guasto %d: niente classifica a metà" % codice)
		verifica(s.collegato(), "guasto %d: si resta collegati" % codice)
		sito.guarisci()
	Comune.vola(s, "op3-m2")
	sito.forza("giochi.punteggio", 419, 1)
	uguale((await s.classifica())["mio"], s.leggi_carriera()["punti"], "gettone vecchio: se ne prende uno nuovo e si riprova")
	sito.scadi_sessioni()
	uguale((await s.classifica())["codice"], 401, "sessione scaduta")
	uguale(s.stato, ServizioConto.Stato.SCADUTO, "e lo stato lo dice")
	_chiudi()


# ---- il gioco nel browser: la sessione è del sito e sta nel browser, non nel gioco


class Finestra:
	extends RefCounted
	var ascolta: Array[Callable] = []

	func addEventListener(che: String, f: Callable) -> void:
		if che == "online":
			ascolta.append(f)

	func torna_la_linea() -> void:
		for f: Callable in ascolta:
			f.call([])


class Documento:
	extends RefCounted
	var hidden: bool = false
	var ascolta: Array[Callable] = []

	func addEventListener(che: String, f: Callable) -> void:
		if che == "visibilitychange":
			ascolta.append(f)

	func nascondi(si: bool) -> void:
		hidden = si
		for f: Callable in ascolta:
			f.call([])


func _pagina_finta(si: bool, documento: Documento = null, finestra: Finestra = null) -> void:
	PaginaWeb.web = si
	PaginaWeb.documento = documento
	PaginaWeb.finestra_js = finestra
	PaginaWeb._f_vista = null
	PaginaWeb._f_linea = null
	PaginaWeb._ascolti.clear()
	PaginaWeb._linea_ascolti.clear()


func prova_tornando_nel_gioco_o_con_la_linea_si_riallinea() -> void:
	_apri()
	var documento: Documento = Documento.new()
	var finestra: Finestra = Finestra.new()
	_pagina_finta(true, documento, finestra)
	var a: ServizioTornil = _dispositivo()
	a.riprova_s = 60.0                   # il ritentativo a tempo qui non deve arrivare per primo
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "connesso")
	# nel browser Godot non manda le notifiche dell'app: «sono tornato» lo dice la pagina
	var prima: int = sito.quante("giochi.salvataggio")
	documento.nascondi(true)
	documento.nascondi(false)
	await Comune.aspetta(func() -> bool: return sito.quante("giochi.salvataggio") > prima)
	verifica(sito.quante("giochi.salvataggio") > prima, "tornando in vista si riallinea")
	await _attendi(a, ServizioConto.Stato.CONNESSO, "riallineato")
	sito.forza("giochi.salvataggio", 500, 1)
	Comune.vola(a, "op3-m1")
	await _attendi(a, ServizioConto.Stato.ERRORE, "guasto")
	finestra.torna_la_linea()
	await _attendi(a, ServizioConto.Stato.CONNESSO, "torna la linea: subito, senza aspettare il ritentativo")
	verifica(_stesse(a), "arriva tutto")
	_pagina_finta(false)
	_chiudi()


func prova_riaperto_senza_linea_riprende_la_sessione_da_solo() -> void:
	_apri()
	var a: ServizioTornil = _dispositivo()
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "connesso")
	# la pagina riaperta: il cookie c'è ancora ma il gioco non sa di chi è, e la prima domanda al sito si perde
	a.chiamate.utente = ""
	sito.forza("sessione.php", 500, 1)
	await a.riprendi()
	uguale(a.stato, ServizioConto.Stato.ERRORE, "non «scaduta»: non si sa")
	await _attendi(a, ServizioConto.Stato.CONNESSO, "ripresa da sola")
	verifica(a.collegato(), "collegato")
	# il sito che non ha l'indirizzo (server di prova, pagina pubblica) non si martella
	a.chiamate.utente = ""
	sito.forza("sessione.php", 404)
	var prima: int = sito.quante("sessione.php")
	await a.riprendi()
	await Comune.pausa(0.9)
	uguale(sito.quante("sessione.php") - prima, 1, "404: una domanda sola")
	_chiudi()


func prova_uscire_senza_linea_nel_browser_non_finge() -> void:
	_apri()
	var a: ServizioTornil = _dispositivo()
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "connesso")
	sito.barattolo = sito.cookie_dati.back()
	a.chiamate.web = true
	a.chiamate.scadenza_s = 0.6
	sito.muto = true
	await a.esci()
	uguale([a.collegato(), a.avviso()], [true, "non_uscito"], "la richiesta non arriva: si resta dentro e lo si dice")
	uguale(a.locale.uscito, false, "niente segno di uscita")
	sito.guarisci()
	await a.esci()
	uguale([a.collegato(), a.stato, a.avviso()], [false, ServizioConto.Stato.OSPITE, ""], "con la linea si esce")
	_chiudi()


func prova_cambio_account_in_un_altra_scheda_mentre_si_legge() -> void:
	_apri()
	var b: ServizioTornil = _dispositivo()
	Comune.vola(b, "op3-m4")
	await b.accedi("bruno", segreta)
	await _attendi(b, ServizioConto.Stato.CONNESSO, "bruno")
	var di_bruno: String = sito.cookie_dati.back()
	var a: ServizioTornil = _dispositivo()
	a.riprova_s = 0.25
	await a.accedi("anna", segreta)
	await _attendi(a, ServizioConto.Stato.CONNESSO, "anna")
	sito.barattolo = sito.cookie_dati.back()
	a.chiamate.web = true
	# fra «chi è collegato?» e la lettura, un'altra scheda entra come bruno: la lettura porta la carriera di bruno
	var scritta: Dictionary = {"mescolata": false}
	a.carriera_cambiata.connect(func() -> void:
		if a.nome() == "anna" and RegoleCarriera.missioni(a.leggi_carriera()).has("op3-m4"):
			scritta["mescolata"] = true)
	sito.dopo("sessione.php", func() -> void: sito.barattolo = di_bruno)
	Comune.vola(a, "op3-m1")
	await Comune.aspetta(func() -> bool: return a.nome() == "bruno" and a.stato == ServizioConto.Stato.CONNESSO)
	uguale([a.nome(), a.stato], ["bruno", ServizioConto.Stato.CONNESSO], "si passa a bruno")
	verifica(not scritta["mescolata"], "la carriera di bruno non è mai finita in quella di anna")
	uguale(RegoleCarriera.missioni(_nel_sito("bruno")).keys(), ["op3-m4"], "nel sito bruno ha solo la sua")
	verifica(not RegoleCarriera.missioni(_nel_sito("anna")).has("op3-m4"), "e anna non ha quella di bruno")
	var di_anna: Variant = ServizioLocale._leggi_file(a.locale._archivio_di("anna"))
	verifica(di_anna != null and RegoleCarriera.missioni(di_anna["carriera"]).keys() == ["op3-m1"], "il volo di anna è da parte per lei")
	_chiudi()
