class_name Carriera
extends RefCounted
## La carriera come la tiene il gioco web: pulisci(), unisci() e carriera_vuota() di `src/carriera.js` (con ciò che serve
## loro di onori.js, fronte.js, squadriglia.js). Il risultato è LO STESSO TESTO JSON del web (stesso ordine, interi senza
## «.0»): si scrive con testo_json(). Come l'originale TOGLIE i campi che non conosce: chi li deve tenere è DocumentoCarriera.

const VERSIONE: int = 1
const NOME_MAX: int = 20
const NOMINATIVO_MAX: int = 12
const TOP_MAX: int = 10
const DIARIO_MAX: int = 60
const ROSTER_MAX: int = 24
const N_ISOLE: int = 10
const PEN_MAX: int = 60
const GIAPPONESI: Array[String] = ["a6m", "jfight", "g3m", "a6m46"]
const MODI_SFIDA: Array[String] = ["notte", "tempesta", "cannoni", "assi"]     # «cannoni» solo dal gioco di prima, «assi» solo da questo
const CONTATORI: Array[String] = ["punti", "voli", "vittorie", "migliore", "secondi", "bombardieri", "terra", "navi", "portaerei", "appontaggi", "atterraggi", "abbattuto", "schianti"]

# solo per le prove: blocca la data di oggi()
static var oggi_fisso: String = ""


static func oggi() -> String:
	if oggi_fisso != "":
		return oggi_fisso
	var d: Dictionary = Time.get_date_dict_from_system()
	return "%d-%02d-%02d" % [d["year"], d["month"], d["day"]]


# JSON come lo scrive JSON.stringify di JavaScript (ordine delle voci di inserimento)
static func testo_json(v: Variant) -> String:
	return JSON.stringify(v, "", false)


# ---- le conversioni di JavaScript ----

static func e_numero(v: Variant) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


# typeof v === 'object' e non null: anche gli Array lo sono
static func e_oggetto(v: Variant) -> bool:
	return typeof(v) == TYPE_DICTIONARY or typeof(v) == TYPE_ARRAY


# v.chiave di JavaScript per chiavi di testo: su ciò che non è un oggetto (o su un elenco) è «undefined» (qui null)
static func voce(v: Variant, chiave: String) -> Variant:
	if typeof(v) != TYPE_DICTIONARY:
		return null
	var d: Dictionary = v
	return d.get(chiave)


static func elemento(v: Variant, i: int) -> Variant:
	if typeof(v) != TYPE_ARRAY:
		return null
	var a: Array = v
	return a[i] if i < a.size() else null


static func vero(v: Variant) -> bool:
	match typeof(v):
		TYPE_NIL:
			return false
		TYPE_BOOL:
			return v
		TYPE_INT, TYPE_FLOAT:
			var f: float = float(v)
			return f != 0.0 and not is_nan(f)
		TYPE_STRING:
			return String(v) != ""
	return true


static func stringa(v: Variant) -> String:
	match typeof(v):
		TYPE_NIL:
			return ""
		TYPE_BOOL:
			return "true" if v else "false"
		TYPE_INT:
			return str(int(v))
		TYPE_FLOAT:
			return _numero_in_testo(float(v))
		TYPE_STRING:
			return v
		TYPE_ARRAY:
			var parti: PackedStringArray = []
			for x: Variant in (v as Array):
				parti.append(stringa(x))
			return ",".join(parti)
	return "[object Object]"


static func _numero_in_testo(f: float) -> String:
	if is_nan(f):
		return "NaN"
	if is_inf(f):
		return "Infinity" if f > 0 else "-Infinity"
	if f == floorf(f):
		if absf(f) < 1e18:
			return str(int(f))
		if absf(f) < 1e21:
			return "%.0f" % f
		var esponente: int = int(floorf(log(absf(f)) / log(10.0) + 1e-9))   # come JavaScript: 1e+21
		return "%se+%d" % [_numero_in_testo(f / pow(10.0, esponente)), esponente]
	for decimali: int in range(1, 17):
		var t: String = String.num(f, decimali)
		if t.to_float() == f:
			return t
	return String.num(f, 17)


