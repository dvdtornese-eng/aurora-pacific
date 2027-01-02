class_name MotoreMissione
extends RefCounted
## La storia di una missione: ogni 6 passi guarda gli inneschi nell'ordine del file, poi gli obiettivi, poi l'esito
## (docs/godot/g1/campagna/FORMATO-MISSIONI.md, capitolo 4). Non conosce nomi di missioni né casi speciali: solo il vocabolario.
## La partita gli arriva come argomento a ogni chiamata: qui dentro resta solo ciò che è già successo.

const OGNI: int = 6
const A_TEMPO: Array[String] = ["inseguito", "nascosto", "osservato", "ali", "sentiero", "comando"]   ## condizioni che contano i secondi: si misurano sempre
const FITTA: float = 0.35                         ## nuvola abbastanza fitta da nascondere
const IN_CODA: float = 0.866                      ## coseno di 30 gradi
const IN_VISTA: float = 0.64                      ## coseno di 50 gradi: chi guarda fuori dal parabrezza
const FERMO: float = 1.5                          ## m/s: sotto, un aereo a terra è fermo
const MUSO: float = 0.3                           ## seno: il muso è su, o giù, di diciassette gradi
const POSTO: float = 500.0                        ## m dal punto della pista o dal centro del ponte

var dati: Dictionary = {}
var fase: StringName = &""
var esito: StringName = &""                       ## deciso; la partita finisce `attesa_s` dopo
var scattati: Dictionary[String, float] = {}      ## innesco → quando, la prima volta
var ultimi: Dictionary[String, float] = {}
var volte: Dictionary[String, int] = {}
var stati: Dictionary[String, StringName] = {}    ## obiettivo → aperto, riuscito, fallito
var successi: Array[Dictionary] = []              ## gli eventi che una condizione potrà contare

var _fine: float = INF
var _t: float = 0.0
var _misurate: Array = []                         ## le condizioni a tempo della missione, prese dai dati
var _ali: Dictionary[StringName, Gesti] = {}       ## gruppo → i colpi d'ala del suo primo aereo
var _durate: Dictionary[String, float] = {}       ## condizione → secondi
var _pallottole: Array = []                       ## le condizioni «evento» che contano i colpi a segno su un aereo


## da chiamare durante il caricamento: le nuvole in cui ci si nasconde costano un quinto di secondo, in volo si sentirebbe
func prepara(d: Dictionary, mondo: MondoSim) -> void:
	dati = d
	_raccogli(dati)
	var si_nasconde: bool = _misurate.any(func(c: Dictionary) -> bool: return c["tipo"] == "nascosto")
	# altrove le nuvole stanno solo al largo; dove servono per nascondersi restano dov'erano
	(load("res://nuvole/meteo.gd") as GDScript).set(&"nascondiglio", si_nasconde)
	if si_nasconde:
		mondo.nuvola(Vector3.ZERO, 0.0)


func passo(b: Battaglia) -> void:
	if b.passo_n % OGNI != 0 or b.finita:
		return
	_t = b.secondi()
	for c: Dictionary in _misurate:
		_misura(c, b)
	for chi: StringName in _ali:
		var a: Aereo = b.primo_di(chi)
		if a != null:
			_ali[chi].guarda(a, _t)
	for i: Dictionary in dati["inneschi"]:
		var id: String = i["id"]
		var giro: int = volte.get(id, 0)
		if giro > 0 and (not i.has("ripete_ogni_s") or giro >= int(i.get("volte", 1 << 30)) or _t - ultimi[id] < float(i["ripete_ogni_s"])):
			continue
		if not vera(i["se"], b):
			continue
		if giro == 0:
			scattati[id] = _t
		ultimi[id] = _t
		volte[id] = giro + 1
		for a: Dictionary in i["allora"]:
			_azione(a, giro, b)
	for o: Dictionary in dati["obiettivi"]:
		_obiettivo(o, b)
	if esito == &"":
		for k: StringName in [&"sconfitta", &"vittoria"]:
			var e: Dictionary = (dati["esito"] as Dictionary)[String(k)]
			if vera(e["se"], b):
				esito = k
				_fine = _t + float(e["attesa_s"])
				break
	if _t >= _fine:
		b.esito = esito
		b.finita = true
		b.evento(Evento.Tipo.FINE, b.giocatore.pos).nome = esito


