class_name ModoAtollo
extends RefCounted
## La battaglia aperta: Midway, 4 giugno 1942, sempre lo stesso schieramento (Davide, 23/12). Due flotte lontane che non si vedono, l'isola in
## mezzo, e ogni mezzo col suo compito: chi bombarda le stazioni, chi l'aeroporto, chi le navi, chi difende, chi sbarca. Chi gioca fa quello che
## vuole e la battaglia va avanti da sola finché non smette lui o non cade.
## Lo schieramento è un file di dati/modi/ (midway.json): cambiarlo, o farne un altro per un'altra isola, non tocca questo codice, che lo
## traduce in una missione come le altre. Chi parte e quando lo decide Ondate, che cosa chiedere a chi gioca Infinita (nucleo/missione/).

const CARTELLA: String = "res://dati/modi/"
const MAI: float = 1.0e9
## stelle del debriefing: episodi vinti
const STELLE: Array[int] = [3, 8, 15]
const ELIDE: Dictionary[String, String] = {"it": "la %s", "fr": "le %s"}      ## davanti a una vocale l'articolo si accorcia
const MITRAGLIERE: Dictionary[String, String] = {"usa": "mitragliere_127", "giappone": "mitragliere_25"}
const RUOLI: Dictionary[String, String] = {"bombarda": "bombardiere", "picchiata": "picchiatore", "silura": "silurante", "mitraglia": "caccia", "atterra": "bombardiere",
	"ricognizione": "bombardiere"}
const SCHIERATI: Dictionary[String, String] = {"bombarda": "vic", "picchiata": "vic", "silura": "siluranti_linea", "mitraglia": "sezione", "atterra": "sezione",
	"ricognizione": "sezione"}
## chi vola da solo e riesce se arriva in fondo vivo, non se colpisce qualcosa
const DA_SOLI: Array[String] = ["atterra", "ricognizione"]
const ACCANTO: Array = [64.0, 19.0, 6.0]       ## Gregario.ACCANTO, scritto qui: a nominare Gregario il menu si porterebbe dietro la battaglia

## lo scenario cambiato nello studio (Bozza): finché c'è, la battaglia aperta con quel nome si fa con quello
static var mio: Dictionary = {}
## il giorno che decide l'occasione («AAAA-MM-GG»); vuoto = oggi. Le prove lo fissano: non devono cambiare esito secondo il calendario
static var giorno: String = ""


## lo scenario di quel giorno («AAAA-MM-GG»)
static func scenario_di(data: String, elenco: Dictionary = {}) -> String:
	var s: Dictionary = elenco if not elenco.is_empty() else _leggi("scenari")
	var g: String = data.substr(5)
	for o: Dictionary in s["occasioni"]:
		var dal: String = o["dal"]
		var al: String = o["al"]
		if (g >= dal and g <= al) if dal <= al else (g >= dal or g <= al):
			return o["scenario"]
	return s["di_sempre"]


## quello che si gioca adesso: il menu ne scrive la riga, la partita lo schiera
static func di_oggi() -> String:
	return scenario_di(giorno if giorno != "" else Time.get_date_string_from_system(true))


static func scenario(nome: String) -> Dictionary:
	if not mio.is_empty() and mio["id"] == nome:
		return mio.duplicate(true)
	var d: Dictionary = _leggi(nome)
	return SceneSalvate.sopra(nome, _sopra(scenario(d["da"]), d) if d.has("da") else d)      # ciò che è stato salvato nella Regia


## i cambi di un'occasione sopra lo scenario da cui parte: le tabelle si fondono, il resto si sostituisce; un elenco con «+» davanti al
## nome si aggiunge in fondo a quello che c'è
static func _sopra(base: Dictionary, cambi: Dictionary) -> Dictionary:
	var r: Dictionary = base.duplicate(true)
	for k: String in cambi:
		if k.begins_with("+"):
			r[k.substr(1)] = (r.get(k.substr(1), []) as Array) + (cambi[k] as Array)
			continue
		r[k] = _sopra(r[k], cambi[k]) if r.get(k) is Dictionary and cambi[k] is Dictionary else cambi[k]
	return r


