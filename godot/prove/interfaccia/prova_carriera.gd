extends Prova
## Le regole della carriera: parità col gioco web, campi che il web non conosce, due dispositivi, punti, gradi, medaglie.

const Comune: GDScript = preload("res://prove/interfaccia/comune_conto.gd")
const CASI: String = "res://prove/interfaccia/casi_carriera.json"


static func _impronta(v: Variant) -> String:
	return Carriera.testo_json(v).sha256_text().left(16)


## solo le voci che il gioco web conosce, senza ripulirle
static func _solo_web(c: Variant) -> Variant:
	if c == null:
		return null
	var note_al_web: Dictionary = Carriera.carriera_vuota()
	var r: Dictionary = (c as Dictionary).duplicate()
	for k: Variant in r.keys():
		if not note_al_web.has(k):
			r.erase(k)
	return r


## I casi sono generati da strumenti/interfaccia/servizi/genera_casi.mjs passando alla VERA carriera.js
func prova_parita_col_gioco_web() -> void:
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CASI))
	Carriera.oggi_fisso = dati["oggi"]
	var diversi: Array[String] = []
	for i: int in (dati["casi"] as Array).size():
		var caso: Dictionary = dati["casi"][i]
		var a: Variant = JSON.parse_string(caso["a"])
		var b: Variant = JSON.parse_string(caso["b"])
		var miei: Dictionary = {"pa": Carriera.pulisci(a), "pb": Carriera.pulisci(b), "ab": Carriera.unisci(a, b), "ba": Carriera.unisci(b, a)}
		for k: String in miei:
			if _impronta(miei[k]) != caso[k]:
				diversi.append("caso %d, %s" % [i, k])
		# il documento di qui, su carriere del web, non cambia niente di ciò che il web conosce
		if _impronta(_solo_web(DocumentoCarriera.unisci(a, b))) != caso["ab"]:
			diversi.append("caso %d, documento" % i)
	verifica((dati["casi"] as Array).size() >= 40, "i casi ci sono")
	verifica(diversi.is_empty(), "diversi dal gioco web: %s" % ", ".join(diversi.slice(0, 8)))
	# guasto voluto: un punto in più si deve vedere
	var primo: Dictionary = dati["casi"].filter(func(x: Dictionary) -> bool: return Carriera.pulisci(JSON.parse_string(x["a"])) != null)[0]
	var toccato: Dictionary = Carriera.pulisci(JSON.parse_string(primo["a"]))
	toccato["punti"] += 1
	verifica(_impronta(toccato) != primo["pa"], "il confronto si accorge di un punto in più")
	Carriera.oggi_fisso = ""


func prova_il_web_non_cancella_la_campagna_nuova() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	RegoleCarriera.fine_missione(c, Comune.volo("op3-m1"))
	c["domani"] = {"n": 5, "lista": [1, 2.5]}
	c["godot"]["segreto"] = "x"
	c["godot"]["missioni"]["op3-m1"]["extra"] = 7
	var qui: Dictionary = DocumentoCarriera.pulisci(JSON.parse_string(Carriera.testo_json(c)))
	uguale(qui["domani"], {"n": 5, "lista": [1, 2.5]}, "campo sconosciuto, numeri interi ancora interi")
	uguale(qui["godot"]["segreto"], "x", "campo sconosciuto nel blocco")
	uguale(qui["godot"]["missioni"]["op3-m1"]["extra"], 7, "campo sconosciuto in una missione")
	# il gioco web legge l'account, gioca e lo riscrive: toglie ciò che non conosce
	var web: Dictionary = Carriera.pulisci(qui)
	verifica(not web.has("godot") and not web.has("domani"), "è davvero quello che fa il web")
	web["punti"] += 500
	web["missioni"]["scramble"] = {"stelle": [1, 0, 0], "volte": 1, "riuscite": 1, "tempo": 100, "sfide": [0, 0]}
	var rimessa: Dictionary = DocumentoCarriera.unisci(qui, web)
	uguale(rimessa["godot"]["missioni"]["op3-m1"]["stelle"], [1, 1, 0], "le stelle nuove tornano")
	uguale(rimessa["godot"]["segreto"], "x", "torna anche il campo sconosciuto")
	uguale(rimessa["domani"]["n"], 5, "e quello in cima")
	uguale(rimessa["punti"], web["punti"], "i punti fatti sul web restano")
	verifica(rimessa["missioni"].has("scramble"), "le missioni del web restano")
	verifica(DocumentoCarriera.uguali(DocumentoCarriera.unisci(rimessa, web), rimessa), "ripetere l'unione non cambia niente")