## il giocatore se n'è andato: finisce qui, né vinta né persa. A battaglia già decisa può andare dove vuole
func abbandona() -> void:
	if esito == &"":
		esito = &"abbandono"
		_fine = _t


func _obiettivo(o: Dictionary, b: Battaglia) -> void:
	var id: String = o["id"]
	if not stati.has(id):
		if o.has("quando") and not vera(o["quando"], b):
			return
		stati[id] = &"aperto"
		_annuncia(o, 0.0, b)
	if stati[id] != &"aperto" or (esito != &"" and o["genere"] == "principale"):
		return
	if vera(o["fallisce"], b):
		stati[id] = &"fallito"
		_annuncia(o, -1.0, b)
	elif vera(o["riesce"], b):
		stati[id] = &"riuscito"
		_annuncia(o, 1.0, b)


func _annuncia(o: Dictionary, come: float, b: Battaglia) -> void:
	var e: Evento = b.evento(Evento.Tipo.OBIETTIVO, b.giocatore.pos)
	e.nome = StringName(o["testo"])
	e.forza = come


## quanti obiettivi di un genere (principale, dinamico) sono riusciti
func riusciti(genere: String) -> int:
	var n: int = 0
	for o: Dictionary in dati.get("obiettivi", []):
		n += int(o["genere"] == genere and stati.get(o["id"], &"") == &"riuscito")
	return n


## le tre stelle: contano solo con la vittoria
func stelle(b: Battaglia) -> Array[bool]:
	var s: Array[bool] = []
	for x: Dictionary in dati.get("stelle", []):
		s.append(esito == &"vittoria" and vera(x["se"], b))
	return s


## ciò che la missione aspetta adesso da chi gioca e che il secondo pilota (Secondo) può fare da sé: `a_terra` = dove lo vuole con le ruote
## giù, `resta` = è lì e deve stare fermo ancora un po', `ruote` = gliele vuole vedere fuori anche in volo
func aspetta(b: Battaglia) -> Dictionary:
	var r: Dictionary = {"a_terra": &"", "resta": false, "ruote": false}
	if esito != &"":
		return r
	var cose: Array = []
	for o: Dictionary in dati.get("obiettivi", []):
		if stati.get(o["id"], &"") == &"aperto":
			cose.append(o["riesce"])
	var obiettivi: int = cose.size()              # un obiettivo aperto è già una richiesta, anche se non dice quando
	for i: Dictionary in dati.get("inneschi", []):
		if not volte.has(i["id"]):
			cose.append(i["se"])
	for n: int in cose.size():
		var c: Dictionary = cose[n]
		if c["tipo"] != "tutte":
			continue
		var quando: int = int(n < obiettivi)      # 0 = non dice quando: vale sempre, e allora non è una richiesta di adesso
		var secondi: bool = true
		var vuole: Array[Dictionary] = []
		var adesso: bool = true
		for x: Dictionary in c["di"]:
			match x["tipo"]:
				"dopo":
					quando += 1
					adesso = adesso and scattati.has(x["innesco"])
					secondi = secondi and vera(x, b)
				"a_terra", "carrello", "evento":
					vuole.append(x)
				"quota", "velocita", "tempo":
					pass
				_:
					quando += int(x["tipo"] == "fase")
					adesso = adesso and vera(x, b)
		if not adesso:
			continue
		for x: Dictionary in vuole:
			if x.get("chi", "") != "giocatore":
				continue
			if x["tipo"] == "carrello" and quando > 0 and x["giu"]:
				r["ruote"] = true
			elif x["tipo"] == "a_terra":
				if vera(x, b):
					r["resta"] = r["resta"] or not secondi
				elif quando > 0:
					r["a_terra"] = StringName(x["dove"])
	return r


