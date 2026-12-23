extends AiutoMenu
## Briefing e debriefing: la recita e il tasto SALTA, la missione senza voce, la carriera contata una volta sola, i tasti,
## e la disposizione nei cinque formati (tutto dentro l'area sicura, niente sovrapposizioni, il volto scoperto).

const LINGUE_PROVATE: Array[String] = ["en", "de", "ja"]


class Ascolto:
	extends RefCounted
	var chieste: Array = []

	func senti(azione: StringName, dati: Dictionary) -> void:
		chieste.append([azione, dati])


func _schermata(quale: String, vista: SubViewport, missione: StringName, ascolto: Ascolto) -> SchermataPalco:
	var s: SchermataPalco = (load("res://interfaccia/%s.tscn" % quale) as PackedScene).instantiate() as SchermataPalco
	s.chiede.connect(ascolto.senti)
	vista.add_child(s)
	s.imposta_missione(Campagna.missione(missione))
	return s


func _briefing(vista: SubViewport, missione: StringName = &"op3-m1", ascolto: Ascolto = Ascolto.new()) -> SchermataBriefing:
	var b: SchermataBriefing = _schermata("briefing", vista, missione, ascolto) as SchermataBriefing
	await fotogrammi(3)
	return b


func _debriefing(vista: SubViewport, esito: StringName, missione: StringName = &"op3-m1", ascolto: Ascolto = Ascolto.new()) -> SchermataDebriefing:
	var d: SchermataDebriefing = _schermata("debriefing", vista, missione, ascolto) as SchermataDebriefing
	d.imposta_esito(PartitaPercorso.finita_cosi(esito))
	await fotogrammi(3)
	return d


static func _testi(n: Node) -> String:
	var t: PackedStringArray = []
	for c: Node in n.find_children("*", "Label", true, false):
		if (c as Label).is_visible_in_tree():
			t.append((c as Label).text)
	return "\n".join(t)


static func _voci_accese(n: Node) -> int:
	return n.find_children("*", "AudioStreamPlayer", true, false).filter(func(l: Node) -> bool: return (l as AudioStreamPlayer).playing).size()


func prova_il_capo_recita_e_salta_lascia_il_testo() -> void:
	var v: Dictionary = prima()
	Impostazioni.scrivi("gioco/lingua", "it")
	var ascolto: Ascolto = Ascolto.new()
	var b: SchermataBriefing = await _briefing(schermo("844x390"), &"op3-m1", ascolto)
	verifica(b.parlando and b.palco.personaggio.sta_parlando(), "il pilota parla")
	uguale(b.frasi.size(), 6, "sei frasi")
	uguale(_voci_accese(b), 1, "una voce sola")
	verifica(DirettoreAudio.attivo == null, "e nessun direttore audio ne aggiunge un'altra")
	Engine.time_scale = 8.0
	await ComuneConto.aspetta(func() -> bool: return b.frase_ora >= 1, 10.0)
	Engine.time_scale = 1.0
	await fotogrammi(2)
	uguale((b.find_child("Frase", true, false) as Label).text, b.frasi[b.frase_ora], "a schermo c'è la frase che si sente")
	verifica(b.frase_ora >= 1 and b.frasi[1].begins_with("Decollate"), "frasi in italiano, una per volta")
	verifica(not _testi(b).contains(b.frasi[5]), "guasto voluto: l'ultima frase non si vede ancora")
	b.tasto_salta.pressed.emit()
	await fotogrammi(3)
	verifica(not b.parlando and not b.palco.personaggio.sta_parlando() and _voci_accese(b) == 0, "SALTA zittisce")
	verifica(not b.tasto_salta.visible, "e il tasto se ne va")
	uguale((b.find_child("Testo", true, false) as Label).text, " ".join(b.frasi), "resta tutto il testo")
	b.tasto_vola.pressed.emit()
	b.tasto_indietro.pressed.emit()
	escape(b.get_viewport())
	uguale(ascolto.chieste.map(func(c: Array) -> StringName: return c[0]), [&"vola", &"menu", &"menu"], "VOLA, indietro, Esc")
	dopo(v)


func prova_il_tedesco_legge_le_frasi_recitate_in_inglese() -> void:
	var v: Dictionary = prima()
	Impostazioni.scrivi("gioco/lingua", "de")
	var b: SchermataBriefing = await _briefing(schermo("390x844"))
	verifica(b.parlando and b.frasi[0].begins_with("Das Radar"), "voce inglese, testo tedesco: %s" % b.frasi[0])
	b.linguette[&"ordini"].pressed.emit()
	await fotogrammi(2)
	verifica(_testi(b).contains("Midway is still standing"), "in piedi obiettivi e stelle hanno la loro linguetta")
	verifica(b.parlando, "e il capo continua a parlare")
	dopo(v)