static func _e_spazio(c: int) -> bool:
	return (c >= 9 and c <= 13) or c == 32 or c == 0xa0 or c == 0x1680 or (c >= 0x2000 and c <= 0x200a) \
		or c == 0x2028 or c == 0x2029 or c == 0x202f or c == 0x205f or c == 0x3000 or c == 0xfeff


static func _sfoltisci(t: String) -> String:
	var a: int = 0
	var b: int = t.length()
	while a < b and _e_spazio(t.unicode_at(a)):
		a += 1
	while b > a and _e_spazio(t.unicode_at(b - 1)):
		b -= 1
	return t.substr(a, b - a)


# Number(v)
static func numero(v: Variant) -> float:
	match typeof(v):
		TYPE_NIL:
			return 0.0
		TYPE_BOOL:
			return 1.0 if v else 0.0
		TYPE_INT, TYPE_FLOAT:
			return float(v)
		TYPE_DICTIONARY:
			return NAN
	var t: String = _sfoltisci(stringa(v))
	if t == "":
		return 0.0
	if t == "Infinity" or t == "+Infinity":
		return INF
	if t == "-Infinity":
		return -INF
	var base: RegEx = RegEx.create_from_string("\\A0([xX][0-9a-fA-F]+|[oO][0-7]+|[bB][01]+)\\z")
	if base.search(t) != null:
		var radice: int = 16 if t[1] in ["x", "X"] else (8 if t[1] in ["o", "O"] else 2)
		var n: float = 0.0
		for i: int in range(2, t.length()):
			n = n * radice + "0123456789abcdef".find(t[i].to_lower())
		return n
	var dec: RegEx = RegEx.create_from_string("\\A[+-]?([0-9]+(\\.[0-9]*)?|\\.[0-9]+)([eE][+-]?[0-9]+)?\\z")
	if dec.search(t) == null:
		return NAN
	return t.to_float()


static func intero(x: Variant, massimo: float = 1e9) -> int:
	var n: float = floorf(numero(x))
	if is_nan(n) or is_inf(n):
		return 0
	return int(maxf(0.0, minf(massimo, n)))


static func maiuscolo(t: String) -> String:
	var r: String = ""
	for i: int in t.length():
		var c: int = t.unicode_at(i)
		if c < 0x80:
			r += String.chr(c - 32 if c >= 97 and c <= 122 else c)
		elif DatiGiocoWeb.MAIUSCOLE.has(c):
			for m: int in DatiGiocoWeb.MAIUSCOLE[c]:
				r += String.chr(m)
		else:
			r += String.chr(c)
	return r


# come pulisciTesto(): via controlli e < >, spazi stretti, taglio a `massimo` unità UTF-16 (come String.slice)
static func pulisci_testo(t: Variant, massimo: int) -> String:
	var s: String = stringa(t)
	var pulito: String = ""
	var spazio: bool = false
	for i: int in s.length():
		var c: int = s.unicode_at(i)
		if c <= 0x1f or (c >= 0x7f and c <= 0x9f) or c == 60 or c == 62:
			continue
		if _e_spazio(c):
			spazio = true
			continue
		if spazio:
			pulito += " "
			spazio = false
		pulito += String.chr(c)
	if spazio:
		pulito += " "
	pulito = _sfoltisci(pulito)
	var usate: int = 0
	var fine: int = 0
	while fine < pulito.length():
		var lunga: int = 2 if pulito.unicode_at(fine) > 0xffff else 1
		# il gioco web qui può lasciare mezzo carattere (una emoji a cavallo del limite): Godot non lo può tenere
		if usate + lunga > massimo:
			break
		usate += lunga
		fine += 1
	return pulito.substr(0, fine)


static func _e_data(v: Variant) -> bool:
	if typeof(v) != TYPE_STRING:
		return false
	var t: String = v
	if t.length() != 10:
		return false
	for i: int in 10:
		var c: int = t.unicode_at(i)
		if i == 4 or i == 7:
			if c != 45:
				return false
		elif c < 48 or c > 57:
			return false
	return true


