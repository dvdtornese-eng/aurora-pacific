extends AiutoMenu
## La schermata delle dieci operazioni: lo stato della campagna (che cosa si vola, che cosa viene dopo, l'apertura graduale),
## la disposizione con 80 missioni in ogni formato e lingua, i tocchi e il controller.

const GRANDI: Array[String] = ["375x667", "667x375", "390x844", "844x390", "820x1180", "1180x820", "1440x900"]


func _tutte() -> Array[StringName]:
	var r: Array[StringName] = []
	for o: int in range(1, 11):
		r.append_array(StatoCampagna.missioni(o))
	return r


static func _vinci(id: String, stelle: Array = [true, false, false]) -> void:
	Archivio.fine_missione({"missione": id, "vinta": true, "stelle": stelle, "secondi": 200})


func _campagna(v: SubViewport) -> SchermoCampagna:
	var c: SchermoCampagna = SchermoCampagna.new()
	c.theme = TemaUI.tema()
	v.add_child(c)
	await fotogrammi(2)
	return c


# ---------------------------------------------------------------- lo stato

func prova_i_dati_delle_operazioni() -> void:
	uguale(_tutte().size(), 80, "ottanta missioni")
	uguale(StatoCampagna.principali().size(), 40, "quaranta principali")
	var prima_lingua: String = Traduzioni.lingua
	for o: int in range(1, 11):
		var op: Dictionary = StatoCampagna.OPERAZIONI[o - 1]
		uguale(StatoCampagna.missioni(o).size(), 8, "otto missioni nell'operazione %d" % o)
		for id: StringName in StatoCampagna.missioni(o):
			uguale(StatoCampagna.operazione_di(id), o, "operazione di " + id)
			var mese: String = str(StatoCampagna.missione(id)["data"]).left(7)
			verifica(mese >= op["da"] and mese <= op["a"], "%s è del %s, fuori dai mesi dell'operazione" % [id, mese])
		var strada: Array[StringName] = StatoCampagna.missioni(o).slice(0, 4)
		uguale(strada.map(func(id: StringName) -> String: return String(id).right(2)), ["m1", "m2", "m3", "m4"], "le principali stanno nella colonna di sinistra")
		for lingua: String in Traduzioni.LINGUE:
			Traduzioni.imposta(lingua)
			if lingua == "ja":   # i nomi propri restano uguali nelle altre lingue: in giapponese no
				verifica(Traduzioni.t(op["nome"]) != op["nome"], "%s senza traduzione" % op["nome"])
	Traduzioni.imposta("it")
	uguale(StatoCampagna.periodo(1), "DIC 1941 – FEB 1942", "periodo in italiano")
	uguale(StatoCampagna.periodo(3), "GIU 1942", "un mese solo si scrive una volta")
	uguale(StatoCampagna.giorno("1942-06-04"), "4 GIU 1942", "giorno in italiano")
	Traduzioni.imposta("ja")
	uguale(StatoCampagna.giorno("1942-06-04"), "1942年6月4日", "giorno in giapponese")
	Traduzioni.imposta(prima_lingua)
	var carta: Texture2D = load("res://interfaccia/campagna/carta.png") as Texture2D
	var alto: float = CartaPacifico.mercatore(CartaPacifico.NORD) - CartaPacifico.mercatore(CartaPacifico.SUD)
	vicino(carta.get_size().x / carta.get_size().y, (CartaPacifico.EST - CartaPacifico.OVEST) / alto, 0.003, "l'immagine e i suoi gradi vanno d'accordo")


func prova_in_arrivo_non_vuol_dire_chiusa() -> void:
	var v: Dictionary = prima()
	verifica(not StatoCampagna.graduale, "l'interruttore dell'apertura graduale è spento finché l'atto non è completo")
	SceltaVolo._pronte = [&"op1-m1", &"op1-m3", &"op3-m2", &"op3-g1"]
	uguale(StatoCampagna.stato(&"op3-m2"), StatoCampagna.Stato.APERTA, "tutto ciò che è giocabile è aperto")
	uguale(StatoCampagna.stato(&"op3-g1"), StatoCampagna.Stato.APERTA, "anche il lato giapponese")
	uguale(StatoCampagna.stato(&"op1-m2"), StatoCampagna.Stato.IN_ARRIVO, "quella che aspetta un mezzo è in arrivo")
	uguale(StatoCampagna.prossima(), &"op1-m1", "si comincia dalla prima")
	_vinci("op1-m1")
	uguale(StatoCampagna.stato(&"op1-m1"), StatoCampagna.Stato.FATTA, "fatta")
	uguale(StatoCampagna.prossima(), &"op1-m3", "la prossima salta quella che manca")
	uguale(StatoCampagna.dopo(&"op1-m1"), &"op1-m3", "e così PROSSIMA a fine missione")
	uguale(StatoCampagna.dopo(&"op3-g1"), &"op1-m3", "dal lato giapponese si torna alla strada maestra")
	_vinci("op1-m3")
	_vinci("op3-m2")
	uguale(StatoCampagna.prossima(), &"op3-g1", "finite le principali restano le altre")
	_vinci("op3-g1")
	uguale(StatoCampagna.prossima(), &"", "tutto fatto: nessuna prossima")
	SceltaVolo.missione_campagna = &""
	SceltaVolo.scegli(&"campagna")
	verifica(SceltaVolo.missione != &"", "e il menu ha comunque una missione da mostrare")
	dopo(v)