func prova_missione_senza_voce() -> void:
	var v: Dictionary = prima()
	Battuta.finta_muta = "op1-s2"
	var b: SchermataBriefing = await _briefing(schermo("1180x820"), &"op1-s2")
	verifica(not b.parlando and b.palco.personaggio != null, "il pilota è in scena, zitto")
	uguale(_voci_accese(b), 0, "nessuna voce")
	verifica(not b.tasto_salta.visible, "niente da saltare")
	verifica(_testi(b).contains("Now we have to get home") and _testi(b).contains("THE PERISCOPE WAKE"), "il testo si legge")
	verifica(_testi(b).contains("must stop the Enterprise"), "l'obiettivo di partenza")
	verifica(not _testi(b).contains("The periscope is back"), "le sorprese della missione non si dicono prima")
	var d: SchermataDebriefing = await _debriefing(schermo("844x390"), &"sconfitta", &"op1-s2")
	verifica(not d.parlando and _testi(d).contains("dead in the water"), "debriefing senza voce: si legge")
	Battuta.finta_muta = ""
	dopo(v)


func prova_la_carriera_si_conta_una_volta_sola() -> void:
	var v: Dictionary = prima()
	var ascolto: Ascolto = Ascolto.new()
	var d: SchermataDebriefing = _schermata("debriefing", schermo("844x390"), &"op3-m1", ascolto) as SchermataDebriefing
	var p: PartitaPercorso = PartitaPercorso.finita_cosi(&"vittoria")
	d.imposta_esito(p)
	d.imposta_esito(p)
	await fotogrammi(3)
	uguale(Archivio.missione("op3-m1")["volte"], 1, "una volta sola")
	uguale(Archivio.missione("op3-m1")["stelle"], [1, 1, 0], "le stelle della partita")
	uguale(d.righe_stelle.map(func(r: Control) -> bool: return (r.get_child(0) as StellaUI).piena), [true, true, false], "due accese, la terza no")
	uguale(d.rapporto["punti"], Archivio.pilota()["punti"], "i punti mostrati sono quelli segnati")
	for atteso: String in ["MISSION COMPLETE", "Midway held", "ENEMIES DOWN", "143", "3:34", "Promoted to LIEUTENANT (J.G.).", "Medal: DISTINGUISHED FLYING CROSS.", "Good work up there."]:
		verifica(_testi(d).contains(atteso), "manca «%s»" % atteso)
	verifica(d.parlando and d.palco.personaggio.sta_parlando() and _voci_accese(d) == 1, "il capo commenta, una voce")
	await ComuneConto.aspetta(func() -> bool: return d.righe_stelle[2].modulate.a >= 1.0, 10.0)
	vicino(d.righe_stelle[2].modulate.a, 1.0, 0.001, "le stelle sono entrate tutte")
	d.tasto_salta.pressed.emit()
	await fotogrammi(2)
	uguale(d.find_child("Conteggi", true, false).get_child_count(), 3, "tre numeri, non di più")
	verifica(not _testi(d).contains("Get some rest.") and not _testi(d).contains("SCORE"), "tutto il resto sta dietro DETTAGLI")
	d.tasto_dettagli.pressed.emit()
	await fotogrammi(3)
	verifica(d.foglio.visible and not d.tasto_menu.visible, "il foglio copre i tasti sotto")
	verifica((d.find_child("Testo", true, false) as Label).is_visible_in_tree(), "tutto il commento si legge")
	verifica(_testi(d).contains("Get some rest.") and _testi(d).contains("SCORE"), "commento intero e punti")
	escape(d.get_viewport())
	await fotogrammi(2)
	verifica(not d.foglio.visible and d.tasto_menu.visible and ascolto.chieste.is_empty(), "Esc chiude il foglio, non esce")
	d.tasto_riprova.pressed.emit()
	d.tasto_avanti.pressed.emit()
	d.tasto_menu.pressed.emit()
	uguale(ascolto.chieste.map(func(c: Array) -> StringName: return c[0]), [&"riprova", &"gioca", &"menu"], "i tre tasti")
	uguale(ascolto.chieste[1][1]["missione"], "op3-m2", "PROSSIMA porta a op3-m2")
	uguale(SceltaVolo.missione_campagna, &"op3-m2", "e il menu resta lì")
	dopo(v)