func prova_due_dispositivi() -> void:
	var a: Dictionary = DocumentoCarriera.vuoto()
	var b: Dictionary = DocumentoCarriera.vuoto()
	RegoleCarriera.fine_missione(a, Comune.volo("op3-m1", {"secondi": 250, "aereo": "f4f"}))
	RegoleCarriera.fine_missione(a, Comune.volo("op3-m2"))
	RegoleCarriera.fine_missione(b, Comune.volo("op3-m1", {"secondi": 200, "stelle": [1, 0, 1], "aereo": "sbd"}))
	RegoleCarriera.fine_missione(b, Comune.volo("op3-m3"))
	RegoleCarriera.fine_missione(b, Comune.volo("op3-m4"))
	verifica(not a["medaglie"].has("unita") and not b["medaglie"].has("unita"), "da soli l'operazione non è finita")
	verifica(RegoleOfficina.compra(a, "p:f4f:mun:1") and RegoleOfficina.compra(b, "emblema:asso"), "si compra su tutti e due")
	var u: Dictionary = DocumentoCarriera.unisci(a, b)
	var m: Dictionary = RegoleCarriera.missioni(u)
	uguale(m.size(), 4, "tutte le missioni")
	uguale(m["op3-m1"]["stelle"], [1, 1, 1], "stelle di tutti e due")
	uguale(m["op3-m1"]["tempo"], 200, "il tempo migliore")
	verifica(RegoleOfficina.comprato(u, "p:f4f:mun:1") and RegoleOfficina.comprato(u, "emblema:asso"), "gli acquisti di tutti e due")
	verifica(u["medaglie"].has("unita"), "insieme finiscono l'operazione senza perdite")
	var rovescio: Dictionary = DocumentoCarriera.unisci(b, a)
	uguale(RegoleCarriera.missioni(rovescio)["op3-m1"], m["op3-m1"], "stesso risultato nell'altro ordine")
	verifica(DocumentoCarriera.uguali(DocumentoCarriera.unisci(u, b), u), "idempotente")


