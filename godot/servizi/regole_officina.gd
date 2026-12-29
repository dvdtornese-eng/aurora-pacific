class_name RegoleOfficina
extends RefCounted
## L'officina del pilota: aerei da comprare, potenziamenti, scritte e casco. Solo conti sul documento della carriera: non
## scrive su disco (lo fa Archivio) e non sa niente di schermate. Il catalogo è servizi/officina.json.
##
## Nella carriera, blocco «godot» → «officina»:
##   comprati  {"aereo:p38": data, "p:f4f:mun:1": data, "emblema:squalo": data}   ciò che si è pagato; non si cancella mai
##   aerei     {"f4f": {nome, dedica, numero, emblema, fascia, nastro, agg}}   le scelte per ogni aereo
##   casco, pilota, agg
## I punti della carriera non scendono: si spende «punti − prezzo di ciò che si ha». Così due dispositivi si uniscono
## sommando gli acquisti, senza perderne nessuno.

const CATALOGO: String = "res://servizi/officina.json"
const CHIAVE: String = "officina"
const LIVELLI: int = 2
const VOCI: Array[String] = ["mun", "bombe", "razzi", "serbatoio", "motore", "corazza"]
## quanto può essere lunga ogni scritta
const LUNGHEZZE: Dictionary[String, int] = {"nome": 16, "dedica": 24, "numero": 3}

static var _catalogo: Dictionary = {}
## fase di prova («gioco/tutto_sbloccato»): tutto si prende gratis. Ciò che si prende così vale solo finché è acceso
static var prova_tutto: bool = false
const DI_PROVA: String = "prova"


static func catalogo() -> Dictionary:
	if _catalogo.is_empty():
		var letto: Variant = JSON.parse_string(FileAccess.get_file_as_string(CATALOGO))
		if letto is Dictionary:
			_catalogo = letto
		else:
			push_error("catalogo dell'officina illeggibile")
	return _catalogo


## il blocco dell'officina, per leggere: vuoto se non c'è
static func blocco(c: Dictionary) -> Dictionary:
	return (c.get(DocumentoCarriera.CHIAVE, {}) as Dictionary).get(CHIAVE, {})


static func _da_scrivere(c: Dictionary) -> Dictionary:
	var godot: Dictionary = c.get_or_add(DocumentoCarriera.CHIAVE, {"f": DocumentoCarriera.FORMATO_GODOT})
	var b: Dictionary = godot.get_or_add(CHIAVE, {})
	b.get_or_add("comprati", {})
	b.get_or_add("aerei", {})
	return b


# ---- conti ----

## il prezzo di una voce; -1 se quella voce non si vende
static func prezzo(chiave: String) -> int:
	var parti: PackedStringArray = chiave.split(":")
	var cat: Dictionary = catalogo()
	match parti[0]:
		"aereo":
			if parti.size() == 2 and cat["aerei"].has(parti[1]):
				return int(cat["aerei"][parti[1]]["prezzo"])
		"p":
			if parti.size() == 4 and cat["potenziamenti"].has(parti[2]):
				var lv: int = parti[3].to_int()
				if lv >= 1 and lv <= LIVELLI:
					return int(cat["potenziamenti"][parti[2]][lv - 1])
		"emblema":
			if parti.size() == 2 and cat["emblemi"].has(parti[1]):
				return int(cat["emblemi"][parti[1]])
	return -1


static func spesi(c: Dictionary) -> int:
	var n: int = 0
	var comprati: Dictionary = blocco(c).get("comprati", {})
	for k: String in comprati:
		if comprati[k] != DI_PROVA:
			n += maxi(prezzo(k), 0)
	return n


## i punti che si possono spendere. Mai sotto zero: due dispositivi uniti possono aver speso più di quanto uno dei due sappia
static func saldo(c: Dictionary) -> int:
	return maxi(0, int(c.get("punti", 0)) - spesi(c))


static func comprato(c: Dictionary, chiave: String) -> bool:
	var comprati: Dictionary = blocco(c).get("comprati", {})
	return comprati.has(chiave) and (prova_tutto or comprati[chiave] != DI_PROVA)


## gratis, comprato, oppure guadagnato prima che ci fosse l'officina («godot.aerei»: ciò che si aveva resta)
static func posseduto(c: Dictionary, id: String) -> bool:
	if prova_tutto or (catalogo()["gratis"] as Array).has(id) or comprato(c, "aereo:" + id):
		return true
	return ((c.get(DocumentoCarriera.CHIAVE, {}) as Dictionary).get("aerei", {}) as Dictionary).has(id)


