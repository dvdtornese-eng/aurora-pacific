class_name Compagni
extends RefCounted
## I compagni di squadriglia che la carriera ricorda. Regole e campi sono quelli di `src/squadriglia.js` del gioco web:
## { id, n nome, a abbattuti, v voli, s stato (0 in forma, 1 ferito, 2 caduto), r voli che mancano a un ferito }.
## Gli americani stanno in «squadra» e «reclute» e sono gli stessi nei due giochi; i giapponesi, che il web non tiene a parte,
## in godot.giappone. Una sola cosa cambia dal web: chi muore non lo decide un numero a caso ma il volo (il paracadute si è aperto o no).
## Contano solo le missioni vinte: una persa si rigioca, e i suoi caduti con lei. Nomi inventati, non di persone reali.

const INSIEME: int = 3            ## quanti volano col giocatore
const VIVI_MAX: int = 8
const CADUTI_MAX: int = 12
const RECUPERO: int = 2           ## voli che salta chi si è lanciato
const GRADI: Array[int] = [0, 3, 8, 15, 30]   ## abbattuti per ogni grado, i nomi sono in RegoleCarriera.NOMI_GRADO
const GIAPPONE: String = "giappone"
## chi comanda non è un compagno: è un personaggio della missione
const COMANDANTI: Array[String] = ["capo", "comandante", "guida", "testa"]
const COGNOMI: Array[String] = ["DUNN", "HALE", "MORENO", "NOVAK", "BRANDT", "OKAFOR", "KOWALSKI", "LINDQVIST", "RYAN", "COSTA", "WHITLOCK",
	"TANAKA", "MERCER", "DELANEY", "HOLLIS", "VARGA", "PRUITT", "SANTORO", "BECKER", "IVERSEN", "MCCABE", "ROSSI", "THORNE", "GALLO", "PARISH",
	"KEMP", "LOWELL", "ORTIZ", "FINCH", "DRAKE"]
const INIZIALI: String = "JRWTBCDHMEFGLPSA"
const COGNOMI_GIAPPONE: Array[String] = ["ENDO", "HAYASHI", "MORI", "ABE", "NAKAJIMA", "SATO", "TAKEDA", "HARA", "SUGIURA", "KIMURA", "YAMADA",
	"ISHII", "OGAWA", "MAEDA", "SHIMIZU", "UEDA", "MATSUMOTO", "INOUE", "HASEGAWA", "KONDO", "ARAI", "NOMURA", "UCHIDA"]
const INIZIALI_GIAPPONE: String = "HKMSTYNIAR"


static func grado(abbattuti: int) -> int:
	var i: int = 0
	while i + 1 < GRADI.size() and abbattuti >= GRADI[i + 1]:
		i += 1
	return i


## i posti dei compagni in una missione, come [gruppo, posto]: gli aerei uguali a quello del giocatore e dalla sua parte, nell'ordine in
## cui la missione li mette in volo, senza chi li guida
static func posti(missione: Dictionary) -> Array[Array]:
	var r: Array[Array] = []
	if not missione.has("giocatore"):
		return r
	var io: Dictionary = missione["giocatore"]
	var guidano: Array = []
	var seguono: Array = []
	for g: Dictionary in missione.get("gruppi", []):
		var compito: Dictionary = g.get("compito", {})
		if compito.get("tipo", "") == "segui":
			seguono.append(g["id"])
			guidano.append(compito.get("capo", ""))
	for g: Dictionary in missione.get("gruppi", []):
		if g.get("parte", "") != io.get("parte", "") or g["tipo"] != io["tipo"] or COMANDANTI.has(g["id"]) \
				or (guidano.has(g["id"]) and not seguono.has(g["id"])):
			continue
		for k: int in int(g.get("quanti", 1)):
			if r.size() < INSIEME:
				r.append([String(g["id"]), k])
	return r


## dove stanno i compagni di una parte: un dizionario con «squadra» e «reclute»
static func registro(c: Dictionary, parte: String) -> Dictionary:
	if parte != GIAPPONE:
		return c
	var blocco: Dictionary = c.get_or_add(DocumentoCarriera.CHIAVE, {})
	return blocco.get_or_add(GIAPPONE, {"squadra": [], "reclute": 0})


## chi vola nella missione, un pilota per posto: i più esperti in forma, e se mancano ne arrivano di nuovi. Cambia `c`: al briefing si
## passa una copia, alla fine del volo la carriera da scrivere; con la stessa carriera i nomi sono gli stessi
static func assegna(c: Dictionary, missione: Dictionary) -> Array[Dictionary]:
	var quanti: int = posti(missione).size()
	var pronti: Array[Dictionary] = []
	if quanti == 0:
		return pronti
	var parte: String = missione["giocatore"].get("parte", "")
	var dove: Dictionary = registro(c, parte)
	pronti.assign((dove["squadra"] as Array).filter(func(p: Dictionary) -> bool: return p["s"] == 0 or (p["s"] == 1 and p["r"] <= 0)))
	pronti.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["a"] > y["a"] if x["a"] != y["a"] else x["id"] < y["id"])
	pronti.resize(mini(quanti, pronti.size()))
	while pronti.size() < quanti:
		pronti.append(_nuovo(dove, parte == GIAPPONE))
	return pronti