static func _e_id_aereo(v: Variant) -> bool:
	if typeof(v) != TYPE_STRING:
		return false
	var t: String = v
	if t.length() < 1 or t.length() > 16:
		return false
	for i: int in t.length():
		var c: int = t.unicode_at(i)
		if not ((c >= 97 and c <= 122) or (c >= 48 and c <= 57) or c == 95):
			return false
	return true


# ordinamento stabile (quello di Godot non lo è, quello di JavaScript sì): prima(a, b) = a va davanti a b
static func _ordina(a: Array, prima: Callable) -> void:
	for i: int in range(1, a.size()):
		var x: Variant = a[i]
		var j: int = i - 1
		while j >= 0 and prima.call(x, a[j]):
			a[j + 1] = a[j]
			j -= 1
		a[j + 1] = x


static func _ultimi(a: Array, n: int) -> Array:
	return a.slice(maxi(0, a.size() - n))


# ---- le parti della carriera ----

static func fronte_vuoto() -> Dictionary:
	var pen: Array = []
	pen.resize(N_ISOLE)
	pen.fill(0)
	return {"pen": pen}


static func pulisci_fronte(d: Variant) -> Dictionary:
	var pen: Variant = voce(d, "pen")
	var r: Array = []
	for i: int in N_ISOLE:
		var n: float = floorf(numero(elemento(pen, i)))
		if is_nan(n):
			n = 0.0
		r.append(int(maxf(0.0, minf(PEN_MAX, n))))
	return {"pen": r}


static func carriera_vuota() -> Dictionary:
	return {
		"v": VERSIONE, "pilota": {"nome": "", "nominativo": ""}, "aereo": "p51",
		"punti": 0, "voli": 0, "vittorie": 0, "migliore": 0, "secondi": 0, "bombardieri": 0, "terra": 0,
		"navi": 0, "portaerei": 0, "appontaggi": 0, "atterraggi": 0, "abbattuto": 0, "schianti": 0,
		"missioni": {}, "trofei": {}, "medaglie": {}, "diario": [], "dal": oggi(),
		"lato": "usa", "altro": {"missioni": {}, "fronte": fronte_vuoto()}, "rotta": "",
		"fronte": fronte_vuoto(),
		"squadra": [], "reclute": 0,
		"sopravvivenza": {"partite": 0, "record": 0, "onda": 0, "top": [], "giorno": {"d": "", "p": 0, "o": 0, "partite": 0}},
		"agg": 0,
	}


static func _pulisci_surv(d: Variant) -> Dictionary:
	var r: Dictionary = {"partite": 0, "record": 0, "onda": 0, "top": [], "giorno": {"d": "", "p": 0, "o": 0, "partite": 0}}
	if not e_oggetto(d):
		return r
	r["partite"] = intero(voce(d, "partite"))
	r["record"] = intero(voce(d, "record"))
	r["onda"] = intero(voce(d, "onda"), 999)
	var top: Array = []
	var grezzo: Variant = voce(d, "top")
	if typeof(grezzo) == TYPE_ARRAY:
		for x: Variant in (grezzo as Array).slice(0, 50):
			if e_oggetto(x) and intero(voce(x, "p")) > 0:
				var data: Variant = voce(x, "d")
				var aereo: Variant = voce(x, "a")
				var giorno: Variant = voce(x, "g")
				var modo: Variant = voce(x, "m")
				top.append({
					"p": intero(voce(x, "p")), "o": intero(voce(x, "o"), 999), "d": data if _e_data(data) else oggi(),
					"n": pulisci_testo(voce(x, "n"), NOME_MAX), "a": aereo if _e_id_aereo(aereo) else "",
					"g": giorno if _e_data(giorno) else "", "m": modo if typeof(modo) == TYPE_STRING and MODI_SFIDA.has(modo) else "",
				})
	_ordina(top, func(a: Dictionary, b: Dictionary) -> bool: return a["p"] > b["p"])
	top = top.slice(0, TOP_MAX)
	r["top"] = top
	r["record"] = maxi(r["record"], (top[0]["p"] as int) if not top.is_empty() else 0)
	var g: Variant = voce(d, "giorno")
	if e_oggetto(g) and _e_data(voce(g, "d")):
		r["giorno"] = {"d": voce(g, "d"), "p": intero(voce(g, "p")), "o": intero(voce(g, "o"), 999), "partite": intero(voce(g, "partite"))}
	return r