## gli aerei propri: i due di partenza, i comprati e quelli di prima dell'officina
static func miei(c: Dictionary) -> Array[String]:
	var r: Array[String] = []
	for id: String in (catalogo()["gratis"] as Array) + catalogo()["aerei"].keys():
		if posseduto(c, id) and not r.has(id):
			r.append(id)
	return r


## la condizione di campagna per poterlo comprare
static func condizione(c: Dictionary, id: String) -> bool:
	var v: Dictionary = catalogo()["aerei"].get(id, {})
	if v.has("dopo"):
		var m: Dictionary = RegoleCarriera.missioni(c).get(v["dopo"], {})
		return not m.is_empty() and m["stelle"][0] != 0
	if v.has("operazione"):
		return RegoleCarriera.operazione_finita(c, int(v["operazione"]))
	return false


## gli aerei che adesso si potrebbero comprare (condizione raggiunta, non ancora propri)
static func in_vendita(c: Dictionary) -> Array[String]:
	var r: Array[String] = []
	for id: String in catalogo()["aerei"]:
		if not posseduto(c, id) and condizione(c, id):
			r.append(id)
	return r


## perché una voce non si può comprare adesso: "" = si può; "gia", "aereo" (prima l'aereo), "campagna", "livello", "punti", "no"
static func perche_no(c: Dictionary, chiave: String) -> String:
	# i due di partenza non hanno un prezzo: sono già propri
	if chiave.begins_with("aereo:") and posseduto(c, chiave.trim_prefix("aereo:")):
		return "gia"
	var costo: int = prezzo(chiave)
	if costo < 0:
		return "no"
	var parti: PackedStringArray = chiave.split(":")
	match parti[0]:
		"aereo":
			if posseduto(c, parti[1]):
				return "gia"
			if not prova_tutto and not condizione(c, parti[1]):
				return "campagna"
		"p":
			var lv: int = parti[3].to_int()
			if not posseduto(c, parti[1]):
				return "aereo"
			if livello(c, parti[1], parti[2]) >= lv:
				return "gia"
			if livello(c, parti[1], parti[2]) < lv - 1:
				return "livello"
		"emblema":
			if costo == 0 or comprato(c, chiave):
				return "gia"
	return "punti" if costo > saldo(c) and not prova_tutto else ""


static func compra(c: Dictionary, chiave: String) -> bool:
	if perche_no(c, chiave) != "":
		return false
	var b: Dictionary = _da_scrivere(c)
	b["comprati"][chiave] = DI_PROVA if prova_tutto else Carriera.oggi()
	return true


## un emblema che si guadagna (l'asso abbattuto): non si compra e non costa. Falso se non è un premio o c'era già
static func premia(c: Dictionary, emblema: String) -> bool:
	if not (catalogo()["emblemi_premio"] as Array).has(emblema) or comprato(c, "emblema:" + emblema):
		return false
	_da_scrivere(c)["comprati"]["emblema:" + emblema] = Carriera.oggi()
	return true


## il livello comprato di un potenziamento: 0 = di serie
static func livello(c: Dictionary, id: String, voce: String) -> int:
	var lv: int = 0
	while lv < LIVELLI and comprato(c, "p:%s:%s:%d" % [id, voce, lv + 1]):
		lv += 1
	return lv


# ---- scelte ----

static func scelta(c: Dictionary, id: String) -> Dictionary:
	var r: Dictionary = {"nome": "", "dedica": "", "numero": "", "emblema": "", "fascia": "", "nastro": "std", "agg": 0}
	r.merge((blocco(c).get("aerei", {}) as Dictionary).get(id, {}), true)
	return r


static func emblema_mio(c: Dictionary, emblema: String) -> bool:
	return emblema == "" or prezzo("emblema:" + emblema) == 0 or comprato(c, "emblema:" + emblema)


## cambia una scelta di un aereo (una scritta, l'emblema, la fascia, il nastro delle munizioni). Falso se il valore non è ammesso
static func monta(c: Dictionary, id: String, campo: String, valore: Variant, adesso_ms: int) -> bool:
	var nuovo: Variant = _ammesso(c, campo, valore)
	if nuovo == null:
		return false
	var s: Dictionary = scelta(c, id)
	if s[campo] == nuovo:
		return true
	s[campo] = nuovo
	s["agg"] = adesso_ms
	_da_scrivere(c)["aerei"][id] = s
	return true