## i gruppi che, ridotti a troppo pochi, fanno perdere la missione: direttamente, o attraverso l'obiettivo o l'innesco che la sconfitta nomina
## `a_terra`: anche gli edifici da tenere in piedi
func preziosi(a_terra: bool = false) -> Array[StringName]:
	var r: Array[StringName] = []
	var da_vedere: Array = [((dati["esito"] as Dictionary)["sconfitta"] as Dictionary)["se"]]
	var visti: Array[String] = []
	while not da_vedere.is_empty():
		var c: Dictionary = da_vedere.pop_back()
		var nome: String = str(c.get("tipo", "")) + str(c.get("id", c.get("innesco", "")))
		match c.get("tipo", ""):
			"una", "tutte":
				da_vedere.append_array(c["di"])
			"obiettivo", "dopo":
				if nome in visti:
					continue
				visti.append(nome)
				for o: Dictionary in dati.get("obiettivi", []):
					if c["tipo"] == "obiettivo" and o["id"] == c["id"]:
						da_vedere.append(o["fallisce"])
				for i: Dictionary in dati.get("inneschi", []):
					if c["tipo"] == "dopo" and i["id"] == c["innesco"]:
						da_vedere.append(i["se"])
			"vivi":
				if c.has("al_massimo"):
					for g: Variant in _nomi(c["gruppo"]):
						r.append(StringName(g))
			"evento":                       # si perde quando quella nave va giù
				if a_terra and c.get("evento", "") == "NAVE_AFFONDA" and c.has("chi"):
					r.append(StringName(c["chi"]))
			"bersagli":
				if a_terra:
					for x: Variant in c["elenco"]:
						r.append(StringName(x))
	return r


## ciò che la vittoria o un obiettivo nominano, gruppo, nave o bersaglio a terra: resta a chi gioca e alla missione (vedi `Mezzo.riservato`)
func bersagli() -> Array[StringName]:
	var r: Array[StringName] = []
	var da_vedere: Array = [((dati["esito"] as Dictionary)["vittoria"] as Dictionary)["se"]]
	for o: Dictionary in dati.get("obiettivi", []):
		for k: String in ["riesce", "fallisce"]:
			if o.has(k):
				da_vedere.append(o[k])
	var visti: Array[String] = []
	while not da_vedere.is_empty():
		var c: Dictionary = da_vedere.pop_back()
		match c.get("tipo", ""):
			"una", "tutte":
				da_vedere.append_array(c["di"])
			"dopo":
				if str(c.get("innesco", "")) in visti:
					continue
				visti.append(str(c.get("innesco", "")))
				for i: Dictionary in dati.get("inneschi", []):
					if i["id"] == c.get("innesco"):
						da_vedere.append(i["se"])
		for k: String in ["gruppo", "gruppi", "chi", "bersaglio", "bersagli", "nave"]:
			if c.has(k):
				for g: Variant in _nomi(c[k]):
					if g is String:
						r.append(StringName(g as String))
	return r


## tiene nota di ciò che le condizioni «evento» possono contare
func ascolta(e: Evento, b: Battaglia) -> void:
	if e.tipo in [Evento.Tipo.SGANCIO, Evento.Tipo.SCOPPIO_BOMBA, Evento.Tipo.SILURO_A_SEGNO, Evento.Tipo.NAVE_COLPITA, Evento.Tipo.NAVE_AFFONDA, \
			Evento.Tipo.RIMBALZO, Evento.Tipo.COLPO_NAVE, Evento.Tipo.ABBATTUTO, Evento.Tipo.COLLISIONE, Evento.Tipo.DECOLLO, Evento.Tipo.TOCCO, Evento.Tipo.AGGANCIO]:
		if b.infinita == null or e.chi == b.giocatore.id and e.tipo in [Evento.Tipo.DECOLLO, Evento.Tipo.TOCCO, Evento.Tipo.AGGANCIO]:
			successi.append(_successo(e, b))      # in una battaglia che non finisce l'elenco crescerebbe per sempre: nessuna sua condizione li conta
	elif e.tipo == Evento.Tipo.COLPO_AEREO and not _pallottole.is_empty():
		# in una mischia sono centinaia: si tiene solo quello che una condizione della missione sta ancora aspettando
		var s: Dictionary = _successo(e, b)
		if _pallottole.any(func(c: Dictionary) -> bool: return _corrisponde(s, c) and not vera(c, b)):
			successi.append(s)