static func _indice_missione(id: Variant) -> bool:
	for m: Array in DatiGiocoWeb.MISSIONI:
		if typeof(id) == TYPE_STRING and m[0] == id:
			return true
	return false


static func _pulisci_pagina(e: Variant) -> Variant:
	if not e_oggetto(e) or not _e_data(voce(e, "d")):
		return null
	var grezzo: Variant = voce(e, "k")
	if typeof(grezzo) != TYPE_STRING or not ["m", "d", "o"].has(grezzo):
		return null
	var k: String = grezzo
	if k == "m" and not _indice_missione(voce(e, "m")):
		return null
	return {"d": voce(e, "d"), "k": k, "m": voce(e, "m") if k == "m" else "", "e": 1 if vero(voce(e, "e")) else 0,
		"a": intero(voce(e, "a"), 999), "t": intero(voce(e, "t"), 999), "v": intero(voce(e, "v"), 99), "p": intero(voce(e, "p"), 99),
		"g": intero(voce(e, "g"), 99), "s": intero(voce(e, "s"), 3), "T": intero(voce(e, "T"), 86400), "i": intero(voce(e, "i"))}


static func _pulisci_pilota(e: Variant) -> Variant:
	if not e_oggetto(e):
		return null
	var n: String = maiuscolo(pulisci_testo(voce(e, "n"), 14))
	var id: int = intero(voce(e, "id"), 1e6)
	if n == "" or id == 0:
		return null
	var s: int = intero(voce(e, "s"), 2)
	return {"id": id, "n": n, "a": intero(voce(e, "a"), 999), "v": intero(voce(e, "v"), 9999), "s": s, "r": maxi(1, intero(voce(e, "r"), 9)) if s == 1 else 0}


static func _lato_aereo(id: String) -> String:
	return "giap" if GIAPPONESI.has(id) else "usa"


static func _allinea(c: Dictionary) -> void:
	if c["lato"] == _lato_aereo(c["aereo"]):
		return
	var m: Variant = c["missioni"]
	var f: Variant = c["fronte"]
	c["missioni"] = c["altro"]["missioni"]
	c["fronte"] = c["altro"]["fronte"]
	c["altro"] = {"missioni": m, "fronte": f}
	c["lato"] = "usa" if c["lato"] == "giap" else "giap"


static func _pulisci_missioni(ms: Variant) -> Dictionary:
	var r: Dictionary = {}
	if not e_oggetto(ms):
		return r
	for m: Array in DatiGiocoWeb.MISSIONI:
		var id: String = m[0]
		var x: Variant = voce(ms, id)
		if not e_oggetto(x):
			continue
		var st: Variant = voce(x, "stelle")
		var sf: Variant = voce(x, "sfide")
		var stelle: Array = []
		var sfide: Array = []
		for i: int in 3:
			stelle.append(1 if vero(elemento(st, i)) else 0)
		for i: int in 2:
			sfide.append(1 if vero(elemento(sf, i)) else 0)
		# una stella in più senza la missione completata non ha senso: si tiene solo con la prima
		if stelle[0] == 0:
			stelle = [0, 0, 0]
			sfide = [0, 0]
		r[id] = {"stelle": stelle, "volte": intero(voce(x, "volte")), "riuscite": intero(voce(x, "riuscite")), "tempo": intero(voce(x, "tempo")), "sfide": sfide}
	return r


