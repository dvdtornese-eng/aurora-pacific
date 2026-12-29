extends Prova
## I dati della campagna letti da Godot: missioni giocabili, testi, sequenze d'apertura, punti di partenza.
## Il formato e la storia li controlla strumenti/campagna/controlla-campagna.mjs; qui si prova che il gioco li legge davvero.


func prova_ogni_missione_si_legge() -> void:
	var ids: Array[StringName] = Campagna.giocabili()
	verifica(ids.has(&"op3-m1"), "manca op3-m1 fra le missioni giocabili")
	for id: StringName in ids:
		var m: Dictionary = Campagna.missione(id)
		uguale(m.get("id"), String(id), "id di " + id)
		for campo: String in ["ambiente", "area", "giocatore", "gruppi", "inneschi", "obiettivi", "esito", "stelle"]:
			verifica(m.has(campo), "%s: manca %s" % [id, campo])
		verifica(Campagna.apertura(id) != null, "%s: manca la sequenza d'apertura" % id)
	verifica(Campagna.missione(&"op9-m9").is_empty(), "una missione che non c'è deve essere vuota")


## missioni scritte che aspettano apposta un modello (docs/godot/g1/campagna/dati/modelli-mancanti.json): quando arriva si toglie la riga
const ASPETTANO: Dictionary[StringName, String] = {}


## una missione scritta ma con un formato non ancora in Partita.FORMATI, o senza la sua mappa o i suoi modelli, sparisce dal menu senza dire niente
func prova_ogni_missione_scritta_arriva_nel_menu() -> void:
	for id: StringName in Campagna.giocabili():
		var manca: PackedStringArray = AmbienteMissione.manca(Campagna.missione(id))
		if ASPETTANO.has(id):
			verifica(manca.has(ASPETTANO[id]), "%s non aspetta più %s: togliere la riga da ASPETTANO" % [id, ASPETTANO[id]])
			continue
		verifica(manca.is_empty(), "%s resta fuori dal menu: manca %s" % [id, ", ".join(manca)])


## una nave affondata non ha più un posto: «lontano da lei» non è mai vero, e l'obiettivo che lo aspetta non si chiude (op3-m3,
## la Kaga colpita a fondo: missione senza fine). Si scrive «non (sotto_m)», che vale anche quando è andata giù.
func prova_nessun_obiettivo_aspetta_di_essere_lontano_da_una_nave() -> void:
	for id: StringName in Campagna.giocabili():
		var m: Dictionary = Campagna.missione(id)
		var navi: Array = (m.get("navi", []) as Array).map(func(n: Dictionary) -> String: return n["id"])
		for x: Dictionary in _distanze([m["obiettivi"], m["esito"]]):
			verifica(not x.has("sopra_m") or (x["a"] not in navi and x["b"] not in navi), "%s: «distanza sopra_m» da una nave in un obiettivo" % id)


func _distanze(v: Variant) -> Array[Dictionary]:
	var t: Array[Dictionary] = []
	if v is Dictionary and (v as Dictionary).get("tipo") == "distanza":
		t.append(v)
	elif v is Dictionary or v is Array:
		for x: Variant in (v.values() if v is Dictionary else v):
			t.append_array(_distanze(x))
	return t


func prova_i_dati_letti_sono_una_copia() -> void:
	var a: Dictionary = Campagna.missione(&"op3-m1")
	(a["giocatore"] as Dictionary)["tipo"] = "cambiato"
	uguale((Campagna.missione(&"op3-m1")["giocatore"] as Dictionary)["tipo"], "f4f", "chi cambia la sua copia non tocca i dati")


func prova_testi_in_due_lingue() -> void:
	uguale(Campagna.testo(&"op3-m1.titolo", &"it"), "Sopra l'atollo", "titolo italiano")
	uguale(Campagna.testo(&"op3-m1.titolo", &"en"), "OVER THE ATOLL", "titolo inglese")
	uguale(Campagna.testo(&"op3-m1.titolo", &"ja"), "OVER THE ATOLL", "una lingua che manca ripiega sull'inglese")
	uguale(Campagna.frasi(&"op3-m1.briefing", &"it").size(), 6, "frasi del briefing")
	uguale(Campagna.voce_di(&"op3-m1.radio.aiuto"), &"tre", "chi chiede aiuto")
	uguale(Campagna.battuta(&"op3-m1.radio.aiuto"), &"op3-m1_radio_aiuto", "nome della battuta recitata")