static func _leggi(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + nome + ".json"))


## i tipi di aerei di questa battaglia: dove lo scenario scrive «@nome» si prende il prossimo di quella rosa (`rose`), senza ripetersi finché
## ce n'è. Ogni battaglia riparte da dove si era fermata quella di prima (`mano`): in poche partite si vedono tutti, e in una sola non se ne
## scaricano né se ne tengono in memoria troppi
static func coi_tipi(q: Dictionary, loro: String, mano: int) -> Dictionary:
	var rose: Dictionary = q.get("rose", {})
	var usi: Dictionary[String, int] = {}
	for x: Variant in [q["ondate"], q["ronde"], q["cacciatori"][loro], q["assi"][loro]]:
		_conta_rose(x, usi)
	var prossimi: Dictionary[String, int] = {}
	for nome: String in usi:
		prossimi[nome] = posmod(mano * usi[nome], (rose[nome] as Array).size())
	for k: String in ["ondate", "ronde"]:
		q[k] = _vesti(q[k], rose, prossimi)
	for k: String in ["cacciatori", "assi"]:      # quelli della parte di chi gioca non vengono a cercarlo: non si contano e non si vestono
		q[k][loro] = _vesti(q[k][loro], rose, prossimi)
	return q


static func _conta_rose(v: Variant, usi: Dictionary[String, int]) -> void:
	if v is String and (v as String).begins_with("@"):
		var nome: String = (v as String).substr(1)
		usi[nome] = usi.get(nome, 0) + 1
	elif v is Array or v is Dictionary:
		for x: Variant in (v if v is Array else (v as Dictionary).values()):
			_conta_rose(x, usi)


static func _vesti(v: Variant, rose: Dictionary, prossimi: Dictionary[String, int]) -> Variant:
	if v is String and (v as String).begins_with("@"):
		var nome: String = (v as String).substr(1)
		var rosa: Array = rose[nome]
		prossimi[nome] += 1
		return rosa[(prossimi[nome] - 1) % rosa.size()]
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _vesti(x, rose, prossimi))
	if v is Dictionary:
		var r: Dictionary = {}
		for k: Variant in v:
			r[k] = _vesti(v[k], rose, prossimi)
		return r
	return v


static func scrivi(s: Dictionary, caso: Caso) -> Dictionary:
	if not s.has("scenario"):
		s["scenario"] = di_oggi()
	var noi: String = ScritturaModi.parte_di(s["aereo"])
	var loro: String = ScritturaModi.contro(noi)
	var q: Dictionary = coi_tipi(scenario(s["scenario"]), loro, int(s.get("mano", s["seme"])))
	if s.get("computer", false):
		q = _sul_computer(q)
	var amb: Dictionary = q["ambiente"]
	if q.has("cieli"):
		amb = amb.merged(ScritturaModi.uno(q["cieli"], caso), true)
	var via: Dictionary = q["partenza"][noi]
	var io: Dictionary = ScritturaModi.giocatore(s, ScritturaModi.in_chiaro(amb, via["pos"], via["rotta"], Vector3.ZERO), via["rotta"])
	if s.get("carico", "pulito") != "pulito":
		io["carico"] = ModoLibera.CARICHI.get(s["aereo"], ModoLibera.CARICHI[""])
	var navi: Array = []
	var cannoni: Array = (q["cannoni"] as Array).duplicate()
	var agenti: Array = _flotte(q, navi, cannoni) + _sommergibili(q, navi) + (q["a_terra"] as Array)
	var episodi: Array = _episodi(q, noi, loro)
	var obiettivi: Array = []
	for e: Dictionary in episodi:
		obiettivi.append({"id": e["id"], "genere": "principale", "testo": "atollo.obiettivo." + e["id"], "segna": e["segna"],
			"quando": ScritturaModi.passati(e["id"], 0.0), "riesce": e["riesce"], "fallisce": e["fallisce"]})
		for k: String in ["segna", "riesce", "fallisce"]:
			e.erase(k)
	var caduto: Dictionary = ScritturaModi.caduto("giocatore")
	# in fondo: finché c'è un episodio aperto, segni e riquadro parlano di quello
	obiettivi.append({"id": "resisti", "genere": "principale", "testo": "atollo.obiettivo.resisti", "in_attesa": true, "segna": [], "riesce": {"tipo": "tempo", "secondi": MAI}, "fallisce": caduto})
	return {
		"teatro": q["luogo"], "ambiente": amb, "durata_prevista_s": [300, 3600],
		"area": (q["area"] as Dictionary).merged({"richiamo": "atollo.radio.torna"}),
		"regole": {"attaccanti_sul_giocatore_max": 2, "bombe_giocatore": q["bombe_giocatore"]},
		"punti": q["punti"], "luoghi": q.get("luoghi", []), "giocatore": io, "gruppi": _gruppi(s, q, noi, loro), "navi": navi, "bersagli": q["edifici"], "contraerea": cannoni, "agenti": agenti,
		"obiettivi": obiettivi,
		"esito": {"vittoria": {"se": {"tipo": "tempo", "secondi": MAI}, "attesa_s": 1}, "sconfitta": {"se": caduto, "attesa_s": 7}},
		"stelle": range(1, 4).map(func(n: int) -> Dictionary: return {"testo": "atollo.stella.%d" % n, "se": {"tipo": "tempo", "secondi": MAI}}),
		"inneschi": [ScritturaModi.innesco("via", {"tipo": "tempo", "secondi": 1.0}, [{"tipo": "contraerea", "stato": "fuoco"}, ScritturaModi.radio("atollo", "via_" + noi, "gregario")])],
		"infinita": _regia(q, noi, loro, episodi),
	}


