class_name RegoleCarriera
extends RefCounted
## Punti, stelle, medaglie, gradi e aerei della campagna nuova (80 missioni, chiavi opN-mN). I numeri sono quelli del gioco
## di oggi (`src/carriera.js`, `src/onori.js`) con i cambi del progetto di campagna: 100 punti per obiettivo dinamico, tre
## medaglie con condizioni nuove, il passo di campagna nei gradi. Le sfide del gioco web non ci sono più (stelle al loro posto).

const PUNTI: Dictionary = {"abbattuto": 100, "bombardiere": 50, "terra": 40, "missione": 300, "stella": 150, "obiettivo": 100, "difficile": 1.5}
const VOLO_MINIMO_S: float = 20.0
const OPERAZIONI: int = 10
const PRINCIPALI: int = 4             ## missioni principali di un'operazione (opN-m1 … opN-m4)
const MISSIONI_TOTALI: int = 80
const SOGLIE: Array[int] = [0, 5, 15, 30, 60, 120]
const NOMI_GRADO: Array[String] = ["ENSIGN", "LIEUTENANT (J.G.)", "LIEUTENANT", "LIEUTENANT COMMANDER", "COMMANDER", "CAPTAIN"]
## grado → operazione da finire per arrivarci volando qui (le vittorie da sole non bastano)
const PASSI: Dictionary[int, int] = {2: 2, 3: 5, 4: 8, 5: 10}
const NOMI_MEDAGLIA: Dictionary[String, String] = {
	"onore": "MEDAL OF HONOR", "croce": "NAVY CROSS", "argento": "SILVER STAR", "dfc": "DISTINGUISHED FLYING CROSS",
	"merito": "LEGION OF MERIT", "unita": "PRESIDENTIAL UNIT CITATION", "bronzo": "BRONZE STAR", "cuore": "PURPLE HEART",
	"comm": "NAVY COMMENDATION MEDAL", "air2": "AIR MEDAL · 2ND AWARD", "air": "AIR MEDAL", "campagna": "ASIATIC-PACIFIC CAMPAIGN MEDAL",
}


static func grado_di(vittorie: int) -> int:
	var i: int = 0
	while i + 1 < SOGLIE.size() and vittorie >= SOGLIE[i + 1]:
		i += 1
	return i


## il grado non scende mai: quello già avuto, quello delle vittorie fatte nel gioco web, quello delle vittorie di qui
## (fin dove arriva la campagna)
static func grado(c: Dictionary) -> int:
	var blocco: Dictionary = c.get(DocumentoCarriera.CHIAVE, {})
	var tetto: int = 1
	for g: int in PASSI:
		if operazione_finita(c, PASSI[g]):
			tetto = maxi(tetto, g)
	var vittorie: int = c["vittorie"]
	return maxi(maxi(blocco.get("grado", 0), mini(grado_di(vittorie), tetto)), grado_di(vittorie - int(blocco.get("vittorie", 0))))


static func missioni(c: Dictionary) -> Dictionary:
	return c.get(DocumentoCarriera.CHIAVE, {}).get("missioni", {})


static func operazione_finita(c: Dictionary, n: int, senza_perdite: bool = false) -> bool:
	var fatte: Dictionary = missioni(c)
	for i: int in range(1, PRINCIPALI + 1):
		var m: Dictionary = fatte.get("op%d-m%d" % [n, i], {})
		if m.is_empty() or m["stelle"][0] == 0 or (senza_perdite and m["pulita"] == 0):
			return false
	return true


## le medaglie nuove: le segna con la data e ne torna gli id. `volo` è vuoto quando si guarda la sola carriera
static func assegna(c: Dictionary, volo: Dictionary) -> Array[String]:
	var nuove: Array[String] = []
	for id: String in DatiGiocoWeb.MEDAGLIE:
		if not c["medaglie"].has(id) and _merita(id, c, volo):
			c["medaglie"][id] = Carriera.oggi()
			nuove.append(id)
	return nuove


static func _merita(id: String, c: Dictionary, volo: Dictionary) -> bool:
	var fatte: int = 0
	var piene: int = 0
	for m: Dictionary in missioni(c).values():
		fatte += m["stelle"][0]
		piene += 1 if m["stelle"][0] + m["stelle"][1] + m["stelle"][2] == 3 else 0
	match id:
		"onore":
			return fatte >= MISSIONI_TOTALI
		"croce":
			return volo.get("missione", "") != "" and volo.get("vinta", false) and volo.get("portaerei", 0) >= 1
		"argento":
			return piene >= 10
		"dfc":
			return volo.get("abbattuti", 0) >= 8
		"merito":
			return c["vittorie"] >= 50
		"unita":
			return range(1, OPERAZIONI + 1).any(func(n: int) -> bool: return operazione_finita(c, n, true))
		"bronzo":
			return c["navi"] >= 10
		"cuore":
			return volo.get("volte_abbattuto", 0) >= 1 and (volo.get("vinta", false) or volo.get("finito", false))
		"comm":
			return c["appontaggi"] >= 5
		"air2":
			return c["voli"] >= 50
		"air":
			return c["voli"] >= 10
		"campagna":
			return fatte >= 1
	return false


