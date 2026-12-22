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


func _scegli_dal_pannello(m: MenuPrincipale, voce: int) -> void:
	m.casa.tasto_volo.pressed.emit()
	await fotogrammi(3)
	var voci: Array[Control] = (m.sopra as PannelloMenu)._fuocabili()
	(voci[voce] as Button).pressed.emit()
	await fotogrammi(2)


func prova_regola_del_carico() -> void:
	var v: Dictionary = prima()
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	m.apri_hangar()
	verifica(m.vista.tasto_carico == null, "missione di campagna non d'attacco: niente carico")
	m.torna_casa()
	await _scegli_dal_pannello(m, 2)
	uguale(SceltaVolo.modalita, &"libera", "battaglia libera")
	uguale(SceltaVolo.missione, &"libera", "il volo libero carica i suoi dati")
	m.apri_hangar()
	verifica(m.vista.tasto_carico != null, "battaglia libera: c'è il carico")
	m.vista.tasto_carico.pressed.emit()
	m.vista.tasto_carico.pressed.emit()
	uguale(SceltaVolo.carico, &"bombe", "il tasto gira fra i carichi")
	m.torna_casa()
	await _scegli_dal_pannello(m, 1)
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
	var voci: Array[Control] = (m.sopra as PannelloMenu)._fuocabili()
	var pronte: Array[StringName] = SceltaVolo.campagna()
	var m1: int = pronte.find(&"op3-m1")
	var m2: int = pronte.find(&"op3-m2")
	uguale(voci.size(), pronte.size(), "una voce per missione che il motore sa giocare")
	verifica(_scritte(voci[m1]).contains("OVER THE ATOLL") and _scritte(voci[m1]).contains("Midway, June 4, 1942"), "titolo e luogo dai testi della missione")
	uguale(_stelle_piene(voci[m1]), 2, "le stelle prese in op3-m1")
	uguale(_stelle_piene(voci[m2]), 0, "guasto voluto: in op3-m2 nessuna")
	(voci[m2] as Button).pressed.emit()
	await fotogrammi(2)
	uguale(SceltaVolo.missione, &"op3-m2", "missione scelta")
	verifica(m.casa._riga_volo.text.contains("SIX AVENGERS"), "la prima schermata dice la missione nuova")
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
	verifica(SceltaVolo.campagna().has(&"op3-m1") and SceltaVolo.campagna().size() < Campagna.giocabili().size(), "op3-m1 c'è, le altre aspettano i loro modelli")
	SceltaVolo._pronte = []


func prova_duello_e_battaglia_nascosti_senza_dati() -> void:
	var v: Dictionary = prima()
	SceltaVolo.cartella_libera = Campagna.CARTELLA + "missioni/"
	uguale(SceltaVolo.modi(), [&"campagna"] as Array[StringName], "oggi c'è solo la campagna")
	SceltaVolo.scegli(&"libera")
	uguale(SceltaVolo.modalita, &"campagna", "guasto voluto: un modo senza dati non si sceglie")
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	m.casa.tasto_volo.pressed.emit()
	await fotogrammi(3)
	uguale((m.sopra as PannelloMenu)._fuocabili().size(), SceltaVolo.campagna().size(), "si va dritti alle missioni")
	m.indietro()
	SceltaVolo.cartella_libera = BASE + "/modi/"
	m.casa.tasto_volo.pressed.emit()
	await fotogrammi(3)
	uguale((m.sopra as PannelloMenu)._fuocabili().size(), 3, "con i dati tornano tre modi")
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
	dopo(v)


func prova_la_voce_account_solo_se_esiste() -> void:
	var v: Dictionary = prima()
	MenuPrincipale.scena_conto = BASE + "/conto_che_non_ce.tscn"
	var senza: MenuPrincipale = await menu_in(schermo("844x390"))
	verifica(not senza.casa.tasti.has(&"account"), "senza la scena del conto niente voce")
	var finto: Control = Control.new()
	finto.name = "Conto"
	finto.add_user_signal("chiusa")
	var scena: PackedScene = PackedScene.new()
	scena.pack(finto)
	finto.free()
	MenuPrincipale.scena_conto = BASE + "/conto.tscn"
	ResourceSaver.save(scena, MenuPrincipale.scena_conto)
	var con: MenuPrincipale = await menu_in(schermo("844x390"))
	verifica(con.casa.tasti.has(&"account"), "con la scena del conto c'è la voce")
	con.casa.tasti[&"account"].pressed.emit()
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