static func _fondi_missioni(a: Dictionary, b: Dictionary) -> Dictionary:
	for id: String in b:
		var y: Dictionary = b[id]
		if not a.has(id):
			a[id] = y
			continue
		var x: Dictionary = a[id]
		for i: int in 3:
			x["stelle"][i] = 1 if x["stelle"][i] or y["stelle"][i] else 0
		for i: int in 2:
			x["sfide"][i] = 1 if x["sfide"][i] or y["sfide"][i] else 0
		x["volte"] = maxi(x["volte"], y["volte"])
		x["riuscite"] = maxi(x["riuscite"], y["riuscite"])
		if x["tempo"] and y["tempo"]:
			x["tempo"] = mini(x["tempo"], y["tempo"])
		else:
			x["tempo"] = x["tempo"] if x["tempo"] else y["tempo"]
	return a


# una carriera qualsiasi (dal dispositivo, da un file, dal server) → una carriera pulita, o null se non lo è affatto
static func pulisci(d: Variant) -> Variant:
	if typeof(d) != TYPE_DICTIONARY:
		return null
	var c: Dictionary = carriera_vuota()
	var p: Variant = voce(d, "pilota")
	c["pilota"]["nome"] = pulisci_testo(voce(p, "nome"), NOME_MAX)
	c["pilota"]["nominativo"] = maiuscolo(pulisci_testo(voce(p, "nominativo"), NOMINATIVO_MAX))
	var aereo: Variant = voce(d, "aereo")
	c["aereo"] = "p51"
	for a: Array in DatiGiocoWeb.AEREI:
		if typeof(aereo) == TYPE_STRING and a[0] == aereo:
			c["aereo"] = aereo
	for k: String in CONTATORI:
		c[k] = intero(voce(d, k))
	if _e_data(voce(d, "dal")):
		c["dal"] = voce(d, "dal")
	c["agg"] = intero(voce(d, "agg"), 1e14)
	c["sopravvivenza"] = _pulisci_surv(voce(d, "sopravvivenza"))
	c["missioni"] = _pulisci_missioni(voce(d, "missioni"))
	var tr: Variant = voce(d, "trofei")
	for id: String in DatiGiocoWeb.TROFEI:
		if _e_data(voce(tr, id)):
			c["trofei"][id] = voce(tr, id)
	var diario: Array = []
	var pagine: Variant = voce(d, "diario")
	if typeof(pagine) == TYPE_ARRAY:
		for e: Variant in (pagine as Array):
			var pag: Variant = _pulisci_pagina(e)
			if pag != null:
				diario.append(pag)
	c["diario"] = _ultimi(diario, DIARIO_MAX)
	c["lato"] = "giap" if typeof(voce(d, "lato")) == TYPE_STRING and voce(d, "lato") == "giap" else "usa"
	c["fronte"] = pulisci_fronte(voce(d, "fronte"))
	var al: Variant = voce(d, "altro")
	c["altro"] = {"missioni": _pulisci_missioni(voce(al, "missioni")), "fronte": pulisci_fronte(voce(al, "fronte"))}
	var rotta: Variant = voce(d, "rotta")
	c["rotta"] = rotta if typeof(rotta) == TYPE_STRING and (rotta == "australia" or rotta == "hawaii") else ""
	_allinea(c)   # l'aereo scelto decide quale carriera sta in primo piano
	c["reclute"] = intero(voce(d, "reclute"), 100000)
	var visti: Dictionary = {}
	var squadra: Array = []
	var piloti: Variant = voce(d, "squadra")
	if typeof(piloti) == TYPE_ARRAY:
		for x: Variant in (piloti as Array).slice(0, 80):
			var q: Variant = _pulisci_pilota(x)
			if q != null and not visti.has(q["id"]):
				visti[q["id"]] = true
				squadra.append(q)
	c["squadra"] = _ultimi(squadra, ROSTER_MAX)
	for q: Dictionary in c["squadra"]:
		c["reclute"] = maxi(c["reclute"], q["id"])
	var me: Variant = voce(d, "medaglie")
	for id: String in DatiGiocoWeb.MEDAGLIE:
		if _e_data(voce(me, id)):
			c["medaglie"][id] = voce(me, id)
	return c


# ---- medaglie e trofei che si ricavano dalla sola carriera (quelli «del volo» li assegna contaVolo, non qui) ----