func prova_punti_stelle_e_record() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	var r: Dictionary = RegoleCarriera.fine_missione(c, Comune.volo("op3-m1", {"abbattuti": 4, "bombardieri": 1, "terra": 2, "obiettivi_dinamici": 1}))
	# 4*100 + 1*50 + 2*40 + 300 + 2 stelle * 150 + 100
	uguale(r["punti"], 1230, "punti")
	uguale(c["punti"], 1230, "punti nella carriera")
	uguale(r["stelle_nuove"], [1, 1, 0], "stelle nuove")
	verifica(r["record"] and r["contato"], "primo tempo = record")
	verifica(r["medaglie"].has("campagna"), "prima missione, prima medaglia")
	uguale(r["aerei"], [] as Array[String], "nessun aereo regalato e niente di nuovo in vendita")
	uguale(RegoleCarriera.fine_missione(DocumentoCarriera.vuoto(), Comune.volo("op1-m1"))["aerei"], ["p40"] as Array[String], "questa missione mette in vendita il P-40")
	r = RegoleCarriera.fine_missione(c, Comune.volo("op3-m1", {"abbattuti": 1, "secondi": 400, "stelle": [1, 1, 1], "difficile": true}))
	# (100 + 300 + 1 stella nuova * 150) * 1,5
	uguale(r["punti"], 825, "punti a difficile, solo la stella nuova")
	uguale(r["record"], false, "più lento: niente record")
	uguale(c["godot"]["missioni"]["op3-m1"]["tempo"], 300, "resta il tempo migliore")
	uguale(r["aerei"], [] as Array[String], "l'aereo c'era già")
	r = RegoleCarriera.fine_missione(c, Comune.volo("op3-m2", {"vinta": false, "stelle": [1, 1, 1], "abbattuti": 0}))
	uguale(r["punti"], 0, "missione persa senza abbattimenti")
	uguale(c["godot"]["missioni"]["op3-m2"]["stelle"], [0, 0, 0], "le stelle valgono solo vincendo")
	uguale(c["godot"]["missioni"]["op3-m2"]["volte"], 1, "il tentativo si conta")
	var voli: int = c["voli"]
	r = RegoleCarriera.fine_missione(c, {"missione": "op3-m2", "finito": false, "secondi": 12, "abbattuti": 3})
	verifica(not r["contato"] and c["voli"] == voli, "lasciato dopo pochi secondi: non conta")
	r = RegoleCarriera.fine_missione(c, {"finito": false, "secondi": 25, "abbattuti": 1})
	verifica(r["contato"] and c["voli"] == voli + 1, "lasciato dopo 25 secondi: conta")


func prova_medaglie_del_volo() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	var r: Dictionary = RegoleCarriera.fine_missione(c, Comune.volo("op2-m1", {"abbattuti": 7, "portaerei": 1, "vinta": false, "volte_abbattuto": 1, "finito": false, "secondi": 60}))
	verifica(not r["medaglie"].has("dfc") and not r["medaglie"].has("croce") and not r["medaglie"].has("cuore"), "7 abbattuti, persa, lasciata: niente")
	r = RegoleCarriera.fine_missione(c, Comune.volo("op2-m1", {"abbattuti": 8, "portaerei": 1, "volte_abbattuto": 1}))
	for id: String in ["dfc", "croce", "cuore"]:
		verifica(r["medaglie"].has(id), "medaglia " + id)
	verifica(RegoleCarriera.NOMI_MEDAGLIA.size() == DatiGiocoWeb.MEDAGLIE.size(), "ogni medaglia ha il suo nome")


func prova_grado_col_passo_di_campagna() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	var r: Dictionary = RegoleCarriera.fine_missione(c, {"abbattuti": 130})
	uguale(r["grado"], 1, "con le sole vittorie si arriva a tenente di vascello junior")
	uguale(r["promozione"], 1, "la promozione si dice")
	for i: int in range(1, 4):
		RegoleCarriera.fine_missione(c, Comune.volo("op2-m%d" % i))
	uguale(RegoleCarriera.grado(c), 1, "operazione 2 non ancora finita")
	r = RegoleCarriera.fine_missione(c, Comune.volo("op2-m4"))
	uguale(r["promozione"], 2, "finita l'operazione 2: LIEUTENANT")
	for op: int in [5, 8, 10]:
		for i: int in range(1, 5):
			r = RegoleCarriera.fine_missione(c, Comune.volo("op%d-m%d" % [op, i]))
	uguale(r["grado"], 5, "epilogo: CAPTAIN")
	# chi aveva un grado nel gioco web lo tiene
	var web: Dictionary = DocumentoCarriera.vuoto()
	web["vittorie"] = 61
	uguale(RegoleCarriera.grado(web), 4, "grado del web conservato")
	RegoleCarriera.fine_missione(web, {"abbattuti": 1})
	uguale(RegoleCarriera.grado(web), 4, "e resta anche dopo aver volato qui")
	var ospite: Dictionary = DocumentoCarriera.vuoto()
	RegoleCarriera.fine_missione(ospite, {"abbattuti": 3})
	uguale(RegoleCarriera.grado(DocumentoCarriera.unisci(ospite, web)), 4, "unendo un ospite non si perde")