## sul computer c'è posto per più aerei che sul telefono: tetto più alto e ondate più fitte (Davide, 29/12)
static func _sul_computer(q: Dictionary) -> Dictionary:
	var c: Dictionary = q.get("computer", {})
	if c.is_empty():
		return q
	var ondate: Dictionary = {}
	for parte: String in q["ondate"]:
		var o: Dictionary = q["ondate"][parte]
		ondate[parte] = o.merged({"ogni_s": c["ogni_s"], "in_volo_insieme": int(o["in_volo_insieme"]) + int(c["in_volo_insieme"])}, true)
	return q.merged({"tetto_aerei": c["tetto_aerei"], "ondate": ondate}, true)


static func _regia(q: Dictionary, noi: String, loro: String, episodi: Array) -> Dictionary:
	var case: Dictionary = {}
	for f: Dictionary in q["flotte"]:
		for n: Dictionary in f["navi"]:
			if n["classe"] == "portaerei":
				case[n["id"]] = f["id"]
	case.merge(q["piste"])
	return {
		"tetto_aerei": q["tetto_aerei"], "fetta_nemica": q.get("fetta_nemica", 0.0), "quota_massima_m": q["quota_caccia_m"], "piste": q["fronti"], "facoltativi": true,
		"case": case, "ondate": q["ondate"], "ronde": q["ronde"], "traversate": _traversate(q, noi, loro),
		"strati": [{"gruppo": "gregario", "quanti": [1, 0, 1], "da": q["cacciatori"][noi]["da"], "m": 2600, "su": 30, "largo": 40, "pausa_s": [0, 0]}],
		"cacciatori": {"gruppi": ["cacciatori", "altri_cacciatori", "terzi_cacciatori"], "quanti": q["cacciatori"][loro]["quanti"], "da": q["cacciatori"][loro]["da"], "m": 2300, "su": 30, "largo": 100,
			"subito": {"m": 1700, "su": 40, "largo": 18}, "radio": ["atollo.radio.cacciatori_1", "atollo.radio.cacciatori_2"]},
		"terra": {"torna_s": 110}, "valgono": {"assi": 300}, "nave_persa": ["atollo.radio.nave_persa"], "episodi": episodi, "riarmato": ["atollo.radio.riarmato"],
	}