static func _stelle(c: Dictionary, id: String) -> int:
	if not c["missioni"].has(id):
		return 0
	var s: Array = c["missioni"][id]["stelle"]
	return s[0] + s[1] + s[2]


static func _riuscita(c: Dictionary, id: String) -> bool:
	return c["missioni"].has(id) and c["missioni"][id]["stelle"][0] != 0


static func _fatte(c: Dictionary) -> int:
	var n: int = 0
	for m: Array in DatiGiocoWeb.MISSIONI:
		if _riuscita(c, m[0]):
			n += 1
	return n


static func _capitolo_fatto(c: Dictionary, k: int) -> bool:
	for m: Array in DatiGiocoWeb.MISSIONI:
		if m[1] == k and not _riuscita(c, m[0]):
			return false
	return true


static func _medaglia(id: String, c: Dictionary) -> bool:
	match id:
		"onore":
			return _fatte(c) >= DatiGiocoWeb.MISSIONI.size()
		"croce":
			return c["portaerei"] >= 1
		"argento":
			var n: int = 0
			for m: Array in DatiGiocoWeb.MISSIONI:
				if _stelle(c, m[0]) == 3:
					n += 1
			return n >= 10
		"merito":
			return c["vittorie"] >= 50
		"unita":
			return _capitolo_fatto(c, 1) and _capitolo_fatto(c, 2)
		"bronzo":
			return c["navi"] >= 10
		"comm":
			return c["appontaggi"] >= 5
		"air2":
			return c["voli"] >= 50
		"air":
			return c["voli"] >= 10
		"campagna":
			return _fatte(c) >= 1
	return false   # dfc e cuore guardano il volo appena fatto


static func _trofeo(id: String, c: Dictionary) -> bool:
	if id.begins_with("cap"):
		return _capitolo_fatto(c, id.substr(3).to_int())
	var totale: int = 0
	var tre: bool = false
	for m: Array in DatiGiocoWeb.MISSIONI:
		var s: int = _stelle(c, m[0])
		totale += s
		tre = tre or s == 3
	match id:
		"primo":
			return c["vittorie"] >= 1
		"bombardieri":
			return c["bombardieri"] >= 10
		"tre":
			return tre
		"perfetta":
			return totale >= DatiGiocoWeb.MISSIONI.size() * 3
		"cento":
			return c["vittorie"] >= 100
		"veterano":
			return c["voli"] >= 25
		"terra":
			return c["terra"] >= 25
		"hangar":
			for a: Array in DatiGiocoWeb.AEREI:
				if a[1] == "punti" and c["punti"] < a[2]:
					return false
			return true
	return false   # gli altri guardano il volo appena fatto