## la carriera ricorda i compagni: chi parte si legge nel briefing, chi non torna nel rapporto, e la volta dopo al suo posto c'è un altro
func prova_i_compagni_dal_briefing_al_rapporto() -> void:
	var v: Dictionary = prima()
	var b: SchermataBriefing = await _briefing(schermo("390x844"))
	b.mostra_scheda(&"ordini")
	await fotogrammi(2)
	verifica(b.linguette[&"ordini"].button_pressed and not b.linguette[&"testo"].button_pressed, "una sola linguetta accesa")
	verifica(_testi(b).contains("FLYING WITH YOU\nJ. NOVAK\nFirst flight\nR. WHITLOCK\nFirst flight"), "nel briefing: %s" % _testi(b))
	uguale(Archivio.squadriglia("usa")["vivi"].size(), 0, "leggere il briefing non scrive la carriera")
	var persa: SchermataDebriefing = await _debriefing(schermo("390x844"), &"sconfitta")
	verifica(persa.find_child("Compagni", true, false) == null, "missione persa: si rigioca, nessuno è caduto")
	var d: SchermataDebriefing = await _debriefing(schermo("390x844"), &"vittoria")
	uguale((d.find_child("Compagni", true, false) as Label).text, "J. NOVAK was shot down and did not come back.\nR. WHITLOCK was shot down, but bailed out and is back wounded.", "nel rapporto")
	b = await _briefing(schermo("1180x820"))
	verifica(not _testi(b).contains("NOVAK") and not _testi(b).contains("WHITLOCK") and _testi(b).contains("W. SANTORO"), "al loro posto due nuovi: %s" % _testi(b))
	dopo(v)


func prova_sconfitta_abbandono_e_ultima_missione() -> void:
	var v: Dictionary = prima()
	var d: SchermataDebriefing = await _debriefing(schermo("390x844"), &"sconfitta")
	verifica(d.tasto_avanti.visible and d.tasto_riprova.has_focus(), "persa con la campagna tutta aperta: il fuoco su RIPROVA, ma si può andare avanti")
	StatoCampagna.graduale = true
	var chiusa: SchermataDebriefing = await _debriefing(schermo("390x844"), &"sconfitta")
	StatoCampagna.graduale = false
	verifica(not chiusa.tasto_avanti.visible and chiusa.tasto_riprova.has_focus(), "con l'apertura graduale: niente PROSSIMA, si riprova")
	verifica(_testi(d).contains("MISSION FAILED") and _testi(d).contains("The bombers got through"), "esito e commento")
	uguale(d.righe_stelle.filter(func(r: Control) -> bool: return (r.get_child(0) as StellaUI).piena).size(), 0, "nessuna stella")
	uguale(Archivio.missione("op3-m1")["riuscite"], 0, "non riuscita")
	var a: SchermataDebriefing = await _debriefing(schermo("390x844"), &"abbandono", &"op3-m2")
	verifica(_testi(a).contains("MISSION ABORTED") and not a.parlando and a.frasi.is_empty(), "abbandono: nessun commento")
	# e in scena c'è il pilota di quella missione, nel posto da cui si parte: dalla parte giapponese compariva l'americano sulla portaerei
	for caso: Array in [[&"op3-m3", "pilota-usa", "ponte-usa"], [&"op1-m1", "pilota-usa", "campo-usa"], [&"op1-g1", "pilota-giap", "campo-giap"], [&"op3-g1", "pilota-giap", "ponte-giap"]]:
		var via: SchermataDebriefing = await _debriefing(schermo("390x844"), &"abbandono", caso[0])
		uguale([String(via.palco.personaggio.name), via.palco.immagine_alle_spalle().get_file().get_basename()], [caso[1], caso[2]], "%s interrotta: chi c'è in scena e dove" % caso[0])
	var u: SchermataDebriefing = await _debriefing(schermo("844x390"), &"vittoria", &"op3-m3")
	verifica(not u.tasto_avanti.visible and u.tasto_menu.has_focus(), "dopo l'ultima missione il principale è MENU")
	var bombe: PartitaPercorso = PartitaPercorso.finita_cosi(&"vittoria")
	bombe.fatto = {"stelle": [true, false, true], "abbattuti": 0, "colpi_a_segno": 0, "sganciate": 2, "a_bersaglio": 1}
	var p: SchermataDebriefing = _schermata("debriefing", schermo("844x390"), &"op3-m3", Ascolto.new()) as SchermataDebriefing
	p.imposta_esito(bombe)
	await fotogrammi(3)
	verifica(_testi(p).contains("1 / 2") and _testi(p).contains("ON TARGET"), "chi porta bombe legge quante sono andate a segno")
	verifica(not _testi(p).contains("ENEMIES DOWN") and not _testi(p).contains("HITS"), "e non gli zeri del duello aereo")
	var senza: PartitaPercorso = PartitaPercorso.finita_cosi(&"vittoria")
	senza.fatto = {}
	var s: SchermataDebriefing = _schermata("debriefing", schermo("844x390"), &"op3-m2", Ascolto.new()) as SchermataDebriefing
	s.imposta_esito(senza)
	await fotogrammi(3)
	verifica(not _testi(s).contains("ENEMIES DOWN") and not _testi(s).contains("HITS") and _testi(s).contains("TIME"), "senza resoconto niente conteggi inventati")
	uguale(s.rapporto["stelle"], [1, 0, 0], "ma chi ha vinto ha la prima stella: la missione risulta fatta")
	dopo(v)