## le grandi formazioni di bombardieri di passaggio, una per parte a turno: la prima è dei nemici di chi gioca. L'aereo è quello di un'ondata
## che c'è già (`come`): un tipo in più resterebbe in memoria anche sul telefono
static func _traversate(q: Dictionary, noi: String, loro: String) -> Dictionary:
	if not q.has("traversate"):
		return {}
	var r: Dictionary = (q["traversate"] as Dictionary).duplicate()
	var giro: Array = []
	for parte: String in [loro, noi]:
		var x: Dictionary = r[parte]
		var come: Array = (q["ondate"][parte]["giro"] as Array).filter(func(o: Dictionary) -> bool: return o["id"] == x["come"])
		giro.append(x.merged({"parte": parte, "tipo": come[0]["tipo"] if not come.is_empty() else q["rose"]["pesanti_" + parte][0]}))      # dalla Regia un'ondata si può togliere
		r.erase(parte)
	return r.merged({"giro": giro})


## le navi, i loro cannoni e chi le comanda (voci «nave» degli agenti): lo scenario dà le acque, il resto lo fanno loro. La prima di ogni flotta guida
static func _flotte(q: Dictionary, navi: Array, cannoni: Array) -> Array:
	var voci: Array = []
	for f: Dictionary in q["flotte"]:
		for x: Dictionary in f["navi"]:
			var p: Array = ScritturaModi.punto(ScritturaModi.punto([f["inizio"][0], 0, f["inizio"][1]], f["rotta"], x["posto"][0]), f["rotta"] + 90.0, x["posto"][1])
			var classe: String = x["classe"]
			navi.append({"id": x["id"], "tipo": x["tipo"], "classe": classe, "parte": f["parte"], "pos": p.map(func(n: float) -> float: return roundf(n)), "rotta": f["rotta"],
				"nodi": 0 if f["compito"] == "sbarca" else f["nodi"], "resiste": x["resiste"],
				"compito": {"tipo": "naviga", "schiva_m": 0 if classe in ["trasporto", "petroliera"] else f.get("schiva_m", 2500 if classe == "portaerei" else 900)}})
			if f.has("vira_m"):                  # due flotte in poco mare: tutte virano allo stesso modo, più strette del vero
				navi[-1]["vira_m"] = f["vira_m"]
			if x.has("nomi"):                    # il nome sullo schermo è il suo, non quello del modello; quella che la sostituisce ha il prossimo
				navi[-1].merge({"nomi": x["nomi"], "insegna": (x["nomi"][0] as String).to_upper()})
			if x.has("presa"):                   # all'inizio brucia già: tante bombe le ha prese prima che chi gioca arrivasse
				navi[-1]["presa"] = x["presa"]
			# armate per tipo: portaerei, corazzate e incrociatori hanno pesanti e leggere; i cacciatorpediniere americani i 127 (tirano anche
			# in alto), quelli giapponesi solo le mitragliere [DA VERIFICARE]. Affondata la nave, il suo fuoco finisce (Batteria)
			var grande: bool = classe in ["portaerei", "corazzata", "incrociatore"]
			if grande or (classe == "cacciatorpediniere" and f["parte"] == "giappone"):
				cannoni.append({"id": "mitragliere_" + x["id"], "parte": f["parte"], "nave": x["id"], "arma": MITRAGLIERE[f["parte"]], "portata_m": 1800, "efficacia": 0.02, "respiro": 2})
			if grande or (classe == "cacciatorpediniere" and f["parte"] == "usa"):
				cannoni.append({"id": "cannoni_" + x["id"], "parte": f["parte"], "nave": x["id"], "arma": "cannone_navale_127", "portata_m": 4200, "efficacia": 0.015})
		voci.append(f.merged({"id": "flotta_" + f["id"], "cosa": "nave", "navi": f["navi"].map(func(x: Dictionary) -> String: return x["id"]),
			"posti": f["navi"].map(func(x: Dictionary) -> Array: return x["posto"])}, true))
	return voci


