extends AiutoMenu
## Il risultato dei voli liberi: si legge, sta nello schermo, non sporca la campagna e tiene il primato della sopravvivenza.

class Ascolto:
	extends RefCounted
	var chieste: Array = []

	func senti(azione: StringName, dati: Dictionary) -> void:
		chieste.append([azione, dati])


## un volo libero finito così, dopo sei minuti
static func _finita(id: StringName, esito: StringName, ondate: int) -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Modi.missione(id, {"aereo": "f6f", "seme": 5}), 5)
	b.passo_n = 60 * 372
	for n: int in ondate:
		b.storia.scattati["fine%d" % (n + 1)] = 40.0 * (n + 1)
	b.finita = true
	b.esito = esito
	return b


func _apri(id: StringName, b: Battaglia, vista: SubViewport, ascolto: Ascolto = Ascolto.new()) -> SchermataDebriefing:
	var d: SchermataDebriefing = (load("res://interfaccia/debriefing.tscn") as PackedScene).instantiate() as SchermataDebriefing
	d.chiede.connect(ascolto.senti)
	vista.add_child(d)
	d.imposta_missione(Campagna.missione(id))
	d.imposta_esito(b)
	return d


static func _testi(n: Node) -> String:
	var t: PackedStringArray = []
	for c: Node in n.find_children("*", "Label", true, false):
		if (c as Label).is_visible_in_tree():
			t.append((c as Label).text)
	return "\n".join(t)


func prova_la_sopravvivenza_ha_il_suo_primato() -> void:
	var v: Dictionary = prima()
	var ascolto: Ascolto = Ascolto.new()
	var d: SchermataDebriefing = _apri(&"sopravvivenza", _finita(&"sopravvivenza", &"sconfitta", 6), schermo("390x844"), ascolto)
	await fotogrammi(3)
	var t: String = _testi(d)
	for atteso: String in ["SURVIVAL OVER", "WAVES", "POINTS", "NEW RECORD"]:
		verifica(t.contains(atteso), "manca «%s» in %s" % [atteso, t])
	verifica(not t.contains("MISSION FAILED"), "resistere sei ondate non è una missione fallita")
	uguale(d.righe_stelle.map(func(r: Control) -> bool: return (r.get_child(0) as StellaUI).piena), [true, false, false], "la stella delle cinque ondate si accende anche se alla fine si cade")
	uguale(Archivio.sopravvivenza()["onda"], 6, "l'ondata migliore")
	uguale(Archivio.sopravvivenza()["record"], 6 * 300 + 1000, "i punti: 300 a ondata, 1000 a capo")
	uguale(Archivio.sopravvivenza()["partite"], 1, "una partita, contata una volta")
	uguale(Archivio.pilota()["voli"], 1, "un volo nel libretto")
	d.tasto_riprova.pressed.emit()
	uguale(ascolto.chieste.map(func(x: Array) -> StringName: return x[0]), [&"riprova"], "RIVOLA")
	var peggio: SchermataDebriefing = _apri(&"sopravvivenza", _finita(&"sopravvivenza", &"sconfitta", 2), schermo("844x390"))
	await fotogrammi(3)
	verifica(not _testi(peggio).contains("NEW RECORD"), "guasto voluto: due ondate non sono un primato")
	uguale(Archivio.sopravvivenza()["onda"], 6, "e il primato resta")
	dopo(v)


## la sfida del giorno tiene il conto di oggi: il primo volo è il migliore di oggi, uno peggiore no, e domani si ricomincia
func prova_la_sfida_ha_il_primato_di_oggi() -> void:
	var v: Dictionary = prima()
	var c: Dictionary = Carriera.carriera_vuota()
	c["sopravvivenza"]["record"] = 50000
	var primo: Dictionary = RegoleCarriera.sopravvivenza(c, {"punti": 3000, "onda": 6, "aereo": "f6f", "giorno": "2026-12-22", "sfida": "notte"})
	uguale(primo, {"record": false, "oggi": true, "meglio_oggi": 3000}, "non è il primato di sempre, ma quello di oggi")
	uguale(RegoleCarriera.sopravvivenza(c, {"punti": 2000, "onda": 4, "giorno": "2026-12-22", "sfida": "notte"}), {"record": false, "oggi": false, "meglio_oggi": 3000}, "guasto voluto: un volo peggiore non lo batte")
	uguale(c["sopravvivenza"]["giorno"], {"d": "2026-12-22", "p": 3000, "o": 6, "partite": 2}, "i conti di oggi")
	uguale([c["sopravvivenza"]["top"][0]["g"], c["sopravvivenza"]["top"][0]["m"]], ["2026-12-22", "notte"], "in classifica si ricorda quale sfida era")
	uguale(RegoleCarriera.sopravvivenza(c, {"punti": 10, "onda": 0, "giorno": "2026-12-23", "sfida": "assi"})["oggi"], true, "domani si ricomincia")
	uguale(Carriera.pulisci(c)["sopravvivenza"]["giorno"], c["sopravvivenza"]["giorno"], "e il salvataggio lo tiene")
	var b: Battaglia = Battaglia.new()
	b.prepara(Modi.missione(&"sopravvivenza", {"aereo": "f6f", "giorno": "2026-12-22"}), 5)
	b.passo_n = 6000
	b.storia.scattati["fine1"] = 40.0
	b.finita = true
	b.esito = &"sconfitta"
	Archivio.fine_sopravvivenza({"punti": 90000, "onda": 9})
	var d: SchermataDebriefing = _apri(&"sopravvivenza", b, schermo("844x390"))
	await fotogrammi(3)
	verifica(_testi(d).contains("BEST TODAY"), "il risultato lo dice: " + _testi(d))
	dopo(v)