static func _ammesso(c: Dictionary, campo: String, valore: Variant) -> Variant:
	if LUNGHEZZE.has(campo):
		var t: String = Carriera.pulisci_testo(valore, LUNGHEZZE[campo])
		return Carriera.maiuscolo(t)
	match campo:
		"nastro":
			var n: String = str(valore)
			return n if catalogo()["nastri"].has(n) else null
		"emblema":
			var e: String = str(valore)
			return e if (e == "" or catalogo()["emblemi"].has(e) or (catalogo()["emblemi_premio"] as Array).has(e)) and emblema_mio(c, e) else null
		"fascia":
			var f: String = str(valore)
			return f if f == "" or (catalogo()["fasce"] as Array).has(f) else null
	return null


static func casco(c: Dictionary) -> String:
	return blocco(c).get("casco", catalogo()["caschi"][0])


static func cambia_casco(c: Dictionary, quale: String, adesso_ms: int) -> bool:
	if not (catalogo()["caschi"] as Array).has(quale):
		return false
	var b: Dictionary = _da_scrivere(c)
	b["casco"] = quale
	b["agg"] = adesso_ms
	return true


## con quale pilota si vola: «tu» o uno dei tre assi, ognuno con un punto forte (nomi inventati, come nel gioco di prima)
static func pilota(c: Dictionary) -> String:
	var p: String = blocco(c).get("pilota", "tu")
	return p if catalogo()["piloti"].has(p) else "tu"


static func scegli_pilota(c: Dictionary, quale: String, adesso_ms: int) -> bool:
	if not catalogo()["piloti"].has(quale):
		return false
	var b: Dictionary = _da_scrivere(c)
	b["pilota"] = quale
	b["agg"] = adesso_ms
	return true


## il nome che si legge sull'aereo, se chi gioca ne vuole uno diverso dal nome di battaglia
static func firma(c: Dictionary) -> String:
	return blocco(c).get("firma", "")


static func cambia_firma(c: Dictionary, testo: String, adesso_ms: int) -> void:
	var b: Dictionary = _da_scrivere(c)
	b["firma"] = Carriera.maiuscolo(Carriera.pulisci_testo(testo, LUNGHEZZE["nome"]))
	b["agg"] = adesso_ms


# ---- ciò che va in partita ----

## per ogni potenziamento, quali numeri della partita cambia (nucleo/dotazione.gd) e da quale riga di «effetti»
const NUMERI: Dictionary = {
	"mun": {"danno": "mun_danno", "fuoco": "mun_fuoco", "penetra": "mun_penetra"},
	"bombe": {"bombe": "bombe_scoppio"},
	"razzi": {"razzi": "razzi_scoppio"},
	"serbatoio": {"perdite": "serbatoio_perdite"},
	"motore": {"spinta": "motore_spinta"},
	"corazza": {"corazza": "corazza_danno"},
}


## ciò che va nei dati della partita per quell'aereo: i livelli comprati (se l'aereo è proprio: un aereo prestato dalla
## campagna è di serie), il nastro scelto e il punto forte del pilota. I fattori si moltiplicano
static func dotazione(c: Dictionary, id: String) -> Dictionary:
	var r: Dictionary = {}
	if posseduto(c, id):
		for v: String in VOCI:
			var lv: int = livello(c, id, v)
			if lv > 0:
				for chiave: String in NUMERI[v]:
					_per(r, chiave, float(catalogo()["effetti"][NUMERI[v][chiave]][lv]))
	var cat: Dictionary = catalogo()
	for fonte: Dictionary in [cat["nastri"][scelta(c, id)["nastro"]], cat["piloti"][pilota(c)]["effetto"]]:
		for chiave: String in fonte:
			if chiave == "tracce":
				r[chiave] = int(fonte[chiave])
			else:
				_per(r, chiave, float(fonte[chiave]))
	return r


## scrive nei dati della missione, prima di partire, ciò che l'officina dà a chi gioca: «dotazione» (nucleo/dotazione.gd),
## «serbatoio» (quanto dura il pieno) e «scritte». Nella sfida del giorno la classifica è di tutti: solo le scritte.
## Si può richiamare sulla stessa missione (riprova): riscrive o toglie
static func in_missione(c: Dictionary, missione: Dictionary) -> void:
	var g: Variant = missione.get("giocatore")
	if typeof(g) != TYPE_DICTIONARY:
		return
	var id: String = str(g.get("tipo", ""))
	for chiave: String in ["dotazione", "serbatoio", "scritte"]:
		(g as Dictionary).erase(chiave)
	g["scritte"] = scritte(c, id)
	if (missione.get("scelte", {}) as Dictionary).has("giorno"):
		return
	g["dotazione"] = dotazione(c, id)
	var lv: int = livello(c, id, "serbatoio") if posseduto(c, id) else 0
	g["serbatoio"] = float(catalogo()["effetti"]["serbatoio_durata"][lv])