func prova_apertura_graduale() -> void:
	var v: Dictionary = prima()
	SceltaVolo._pronte = _tutte()
	StatoCampagna.graduale = true
	var aperte: Array[StringName] = _tutte().filter(StatoCampagna.si_gioca)
	uguale(aperte, [&"op1-m1"] as Array[StringName], "all'inizio è aperta solo la prima")
	uguale(StatoCampagna.attesa(&"op1-m2"), &"op1-m1", "m2 aspetta m1")
	SceltaVolo.scegli(&"campagna", &"op3-m1")
	uguale(SceltaVolo.missione, &"op1-m1", "guasto voluto: una missione chiusa non si sceglie")
	_vinci("op1-m1")
	verifica(StatoCampagna.si_gioca(&"op1-g1") and StatoCampagna.si_gioca(&"op1-m2") and not StatoCampagna.si_gioca(&"op1-m3"), "dopo la prima si aprono la seconda e la scorta su Luzon")
	Archivio.fine_missione({"missione": "op1-m2", "vinta": false, "secondi": 200})
	verifica(not StatoCampagna.si_gioca(&"op1-m3"), "perdere non apre niente")
	# finite tutte, una alla volta seguendo «prossima»: nessuna resta chiusa per sempre
	var volate: int = 1
	while StatoCampagna.prossima() != &"" and volate < 100:
		_vinci(StatoCampagna.prossima())
		volate += 1
	uguale(volate, 80, "seguendo la prossima si arriva in fondo a tutte e ottanta")
	# una missione che manca non chiude la strada a quelle dopo
	Archivio.apri(ServizioLocale.new(BASE + "/carriera_due"))
	ComuneConto.svuota(BASE + "/carriera_due")
	Archivio.apri(ServizioLocale.new(BASE + "/carriera_due"))
	SceltaVolo._pronte = [&"op1-m1", &"op1-m4"]
	uguale(StatoCampagna.attesa(&"op1-m4"), &"op1-m1", "senza m2 e m3 il finale aspetta la prima")
	_vinci("op1-m1")
	verifica(StatoCampagna.si_gioca(&"op1-m4"), "e poi si apre")
	StatoCampagna.graduale = false
	dopo(v)


# ---------------------------------------------------------------- la schermata

## ciò che _difetti non guarda: righe tagliate, targhe una sull'altra, la carta fuori dalla sua immagine
func _altri_difetti(c: SchermoCampagna) -> Array[String]:
	var male: Array[String] = []
	for l: Node in c.find_children("*", "Label", true, false):
		var s: Label = l as Label
		if not s.is_visible_in_tree() or s.text.is_empty():
			continue
		if s.autowrap_mode != TextServer.AUTOWRAP_OFF and s.get_visible_line_count() < s.get_line_count():
			male.append("righe tagliate: %s «%s»" % [s.name, s.text])
		if s.get_parent() is TesseraMissione and not Rect2(Vector2.ZERO, (s.get_parent() as Control).size).grow(1.0).encloses(Rect2(s.position, s.size)):
			male.append("esce dalla tessera: «%s»" % s.text)
	for t: TesseraMissione in c.tessere:
		if t._stelle != null and t._titolo.position.y + t._titolo.size.y > t._stelle.position.y + 1.0:
			male.append("il titolo tocca le stelle: %s" % t.id)
	if not c.find_children("*", "ScrollContainer", true, false).is_empty():
		male.append("c'è un elenco da scorrere")
	for t: TargaOperazione in c.targhe:
		if t.visible and not c._posto.grow(1.0).encloses(Rect2(t.position, t.size)):
			male.append("la targa %d esce dalla carta" % t.numero)
	var vista: Vector4 = (c.carta._fondo.material as ShaderMaterial).get_shader_parameter("vista")
	if vista.x < -0.001 or vista.y < -0.001 or vista.x + vista.z > 1.001 or vista.y + vista.w > 1.001:
		male.append("la carta mostra oltre il suo bordo: %s" % vista)
	return male