static func _successo(e: Evento, b: Battaglia) -> Dictionary:
	return {"tipo": Evento.Tipo.keys()[e.tipo], "chi": b.gruppo_di(e.chi), "da": b.gruppo_di(e.da), "nome": String(e.nome)}


## quel fatto è uno di quelli che la condizione «evento» conta
static func _corrisponde(s: Dictionary, c: Dictionary) -> bool:
	return s["tipo"] == c["evento"] and (not c.has("chi") or String(s["chi"]) in _nomi(c["chi"])) \
			and (not c.has("da") or String(s["da"]) in _nomi(c["da"])) and (not c.has("nome") or s["nome"] == c["nome"])


# ---- condizioni a tempo ----

func _raccogli(x: Variant) -> void:
	if x is Array:
		for y: Variant in x as Array:
			_raccogli(y)
	elif x is Dictionary:
		var d: Dictionary = x
		if d.get("evento", "") is String and d.get("evento", "") == "COLPO_AEREO":
			_pallottole.append(d)
		if d.get("tipo", "") is String and d.get("tipo", "") in A_TEMPO:
			if not _misurate.has(d):              # scritta uguale in due inneschi si conta una volta sola, se no i secondi corrono doppi
				_misurate.append(d)
			if d["tipo"] == "ali" and not _ali.has(StringName(d["chi"])):
				_ali[StringName(d["chi"])] = Gesti.new()
		for y: Variant in d.values():
			_raccogli(y)


## «inseguito», «nascosto» e «sentiero» contano i secondi di fila, «osservato» e «comando» quelli in tutto
func _misura(c: Dictionary, b: Battaglia) -> void:
	if c["tipo"] == "ali":
		return
	var k: String = JSON.stringify(c)
	var si: bool = false
	match c["tipo"]:
		"inseguito":
			si = _inseguito(c, b)
		"nascosto":
			var tutti: Array[Mezzo] = b.mezzi_di(StringName(c["chi"]))
			si = not tutti.is_empty() and b.mondo.nuvola(tutti[0].pos, _t) > FITTA
		"osservato":
			var io: Aereo = b.giocatore
			var d: Vector3 = b.luogo(StringName(c["cosa"])) - io.pos
			si = io.vivo and Vector2(d.x, d.z).length() < float(c["entro_m"]) and io.avanti().dot(d.normalized()) > IN_VISTA
		"sentiero":
			si = Portaerei.sul_sentiero(b, c)
		"comando":
			si = scattati.has(c["da"]) and b.giocatore.vivo and _fa(StringName(c["quale"]), b.giocatore)
	if si:
		_durate[k] = _durate.get(k, 0.0) + OGNI * Partita.DT
	elif not c["tipo"] in ["osservato", "comando"]:
		_durate[k] = 0.0


## sta schivando: una manovra evasiva del volo arcade in corso, o (col realistico) la sfuggita di lato scritta sui comandi
static func schiva(io: Aereo) -> bool:
	if io.modello is VoloArcade:
		return (io.modello as VoloArcade).manovra != 0
	var c: ComandiVolo = io.comandi
	return c.emergenza and absf(c.rollio) > 0.95 and c.beccheggio > 0.95


## che cosa sta facendo chi gioca. La schivata è il tasto EVADE o il doppio tocco (`schiva`). «su» e «giu» guardano il
## muso, non la quota: chi tiene il dito fermo fa il giro della morte e la quota giusta non la passa mai
static func _fa(quale: StringName, io: Aereo) -> bool:
	var c: ComandiVolo = io.comandi
	match quale:
		&"su": return io.avanti().y > MUSO
		&"giu": return io.avanti().y < -MUSO
		&"schivata": return schiva(io)
	return c.emergenza