## i sommergibili: navi anche loro (danni, affondamento, vista), ma li muove Sommergibili. `immerso`: comincia già a quota periscopio
static func _sommergibili(q: Dictionary, navi: Array) -> Array:
	var voci: Array = []
	for x: Dictionary in q.get("sommergibili", []):
		navi.append({"id": x["id"], "tipo": x["tipo"], "classe": "sommergibile", "parte": x["parte"], "pos": [x["pos"][0], 0, x["pos"][1]],
			"rotta": x["rotta"], "nodi": 10, "resiste": x["resiste"], "compito": {"tipo": "naviga", "schiva_m": 0},
			"nomi": x["nomi"], "insegna": (x["nomi"][0] as String).to_upper()})
		voci.append({"id": "sommergibile_" + x["id"], "cosa": "sommergibile", "parte": x["parte"], "navi": [x["id"]], "punto": x["punto"],
			"immerso": x.get("immerso", false), "rinasce_s": x.get("rinasce_s", 240)})
	return voci


## tutti i gruppi che possono volare: all'inizio aspettano (uno per gruppo, per averne pronto il modello), e quanti sono si decide ogni volta
static func _gruppi(s: Dictionary, q: Dictionary, noi: String, loro: String) -> Array:
	# il compagno è già lì, un po' davanti (Davide, 17/12). Aspettava che si liberasse un posto in aria: arrivava dopo un minuto e mezzo
	var r: Array = [ScritturaModi.compagno(s, noi).merged({"gregario": true, "accanto": {"a": "giocatore", "scarto": ACCANTO}}, true)]
	for parte: String in q["ondate"]:
		for o: Dictionary in q["ondate"][parte]["giro"]:
			var g: Dictionary = _gruppo(o["id"], o["tipo"], parte, {}, q, o["compito"] == "mitraglia")
			g["ruolo"] = RUOLI[o["compito"]]
			g["formazione"] = SCHIERATI[o["compito"]]
			if o.has("carico"):
				g["carico"] = o["carico"]
				g["velocita"] = o.get("velocita", 86)
			r.append(g)
			if o.has("scorta"):
				r.append(_gruppo("scorta_" + o["id"], o["scorta"]["tipo"], parte, {"tipo": "scorta", "gruppo": o["id"], "scarto": [-200, 90, 180], "ingaggia_m": 2400}, q, o["quota_m"] < q["quota_caccia_m"] * 1.5))
			if o.has("insidia"):                 # chi viene a cercarlo, quando si chiede a chi gioca di scortarlo
				r.append(_gruppo("insidia_" + o["id"], o["insidia"]["tipo"], ScritturaModi.contro(parte), {"tipo": "attacca", "gruppi": [o["id"], "giocatore", "gregario"], "stile": "duello"}, q, true))
	for x: Dictionary in _traversate(q, noi, loro).get("giro", []):
		var g: Dictionary = _gruppo(x["id"], x["tipo"], x["parte"], {}, q, false)
		g.merge({"ruolo": "bombardiere", "formazione": x["formazione"], "velocita": x["velocita"]}, true)
		r.append(g)
	for v: Dictionary in q["ronde"]:
		r.append(_gruppo(v["id"], v["tipo"], v["parte"], {"tipo": "pattuglia", "centro": v["dove"], "raggio_m": v["raggio_m"], "ingaggia_m": 4500}, q, true))
	for nome: String in ["cacciatori", "altri_cacciatori", "terzi_cacciatori", "assi"]:
		var chi: Dictionary = (q["assi"] if nome == "assi" else q["cacciatori"])[loro]
		var g: Dictionary = _gruppo(nome, (chi.get("altri", {}) as Dictionary).get(nome, chi["tipo"]), loro, {"tipo": "attacca", "gruppi": ["giocatore", "gregario"], "stile": "duello"}, q, true)
		if nome == "assi":
			g["esperienza"] = "asso"
		r.append(g)
	for g: Dictionary in r:
		if g["parte"] == noi:
			g["obbedisce"] = g["id"] == "gregario"      # gli altri hanno il loro compito
	return r


static func _gruppo(id: String, tipo: String, parte: String, compito: Dictionary, q: Dictionary, bassi: bool) -> Dictionary:
	var g: Dictionary = ScritturaModi.gruppo(id, tipo, parte, 1, compito if not compito.is_empty() else {"tipo": "rientra", "verso": "midway"}, ScritturaModi.dopo({}, [0, 0], 95))
	if bassi:
		g["quota_massima_m"] = q["quota_caccia_m"]
	return g


