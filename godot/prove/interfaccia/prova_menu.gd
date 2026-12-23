extends AiutoMenu
## La prima schermata vera: VOLA riempie SceltaVolo, la regola del carico, la campagna, l'account, la lingua.


func prova_vola_riempie_la_scelta_e_chiede_di_giocare() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await menu_in(schermo("844x390"))
	var padre: Padre = m.get_parent() as Padre
	uguale(m.get_viewport().gui_get_focus_owner(), m.casa.tasto_vola, "si parte col fuoco su VOLA")
	m.casa.tasto_vola.pressed.emit()
	uguale(padre.chiamate, [&"gioca"] as Array[StringName], "VOLA chiede «gioca»")
	uguale(SceltaVolo.modalita, &"campagna", "modalità")
	uguale(SceltaVolo.missione, &"op3-m1", "missione")
	uguale(SceltaVolo.aereo, &"f4u", "l'aereo in sala")
	uguale(SceltaVolo.livrea, &"fabbrica", "la sua prima vernice")
	uguale(SceltaVolo.carico, &"pulito", "carico")
	# cambio aereo e vernice, poi si vola subito, mentre l'aereo sta ancora entrando
	m.apri_hangar()
	m.vista.successivo.pressed.emit()
	m.vista.tasto_vola.pressed.emit()
	uguale(SceltaVolo.aereo, &"f6f", "vale l'aereo chiesto anche a metà del cambio")
	uguale(SceltaVolo.livrea, &"fabbrica", "con la sua vernice")
	for i: int in 30:
		m.hangar.avanza(0.1)
	await fotogrammi(2)
	m.vista.campioni[1].pressed.emit()
	m.vista.tasto_vola.pressed.emit()
	uguale(SceltaVolo.livrea, &"blu", "la vernice scelta")
	# tornando dal volo il menu nuovo ritrova la stessa scelta
	var di_nuovo: MenuPrincipale = await menu_in(schermo("844x390"))
	uguale(di_nuovo.hangar.id_aereo(), &"f6f", "stesso aereo al ritorno")
	uguale(SceltaVolo.livrea, &"blu", "stessa vernice al ritorno")
	uguale(padre.chiamate.size(), 3, "tre partenze chieste")
	dopo(v)


func _scegli_dal_pannello(m: MenuPrincipale, quale: StringName) -> void:
	m.casa.tasto_volo.pressed.emit()
	await fotogrammi(3)
	verifica(m.sopra is SchermoBattaglie, "si aprono dal nome del volo")
	m.chiudi_sopra()
	await fotogrammi(2)
	m.casa.tasti[&"volo"].pressed.emit()        # e dalle voci: il riquadro da solo non lo trovava nessuno
	await fotogrammi(3)
	for c: CartaVolo in (m.sopra as SchermoBattaglie).carte:
		if c.modalita == quale:
			c.pressed.emit()
			break
	await fotogrammi(2)


func prova_regola_del_carico() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	m.apri_hangar()
	verifica(m.vista.tasto_carico == null, "missione di campagna non d'attacco: niente carico")
	m.torna_casa()
	await _scegli_dal_pannello(m, &"libera")
	uguale(SceltaVolo.modalita, &"libera", "battaglia libera")
	uguale(SceltaVolo.missione, &"libera", "il volo libero carica i suoi dati")
	m.apri_hangar()
	verifica(m.vista.tasto_carico != null, "battaglia libera: c'è il carico")
	m.vista.tasto_carico.pressed.emit()
	uguale(SceltaVolo.carico, &"bombe", "il tasto gira fra i carichi")
	var era: StringName = SceltaVolo.aereo
	for d: Array in [[&"f4f", "BOMBS"], [&"f6f", "ROCKETS"], [&"a6m", "BOMBS"]]:
		SceltaVolo.aereo = d[0]
		uguale(SceltaVolo.nome_carico(), d[1], "%s: il tasto dice che cosa si porta davvero" % d[0])
	SceltaVolo.aereo = era
	m.torna_casa()
	await _scegli_dal_pannello(m, &"dogfight")
	uguale(SceltaVolo.modalita, &"dogfight", "dogfight")
	uguale(SceltaVolo.carico, &"pulito", "nel dogfight il carico torna pulito")
	m.apri_hangar()
	verifica(m.vista.tasto_carico == null, "dogfight: mai il carico")
	m.vola()
	uguale(SceltaVolo.carico, &"pulito", "e si parte puliti")
	SceltaVolo.prossimo_carico()
	uguale(SceltaVolo.carico, &"pulito", "guasto voluto: nel dogfight non si può caricare")
	dopo(v)