func prova_ogni_battuta_radio_ha_testo_e_voce() -> void:
	for id: StringName in Campagna.giocabili():
		for innesco: Dictionary in Campagna.missione(id)["inneschi"]:
			for azione: Dictionary in innesco["allora"]:
				if azione["tipo"] == "radio":
					for chiave: StringName in Campagna.battute(azione):
						verifica(Campagna.testo(chiave, &"it") != "" and Campagna.testo(chiave) != "", "%s senza testo" % chiave)
						verifica(Campagna.voce_di(chiave) != &"", "%s senza voce" % chiave)


func prova_risposte_agli_ordini() -> void:
	var chiavi: Array[StringName] = []
	for n: int in ComandiGiocatore.ORDINI.size():
		chiavi.append(StringName("comune.radio.ordine_%d" % (n + 1)))
	chiavi.append_array([&"comune.radio.nessuno_risponde", &"comune.radio.niente_bersaglio"])
	for chiave: StringName in chiavi:
		for variante: StringName in [chiave, StringName(String(chiave) + "_b")] as Array[StringName]:
			var sentite: Dictionary[String, bool] = {}
			for lingua: StringName in [&"en", &"it", &"es", &"fr", &"de", &"ja", &"pt"] as Array[StringName]:
				sentite[Campagna.testo(variante, lingua)] = true
			uguale(sentite.size(), 7, "%s: sette lingue, sette testi" % variante)
			verifica(Campagna.voce_di(variante) != &"", "%s ha una voce" % variante)


func prova_partenze() -> void:
	var m: Dictionary = Campagna.missione(&"op3-m1")
	vicino(Campagna.verso(90.0).x, 1.0, 1e-5, "90 gradi è est")
	vicino(Campagna.verso(0.0).z, -1.0, 1e-5, "0 gradi è nord")
	var io: Vector3 = Campagna.partenza(m, &"giocatore")
	var kate: Vector3 = Campagna.partenza(m, &"kate")
	var capo: Vector3 = Campagna.partenza(m, &"rosso1")
	var avanti: Vector3 = Campagna.verso(Campagna.rotta(m, &"giocatore"))
	vicino((capo - io).dot(avanti), 35.0, 0.01, "il capo sezione parte 35 m davanti")
	vicino((capo - io).dot(avanti.cross(Vector3.UP)), -30.0, 0.01, "e 30 m a sinistra")
	verifica((kate - io).normalized().dot(avanti) > 0.9, "i bombardieri sono davanti al muso")
	verifica(io.y - kate.y > 300.0, "il giocatore comincia più in alto dei bombardieri")
	var zero: Vector3 = Campagna.partenza(m, &"zero_a")
	verifica(zero.y < kate.y and (zero - kate).dot(Campagna.verso(Campagna.rotta(m, &"kate"))) < 0.0, "gli Zero partono sotto e dietro i bombardieri")
	for g: Dictionary in m["gruppi"]:
		var p: Vector3 = Campagna.partenza(m, StringName(g["id"]))
		verifica(absf(p.x) < 30000.0 and absf(p.z) < 30000.0 and p.y > 0.0, "%s parte fuori dalla mappa" % g["id"])


## op3-m2: la flotta è davanti al muso, a dodici chilometri, e la rotta di casa ha il sole a sinistra e un po' avanti
func prova_partenze_degli_avenger() -> void:
	var m: Dictionary = Campagna.missione(&"op3-m2")
	var io: Vector3 = Campagna.partenza(m, &"giocatore")
	var avanti: Vector3 = Campagna.verso(Campagna.rotta(m, &"giocatore"))
	var hiryu: Vector3 = Campagna.partenza(m, &"hiryu")
	vicino(hiryu.y, 0.0, 1e-5, "una nave sta sull'acqua")
	verifica((hiryu - io).slide(Vector3.UP).normalized().dot(avanti) > 0.95, "la portaerei è davanti al muso")
	vicino((hiryu - io).slide(Vector3.UP).length(), 12500.0, 700.0, "distanza della portaerei")
	verifica((hiryu - io).dot(avanti.cross(Vector3.UP)) > (Campagna.partenza(m, &"akagi") - io).dot(avanti.cross(Vector3.UP)), "la Hiryu è a destra della Akagi")
	var casa: Vector3 = (Campagna.punto((m["punti"] as Dictionary)["sand"]) - hiryu).normalized()
	var sole: Vector3 = Campagna.verso(77.5)
	verifica(sole.dot(casa.cross(Vector3.UP)) < -0.7 and sole.dot(casa) > 0.2, "tornando a casa il sole sta sull'ala sinistra, un po' avanti")
	for n: Dictionary in m["navi"]:
		uguale(Campagna.gruppo(m, StringName(n["id"])), n, "le navi si cercano per nome")