## il mazzo. Ogni fronte (`fronti` dello scenario) ne tiene aperto uno: chi gioca vede dove sono e sceglie a quale badare, o a nessuno. Ogni
## ondata ne porta due, uno per chi la deve fermare (`difesa`) e uno per chi la deve accompagnare (`scorta`); gli altri li dice lo scenario (`episodi`)
static func _episodi(q: Dictionary, noi: String, loro: String) -> Array:
	var r: Array = []
	for o: Dictionary in q["ondate"][loro]["giro"]:
		var id: String = "ferma_" + o["id"]
		var bene: Dictionary = {"tipo": "ondata", "id": o["id"], "danni_al_massimo": 1} if not o["compito"] in DA_SOLI else {"tipo": "ondata", "id": o["id"], "tornano_al_massimo": 0}
		r.append({"id": id, "pista": "difesa", "peso": 3, "punti": 1200, "ondata": o["id"], "dove": o["bersagli"][0], "dove_va": true, "segna": [o["id"]], "ripara": o["bersagli"] if o["contro"] == "navi" else [], "almeno_aerei": _almeno(o),
			"riesce": bene, "fallisce": ScritturaModi.una([ScritturaModi.tutte([{"tipo": "ondata", "id": o["id"]}, ScritturaModi.non(bene)]), ScritturaModi.passati(id, 300.0)])})
	for o: Dictionary in q["ondate"][noi]["giro"]:
		var id: String = "scorta_" + o["id"]
		var bene: Dictionary = {"tipo": "ondata", "id": o["id"], "tornano": maxi(int(o["quanti"][0]) - 1, 1)}
		var e: Dictionary = {"id": id, "pista": "scorta", "peso": o.get("peso", 3), "punti": 1200, "ondata": o["id"], "dove": o["id"], "segna": [o["id"]], "almeno_aerei": _almeno(o),
			"riesce": bene, "fallisce": ScritturaModi.una([ScritturaModi.tutte([{"tipo": "ondata", "id": o["id"]}, ScritturaModi.non(bene)]), ScritturaModi.passati(id, 300.0)])}
		if o.has("insidia"):
			e.merge({"gruppo": "insidia_" + o["id"], "quanti": o["insidia"]["quanti"], "da": o["insidia"]["da"], "m": 2600, "su": 60, "largo": 60})
		r.append(e)
	r.append({"id": "assi", "pista": "difesa", "peso": 1, "dal_s": 60, "punti": 900, "segna": ["assi"], "gruppo": "assi", "quanti": q["assi"][loro]["quanti"], "da": q["cacciatori"][loro]["da"], "m": 3300, "su": 80, "largo": 70,
		"riesce": ScritturaModi.tutte([ScritturaModi.passati("assi", 2.0), ScritturaModi.finiti(["assi"])]), "fallisce": ScritturaModi.passati("assi", 170.0)})
	for e: Dictionary in q["episodi"][noi]:
		if e["che"] != "affonda" or (e["su"] as Array).size() > 1:
			r.append(_dello_scenario(e))
			continue
		var nomi: Array = _nomi(q, e["su"][0])
		for k: int in nomi.size():                 # affondata la Akagi non si chiede più di affondare la Akagi: la nave che arriva al suo posto ha il suo obiettivo
			r.append(_dello_scenario(e.merged({"nome": nomi[k]} if k == 0 else {"id": "%s_%d" % [e["id"], k + 1], "nome": nomi[k], "subito": false}, true)))
	for e: Dictionary in r:
		var frasi: String = e.get("frasi", _frasi_di(q, e))
		e["via"] = ["atollo.radio.%s_1" % frasi, "atollo.radio.%s_2" % frasi]
		e["bene"] = ["atollo.radio.bene_1", "atollo.radio.bene_2", "atollo.radio.bene_3"]
		e["male"] = ["atollo.radio.male_1", "atollo.radio.male_2"]
	return r