# ---- due carriere della stessa persona → una sola, senza perdere nulla di ciò che c'è in entrambe ----
static func unisci(a: Variant, b: Variant) -> Variant:
	var pc: Variant = pulisci(a)
	var pr: Variant = pulisci(b)
	if pc == null or pr == null:
		return pc if pc != null else pr
	var c: Dictionary = pc
	var r: Dictionary = pr
	var vuoto: Callable = func(x: Dictionary) -> bool: return x["pilota"]["nome"] == "" and x["pilota"]["nominativo"] == ""
	var scelta: Dictionary = r if r["agg"] > c["agg"] or (r["agg"] == c["agg"] and vuoto.call(c) and not vuoto.call(r)) else c
	c["pilota"] = (scelta["pilota"] as Dictionary).duplicate()
	c["aereo"] = scelta["aereo"]
	c["agg"] = maxi(c["agg"], r["agg"])
	var r_piu_voli: bool = r["voli"] > c["voli"]   # da guardare PRIMA di prendere i massimi
	for k: String in CONTATORI:
		c[k] = maxi(c[k], r[k])
	if r["dal"] < c["dal"]:
		c["dal"] = r["dal"]
	var lati: Callable = func(x: Dictionary) -> Dictionary:
		return {"usa": x, "giap": x["altro"]} if x["lato"] == "usa" else {"giap": x, "usa": x["altro"]}
	var lc: Dictionary = lati.call(c)
	var lr: Dictionary = lati.call(r)
	var fine: Dictionary = {}
	for k: String in ["usa", "giap"]:
		fine[k] = {"missioni": _fondi_missioni(lc[k]["missioni"], lr[k]["missioni"]), "fronte": pulisci_fronte(lr[k]["fronte"] if r_piu_voli else lc[k]["fronte"])}
	var ora: String = _lato_aereo(c["aereo"])
	c["lato"] = ora
	c["missioni"] = fine[ora]["missioni"]
	c["fronte"] = fine[ora]["fronte"]
	c["altro"] = fine["giap" if ora == "usa" else "usa"]
	for rotta: String in [scelta["rotta"], c["rotta"], r["rotta"]]:
		if rotta != "":
			c["rotta"] = rotta
			break
	# la sopravvivenza: le due classifiche insieme, i conti più alti
	var sa: Dictionary = c["sopravvivenza"]
	var sb: Dictionary = r["sopravvivenza"]
	for x: Dictionary in sb["top"]:
		var gia: bool = false
		for y: Dictionary in sa["top"]:
			if y["p"] == x["p"] and y["o"] == x["o"] and y["d"] == x["d"] and y["n"] == x["n"] and y["a"] == x["a"]:
				gia = true
				break
		if not gia:
			sa["top"].append(x)
	for k: String in ["partite", "record", "onda"]:
		sa[k] = maxi(sa[k], sb[k])
	if sb["giorno"]["d"] > sa["giorno"]["d"] or (sb["giorno"]["d"] == sa["giorno"]["d"] and sb["giorno"]["p"] > sa["giorno"]["p"]):
		sa["giorno"] = sb["giorno"]
	c["sopravvivenza"] = _pulisci_surv(sa)
	for nome: String in ["trofei", "medaglie"]:
		if nome == "medaglie":
			# il diario e la squadriglia stanno tra i trofei e le medaglie, come nell'originale
			_fondi_diario(c, r)
			_fondi_squadra(c, r)
		for id: String in r[nome]:
			if not c[nome].has(id) or r[nome][id] < c[nome][id]:
				c[nome][id] = r[nome][id]
	for id: String in DatiGiocoWeb.MEDAGLIE:
		if not c["medaglie"].has(id) and _medaglia(id, c):
			c["medaglie"][id] = oggi()
	for id: String in DatiGiocoWeb.TROFEI:
		if not c["trofei"].has(id) and _trofeo(id, c):
			c["trofei"][id] = oggi()
	return pulisci(c)   # stesso ordine delle voci di sempre: due carriere uguali danno lo stesso testo


static func _fondi_diario(c: Dictionary, r: Dictionary) -> void:
	var viste: Dictionary = {}
	for e: Dictionary in (c["diario"] as Array) + (r["diario"] as Array):
		var chiave: String = "%s|%s|%s|%d|%d|%d|%d" % [e["d"], e["k"], e["m"], e["i"], e["a"], e["t"], e["T"]]
		viste[chiave] = e
	var tutte: Array = viste.values()
	_ordina(tutte, func(x: Dictionary, y: Dictionary) -> bool:
		if x["d"] != y["d"]:
			return x["d"] < y["d"]
		return x["i"] < y["i"])
	c["diario"] = _ultimi(tutte, DIARIO_MAX)


static func _fondi_squadra(c: Dictionary, r: Dictionary) -> void:
	var per: Dictionary = {}
	for p: Dictionary in c["squadra"]:
		per[p["id"]] = p
	for q: Dictionary in r["squadra"]:
		var x: Variant = per.get(q["id"])
		if x == null or (q["n"] == x["n"] and (q["v"] > x["v"] or (q["v"] == x["v"] and (q["a"] > x["a"] or (q["a"] == x["a"] and q["s"] > x["s"]))))):
			per[q["id"]] = q
	var tutti: Array = per.values()
	_ordina(tutti, func(x: Dictionary, y: Dictionary) -> bool: return x["id"] < y["id"])
	c["squadra"] = _ultimi(tutti, ROSTER_MAX)
	c["reclute"] = maxi(c["reclute"], r["reclute"])