static func _inseguito(c: Dictionary, b: Battaglia) -> bool:
	for preda: Aereo in b.in_scena(StringName(c["chi"])):
		for g: String in _nomi(c["da"]):
			for o: Aereo in b.in_scena(StringName(g)):
				var d: Vector3 = o.pos - preda.pos
				var l: float = d.length()
				if l < float(c["entro_m"]) and l > 1.0 and -preda.avanti().dot(d) > IN_CODA * l and -o.avanti().dot(d) > IN_CODA * l:
					return true
	return false


# ---- condizioni ----

static func _soglia(n: float, c: Dictionary) -> bool:
	return (not c.has("almeno") or n >= float(c["almeno"])) and (not c.has("al_massimo") or n <= float(c["al_massimo"]))


static func _fra(n: float, c: Dictionary) -> bool:
	return not is_nan(n) and (not c.has("sotto_m") or n < float(c["sotto_m"])) and (not c.has("sopra_m") or n > float(c["sopra_m"]))


static func _nomi(v: Variant) -> Array:
	return v if v is Array else [v]


func vera(c: Dictionary, b: Battaglia) -> bool:
	match c["tipo"]:
		"tempo":
			return _t >= float(c["secondi"])
		"dopo":
			return scattati.has(c["innesco"]) and _t - scattati[c["innesco"]] >= float(c["secondi"])
		"vivi":
			var n: int = 0
			for g: String in _nomi(c["gruppo"]):
				n += b.vivi(StringName(g))
			return _soglia(n, c)
		"attivi":
			var n: int = 0
			for g: String in _nomi(c["gruppo"]):
				n += b.attivi(StringName(g))
			return _soglia(n, c)
		"ordigni":
			var n: int = 0
			for g: String in _nomi(c["gruppo"]):
				n += b.ordigni_di(StringName(g))
			return _soglia(n, c)
		"abbattuti":
			var n: int = 0
			for g: String in _nomi(c["gruppo"]):
				n += b.abbattuti(StringName(g), StringName(c.get("da", "")))
			return n >= int(c["almeno"])
		"distanza":
			return _fra(b.distanza(StringName(c["a"]), StringName(c["b"])), c)
		"bersagli":
			var n: int = 0
			for x: String in c["elenco"]:
				if b.in_piedi(StringName(x)):
					n += 1
			return _soglia(n, c["in_piedi"])
		"salute":
			return _soglia(b.salute(StringName(c["chi"])), c)
		"obiettivo":
			return stati.get(c["id"], &"") == StringName(c["stato"])
		"esito":
			return esito == StringName(c["stato"])
		"fase":
			return fase == StringName(c["id"])
		"ondata":                                      # un'ondata di una battaglia che non finisce ha fatto quello che poteva: com'è andata?
			var o: Ondate = b.infinita.ondate
			var chi: StringName = StringName(c["id"])
			return o.finita(chi) and o.ultimo[chi].danni <= int(c.get("danni_al_massimo", 1 << 30)) and o.ultimo[chi].tornano >= int(c.get("tornano", 0)) \
					and o.ultimo[chi].tornano <= int(c.get("tornano_al_massimo", 1 << 30))
		"quota":
			return _estremi(b, StringName(c["chi"]), func(m: Mezzo) -> float: return m.pos.y, c, "sotto_m", "sopra_m")
		"velocita":
			return _estremi(b, StringName(c["chi"]), func(m: Mezzo) -> float: return m.vel.length(), c, "al_massimo", "almeno")
		"punta":
			return _punta(b, c)
		"carrello":
			var tutti: Array[Aereo] = b.in_scena(StringName(c["chi"]))
			return not tutti.is_empty() and tutti.all(func(a: Aereo) -> bool: return (a.carrello >= 1.0) == bool(c["giu"]))
		"a_terra":
			var dove: Vector3 = b.luogo(StringName(c["dove"]))
			var tutti: Array[Aereo] = b.in_scena(StringName(c["chi"]))
			return not tutti.is_empty() and tutti.all(func(a: Aereo) -> bool:
				return a.a_terra and Rullaggio.velocita_a_terra(a) < FERMO and Compiti.piano(a.pos, dove) < POSTO)
		"inseguito", "nascosto", "osservato", "sentiero", "comando":
			return _durate.get(JSON.stringify(c), 0.0) >= float(c["secondi"])
		"ali":
			return b.primo_di(StringName(c["chi"])) != null and _ali[StringName(c["chi"])].contati(_t, c["entro_s"]) >= int(c["volte"])
		"ordine":
			return b.elenco.any(func(g: GruppoMissione) -> bool:
				return g.ordinato != Ordini.Ordine.NESSUNO and g.vivi() > 0 and (not c.has("chi") or String(g.nome) in _nomi(c["chi"])) \
					and (not c.has("quale") or Ordini.NOMI[g.ordinato] == StringName(c["quale"])) \
					and (not c.has("contro") or _nomi(c["contro"]).any(func(x: String) -> bool: return x in g.compito.get("gruppi", []) and b.gruppi[StringName(x)].vivi() > 0)))
		"evento":
			var n: int = 0
			for s: Dictionary in successi:
				if _corrisponde(s, c):
					n += 1
			return n >= int(c["almeno"])
		"tutte":
			for x: Dictionary in c["di"]:
				if not vera(x, b):
					return false
			return true
		"una":
			for x: Dictionary in c["di"]:
				if vera(x, b):
					return true
			return false
		"non":
			return not vera(c["di"], b)
	push_error("condizione sconosciuta: %s" % c["tipo"])
	return false