## la battaglia infinita non si vince e non si perde: si vede quanti punti, le stelle sono gli obiettivi riusciti, e il primato resta
func prova_la_battaglia_infinita_ha_il_suo_primato() -> void:
	var v: Dictionary = prima()
	for giro: Array in [[&"vittoria", 12400, 9, "844x390", true], [&"sconfitta", 300, 1, "390x844", false]]:
		var b: Battaglia = _finita(&"atollo", giro[0], 0)
		b.infinita.punti = giro[1]
		b.infinita.fatti = giro[2]
		var d: SchermataDebriefing = _apri(&"atollo", b, schermo(giro[3]))
		await fotogrammi(3)
		var t: String = _testi(d)
		for atteso: String in ["BATTLE OVER", "POINTS", "OBJECTIVES", TemaUI.migliaia(giro[1])]:
			verifica(t.contains(atteso), "%s: manca «%s» in %s" % [giro[0], atteso, t])
		verifica(not t.contains("MISSION"), "%s: non è una missione: %s" % [giro[0], t])
		uguale(t.contains("NEW RECORD"), giro[4], "%s: primato" % giro[0])
		uguale(d.righe_stelle.map(func(r: Control) -> bool: return (r.get_child(0) as StellaUI).piena), ModoAtollo.stelle(giro[2]), "%s: le stelle" % giro[0])
	uguale(Archivio.infinita(), {"partite": 2, "record": 12400, "episodi": 9}, "i primati")
	uguale(Archivio.sopravvivenza()["partite"], 0, "e la sopravvivenza non c'entra")
	# due dispositivi: resta il meglio di tutti e due, in qualunque ordine si uniscano
	var a: Dictionary = DocumentoCarriera.vuoto()
	var z: Dictionary = DocumentoCarriera.vuoto()
	RegoleCarriera.infinita(a, {"punti": 900, "episodi": 12})
	RegoleCarriera.infinita(z, {"punti": 12000, "episodi": 3})
	for due: Array in [[a, z], [z, a]]:
		uguale(DocumentoCarriera.unisci(due[0], due[1])[DocumentoCarriera.CHIAVE]["infinita"], {"partite": 1, "record": 12000, "episodi": 12}, "uniti")
	dopo(v)


## un volo libero non è una missione: niente «prossima», niente stelle nella campagna, nessun compagno di squadriglia perso
func prova_non_tocca_la_campagna() -> void:
	var v: Dictionary = prima()
	for id: StringName in [&"dogfight", &"libera"]:
		var d: SchermataDebriefing = _apri(id, _finita(id, &"vittoria", 0), schermo("844x390"))
		await fotogrammi(3)
		verifica(not d.tasto_avanti.visible and d.tasto_riprova.has_focus(), "%s: si rivola, non c'è una prossima" % id)
		uguale(d.tasto_riprova.text, "FLY AGAIN", "%s: il tasto lo dice" % id)
		verifica(_testi(d).contains("MISSION COMPLETE") and d.righe_stelle.size() == 3, "%s: esito e tre stelle" % id)
		uguale(Archivio.missione(id)["volte"], 0, "%s: non entra fra le missioni" % id)
		verifica((d.rapporto["compagni"] as Array).is_empty(), "%s: la squadriglia resta com'era" % id)
	uguale(Archivio.sopravvivenza()["partite"], 0, "guasto voluto: solo la sopravvivenza va nella sua classifica")
	dopo(v)


## in ogni formato e nelle lingue più lunghe le scritte stanno nello schermo e nei tasti
func prova_si_legge_dappertutto() -> void:
	var v: Dictionary = prima()
	for f: String in FORMATI:
		for l: String in ["it", "de", "ja"]:
			Impostazioni.scrivi("gioco/lingua", l)
			var vista: SubViewport = schermo(f)
			for id: StringName in Modi.TUTTI:
				var d: SchermataDebriefing = _apri(id, _finita(id, &"sconfitta" if id == &"sopravvivenza" else &"vittoria", 7), vista)
				await fotogrammi(3)
				uguale(_difetti(d, KitMenu.area(vista)), [] as Array[String], "%s in %s, %s" % [id, l, f])
				d.queue_free()
				await fotogrammi(1)
	dopo(v)