## l'apertura finisce nella vera camera di gioco («arrivo»), senza numeri da indovinare
func prova_apertura_finisce_dove_comincia_il_gioco() -> void:
	for id: StringName in Campagna.giocabili():
		var m: Dictionary = Campagna.missione(id)
		var f: Filmato = Campagna.apertura(id)
		verifica(f.durata() <= 15.001, "%s: l'apertura dura più di 15 secondi" % id)
		vicino(f.durata(), m["apertura_s"], 0.001, "%s: durata scritta nella missione" % id)
		verifica(f.comandi_fermi, "%s: durante l'apertura i comandi sono fermi" % id)
		var fine: Dictionary = f.inquadrature[-1]
		uguale(fine["chi"], "giocatore", "%s: l'ultima inquadratura è del giocatore" % id)
		uguale(fine.get("arrivo", ""), "gioco", "%s: l'ultima inquadratura finisce nella camera di gioco" % id)


## i soggetti delle inquadrature sono quelli che la missione mette in scena, nell'ordine in cui nascono (Partita.cerca)
func prova_soggetti_dell_apertura() -> void:
	_soggetti(&"op3-m1", [&"f4f", &"f4f", &"b5n", &"a6m", &"f4f"], 27)
	_soggetti(&"op3-m2", [&"tbf", &"tbf", &"hiryu", &"a6m", &"tbf"], 23)
	_soggetti(&"op1-m1", [&"d3a", &"p40", &"p40", &"d3a", &"p40"], 14)
	_soggetti(&"op1-m2", [&"f4f", &"hayate", &"f4f", &"f4f", &"f4f"], 5)
	_soggetti(&"op1-m3", [&"sbd", &"sbd", &"sbd", &"sbd"], 7)
	_soggetti(&"op1-m4", [&"lexington", &"f4f", &"g4m", &"f4f", &"f4f"], 16)
	_soggetti(&"op1-s1", [&"sbd", &"sbd", &"patdoheny", &"sbd", &"sbd"], 2)
	_soggetti(&"op1-g1", [&"g3m", &"a6m", &"a6m", &"g3m", &"a6m"], 21)
	_soggetti(&"op1-s2", [&"enterprise", &"f4f", &"f4f", &"mccall", &"f4f"], 2)
	_soggetti(&"op3-m3", [&"sbd", &"kaga", &"sbd", &"a6m", &"sbd"], 25)
	var chi: PartitaFinta = _in_scena(Campagna.missione(&"op3-m3"))
	uguale(chi.cerca(&"gregario_16").tipo, &"tbd", "op3-m3: gli Zero dell'apertura inseguono i siluranti")


func _soggetti(id: StringName, attesi: Array[StringName], in_volo: int) -> void:
	var p: PartitaFinta = _in_scena(Campagna.missione(id))
	uguale(p.aerei.size(), in_volo, "%s: aerei in volo all'inizio" % id)
	var tipi: Array[StringName] = []
	for q: Dictionary in Campagna.apertura(id).inquadrature:
		var chi: Mezzo = p.cerca(q["chi"])
		tipi.append(chi.tipo if chi != null else &"nessuno")
	uguale(tipi, attesi, "%s: chi si vede in ogni inquadratura" % id)