## un volo finito (o lasciato dopo VOLO_MINIMO_S): aggiorna `c` e torna il rapporto per il debriefing.
## `esito` (tutto facoltativo): missione "op3-m1" ("" = volo libero), vinta, finito (predefinito vero), stelle [_, b, c],
## secondi, abbattuti, bombardieri, terra, navi, portaerei, appontaggi, atterraggi, volte_abbattuto, schianti,
## obiettivi_dinamici, gregari_persi, difficile, aereo, compagni (resoconto()["compagni"]) e dati_missione (il file della missione).
static func fine_missione(c: Dictionary, esito: Dictionary) -> Dictionary:
	var volo: Dictionary = {"missione": str(esito.get("missione", "")), "finito": bool(esito.get("finito", true)), "vinta": bool(esito.get("vinta", false))}
	for k: String in ["abbattuti", "bombardieri", "terra", "navi", "portaerei", "appontaggi", "atterraggi", "volte_abbattuto", "schianti", "obiettivi_dinamici", "gregari_persi"]:
		volo[k] = Carriera.intero(esito.get(k, 0), 999)
	var secondi: float = maxf(0.0, float(esito.get("secondi", 0.0)))
	var rapporto: Dictionary = {"contato": false, "punti": 0, "righe": [], "stelle": [0, 0, 0], "stelle_nuove": [0, 0, 0],
		"record": false, "medaglie": [] as Array[String], "promozione": -1, "grado": grado(c), "aerei": [] as Array[String],
		"compagni": [] as Array[Dictionary], "asso": ""}
	if not volo["finito"] and secondi < VOLO_MINIMO_S:
		return rapporto
	rapporto["contato"] = true
	var in_vendita_prima: Array[String] = RegoleOfficina.in_vendita(c)
	var righe: Array = rapporto["righe"]
	var blocco: Dictionary = c.get_or_add(DocumentoCarriera.CHIAVE, {})
	blocco["f"] = maxi(blocco.get("f", 0), DocumentoCarriera.FORMATO_GODOT)
	_riga(righe, volo["abbattuti"], "{} enemy shot down", "{} enemies shot down", PUNTI["abbattuto"])
	_riga(righe, volo["bombardieri"], "{} of them bomber", "{} of them bombers", PUNTI["bombardiere"])
	_riga(righe, volo["terra"], "{} ground target", "{} ground targets", PUNTI["terra"])
	var chiave: String = volo["missione"]
	if chiave != "":
		var fatte: Dictionary = blocco.get_or_add("missioni", {})
		var m: Dictionary = fatte.get_or_add(chiave, {"stelle": [0, 0, 0], "volte": 0, "riuscite": 0, "tempo": 0, "pulita": 0})
		m["volte"] += 1
		if volo["vinta"]:
			var tempo: int = roundi(secondi)
			m["riuscite"] += 1
			rapporto["record"] = tempo > 0 and (m["tempo"] == 0 or tempo < m["tempo"])
			if rapporto["record"]:
				m["tempo"] = tempo
			if volo["gregari_persi"] == 0:
				m["pulita"] = 1
			_riga(righe, 1, "Mission complete", "Mission complete", PUNTI["missione"])
			var stelle: Array = esito.get("stelle", [])
			for i: int in 3:
				var presa: int = 1 if i == 0 or Carriera.vero(Carriera.elemento(stelle, i)) else 0
				rapporto["stelle"][i] = presa
				rapporto["stelle_nuove"][i] = 1 if presa == 1 and m["stelle"][i] == 0 else 0
				m["stelle"][i] = maxi(m["stelle"][i], presa)
			var nuove: int = rapporto["stelle_nuove"].count(1)
			_riga(righe, nuove, "{} new star", "{} new stars", PUNTI["stella"])
	_riga(righe, volo["obiettivi_dinamici"], "{} extra objective", "{} extra objectives", PUNTI["obiettivo"])
	var totale: int = 0
	for r: Array in righe:
		totale += r[2]
	if esito.get("difficile", false) and totale > 0:
		var extra: int = roundi(totale * (PUNTI["difficile"] - 1.0))
		righe.append(["Hard level ×1.5", [], extra])
		totale += extra
	rapporto["punti"] = totale
	c["punti"] += totale
	c["voli"] += 1
	c["vittorie"] += volo["abbattuti"]
	blocco["vittorie"] = blocco.get("vittorie", 0) + volo["abbattuti"]
	c["migliore"] = maxi(c["migliore"], volo["abbattuti"])
	c["secondi"] += roundi(secondi)
	c["abbattuto"] += volo["volte_abbattuto"]
	for k: String in ["bombardieri", "terra", "navi", "portaerei", "appontaggi", "atterraggi", "schianti"]:
		c[k] += volo[k]
	# gli aerei non si regalano più: con questa missione qualcuno può essere andato in vendita nell'officina (R17)
	for id: String in RegoleOfficina.in_vendita(c):
		if not in_vendita_prima.has(id):
			rapporto["aerei"].append(id)
	# l'asso abbattuto di mano propria lascia il suo emblema, anche se la missione poi va male
	var emblema_asso: String = str(esito.get("asso", ""))
	if RegoleOfficina.premia(c, emblema_asso):
		rapporto["asso"] = AssiNemici.nome_di(emblema_asso)
	if volo["vinta"] and chiave != "":
		rapporto["compagni"] = Compagni.chiudi_volo(c, esito.get("dati_missione", {}), esito.get("compagni", []))
	rapporto["medaglie"] = assegna(c, volo)
	var dopo: int = grado(c)
	if dopo > rapporto["grado"]:
		rapporto["promozione"] = dopo
	rapporto["grado"] = dopo
	blocco["grado"] = dopo
	return rapporto