## la frase che il capo dice si legge tutta: ogni missione, ogni lingua, la più lunga, sul telefono nei due versi
func prova_la_frase_del_capo_non_resta_tagliata() -> void:
	var v: Dictionary = prima()
	var tagliate: Array[String] = []
	for formato: String in ["390x844", "844x390"]:
		for lingua: String in Traduzioni.LINGUE:
			Impostazioni.scrivi("gioco/lingua", lingua)
			var vista: SubViewport = schermo(formato)
			var d: SchermataDebriefing = await _debriefing(vista, &"vittoria")
			for id: StringName in Campagna.giocabili():
				for parte: String in ["vittoria", "sconfitta"]:
					var chiave: String = "%s.debriefing.%s" % [id, parte]
					var frasi: PackedStringArray = TestiMissione.frasi(StringName("%s_%s" % [id, parte]), chiave)
					var lunga: String = ""
					for f: String in frasi:
						if f.length() > lunga.length():
							lunga = f
					if lunga.is_empty():
						continue
					d.frasi = PackedStringArray([lunga])
					d.frase_ora = 0
					d.parlando = false
					d._alto = 0.0
					d._aggiorna_testi()
					await fotogrammi(2)
					var frase: Control = d._scorri.find_child("Frase", true, false) as Control
					var persa: float = frase.size.y - _visto(frase).size.y
					if persa > 1.0:
						tagliate.append("%s %s %s (mancano %d px)" % [formato, lingua, chiave, persa])
			vista.queue_free()
			await fotogrammi(1)
	verifica(tagliate.is_empty(), "%d frasi tagliate: %s" % [tagliate.size(), "; ".join(tagliate.slice(0, 6))])
	dopo(v)


# ---------------------------------------------------------------- disposizione

## il rettangolo di ciò che di un comando si vede davvero
func _visto(c: Control) -> Rect2:
	var sc: ScrollContainer = _scorrevole_di(c)
	return c.get_global_rect() if sc == null else c.get_global_rect().intersection(sc.get_global_rect())


## casco e volto del pilota sullo schermo
static func _volto(s: SchermataPalco) -> Rect2:
	var p: Personaggio = s.palco.personaggio
	var testa: Vector3 = (p._ossa.global_transform * p._ossa.get_bone_global_pose(p._testa)).origin
	var camera: Camera3D = s.palco.get_viewport().get_camera_3d()
	var r: Rect2 = Rect2(camera.unproject_position(testa + Vector3(0.0, 0.03, 0.08)), Vector2.ZERO)
	for x: float in [-0.08, 0.08]:
		for y: float in [0.03, 0.24]:
			r = r.expand(camera.unproject_position(testa + Vector3(x, y, 0.08)))
	return r


## scritte che si toccano fra loro o con un tasto, e tutto ciò che sta sul volto
func _coperture(s: SchermataPalco) -> Array[String]:
	var male: Array[String] = []
	var pezzi: Array[Control] = []
	for n: Node in s._ui.find_children("*", "Control", true, false):
		if (n is Button or n is Label or n is StellaUI) and (n as Control).is_visible_in_tree():
			var r: Rect2 = _visto(n as Control)
			if r.size.x > 1.0 and r.size.y > 1.0:
				pezzi.append(n as Control)
	for i: int in pezzi.size():
		for j: int in range(i + 1, pezzi.size()):
			var a: Control = pezzi[i]
			var b: Control = pezzi[j]
			if not a.is_ancestor_of(b) and not b.is_ancestor_of(a) and _visto(a).grow(-0.5).intersects(_visto(b).grow(-0.5)):
				male.append("si sovrappongono: %s «%s» e %s «%s»" % [a.name, a.get("text"), b.name, b.get("text")])
	if s.palco.personaggio == null:
		return male                 # parla chi non ha un volto: solo il fondale
	var volto: Rect2 = _volto(s)
	var carte: Array[Control] = pezzi.duplicate()
	carte.append(s._carta)
	for c: Control in carte:
		if c.is_visible_in_tree() and _visto(c).intersects(volto):
			male.append("copre il volto: %s %s (volto %s)" % [c.name, _visto(c), volto])
	return male