## la missione come la mette in scena il motore: prima gli aerei, nell'ordine dei gruppi, poi le navi. Chi è in attesa non c'è ancora
func _in_scena(m: Dictionary) -> PartitaFinta:
	var p: PartitaFinta = PartitaFinta.new()
	for g: Dictionary in [m["giocatore"]] + (m["gruppi"] as Array):
		for i: int in (0 if g.get("in_attesa", false) else int(g.get("quanti", 1))):
			var a: Aereo = Aereo.new()
			a.id = p.aerei.size()
			a.tipo = StringName(g["tipo"])
			a.squadra = Mezzo.USA if g["parte"] == "usa" else Mezzo.GIAPPONE
			p.aerei.append(a)
	p.giocatore = p.aerei[0]
	for n: Dictionary in m.get("navi", []):
		var nave: Nave = Nave.new()
		nave.id = p.aerei.size() + p.navi.size()
		nave.tipo = StringName(n["tipo"])
		p.navi.append(nave)
	return p


## op1-m1: si comincia a pochi metri da terra, lenti, con il capo che decolla nel verso opposto e gli attaccanti di fronte
func prova_partenze_del_decollo() -> void:
	var m: Dictionary = Campagna.missione(&"op1-m1")
	var io: Vector3 = Campagna.partenza(m, &"giocatore")
	var avanti: Vector3 = Campagna.verso(Campagna.rotta(m, &"giocatore"))
	var primo: Vector3 = Campagna.partenza(m, &"giro")
	var terra: float = m["ambiente"]["suolo_m"]
	verifica(io.y - terra > 3.0 and io.y - terra < 15.0, "il giocatore si è appena staccato da terra")
	verifica(float(m["giocatore"]["velocita"]) < 55.0, "è ancora lento")
	verifica(avanti.dot(Campagna.verso(Campagna.rotta(m, &"capo"))) < -0.99, "il capo decolla nel verso opposto")
	verifica((primo - io).slide(Vector3.UP).normalized().dot(avanti) > 0.97, "gli attaccanti arrivano di fronte")
	verifica(avanti.dot(Campagna.verso(Campagna.rotta(m, &"giro"))) < -0.99, "e volano contro di lui")


## op1-m2: si comincia sopra la punta dell'atollo, con le navi in fuga davanti al muso e la strada di casa alle spalle
func prova_partenze_di_wake() -> void:
	var m: Dictionary = Campagna.missione(&"op1-m2")
	var io: Vector3 = Campagna.partenza(m, &"giocatore")
	var avanti: Vector3 = Campagna.verso(Campagna.rotta(m, &"giocatore"))
	var trasporto: Vector3 = Campagna.partenza(m, &"trasporto")
	var pista: Vector3 = Campagna.punto((m["punti"] as Dictionary)["pista"])
	vicino(io.y, 3660.0, 1.0, "la quota del raduno, dodicimila piedi")
	verifica((trasporto - io).slide(Vector3.UP).normalized().dot(avanti) > 0.95, "il trasporto è davanti al muso")
	verifica((pista - io).dot(avanti) < 0.0, "l'isola resta alle spalle")
	verifica((pista - trasporto).normalized().dot(Campagna.verso(Campagna.rotta(m, &"trasporto"))) < -0.9, "il trasporto scappa lontano dall'isola")
	for g: Dictionary in m["gruppi"]:
		uguale(g["parte"], "usa", "nessun aereo nemico")