static func _per(r: Dictionary, chiave: String, fattore: float) -> void:
	r[chiave] = float(r.get(chiave, 1.0)) * fattore


## ciò che si legge sull'aereo del giocatore: le sue scritte, il nome del pilota, gli abbattimenti e il casco
static func scritte(c: Dictionary, id: String) -> Dictionary:
	var s: Dictionary = scelta(c, id)
	var pilota: Dictionary = c.get("pilota", {})
	var chi: String = firma(c)
	if chi == "":
		chi = str(pilota.get("nominativo", ""))
	if chi == "":
		chi = Carriera.maiuscolo(str(pilota.get("nome", "")))
	return {
		"pilota": chi, "nome": s["nome"], "dedica": s["dedica"], "numero": s["numero"], "emblema": s["emblema"] if emblema_mio(c, s["emblema"]) else "",
		"fascia": s["fascia"], "casco": casco(c), "bandierine": mini(int(c.get("vittorie", 0)), 30),
	}


# ---- salvataggio e unione ----

static func pulisci(d: Variant) -> Dictionary:
	var r: Dictionary = {"comprati": {}, "aerei": {}}
	if typeof(d) != TYPE_DICTIONARY:
		return r
	var comprati: Variant = d.get("comprati")
	if typeof(comprati) == TYPE_DICTIONARY:
		for k: Variant in comprati:
			# ciò che una versione più nuova vende e qui non si conosce si tiene lo stesso
			if typeof(k) == TYPE_STRING and typeof(comprati[k]) == TYPE_STRING and (k as String).length() <= 40:
				r["comprati"][k] = comprati[k]
	var aerei: Variant = d.get("aerei")
	if typeof(aerei) == TYPE_DICTIONARY:
		for id: Variant in aerei:
			if typeof(aerei[id]) != TYPE_DICTIONARY or not Carriera._e_id_aereo(id):
				continue
			var a: Dictionary = aerei[id]
			var s: Dictionary = {}
			for campo: String in LUNGHEZZE:
				s[campo] = Carriera.pulisci_testo(a.get(campo, ""), LUNGHEZZE[campo])
			for campo: String in ["emblema", "fascia", "nastro"]:
				s[campo] = Carriera.pulisci_testo(a.get(campo, ""), 16)
			if not catalogo()["nastri"].has(s["nastro"]):
				s["nastro"] = "std"
			s["agg"] = Carriera.intero(a.get("agg"), 1e14)
			r["aerei"][id] = s
	for campo: String in ["casco", "pilota", "firma"]:
		if typeof(d.get(campo)) == TYPE_STRING:
			r[campo] = Carriera.pulisci_testo(d[campo], 16)
	if r.has("casco") or r.has("pilota") or r.has("firma"):
		r["agg"] = Carriera.intero(d.get("agg"), 1e14)
	return r


## acquisti: tutti quelli dell'uno e dell'altro, con la data più vecchia. Scelte: vince chi le ha cambiate per ultimo
static func unisci(a: Variant, b: Variant) -> Dictionary:
	var x: Dictionary = pulisci(a)
	var y: Dictionary = pulisci(b)
	for k: String in y["comprati"]:
		if not x["comprati"].has(k) or str(y["comprati"][k]) < str(x["comprati"][k]):
			x["comprati"][k] = y["comprati"][k]
	for id: String in y["aerei"]:
		if not x["aerei"].has(id) or _viene_dopo(y["aerei"][id], x["aerei"][id]):
			x["aerei"][id] = y["aerei"][id]
	# casco e pilota: vince chi li ha scelti per ultimo; ciò che l'altro non ha mai scelto resta
	if y.has("agg"):
		var dopo: bool = not x.has("agg") or _viene_dopo(y, x)
		for campo: String in ["casco", "pilota", "firma"]:
			if y.has(campo) and (dopo or not x.has(campo)):
				x[campo] = y[campo]
		x["agg"] = maxi(x.get("agg", 0), y["agg"])
	return x


## a parità di ora ne vince sempre lo stesso, in qualunque ordine arrivino
static func _viene_dopo(a: Dictionary, b: Dictionary) -> bool:
	if a["agg"] != b["agg"]:
		return a["agg"] > b["agg"]
	return JSON.stringify(a, "", true) > JSON.stringify(b, "", true)