## la missione è vinta: chi ha volato conta voli e abbattimenti, chi si è lanciato torna ferito, chi non si è lanciato è caduto.
## `volati` = resoconto()["compagni"]: { gruppo, posto, abbattuti, vivo, salvo }. Torna le notizie per il debriefing:
## { tipo (caduto, ferito, promosso), nome, grado }
static func chiudi_volo(c: Dictionary, missione: Dictionary, volati: Array) -> Array[Dictionary]:
	var notizie: Array[Dictionary] = []
	var dei_posti: Array[Array] = posti(missione)
	if dei_posti.is_empty() or volati.is_empty():
		return notizie
	var piloti: Array[Dictionary] = assegna(c, missione)
	var dove: Dictionary = registro(c, missione["giocatore"].get("parte", ""))
	for p: Dictionary in dove["squadra"]:
		if p["s"] == 1 and p["r"] > 0:
			p["r"] -= 1
			p["s"] = int(p["r"] > 0)
	for i: int in piloti.size():
		var p: Dictionary = piloti[i]
		var suoi: Array = volati.filter(func(v: Dictionary) -> bool: return v["gruppo"] == dei_posti[i][0] and v["posto"] == dei_posti[i][1])
		if suoi.is_empty():               # la missione non l'ha mai messo in volo
			continue
		var volo: Dictionary = suoi[0]
		var prima: int = grado(p["a"])
		p["v"] += 1
		p["a"] += int(volo["abbattuti"])
		if not volo["vivo"]:
			p["s"] = 1 if volo["salvo"] else 2
			p["r"] = RECUPERO if volo["salvo"] else 0
			notizie.append({"tipo": "ferito" if volo["salvo"] else "caduto", "nome": p["n"], "grado": grado(p["a"])})
		elif grado(p["a"]) > prima:
			notizie.append({"tipo": "promosso", "nome": p["n"], "grado": grado(p["a"])})
	_sfoltisci(dove, piloti)
	return notizie


## { "vivi": prima i più esperti, "caduti": prima gli ultimi } per il libretto del pilota
static func elenco(c: Dictionary, parte: String) -> Dictionary:
	var tutti: Array = c["squadra"] if parte != GIAPPONE else c.get(DocumentoCarriera.CHIAVE, {}).get(GIAPPONE, {}).get("squadra", [])
	var vivi: Array = tutti.filter(func(p: Dictionary) -> bool: return p["s"] != 2)
	var caduti: Array = tutti.filter(func(p: Dictionary) -> bool: return p["s"] == 2)
	vivi.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["a"] > y["a"] if x["a"] != y["a"] else x["id"] < y["id"])
	caduti.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["id"] > y["id"])
	return {"vivi": vivi, "caduti": caduti}


## i giapponesi del blocco «godot», ripuliti con le stesse regole degli altri
static func pulisci(d: Variant) -> Dictionary:
	return _due_voci(Carriera.pulisci(d))


static func unisci(a: Variant, b: Variant) -> Dictionary:
	return _due_voci(Carriera.unisci(a, b))


static func _due_voci(c: Variant) -> Dictionary:
	return {"squadra": [], "reclute": 0} if c == null else {"squadra": c["squadra"], "reclute": c["reclute"]}


static func _nuovo(dove: Dictionary, giapponese: bool) -> Dictionary:
	var cognomi: Array[String] = COGNOMI_GIAPPONE if giapponese else COGNOMI
	var iniziali: String = INIZIALI_GIAPPONE if giapponese else INIZIALI
	var k: int = dove["reclute"]
	dove["reclute"] = k + 1
	var nome: String = ""
	for j: int in 60:
		nome = "%s. %s" % [iniziali[(k + j * 3) % iniziali.length()], cognomi[(k * 7 + 3 + j) % cognomi.size()]]
		if not (dove["squadra"] as Array).any(func(p: Dictionary) -> bool: return p["n"] == nome):
			break
	var p: Dictionary = {"id": k + 1, "n": nome, "a": 0, "v": 0, "s": 0, "r": 0}
	(dove["squadra"] as Array).append(p)
	return p


# restano i caduti più recenti e i vivi più esperti; chi ha appena volato non si toglie
static func _sfoltisci(dove: Dictionary, piloti: Array[Dictionary]) -> void:
	var due: Dictionary = {"vivi": [], "caduti": []}
	for p: Dictionary in dove["squadra"]:
		(due["caduti" if p["s"] == 2 else "vivi"] as Array).append(p)
	(due["vivi"] as Array).sort_custom(func(x: Dictionary, y: Dictionary) -> bool:
		if piloti.has(x) != piloti.has(y):
			return piloti.has(x)
		if x["a"] != y["a"]:
			return x["a"] > y["a"]
		return x["v"] > y["v"] if x["v"] != y["v"] else x["id"] < y["id"])
	(due["caduti"] as Array).sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x["id"] > y["id"])
	var restano: Array = (due["vivi"] as Array).slice(0, VIVI_MAX) + (due["caduti"] as Array).slice(0, CADUTI_MAX)
	dove["squadra"] = (dove["squadra"] as Array).filter(func(p: Dictionary) -> bool: return restano.has(p))
