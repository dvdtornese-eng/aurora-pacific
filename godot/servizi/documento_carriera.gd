class_name DocumentoCarriera
extends RefCounted
## Il documento che sta su disco e nell'account: la carriera del gioco web (classe Carriera) più ciò che il web non
## conosce, cioè il blocco «godot» (campagna nuova) e ogni altro campo sconosciuto. Il web, quando riscrive l'account, li
## toglie: la copia locale li conserva e l'unione li rimette. Ciò che è del web resta identico a come lo scrive il web.

const CHIAVE: String = "godot"
const FORMATO_GODOT: int = 1
const INFINITA: Array[String] = ["partite", "record", "episodi"]     ## i primati della battaglia infinita


static func vuoto() -> Dictionary:
	return Carriera.carriera_vuota()


## una carriera qualsiasi → una pulita, o null se non lo è affatto
static func pulisci(d: Variant) -> Variant:
	var base: Variant = Carriera.pulisci(d)
	if base == null:
		return null
	var c: Dictionary = base
	var letto: Dictionary = d
	var ignoti: Array = letto.keys().filter(func(k: Variant) -> bool: return not c.has(k) and str(k) != CHIAVE)
	ignoti.sort()
	for k: Variant in ignoti:
		c[k] = _interi(letto[k])
	var blocco: Dictionary = _pulisci_blocco(letto.get(CHIAVE))
	if not blocco.is_empty():
		c[CHIAVE] = blocco
	return c


## due carriere della stessa persona → una sola, senza perdere niente di ciò che c'è in una delle due
static func unisci(a: Variant, b: Variant) -> Variant:
	var pa: Variant = pulisci(a)
	var pb: Variant = pulisci(b)
	if pa == null or pb == null:
		return pa if pa != null else pb
	var c: Dictionary = Carriera.unisci(a, b)
	var noti: Dictionary = c.duplicate()
	for x: Dictionary in [pa as Dictionary, pb as Dictionary]:
		for k: Variant in x:
			if not noti.has(k) and str(k) != CHIAVE:
				c[k] = _scegli(c[k], x[k]) if c.has(k) else x[k]
	var ba: Dictionary = (pa as Dictionary).get(CHIAVE, {})
	var bb: Dictionary = (pb as Dictionary).get(CHIAVE, {})
	if not ba.is_empty() or not bb.is_empty():
		c[CHIAVE] = _unisci_blocchi(ba, bb)
		# il grado più alto dei due: chi l'aveva nel gioco web (o qui) non lo perde
		c[CHIAVE]["grado"] = maxi(RegoleCarriera.grado(pa), RegoleCarriera.grado(pb))
		# le due campagne insieme possono valere una medaglia che nessuna delle due aveva
		RegoleCarriera.assegna(c, {})
		c[CHIAVE]["grado"] = RegoleCarriera.grado(c)
	# niente seconda pulizia: quella del web non è del tutto ripetibile (uno spazio in coda a un nome tagliato)
	return c


static func uguali(a: Variant, b: Variant) -> bool:
	return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)


## scritta da una versione più nuova, che qui non si capisce per intero: si legge, ma non si riscrive nell'account
static func versione_futura(d: Variant) -> bool:
	if typeof(d) != TYPE_DICTIONARY:
		return false
	return Carriera.intero(Carriera.voce(d, "v")) > Carriera.VERSIONE \
		or Carriera.intero(Carriera.voce(Carriera.voce(d, CHIAVE), "f")) > FORMATO_GODOT


static func _pulisci_blocco(d: Variant) -> Dictionary:
	if typeof(d) != TYPE_DICTIONARY:
		return {}
	var r: Dictionary = _interi(d)
	for k: String in ["f", "grado", "vittorie", "agg"]:
		if r.has(k):
			r[k] = Carriera.intero(r[k], 1e14)
	if r.has("aereo"):
		r["aereo"] = Carriera.pulisci_testo(r["aereo"], 16)
	if r.has("aerei"):
		var aerei: Dictionary = {}
		if typeof(r["aerei"]) == TYPE_DICTIONARY:
			for id: Variant in r["aerei"]:
				if typeof(r["aerei"][id]) == TYPE_STRING:
					aerei[id] = r["aerei"][id]
		r["aerei"] = aerei
	if r.has("missioni"):
		var missioni: Dictionary = {}
		if typeof(r["missioni"]) == TYPE_DICTIONARY:
			for id: Variant in r["missioni"]:
				if typeof(r["missioni"][id]) == TYPE_DICTIONARY:
					missioni[id] = _pulisci_missione(r["missioni"][id])
		r["missioni"] = missioni
	if r.has(Compagni.GIAPPONE):
		r[Compagni.GIAPPONE] = Compagni.pulisci(r[Compagni.GIAPPONE])
	if r.has(RegoleOfficina.CHIAVE):
		r[RegoleOfficina.CHIAVE] = RegoleOfficina.pulisci(r[RegoleOfficina.CHIAVE])
	if r.has("infinita"):
		var v: Dictionary = r["infinita"] if typeof(r["infinita"]) == TYPE_DICTIONARY else {}
		r["infinita"] = {}
		for k: String in INFINITA:
			r["infinita"][k] = Carriera.intero(v.get(k))
	return r