func _stelle_piene(n: Node) -> int:
	return n.find_children("*", "Control", true, false).filter(func(c: Node) -> bool: return c is StellaUI and (c as StellaUI).piena).size()


static func _scritte(n: Node) -> String:
	var t: PackedStringArray = []
	for c: Node in n.find_children("*", "Label", true, false):
		t.append((c as Label).text)
	return "\n".join(t)


func prova_le_missioni_vengono_dalla_campagna() -> void:
	var v: Dictionary = prima()
	Archivio.fine_missione({"missione": "op3-m1", "vinta": true, "stelle": [true, true, false], "secondi": 200})
	var m: MenuPrincipale = await menu_in(schermo("844x390"))
	uguale(_stelle_piene(m.casa.tasto_volo), 2, "le stelle della missione scelta stanno sulla prima schermata")
	m.apri_voce(&"campagna")
	await fotogrammi(3)
	var c: SchermoCampagna = m.sopra as SchermoCampagna
	uguale(c.operazione, 3, "si apre sull'operazione della missione scelta")
	verifica(_scritte(c.tessere[0]).contains("OVER THE ATOLL") and _scritte(c).contains("Midway, June 4, 1942"), "titolo e luogo dai testi della missione")
	uguale(_stelle_piene(c.tessere[0]), 2, "le stelle prese in op3-m1")
	uguale(_stelle_piene(c.tessere[1]), 0, "guasto voluto: in op3-m2 nessuna")
	verifica(not m.hangar.visible, "la carta copre tutto: l'hangar sotto non si disegna")
	c.tessere[1].pressed.emit()
	await fotogrammi(2)
	uguale(SceltaVolo.missione, &"op3-m2", "missione scelta")
	verifica(m.casa._riga_volo.text.contains("SIX AVENGERS"), "la prima schermata dice la missione nuova")
	m.indietro()
	verifica(m.hangar.visible and m.casa.visible, "chiusa la carta l'hangar torna")
	m.apri_hangar()
	verifica(m.vista.tasto_carico != null, "op3-m2 ha il siluro: c'è il carico")
	m.torna_casa()
	Impostazioni.scrivi("gioco/lingua", "it")
	await fotogrammi(3)
	verifica(m.casa._riga_volo.text.contains("Sei Avenger"), "titolo in italiano: %s" % m.casa._riga_volo.text)
	dopo(v)


func prova_solo_le_missioni_che_il_motore_sa_giocare() -> void:
	SceltaVolo._pronte = []
	uguale(SceltaVolo.campagna(), AmbienteMissione.giocabili(), "si mostrano quelle con formato, terra e modelli pronti")
	verifica(SceltaVolo.campagna().has(&"op3-m1"), "op3-m1 c'è")
	var finta: Dictionary = Campagna.missione(&"op3-m1").duplicate(true)       # dal 22/12 i modelli delle missioni scritte ci sono tutti
	finta["giocatore"]["tipo"] = "aereo_che_non_esiste"
	verifica("aereo_che_non_esiste" in AmbienteMissione.manca(finta), "guasto voluto: chi aspetta il suo modello resta fuori")
	SceltaVolo._pronte = []