func _controlla(s: SchermataPalco, dove: String) -> void:
	await fotogrammi(3)
	var area: Rect2 = KitMenu.area(s.get_viewport())
	var male: Array[String] = _difetti(s._ui, area)
	male.append_array(_coperture(s))
	if s._carta.is_visible_in_tree():
		verifica(area.grow(1.0).encloses(s._carta.get_global_rect()), "%s: il cartoncino esce dall'area sicura %s" % [dove, s._carta.get_global_rect()])
		verifica(s._scorri.size.y >= 60.0, "%s: nel cartoncino non resta posto (%d)" % [dove, s._scorri.size.y])
	verifica(male.is_empty(), "%s: %s" % [dove, "; ".join(male.slice(0, 4))])


func _giro(formato: String, lingua: String) -> void:
	Impostazioni.scrivi("gioco/lingua", lingua)
	var chi: String = "%s %s " % [formato, lingua]
	var vista: SubViewport = schermo(formato)
	for missione: StringName in [&"op3-m1", &"op1-s2"]:
		Battuta.finta_muta = "op1-s2"   # una con la voce e una senza
		var b: SchermataBriefing = await _briefing(vista, missione)
		Battuta.finta_muta = ""
		if b.parlando:
			# la frase più lunga, che è il caso peggiore
			var lunga: int = 0
			for i: int in b.frasi.size():
				lunga = i if b.frasi[i].length() > b.frasi[lunga].length() else lunga
			b._frase(StringName("x_%d" % (lunga + 1)))
		await _controlla(b, chi + missione + " briefing")
		if b.linguette[&"ordini"].visible:
			b.linguette[&"ordini"].pressed.emit()
			await _controlla(b, chi + missione + " obiettivi")
			b.linguette[&"testo"].pressed.emit()
		b.salta()
		await _controlla(b, chi + missione + " testo")
		vista.remove_child(b)
		b.queue_free()
	for caso: Array in [[&"vittoria", &"op3-m1"], [&"sconfitta", &"op3-m2"], [&"abbandono", &"op3-m1"]]:
		var d: SchermataDebriefing = await _debriefing(vista, caso[0], caso[1])
		await _controlla(d, chi + "debriefing " + caso[0])
		if d.parlando:
			d.salta()
			await _controlla(d, chi + "debriefing %s senza voce" % caso[0])
		d.mostra_dettagli()
		await fotogrammi(3)
		var area: Rect2 = KitMenu.area(d.get_viewport())
		var male: Array[String] = _difetti(d.foglio, area)
		verifica(d.foglio.find_child("Taccuino", true, false) != null, "%sdettagli %s: c'è il taccuino con gli obiettivi" % [chi, caso[0]])
		verifica(area.grow(1.0).encloses(d.foglio.get_global_rect()) and male.is_empty(), "%sdettagli %s: %s" % [chi, caso[0], "; ".join(male.slice(0, 4))])
		d.chiudi_dettagli()
		vista.remove_child(d)
		d.queue_free()
	vista.queue_free()
	await fotogrammi(2)


func prova_disposizione_in_inglese() -> void:
	var v: Dictionary = prima()
	for formato: String in FORMATI:
		await _giro(formato, "en")
	dopo(v)


func prova_disposizione_in_tedesco() -> void:
	var v: Dictionary = prima()
	for formato: String in FORMATI:
		await _giro(formato, "de")
	dopo(v)


func prova_disposizione_in_giapponese() -> void:
	var v: Dictionary = prima()
	for formato: String in FORMATI:
		await _giro(formato, "ja")
	dopo(v)


func prova_disposizione_in_italiano() -> void:
	var v: Dictionary = prima()
	for formato: String in FORMATI:
		await _giro(formato, "it")
	dopo(v)


func prova_guasto_voluto_nella_disposizione() -> void:
	var v: Dictionary = prima()
	var b: SchermataBriefing = await _briefing(schermo("390x844"))
	uguale(_coperture(b).size(), 0, "di partenza niente coperto")
	b.tasto_vola.position.y = 250.0
	verifica(_coperture(b).any(func(t: String) -> bool: return t.begins_with("copre il volto")), "guasto voluto: un tasto sul volto si vede")
	b.tasto_vola.position = b.tasto_indietro.position
	verifica(_coperture(b).any(func(t: String) -> bool: return t.begins_with("si sovrappongono")), "guasto voluto: la sovrapposizione si vede")
	dopo(v)