## finché si prova il gioco tutte le missioni pronte si scelgono, e la testata lo dice (Davide, 22/12: «tutta la campagna è sbloccata»)
func prova_la_testata_dice_che_e_tutto_aperto() -> void:
	var v: Dictionary = prima()
	SceltaVolo._pronte = _tutte()
	for formato: String in ["390x844", "844x390"]:
		var c: SchermoCampagna = await _campagna(schermo(formato))
		verifica(c._titolo.text.contains(Traduzioni.t("ALL OPEN")), "%s: «%s»" % [formato, c._titolo.text])
		StatoCampagna.graduale = true
		c.impagina(true)
		verifica(not c._titolo.text.contains(Traduzioni.t("ALL OPEN")), "%s, apertura graduale: «%s»" % [formato, c._titolo.text])
		StatoCampagna.graduale = false
	dopo(v)


func prova_ottanta_missioni_in_ogni_formato_e_lingua() -> void:
	var v: Dictionary = prima()
	var male: Dictionary[String, String] = {}
	for giro: Array in [["tutte giocabili", _tutte(), false], ["apertura graduale", _tutte(), true], ["quasi tutte in arrivo", [&"op1-m1", &"op3-m1"] as Array[StringName], false]]:
		SceltaVolo._pronte = giro[1]
		StatoCampagna.graduale = giro[2]
		SceltaVolo.scegli(&"campagna", &"op1-m1")
		_vinci("op1-m1", [true, true, true])
		for formato: String in GRANDI:
			var vista: SubViewport = schermo(formato)
			var c: SchermoCampagna = await _campagna(vista)
			for lingua: String in (Traduzioni.LINGUE if giro[0] == "tutte giocabili" else ["de", "pt"]):
				Impostazioni.scrivi("gioco/lingua", lingua)
				await fotogrammi(1)
				for o: int in range(1, 11):
					c.apri_operazione(o)
					c.impagina(true)   # a carta ferma: mentre si sposta le targhe passano dove capita
					for id: StringName in StatoCampagna.missioni(o).slice(0, 8, 3):
						c.mostra(id)
						for d: String in _difetti(c, KitMenu.area(vista)) + _altri_difetti(c):
							male.get_or_add(d, "%s %s %s op%d" % [giro[0], formato, lingua, o])
			vista.queue_free()
			await fotogrammi(1)
	StatoCampagna.graduale = false
	verifica(male.is_empty(), "%d difetti: %s" % [male.size(), "; ".join(male.keys().slice(0, 8).map(func(d: String) -> String: return "[%s] %s" % [male[d], d]))])
	dopo(v)


func prova_i_nomi_della_carta_hanno_i_caratteri() -> void:
	var v: Dictionary = prima()
	for lingua: String in Traduzioni.LINGUE:
		Traduzioni.imposta(lingua)
		var font: Font = TemaUI.titoli()
		var mancano: PackedStringArray = []
		for frase: String in StatoCampagna.ATTI + StatoCampagna.MESI + ["COMING SOON", "LATER", "NEXT", "MAIN MISSION", "FINAL MISSION", "SIDE MISSION", "JAPANESE SIDE", "Opens after {}"] \
				+ StatoCampagna.OPERAZIONI.map(func(o: Dictionary) -> String: return o["nome"]):
			for lettera: String in Traduzioni.t(frase):
				if not font.has_char(lettera.unicode_at(0)) and not mancano.has(lettera):
					mancano.append(lettera)
		verifica(mancano.is_empty(), "%s: nel carattere mancano %s" % [lingua, "".join(mancano)])
	dopo(v)