func prova_nel_limite_del_sito() -> void:
	var c: Dictionary = DocumentoCarriera.vuoto()
	var piene: Dictionary = {}
	for m: Array in DatiGiocoWeb.MISSIONI:
		piene[m[0]] = {"stelle": [1, 1, 1], "volte": 999999, "riuscite": 999999, "tempo": 999999999, "sfide": [1, 1]}
	c["missioni"] = piene
	c["altro"]["missioni"] = piene.duplicate(true)
	c["pilota"] = {"nome": "W".repeat(20), "nominativo": "W".repeat(12)}
	for i: int in 60:
		c["diario"].append({"d": "2026-12-22", "k": "m", "m": "lastfortress", "e": 1, "a": 999, "t": 999, "v": 99, "p": 99, "g": 99, "s": 3, "T": 86400, "i": 999999 + i})
	for i: int in 24:
		c["squadra"].append({"id": 100000 + i, "n": "W".repeat(14), "a": 999, "v": 9999, "s": 1, "r": 9})
	for i: int in 10:
		c["sopravvivenza"]["top"].append({"p": 999999999 - i, "o": 999, "d": "2026-12-22", "n": "W".repeat(20), "a": "abcdefghijklmnop", "g": "2026-12-22", "m": "tempesta"})
	for id: String in DatiGiocoWeb.TROFEI:
		c["trofei"][id] = "2026-12-22"
	for op: int in range(1, 11):
		for tipo: String in ["m1", "m2", "m3", "m4", "s1", "s2", "g1", "g2"]:
			RegoleCarriera.fine_missione(c, Comune.volo("op%d-%s" % [op, tipo], {"secondi": 99999, "stelle": [1, 1, 1]}))
	var peso: int = Carriera.testo_json(DocumentoCarriera.pulisci(c)).to_utf8_buffer().size()
	uguale(RegoleCarriera.missioni(c).size(), RegoleCarriera.MISSIONI_TOTALI, "80 missioni")
	verifica(c["medaglie"].has("onore") and c["medaglie"].has("argento"), "medaglie della campagna intera")
	nota("carriera al massimo: %d byte (il sito ne accetta 65536)" % peso)
	verifica(peso < 60000, "sta nel limite del sito con margine")


func prova_archivio() -> void:
	var cartella: String = Comune.cartella("archivio")
	Archivio.apri(ServizioLocale.new(cartella))
	var partita: RefCounted = RefCounted.new()
	var e: Dictionary = Comune.volo("op3-m1", {"partita": partita})
	var r: Dictionary = Archivio.fine_missione(e)
	verifica(r["contato"], "contata")
	verifica(not Archivio.fine_missione(e)["contato"], "la stessa partita non si conta due volte")
	uguale(Archivio.missione("op3-m1"), {"stelle": [1, 1, 0], "volte": 1, "riuscite": 1, "tempo": 300}, "la missione")
	uguale(Archivio.missione("op9-m4")["volte"], 0, "mai volata")
	Archivio.cambia_pilota("  Mario   <Rossi> ", "falco")
	Archivio.scegli_aereo("f4u")
	Archivio.apri(ServizioLocale.new(cartella))
	var p: Dictionary = Archivio.pilota()
	uguale([p["nome"], p["nominativo"], p["aereo"], p["punti"], p["vittorie"], p["grado_nome"]], ["Mario Rossi", "FALCO", "f4u", r["punti"], 2, "ENSIGN"], "il pilota dopo aver riaperto")
	uguale(p["aerei"], ["f4f", "a6m"] as Array[String], "nell'hangar i due di partenza")
	uguale(Archivio.conto().leggi_carriera()["aereo"], "p51", "l'aereo del gioco web non si tocca")
	Archivio.chiudi()
	Comune.svuota(cartella)