func prova_i_voli_da_scegliere() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	m.casa.tasto_volo.pressed.emit()
	await fotogrammi(3)
	var carte: Array[CartaVolo] = (m.sopra as SchermoBattaglie).carte
	uguale(carte.size(), 8 if Modi.ha(&"scuola") else 7, "campagna, battaglia infinita, dogfight, sopravvivenza, battaglia libera, sfida del giorno, bombardieri (e la scuola, quando c'è)")
	for formato: String in ["844x390", "667x375"]:
		var di_lato: MenuPrincipale = await menu_in(schermo(formato))
		di_lato.apri_voce(&"volo")
		await fotogrammi(3)
		var schermo_intero: Rect2 = KitMenu.area(di_lato.get_viewport()).grow(1.0)
		for c: CartaVolo in (di_lato.sopra as SchermoBattaglie).carte:
			verifica(schermo_intero.encloses(c.get_global_rect()), "%s: %s si vede senza scorrere (%s)" % [formato, c.modalita, c.get_global_rect()])
	uguale(_scritte(m.sopra).count("ROCKET"), 0, "guasto voluto: non si promettono razzi che il motore non ha")
	carte[0].pressed.emit()
	await fotogrammi(3)
	verifica(m.sopra is SchermoCampagna, "campagna: manca la missione, si va alla carta")
	m.indietro()
	await _scegli_dal_pannello(m, &"sopravvivenza")
	uguale(SceltaVolo.modalita, &"sopravvivenza", "sopravvivenza")
	verifica(m.sopra == null, "un volo libero è già scelto: si torna alla prima schermata")
	uguale(m.casa._sotto.text, SceltaVolo.SPIEGA[&"sopravvivenza"], "che dice che cosa si fa")
	verifica(m.casa._riga_aereo.visible, "e con quale aereo")
	dopo(v)


## con un volo libero parte l'aereo dell'hangar; chi non ha i dati di volo lascia il posto a un caccia
func prova_che_cosa_si_chiede() -> void:
	var v: Dictionary = prima()
	SceltaVolo.scegli(&"dogfight")
	SceltaVolo.aereo = &"f4u"
	SceltaVolo.livrea = &"blu"
	uguale(SceltaVolo.richiesta()["aereo"], Modi.RISERVA, "un aereo non ancora comprato non si porta in volo libero")
	Impostazioni.scrivi("gioco/tutto_sbloccato", true)
	uguale(SceltaVolo.richiesta(), {"missione": "dogfight", "difficolta": Impostazioni.leggi("gioco/difficolta"), "aereo": "f4u", "livrea": "blu", "carico": "pulito"}, "la richiesta di un duello")
	SceltaVolo.aereo = &"ki84"
	uguale(SceltaVolo.richiesta()["aereo"], Modi.RISERVA, "chi non ha i dati di volo lascia il posto a un caccia che li ha")
	verifica(FileAccess.file_exists("res://dati/aerei/%s.json" % Modi.RISERVA), "e quel caccia si vola davvero")
	uguale(SceltaVolo.richiesta()["livrea"], "", "e non con la vernice dell'altro")
	SceltaVolo.scegli(&"giorno")
	uguale([SceltaVolo.richiesta()["missione"], SceltaVolo.richiesta()["giorno"], SceltaVolo.richiesta()["carico"]], ["sopravvivenza", ModoSopravvivenza.oggi(), "pulito"], "la sfida del giorno è una sopravvivenza con la data di oggi")
	verifica(SceltaVolo.SPIEGA_GIORNO.values().has(SceltaVolo.spiega(&"giorno")), "e dice che cosa aspettarsi oggi")
	SceltaVolo.scegli(&"campagna")
	verifica(not SceltaVolo.richiesta().has("aereo"), "in campagna l'aereo lo dà la missione")
	Impostazioni.scrivi("gioco/tutto_sbloccato", false)
	dopo(v)