## op1-m3: andando dritti si passa accanto all'isola senza trovarla; il sole vero di quel mattino sta dove la missione dice di uscire
func prova_partenze_di_roi() -> void:
	var m: Dictionary = Campagna.missione(&"op1-m3")
	var punti: Dictionary = m["punti"]
	var pista: Vector3 = Campagna.punto(punti["pista"])
	var io: Vector3 = Campagna.partenza(m, &"giocatore")
	var avanti: Vector3 = Campagna.verso(Campagna.rotta(m, &"giocatore"))
	var destra: Vector3 = avanti.cross(Vector3.UP)
	var isola: Vector3 = (pista - io).slide(Vector3.UP)
	vicino(io.y, 4270.0, 1.0, "la quota di partenza, quattordicimila piedi")
	var riga: Dictionary = (m["inneschi"] as Array).filter(func(n: Dictionary) -> bool: return n["id"] == "riga")[0]
	var tardi: float = riga["se"]["di"][0]["secondi"]     # il mitragliere la vede al più tardi qui
	var strada: float = float(m["giocatore"]["velocita"]) * tardi
	verifica(isola.dot(avanti) > strada, "quando il mitragliere la vede, chi è andato dritto non l'ha ancora superata (%.0f m su %.0f)" % [strada, isola.dot(avanti)])
	verifica(isola.dot(destra) > 2300.0 and isola.dot(destra) < 3000.0, "e resta a destra: chi va dritto la passa")
	var isolotto: Vector3 = (Campagna.punto(punti["isolotto"]) - io).slide(Vector3.UP)
	verifica(isolotto.normalized().dot(avanti) > 0.98, "davanti al muso c'è l'isolotto sbagliato")
	var a: Dictionary = m["ambiente"]
	var g: PackedStringArray = (a["data"] as String).split("-")
	var sole: Vector2 = SoleVero.posizione(g[0].to_int(), g[1].to_int(), g[2].to_int(), a["ora"], a["fuso"], a["lat"], a["lon"])
	verifica(sole.x > 0.5 and sole.x < 6.0, "il sole è appena sorto (%.1f gradi)" % sole.x)
	var uscita: Vector3 = (Campagna.punto(punti["sole"]) - pista).slide(Vector3.UP).normalized()
	verifica(uscita.dot(Campagna.verso(sole.y)) > 0.999, "«verso il sole» è davvero verso il sole (%.1f gradi)" % sole.y)
	verifica(avanti.dot(Campagna.verso(sole.y)) < -0.8, "all'inizio il sole sta alle spalle")
	for b: Dictionary in m["bersagli"]:
		verifica(Vector2(b["pos"][0], b["pos"][1]).length() < 1700.0, "%s sta su Roi o su Namur" % b["id"])


## op1-m4: i primi vengono da sotto il sole vero di quel pomeriggio, i secondi dal lato opposto; in mezzo c'è la nave
func prova_partenze_della_lexington() -> void:
	var m: Dictionary = Campagna.missione(&"op1-m4")
	var io: Vector3 = Campagna.partenza(m, &"giocatore")
	var avanti: Vector3 = Campagna.verso(Campagna.rotta(m, &"giocatore"))
	var nave: Vector3 = Campagna.partenza(m, &"lexington")
	var primi: Vector3 = Campagna.partenza(m, &"bettya")
	var secondi: Vector3 = Campagna.partenza(m, &"bettyb")
	verifica((primi - io).slide(Vector3.UP).normalized().dot(avanti) > 0.99, "la prima formazione è davanti al muso")
	verifica(io.y - primi.y > 400.0, "e il giocatore sta più in alto")
	verifica((nave - io).dot(avanti) < 0.0, "la nave resta alle spalle: è quella da difendere")
	verifica((nave - primi).normalized().dot(Campagna.verso(Campagna.rotta(m, &"bettya"))) > 0.95, "la prima formazione va verso la nave")
	verifica((primi - nave).slide(Vector3.UP).normalized().dot((secondi - nave).slide(Vector3.UP).normalized()) < -0.8, "la seconda arriva dal lato opposto")
	verifica(secondi.distance_to(primi) > 20000.0, "chi insegue i primi è lontano dai secondi")
	var a: Dictionary = m["ambiente"]
	var g: PackedStringArray = (a["data"] as String).split("-")
	var sole: Vector2 = SoleVero.posizione(g[0].to_int(), g[1].to_int(), g[2].to_int(), a["ora"], a["fuso"], a["lat"], a["lon"])
	verifica(sole.x > 15.0 and sole.x < 35.0, "il sole è basso ma non tramonta (%.1f gradi)" % sole.x)
	verifica(avanti.dot(Campagna.verso(sole.y)) > 0.97, "«proprio sotto il sole» è vero: il sole sta davanti al muso (%.1f gradi)" % sole.y)
	for b: Dictionary in m["gruppi"]:
		verifica(b["parte"] == "usa" or b["ruolo"] == "bombardiere", "nessun caccia giapponese: quel giorno non c'era scorta")