## una battaglia infinita ({punti, episodi}) nei suoi primati: stanno nel blocco di questo gioco, il web non li conosce. Vero se è il record
static func infinita(c: Dictionary, esito: Dictionary) -> bool:
	var s: Dictionary = (c.get_or_add(DocumentoCarriera.CHIAVE, {}) as Dictionary).get_or_add("infinita", {"partite": 0, "record": 0, "episodi": 0})
	var punti: int = Carriera.intero(esito.get("punti", 0))
	var primato: bool = punti > s["record"]
	s["partite"] += 1
	s["record"] = maxi(s["record"], punti)
	s["episodi"] = maxi(s["episodi"], Carriera.intero(esito.get("episodi", 0), 999))
	return primato


## una partita di sopravvivenza nella sua classifica (gli stessi campi del gioco web). Se è la sfida del giorno
## (`giorno`, `sfida`) conta anche fra quelle di oggi. Restituisce {record, oggi, meglio_oggi}: primato di sempre, primato di oggi, punti da battere oggi
static func sopravvivenza(c: Dictionary, esito: Dictionary) -> Dictionary:
	var s: Dictionary = c["sopravvivenza"]
	var punti: int = Carriera.intero(esito.get("punti", 0))
	var onda: int = Carriera.intero(esito.get("onda", 0), 999)
	var primato: bool = punti > s["record"]
	s["partite"] += 1
	s["record"] = maxi(s["record"], punti)
	s["onda"] = maxi(s["onda"], onda)
	if punti > 0:
		var top: Array = s["top"]
		top.append({"p": punti, "o": onda, "d": Carriera.oggi(), "n": c["pilota"]["nome"], "a": str(esito.get("aereo", "")), "g": esito.get("giorno", ""), "m": esito.get("sfida", "")})
		Carriera._ordina(top, func(a: Dictionary, b: Dictionary) -> bool: return a["p"] > b["p"])
		s["top"] = top.slice(0, Carriera.TOP_MAX)
	var meglio_oggi: bool = false
	if esito.get("giorno", "") != "":
		var g: Dictionary = s["giorno"]
		if g["d"] != esito["giorno"]:
			g = {"d": esito["giorno"], "p": 0, "o": 0, "partite": 0}
			s["giorno"] = g
		g["partite"] += 1
		meglio_oggi = punti > g["p"]
		if meglio_oggi:
			g["p"] = punti
			g["o"] = onda
	return {"record": primato, "oggi": meglio_oggi, "meglio_oggi": s["giorno"]["p"] if esito.get("giorno", "") != "" else 0}


# [frase da tradurre, pezzi, punti]
static func _riga(righe: Array, n: int, una: String, molte: String, punti: int) -> void:
	if n > 0:
		var frase: String = una if n == 1 else molte
		righe.append([frase, [n] if frase.contains("{}") else [], n * punti])