func prova_il_libretto_del_pilota() -> void:
	var v: Dictionary = prima()
	Archivio.fine_missione({"missione": "op3-m1", "vinta": true, "secondi": 200, "abbattuti": 6})
	var m: MenuPrincipale = await menu_in(schermo("844x390"))
	m.apri_voce(&"pilota")
	await fotogrammi(3)
	var testo: String = _scritte(m.sopra)
	for atteso: String in ["PILOT RECORD", "LIEUTENANT (J.G.)", "ASIATIC-PACIFIC CAMPAIGN MEDAL", "\n6\n"]:
		verifica(testo.contains(atteso), "nel libretto manca %s" % atteso.strip_edges())
	verifica(not testo.contains("YOUR SQUADRON") and not testo.contains("IN MEMORIAM"), "senza compagni niente titoli vuoti")
	m.indietro()
	var c: Dictionary = Archivio.conto().leggi_carriera()
	c["squadra"] = [{"id": 1, "n": "J. NOVAK", "a": 3, "v": 4, "s": 2, "r": 0}, {"id": 2, "n": "R. WHITLOCK", "a": 1, "v": 1, "s": 1, "r": 2},
		{"id": 3, "n": "W. SANTORO", "a": 4, "v": 3, "s": 0, "r": 0}]
	Compagni.registro(c, Compagni.GIAPPONE)["squadra"] = [{"id": 1, "n": "H. ABE", "a": 0, "v": 1, "s": 0, "r": 0}]
	Archivio.conto().scrivi_carriera(c)
	m.apri_voce(&"pilota")
	await fotogrammi(3)
	testo = _scritte(m.sopra)
	for atteso: String in ["YOUR SQUADRON\nW. SANTORO\nLIEUTENANT (J.G.)\n4 kills · 3 flights\nR. WHITLOCK\nENSIGN\n1 kill · 1 flight\nWounded: back in 2 flights",
			"YOUR SQUADRON · JAPANESE SIDE\nH. ABE\nENSIGN\n0 kills · 1 flight", "IN MEMORIAM\nJ. NOVAK\n3 kills · 4 flights"]:
		verifica(testo.contains(atteso), "nel libretto manca «%s»: %s" % [atteso, testo])
	dopo(v)


## dal libretto alla classifica: chi non è entrato, l'attesa, la linea che cade, la riga che è la mia; dentro lo schermo in ogni formato
func prova_la_classifica() -> void:
	var v: Dictionary = prima()
	var conto: ServizioConto = preload("res://prove/interfaccia/conto_finto.gd").new()
	Archivio.apri(conto)
	var m: MenuPrincipale = await menu_in(schermo("844x390"))
	m.apri_voce(&"pilota")
	await fotogrammi(3)
	verifica(_scritte(m.sopra).contains("LEADERBOARD"), "sta nel libretto del pilota")
	for b: Node in m.sopra.find_children("*", "Button", true, false):
		if _scritte(b).contains("LEADERBOARD"):
			(b as Button).pressed.emit()
			break
	await fotogrammi(3)
	verifica(m.sopra is SchermoClassifica and _scritte(m.sopra).contains("SIGN IN"), "chi non è entrato legge come si fa")
	(m.sopra as SchermoClassifica).accedi.emit()
	await fotogrammi(3)
	verifica(m.sopra is SchermataConto, "e arriva all'account")
	m.chiudi_sopra()
	conto.lento = true
	m.apri_voce(&"classifica")
	await fotogrammi(3)
	verifica(_scritte(m.sopra).contains("LOADING"), "mentre arriva lo dice")
	conto.in_classifica = {"codice": 0}
	conto.rispondi.emit()
	await fotogrammi(3)
	verifica(_scritte(m.sopra).contains("No connection") and m.get_viewport().gui_get_focus_owner() != null, "senza linea: riprova, anche dal controller")
	conto.lento = false
	var righe: Array[Dictionary] = []
	for i: int in 10:
		righe.append({"nome": "Comandante Lunghissimo %d" % i if i == 1 else "Pilota %d" % i, "punti": 123456 - i * 1000})
	conto.in_classifica = {"codice": 200, "righe": righe, "mio": 122456}
	(m.sopra as SchermoClassifica).chiedi()
	await fotogrammi(3)
	var testo: String = _scritte(m.sopra)
	verifica(testo.contains("1. Pilota 0\n123456") and testo.contains("10. Pilota 9") and testo.contains("YOUR POINTS: 122456"), "dieci righe e i miei punti: %s" % testo)
	verifica(_scritte(m.sopra.find_child("Io", true, false)).contains("2. Comandante"), "la mia riga è accesa")
	conto.in_classifica = {"codice": 200, "righe": [{"nome": "Uno", "punti": 5}, {"nome": "Due", "punti": 5}], "mio": 5}
	(m.sopra as SchermoClassifica).chiedi()
	await fotogrammi(3)
	verifica(m.sopra.find_child("Io", true, false) == null, "a pari punti non si sa qual è la mia: nessuna accesa")
	m.apri_voce(&"campagna")
	m.chiudi_sopra()
	dopo(v)