func prova_si_sceglie_e_si_vola() -> void:
	var v: Dictionary = prima()
	SceltaVolo._pronte = [&"op1-m1", &"op3-m1", &"op3-m2", &"op8-m2"]
	var m: MenuPrincipale = await menu_in(schermo("390x844"))
	m.apri_voce(&"campagna")
	await fotogrammi(3)
	var c: SchermoCampagna = m.sopra as SchermoCampagna
	uguale([c.operazione, c.missione], [3, &"op3-m1"], "si apre sulla missione scelta")
	verifica(c.targhe[0].prossima and not c.targhe[2].prossima, "la targa della prossima missione è segnata")
	c.tessere[3].pressed.emit()
	uguale(c.missione, &"op3-m4", "una missione in arrivo si può guardare")
	verifica(not c.tasto_vola.visible and c._luogo.text.begins_with("COMING SOON"), "ma non volare, e dice che arriva")
	uguale(SceltaVolo.missione, &"op3-m1", "e la scelta resta quella di prima")
	c.parti()
	verifica((m.get_parent() as Padre).chiamate.is_empty(), "guasto voluto: START su una missione in arrivo non parte")
	c.atti[2].pressed.emit()
	uguale([c.operazione, c.missione], [8, &"op8-m2"], "il terzo atto si apre dove c'è da volare, sulla missione pronta")
	verifica(c.targhe[9].visible and not c.targhe[0].visible, "sulla carta ci sono le targhe del terzo atto")
	c.targhe[8].pressed.emit()
	uguale(c.operazione, 9, "toccando una targa si apre la sua operazione")
	c.successiva.pressed.emit()
	c.successiva.pressed.emit()
	uguale(c.operazione, 1, "dopo la decima si ricomincia")
	c.precedente.pressed.emit()
	c.apri_operazione(8)
	c.tasto_vola.pressed.emit()
	uguale(SceltaVolo.missione, &"op8-m2", "VOLA parte con la missione guardata")
	uguale((m.get_parent() as Padre).chiamate, [&"gioca"] as Array[StringName], "una partenza")
	dopo(v)


func prova_col_controller() -> void:
	var v: Dictionary = prima()
	for formato: String in ["844x390", "820x1180"]:
		SceltaVolo.scegli(&"campagna", &"op3-m1")
		var vista: SubViewport = schermo(formato)
		var m: MenuPrincipale = await menu_in(vista)
		m.casa.tasti[&"campagna"].grab_focus()
		m.apri_voce(&"campagna")
		await fotogrammi(3)
		var c: SchermoCampagna = m.sopra as SchermoCampagna
		uguale(vista.gui_get_focus_owner(), c.tessere[0], "%s: il fuoco è sulla missione scelta" % formato)
		# con le sole frecce si arriva dappertutto
		var visti: Dictionary[Control, bool] = {c.tessere[0]: true}
		var coda: Array[Control] = [c.tessere[0]]
		while not coda.is_empty():
			var qui: Control = coda.pop_back()
			for lato: Side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
				var la: Control = qui.find_valid_focus_neighbor(lato)
				if la != null and not visti.has(la):
					visti[la] = true
					coda.append(la)
		for x: Control in comandi_in(c):
			verifica(visti.has(x), "%s: con le frecce non si arriva a %s" % [formato, x.name])
		for x: Control in visti:
			verifica(c.is_ancestor_of(x), "%s: il fuoco esce dalla campagna, su %s" % [formato, x.name])
		c.tessere[1].grab_focus()
		uguale(c.missione, &"op3-m2", "il fuoco mostra la missione")
		c.tessere[1].pressed.emit()
		uguale(vista.gui_get_focus_owner(), c.tasto_vola, "A sceglie e porta su VOLA")
		pad(vista, JOY_BUTTON_RIGHT_SHOULDER)
		uguale(c.operazione, 4, "R1 passa all'operazione dopo")
		verifica(vista.gui_get_focus_owner() is TesseraMissione, "e il fuoco è su una sua missione")
		pad(vista, JOY_BUTTON_LEFT_SHOULDER)
		uguale(c.operazione, 3, "L1 torna indietro")
		c.mostra(&"op3-m2")
		pad(vista, JOY_BUTTON_START)
		uguale((m.get_parent() as Padre).chiamate, [&"gioca"] as Array[StringName], "START vola")
		escape(vista)
		verifica(m.sopra == null, "Esc chiude la carta")
		uguale(vista.gui_get_focus_owner(), m.casa.tasti[&"campagna"], "e il fuoco torna dov'era")
		vista.queue_free()
		await fotogrammi(1)
	dopo(v)


func prova_la_carta_si_sposta_e_resta_ferma() -> void:
	var v: Dictionary = prima()
	var c: SchermoCampagna = await _campagna(schermo("844x390"))
	var da: Vector2 = c.carta.centro
	c.apri_atto(2)
	verifica(c.carta.centro.is_equal_approx(da), "lo spostamento comincia da dov'era")
	await ComuneConto.aspetta(func() -> bool: return c.carta.centro.is_equal_approx(c.carta.meta_centro), 5.0)
	vicino(c.carta.scala, c.carta.meta_scala, 0.001, "arriva alla scala giusta")
	for t: TargaOperazione in c.targhe:
		if t.visible:
			var vero: Vector2 = c.carta.dove(StatoCampagna.OPERAZIONI[t.numero - 1]["punto"])
			vicino((t.position + t.size * 0.5 + t.ancora).distance_to(vero), 0.0, 0.1, "la lineetta della targa %d finisce al suo posto" % t.numero)
	dopo(v)