## op1-s1: ciò che la radio dice all'inizio è vero, e il forte arriva davvero a chi si sente dire «ci sparano»
func prova_partenze_verso_oahu() -> void:
	const HONOLULU: Vector3 = Vector3(18600, 0, 19300)
	var m: Dictionary = Campagna.missione(&"op1-s1")
	var punti: Dictionary = m["punti"]
	var io: Vector3 = Campagna.partenza(m, &"giocatore")
	var avanti: Vector3 = Campagna.verso(Campagna.rotta(m, &"giocatore"))
	var destra: Vector3 = avanti.cross(Vector3.UP)
	verifica((HONOLULU - io).slide(Vector3.UP).normalized().dot(avanti) > 0.99, "la musica è dritta di prua: Honolulu è lì")
	var nave: Vector3 = (Campagna.partenza(m, &"cisterna") - io).slide(Vector3.UP)
	verifica(nave.dot(destra) < -1500.0 and nave.dot(avanti) > 3000.0, "la petroliera è avanti a sinistra")
	verifica(nave.length() < 6000.0, "e abbastanza vicina da andarci")
	var colonna: Dictionary = Campagna.gruppo(m, &"colonna")
	verifica(float(colonna["pos"][1]) <= 60.0, "la colonna verde vola bassa sull'acqua")
	verifica(Campagna.verso(Campagna.rotta(m, &"colonna")).dot(avanti) < -0.9, "e viene incontro: sta tornando alle navi")
	for id: String in ["colonna", "zero"]:
		verifica(Campagna.gruppo(m, StringName(id)).get("in_attesa", false), "%s: all'inizio nessuno sa che è guerra" % id)
	var ford: Vector3 = Campagna.punto(punti["ford"])
	var ewa: Vector3 = Campagna.punto(punti["ewa"])
	var sparano: float = 0.0
	for i: Dictionary in m["inneschi"]:
		if i["id"] == "ci_sparano":
			sparano = i["se"]["di"][1]["sotto_m"]
	for c: Dictionary in m["contraerea"]:
		verifica(c.get("spara_a_tutti", false), "%s spara a chiunque" % c["id"])
	var forte: Dictionary = m["contraerea"][0]
	var qui: Vector3 = (ford + (ewa - ford).slide(Vector3.UP).normalized() * sparano).slide(Vector3.UP)
	verifica(qui.distance_to(Vector3(forte["pos"][0], 0, forte["pos"][1])) < float(forte["portata_m"]), "quando la radio dice «ci sparano» il forte arriva fin lì")


## op1-g1: i bimotori dell'Esercito vengono incontro più bassi, i P-40 salgono da un lato e gli altri tre scendono dall'alto,
## e l'inseguitore entra alle spalle del Tre: senza radio bisogna vederli dove il pensiero dice di guardare
func prova_partenze_della_scorta() -> void:
	var m: Dictionary = Campagna.missione(&"op1-g1")
	var io: Vector3 = Campagna.partenza(m, &"giocatore")
	var nell: Vector3 = Campagna.partenza(m, &"nell")
	var avanti: Vector3 = Campagna.verso(Campagna.rotta(m, &"nell"))
	verifica(io.y > nell.y and (nell - io).dot(avanti) > 300.0 and io.distance_to(nell) < 900.0, "si comincia dietro ai bombardieri, un po' sopra e vicini: così si vedono")
	verifica(Campagna.verso(Campagna.rotta(m, &"giocatore")).dot(Campagna.verso(Campagna.rotta(m, &"nell"))) > 0.99, "con la stessa rotta")
	for id: StringName in [&"capo", &"tre"] as Array[StringName]:
		verifica(Campagna.partenza(m, id).distance_to(io) < 120.0, "%s è abbastanza vicino da vederne i gesti" % id)
	var esercito: Vector3 = Campagna.partenza(m, &"esercito")
	verifica(esercito.y < nell.y - 500.0, "«più bassi»: i bimotori dell'Esercito stanno sotto")
	verifica(Campagna.verso(Campagna.rotta(m, &"esercito")).dot(Campagna.verso(Campagna.rotta(m, &"nell"))) < -0.9, "«ci vengono incontro»")
	verifica(Campagna.partenza(m, &"p40a").y < nell.y - 300.0, "«in salita»: i primi tre P-40 partono da sotto")
	verifica(Campagna.partenza(m, &"p40b").y > nell.y + 300.0, "«già in alto»: gli altri tre partono da sopra")
	for id: String in ["p40a", "quarto", "p40b"]:
		verifica(Campagna.gruppo(m, StringName(id)).get("in_attesa", false), "%s: all'inizio il cielo è vuoto" % id)
	var quarto: Dictionary = Campagna.gruppo(m, &"quarto")["compito"]
	verifica(quarto["capo"] == "tre" and float(quarto["scarto"][0]) < -200.0, "l'inseguitore sta in coda al Tre, a tiro")
	for g: Dictionary in m["gruppi"]:
		if g["parte"] == "giappone" and g["ruolo"] == "caccia":
			uguale(g.get("obbedisce", true), false, "%s: senza radio nessuno sente gli ordini" % g["id"])