func prova_la_voce_account_solo_se_esiste() -> void:
	var v: Dictionary = prima()
	MenuPrincipale.scena_conto = BASE + "/conto_che_non_ce.tscn"
	var senza: MenuPrincipale = await menu_in(schermo("844x390"))
	senza.apri_voce(&"pilota")
	await fotogrammi(2)
	verifica(senza.sopra.find_child("Account", true, false) == null, "senza la scena del conto niente voce")
	var finto: Control = Control.new()
	finto.name = "Conto"
	finto.add_user_signal("chiusa")
	var scena: PackedScene = PackedScene.new()
	scena.pack(finto)
	finto.free()
	MenuPrincipale.scena_conto = BASE + "/conto.tscn"
	ResourceSaver.save(scena, MenuPrincipale.scena_conto)
	var con: MenuPrincipale = await menu_in(schermo("844x390"))
	con.casa.tasti[&"pilota"].pressed.emit()
	await fotogrammi(2)
	var voce: Button = con.sopra.find_child("Account", true, false) as Button
	verifica(voce != null, "con la scena del conto c'è la voce, nel libretto del pilota")
	voce.pressed.emit()
	await fotogrammi(2)
	verifica(con.sopra != null and con.sopra.name == "Conto", "la voce apre il conto")
	con.indietro()
	verifica(con.sopra == null, "e si richiude")
	dopo(v)


func prova_cambio_lingua_senza_riavvio() -> void:
	var v: Dictionary = prima()
	var vista: SubViewport = schermo("844x390")
	var m: MenuPrincipale = await menu_in(vista)
	uguale(m.casa.tasto_vola.text, "FLY", "in inglese")
	m.casa.tasti[&"impostazioni"].pressed.emit()
	await fotogrammi(2)
	var s: SchedaImpostazioni = m.sopra as SchedaImpostazioni
	s.apri_scheda(&"lingua")
	await fotogrammi(2)
	for b: Node in s.find_children("*", "Button", true, false):
		if (b as Button).text == "Deutsch":
			KitMenu.fuoco(b as Control)
			(b as Button).button_pressed = true
			(b as Button).pressed.emit()
			break
	await fotogrammi(4)
	uguale(Impostazioni.leggi("gioco/lingua"), "de", "lingua scritta")
	uguale(m.casa.tasto_vola.text, "FLIEGEN", "la prima schermata è già in tedesco")
	uguale((s.tasti_schede[&"volo"] as Button).text, "FLUG", "e anche le impostazioni")
	var fuoco: Control = vista.gui_get_focus_owner()
	verifica(fuoco is Button and (fuoco as Button).text == "Deutsch", "il fuoco resta sulla voce scelta")
	dopo(v)


func prova_nessun_nodo_perso() -> void:
	var v: Dictionary = prima()
	await fotogrammi(3)
	var orfani: float = Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	var nodi: int = _nodi()
	for giro: int in 3:
		var vista: SubViewport = schermo("390x844")
		var m: MenuPrincipale = await menu_in(vista)
		for quale: StringName in [&"volo", &"campagna", &"pilota", &"impostazioni"]:
			m.apri_voce(quale)
			await fotogrammi(2)
			m.indietro()
		m.apri_hangar()
		m.vista.tasto_dati.pressed.emit()
		m.vista.successivo.pressed.emit()
		for i: int in 30:
			m.hangar.avanza(0.1)
		m.vista.tasto_dati.pressed.emit()
		m.vista.tasto_dati.pressed.emit()
		m.torna_casa()
		vista.queue_free()
		await fotogrammi(4)
	uguale(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), orfani, "nessun nodo orfano")
	uguale(_nodi(), nodi, "nessun nodo rimasto")
	uguale(OS.low_processor_usage_mode, false, "il risparmio del menu non resta acceso in volo")
	dopo(v)


## i nodi vivi, senza i clic dei menu che stanno ancora suonando
static func _nodi() -> int:
	var clic: int = SuoniUI.vivi.filter(func(l: Variant) -> bool: return is_instance_valid(l)).size()
	return int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - clic