static func _pulisci_missione(m: Dictionary) -> Dictionary:
	var r: Dictionary = m.duplicate(true)
	var stelle: Array = []
	for i: int in 3:
		stelle.append(1 if Carriera.vero(Carriera.elemento(r.get("stelle"), i)) else 0)
	r["stelle"] = stelle
	for k: String in ["volte", "riuscite", "tempo", "pulita"]:
		r[k] = Carriera.intero(r.get(k))
	return r


static func _unisci_blocchi(a: Dictionary, b: Dictionary) -> Dictionary:
	var r: Dictionary = _scegli(a, b)
	for k: String in ["f", "grado", "vittorie", "agg"]:
		if a.has(k) or b.has(k):
			r[k] = maxi(a.get(k, 0), b.get(k, 0))
	# la scelta dell'aereo è di chi l'ha cambiata per ultimo
	if a.get("agg", 0) != b.get("agg", 0):
		var ultimo: Dictionary = a if a.get("agg", 0) > b.get("agg", 0) else b
		if ultimo.has("aereo"):
			r["aereo"] = ultimo["aereo"]
	if a.has(Compagni.GIAPPONE) and b.has(Compagni.GIAPPONE):
		r[Compagni.GIAPPONE] = Compagni.unisci(a[Compagni.GIAPPONE], b[Compagni.GIAPPONE])
	if a.has(RegoleOfficina.CHIAVE) and b.has(RegoleOfficina.CHIAVE):
		r[RegoleOfficina.CHIAVE] = RegoleOfficina.unisci(a[RegoleOfficina.CHIAVE], b[RegoleOfficina.CHIAVE])
	if a.has("infinita") and b.has("infinita"):
		for k: String in INFINITA:
			r["infinita"][k] = maxi(a["infinita"][k], b["infinita"][k])
	for id: Variant in r.get("aerei", {}):
		var date: Array = [a.get("aerei", {}).get(id), b.get("aerei", {}).get(id)].filter(func(x: Variant) -> bool: return x != null)
		date.sort()
		r["aerei"][id] = date[0]
	for id: Variant in r.get("missioni", {}):
		var x: Variant = a.get("missioni", {}).get(id)
		var y: Variant = b.get("missioni", {}).get(id)
		if x == null or y == null:
			continue
		var m: Dictionary = r["missioni"][id]
		for i: int in 3:
			m["stelle"][i] = maxi(x["stelle"][i], y["stelle"][i])
		for k: String in ["volte", "riuscite", "pulita"]:
			m[k] = maxi(x[k], y[k])
		m["tempo"] = mini(x["tempo"], y["tempo"]) if x["tempo"] > 0 and y["tempo"] > 0 else maxi(x["tempo"], y["tempo"])
	return r


# unione di valori che non si conoscono: i dizionari chiave per chiave; tra due valori diversi ne vince sempre lo stesso,
# in qualunque ordine arrivino (così ripetere l'unione non cambia niente)
static func _scegli(a: Variant, b: Variant) -> Variant:
	if typeof(a) == TYPE_DICTIONARY and typeof(b) == TYPE_DICTIONARY:
		var r: Dictionary = (a as Dictionary).duplicate(true)
		for k: Variant in (b as Dictionary):
			r[k] = _scegli(r[k], b[k]) if r.has(k) else b[k]
		return r
	return b if JSON.stringify(b, "", true) > JSON.stringify(a, "", true) else a


# i numeri letti da JSON sono float: quelli interi tornano interi, se no si riscriverebbero come «5.0»
static func _interi(v: Variant) -> Variant:
	match typeof(v):
		TYPE_FLOAT:
			var f: float = v
			return int(f) if f == floorf(f) and absf(f) < 9e15 else f
		TYPE_DICTIONARY:
			var d: Dictionary = {}
			for k: Variant in (v as Dictionary):
				d[k] = _interi(v[k])
			return d
		TYPE_ARRAY:
			return (v as Array).map(_interi)
	return v