## op1-s2: ciò che la radio indica sta davvero lì: la scia davanti al McCall, il ritorno davanti al Blue, i bimotori a dritta di prua
func prova_partenze_della_scia() -> void:
	var m: Dictionary = Campagna.missione(&"op1-s2")
	var prua: Vector3 = Campagna.verso(Campagna.rotta(m, &"enterprise"))
	var destra: Vector3 = prua.cross(Vector3.UP)
	var nave: Vector3 = Campagna.partenza(m, &"enterprise")
	var cresta: Vector3 = Campagna.punto((m["punti"] as Dictionary)["cresta"]) - nave
	verifica(cresta.dot(prua) > 1000.0 and cresta.dot(destra) > 1000.0, "«a dritta di prua»: l'onda scambiata per periscopio è lì")
	var a: Array = (m["ambiente"] as Dictionary)["vento"]
	var vento: Vector3 = Vector3(a[0], a[1], a[2]).normalized()
	verifica(vento.dot(prua) < -0.9, "la squadra va contro vento")
	verifica(vento.dot(Campagna.verso(Campagna.rotta(m, &"periscopio"))) < -0.9, "«dritta contro vento»: la scia vera non segue le onde")
	verifica(_davanti(m, &"mccall", &"periscopio", 80.0), "la prima scia è davanti al McCall")
	verifica(_davanti(m, &"blue", &"ritorno", 330.0), "la seconda è davanti al Blue quando la grida")
	for id: String in ["periscopio", "ritorno"]:
		var s: Dictionary = Campagna.gruppo(m, StringName(id))
		uguale(s["classe"], "sommergibile", "%s: si vede solo la scia" % id)
		uguale(int(s["resiste"]), 1, "%s: una scarica lo manda sotto" % id)
	var nell: Vector3 = (_dopo(m, &"enterprise", 180.0) - Campagna.partenza(m, &"nell")).slide(Vector3.UP) * -1.0
	var gradi: float = rad_to_deg(atan2(nell.dot(destra), nell.dot(prua)))
	verifica(gradi > 40.0 and gradi < 75.0, "i bimotori escono a dritta di prua, come nel rapporto (%.0f gradi)" % gradi)


func _dopo(m: Dictionary, id: StringName, secondi: float) -> Vector3:
	var g: Dictionary = Campagna.gruppo(m, id)
	return Campagna.partenza(m, id) + Campagna.verso(float(g["rotta"])) * float(g["nodi"]) * 0.514444 * secondi


## vero se dopo tanti secondi il secondo sta davanti al primo, entro trenta gradi dalla prua e a meno di due miglia
func _davanti(m: Dictionary, chi: StringName, cosa: StringName, secondi: float) -> bool:
	var d: Vector3 = _dopo(m, cosa, secondi) - _dopo(m, chi, secondi)
	return d.length() < 3700.0 and d.normalized().dot(Campagna.verso(Campagna.rotta(m, chi))) > cos(deg_to_rad(30.0))


## op3-m3: si comincia a quota di picchiata, con il sole alle spalle, e il bersaglio davanti
func prova_partenze_della_picchiata() -> void:
	var m: Dictionary = Campagna.missione(&"op3-m3")
	var io: Vector3 = Campagna.partenza(m, &"giocatore")
	var avanti: Vector3 = Campagna.verso(Campagna.rotta(m, &"giocatore"))
	var kaga: Vector3 = Campagna.partenza(m, &"kaga")
	verifica((kaga - io).slide(Vector3.UP).normalized().dot(avanti) > 0.97, "la Kaga è davanti al muso")
	verifica(io.y > 4500.0, "si parte da più di 4500 metri")
	verifica(avanti.dot(Campagna.verso(100.0)) < -0.9, "il sole della mattina, a est, resta alle spalle")
	verifica((Campagna.partenza(m, &"akagi") - io).dot(avanti.cross(Vector3.UP)) > 2000.0, "l'altra portaerei è a destra")
	verifica(Campagna.partenza(m, &"zero_bassi").y < 400.0, "la caccia giapponese è in basso")