## «sotto» guarda il più basso (o lento), «sopra» il più alto (o veloce), come dice il formato: quota sotto_m/sopra_m,
## velocità al_massimo per il più veloce e almeno per il più lento
func _estremi(b: Battaglia, chi: StringName, misura: Callable, c: Dictionary, sotto: String, sopra: String) -> bool:
	var tutti: Array[Mezzo] = b.mezzi_di(chi)
	if tutti.is_empty():
		return false
	var minimo: float = INF
	var massimo: float = -INF
	for m: Mezzo in tutti:
		minimo = minf(minimo, misura.call(m))
		massimo = maxf(massimo, misura.call(m))
	if sotto == "sotto_m":
		return (not c.has(sotto) or minimo < float(c[sotto])) and (not c.has(sopra) or massimo > float(c[sopra]))
	return (not c.has(sotto) or massimo <= float(c[sotto])) and (not c.has(sopra) or minimo >= float(c[sopra]))


## l'angolo sul piano fra dove va e quel posto, in gradi, + = il posto è a destra
func _punta(b: Battaglia, c: Dictionary) -> bool:
	var tutti: Array[Mezzo] = b.mezzi_di(StringName(c["chi"]))
	var dove: Vector3 = b.luogo(StringName(c["verso"]))
	if tutti.is_empty() or is_inf(dove.x):
		return false
	var v: Vector3 = tutti[0].vel
	var d: Vector3 = dove - tutti[0].pos
	var a: float = Numeri.arcotan2(v.x * d.z - v.z * d.x, v.x * d.x + v.z * d.z) / Numeri.GRADI
	return (not c.has("entro_gradi") or absf(a) <= float(c["entro_gradi"])) and (not c.has("oltre_gradi") or absf(a) > float(c["oltre_gradi"])) \
			and (not c.has("lato") or (c["lato"] == "destra") == (a > 0.0))


# ---- azioni ----