## i nomi di una nave dello scenario: il suo e quelli di chi la sostituirà
static func _nomi(q: Dictionary, nave: String) -> Array:
	for f: Dictionary in q["flotte"]:
		for x: Dictionary in f["navi"]:
			if x["id"] == nave:
				return x.get("nomi", [nave.capitalize()])
	return [nave.capitalize()]


## quanti aerei deve avere ancora un'ondata perché valga la pena parlarne: un trasporto e un ricognitore volano da soli
static func _almeno(o: Dictionary) -> int:
	return 1 if o["compito"] in DA_SOLI else 2


## un episodio scritto nello scenario: «affonda» (navi), «distruggi» (edifici o una squadra di terra), «difendi» (una squadra di terra deve arrivare a tanti)
static func _dello_scenario(e: Dictionary) -> Dictionary:
	var r: Dictionary = e.duplicate(true)
	var su: Array = e["su"]
	r["dove"] = e.get("dove", su[0])
	r["segna"] = su
	r["fallisce"] = ScritturaModi.passati(e["id"], e["entro_s"])
	match e["che"]:
		"affonda":
			r["servono"] = su
			r["riesce"] = {"tipo": "vivi", "gruppo": su, "al_massimo": 0}
		"distruggi_edifici":
			r["servono"] = su
			r["riesce"] = {"tipo": "bersagli", "elenco": su, "in_piedi": {"al_massimo": 0}}
		"distruggi_squadra":
			r["riesce"] = {"tipo": "vivi", "gruppo": su[0], "al_massimo": 0}
		"difendi_squadra":
			r["riesce"] = {"tipo": "vivi", "gruppo": su[0], "almeno": e["almeno"]}
	return r


## il testo di un'ondata dipende da che cosa fa e contro chi: «ferma_silura», «scorta_bombarda»…
static func _frasi_di(q: Dictionary, e: Dictionary) -> String:
	if not e.has("ondata"):
		return e["id"]
	for parte: String in q["ondate"]:
		for o: Dictionary in q["ondate"][parte]["giro"]:
			if o["id"] == e["ondata"]:
				return "%s_%s%s" % [(e["id"] as String).get_slice("_", 0), o["compito"], "_navi" if o["compito"] == "bombarda" and o["contro"] == "navi" else ""]
	return e["id"]


## i testi degli obiettivi di questo scenario, dai modelli di testi.json: ogni ondata ha il suo obiettivo ma le frasi sono poche, e «Affonda la %s» prende il nome della nave
static func testi_obiettivi(d: Dictionary, frasi: Dictionary) -> Dictionary:
	var q: Dictionary = scenario(d["scelte"]["scenario"])
	var r: Dictionary = {}
	for k: String in q.get("testi", {}):      # un'occasione ha le sue parole: prendono il posto di quelle di sempre
		r["atollo." + k] = q["testi"][k]
	frasi = frasi.merged(q.get("testi", {}), true)
	for e: Dictionary in d["infinita"]["episodi"]:
		var chiave: String = "obiettivo.%s" % (e["frasi"] if e.has("frasi") else _frasi_di(q, e))
		if not e.has("nome"):
			r["atollo.obiettivo." + e["id"]] = frasi[chiave]
			continue
		var t: Dictionary = {}
		for lingua: String in frasi[chiave]:
			var frase: String = frasi[chiave][lingua]
			if ELIDE.has(lingua) and (e["nome"] as String)[0] in "AEIOU":
				frase = frase.replace(ELIDE[lingua], "l'%s")      # «Affonda l'Astoria»
			t[lingua] = frase % e["nome"]
		r["atollo.obiettivo." + e["id"]] = t
	return r


## la riga sotto il nome nel menu, se lo scenario di oggi ne ha una sua («» = vale quella di sempre)
static func riga_del_menu(lingua: String) -> String:
	return ((_leggi(di_oggi()).get("testi", {}) as Dictionary).get("menu", {}) as Dictionary).get(lingua, "")


static func stelle(episodi: int) -> Array:
	return STELLE.map(func(n: int) -> bool: return episodi >= n)