func _azione(a: Dictionary, giro: int, b: Battaglia) -> void:
	match a["tipo"]:
		"radio":
			_radio(a, giro, b)
		"compito":
			b.ordina(StringName(a["gruppo"]), a["compito"])
		"agenti":
			b.schiera.ordina(StringName(a["chi"]), a)
		"entra":
			b.entra(StringName(a["gruppo"]), a.get("accanto", {}), a.get("arriva", {}))
		"ripara":
			b.ripara(StringName(a["chi"]))
		"fase":
			fase = StringName(a["id"])
			b.evento(Evento.Tipo.FASE, b.giocatore.pos).nome = fase
		"ripresa":
			b.ripresa_chiesta = true
		"contraerea":
			var fuoco: bool = a["stato"] == "fuoco"
			for x: Batteria in b.batterie:
				if not a.has("elenco") or String(x.nome) in (a["elenco"] as Array):
					x.accesa = fuoco
					x.fermata = not fuoco
			if fuoco:
				b.sorpresa = false          # l'allarme è suonato: da qui vale la distanza
			if not a.has("elenco"):
				b.tacete = not fuoco        # cessato allarme per tutti: tacciono anche le navi senza pezzi di missione
		"ponte":
			b.per_nave[StringName(a["nave"])].ponte_chiuso = a["stato"] == "chiuso"
		"proteggi":
			b.proteggi(StringName(a["gruppo"]), _t + float(a["secondi"]), a["salute_minima"])
		"abbatti":
			b.abbatti(StringName(a["gruppo"]), int(a.get("quanti", 1 << 30)), a["paracadute"])
		"perde":
			b.perde(StringName(a["gruppo"]), float(a["al_secondo"]))
		"pianta":
			b.pianta(StringName(a["gruppo"]))
		"colpisci":
			for i: int in int(a["colpi"]):
				b.colpisci(StringName(a["bersaglio"]), -1)
		"carica":
			for m: Mezzo in b.mezzi_di(StringName(a["gruppo"])):
				b.carica(m as Aereo, StringName(a["carico"]))
		"nodi":
			if not b.per_nave[StringName(a["nave"])].affonda:
				b.per_nave[StringName(a["nave"])].nodi_ordinati = a["nodi"]
		"sbanda":
			var ferita: Nave = b.per_nave[StringName(a["nave"])]
			ferita.sbanda_voluta = deg_to_rad(a.get("gradi", rad_to_deg(ferita.sbanda_voluta)))
			ferita.appruata_voluta = deg_to_rad(a.get("prua_gradi", rad_to_deg(ferita.appruata_voluta)))
			if a.get("subito", false):
				ferita.sbanda = ferita.sbanda_voluta
				ferita.appruata = ferita.appruata_voluta
		"cannoneggia":
			var contro: Nave = b.per_nave[StringName(a["contro"])] if a["stato"] == "fuoco" else null
			Cannoni.ordina(b.per_nave[StringName(a["nave"])], contro, float(a.get("ogni_s", 20.0)), float(a.get("errore_m", 150.0)), _t, b.caso, a.get("in_aria", false))
		"illumina":
			for x: String in a["elenco"]:
				b.per_nave[StringName(x)].illuminata = a["stato"] == "accese"
		"gesto":
			b.gruppi[StringName(a["gruppo"])].gesto = StringName(a["gesto"])
			b.gruppi[StringName(a["gruppo"])].gesto_da = _t
		"riconosci":
			for m: Mezzo in b.mezzi_di(StringName(a["gruppo"])):
				m.visto_come = &""
		"salto":
			b.salta(a)
		"strumenti":
			for x: String in a.get("spegni", []):
				_strumento(x, 0.0, b)
			for x: String in a.get("accendi", []):
				_strumento(x, 1.0, b)
		_:
			push_error("azione sconosciuta: %s" % a["tipo"])


func _strumento(quale: String, acceso: float, b: Battaglia) -> void:
	var e: Evento = b.evento(Evento.Tipo.STRUMENTO, b.giocatore.pos, b.giocatore.id)
	e.nome = StringName(quale)
	e.forza = acceso


## forza 2 = urgente: passa davanti alle altre. La coda la tiene chi suona la radio
func _radio(a: Dictionary, giro: int, b: Battaglia) -> void:
	var chi: Mezzo = null
	if a.has("da"):
		var suoi: Array[Mezzo] = b.mezzi_di(StringName(a["da"]))
		if suoi.is_empty() and b.vivi(StringName(a["da"])) == 0:
			return
		chi = suoi[0] if not suoi.is_empty() else null      # chi è già tornato a casa parla lo stesso: tace solo chi è caduto
	var battute: Array[StringName] = Campagna.battute(a)
	var e: Evento = b.evento(Evento.Tipo.RADIO, chi.pos if chi != null else b.giocatore.pos, chi.id if chi != null else -1)
	e.nome = battute[giro % battute.size()]
	e.forza = 2.0 if a.get("urgente", false) else 1.0
