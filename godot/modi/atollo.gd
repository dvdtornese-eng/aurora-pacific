class_name ModoAtollo
extends RefCounted
## La battaglia infinita: una laguna con due flotte, due basi, un convoglio, caccia e bombardieri di tutte e due le parti. Chi gioca fa
## quello che vuole (difendere le navi, duellare, colpire a terra) e la battaglia si rigenera da sola finché non smette lui o non cade.
## Lo scenario (isola, luce, posti, navi, edifici) è un file di dati/modi/: per un'occasione se ne scrive un altro (scenari.json), qui
## non si tocca niente. Chi arriva e quando lo decide Infinita (nucleo/missione/infinita.gd) con il mazzo scritto qui sotto.

const CARTELLA: String = "res://dati/modi/"
const NOSTRA: String = "nostra"
const MAI: float = 1.0e9
const AEREI: Dictionary[String, Dictionary] = {
	"usa": {"caccia": ["f6f", "f4u", "p38"], "assi": ["f4u", "p38"], "picchia": "sbd", "bomba": "bomba_1000", "silura": "tbf", "siluro": "siluro_mk13", "bombarda": "b25", "bombe": "bombe_500_x4"},
	"giappone": {"caccia": ["a6m", "ki43", "a6m"], "assi": ["j2m", "a6m"], "picchia": "d4y", "bomba": "bomba_250", "silura": "b6n", "siluro": "siluro_91", "bombarda": "g4m", "bombe": "bombe_250_250"},
}
## stelle del debriefing: episodi vinti
const STELLE: Array[int] = [3, 8, 15]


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


static func scenario(nome: String) -> Dictionary:
	var d: Dictionary = _leggi(nome)
	return _sopra(scenario(d["da"]), d) if d.has("da") else d


## i cambi di un'occasione sopra lo scenario da cui parte: le tabelle si fondono, il resto si sostituisce
static func _sopra(base: Dictionary, cambi: Dictionary) -> Dictionary:
	var r: Dictionary = base.duplicate(true)
	for k: String in cambi:
		r[k] = _sopra(r[k], cambi[k]) if r.get(k) is Dictionary and cambi[k] is Dictionary else cambi[k]
	return r


static func _leggi(nome: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(CARTELLA + nome + ".json"))


static func scrivi(s: Dictionary, caso: Caso) -> Dictionary:
	if not s.has("scenario"):
		s["scenario"] = scenario_di(Time.get_date_string_from_system(true))
	var q: Dictionary = scenario(s["scenario"])
	var noi: String = ScritturaModi.parte_di(s["aereo"])
	var loro: String = ScritturaModi.contro(noi)
	var amb: Dictionary = (q["ambiente"] as Dictionary).merged(ScritturaModi.uno(q["cieli"], caso), true)
	var via: Dictionary = q["partenza"]
	var io: Dictionary = ScritturaModi.giocatore(s, ScritturaModi.in_chiaro(amb, via["pos"], via["rotta"], Vector3.ZERO), via["rotta"])
	if s.get("carico", "pulito") != "pulito":
		io["carico"] = ModoLibera.CARICHI.get(s["aereo"], ModoLibera.CARICHI[""])
	var navi: Array = []
	var cannoni: Array = []
	var agenti: Array = _flotte(q, noi, loro, caso, navi, cannoni) + _a_terra(q, noi, loro)
	for lato: String in ["noi", "loro"]:
		var parte: String = noi if lato == "noi" else loro
		for c: Dictionary in q["cannoni"][lato]:
			var x: Dictionary = c.merged({"parte": parte})
			if x["arma"] == "mitragliere":
				x["arma"] = q["navi"][parte]["arma"]
			cannoni.append(x)
	var edifici: Array = []
	for v: Array in [["base_loro", loro], ["porto_loro", loro], ["base_noi", noi]]:
		for x: Dictionary in q[v[0]]:
			edifici.append(x.merged({"parte": v[1]}))
	var episodi: Array = _episodi(q)
	var obiettivi: Array = []
	for e: Dictionary in episodi:
		obiettivi.append({"id": e["id"], "genere": "principale", "testo": "atollo.obiettivo." + e["id"], "segna": e["segna"],
			"quando": ScritturaModi.passati(e["id"], 0.0), "riesce": e["riesce"], "fallisce": e["fallisce"]})
		for k: String in ["segna", "riesce", "fallisce"]:
			e.erase(k)
	var caduto: Dictionary = ScritturaModi.caduto("giocatore")
	# in fondo: finché c'è un episodio aperto, segni e riquadro parlano di quello
	obiettivi.append({"id": "resisti", "genere": "principale", "testo": "atollo.obiettivo.resisti", "segna": [], "riesce": {"tipo": "tempo", "secondi": MAI}, "fallisce": caduto})
	return {
		"teatro": q["luogo"], "ambiente": amb, "durata_prevista_s": [300, 3600],
		"area": (q["area"] as Dictionary).merged({"richiamo": "atollo.radio.torna"}),
		"regole": {"attaccanti_sul_giocatore_max": 2},
		"punti": q["punti"], "giocatore": io, "gruppi": _gruppi(s, noi, loro, q["quota_caccia_m"]), "navi": navi, "bersagli": edifici, "contraerea": cannoni, "agenti": agenti,
		"obiettivi": obiettivi,
		"esito": {"vittoria": {"se": {"tipo": "tempo", "secondi": MAI}, "attesa_s": 1}, "sconfitta": {"se": caduto, "attesa_s": 7}},
		"stelle": range(1, 4).map(func(n: int) -> Dictionary: return {"testo": "atollo.stella.%d" % n, "se": {"tipo": "tempo", "secondi": MAI}}),
		"inneschi": [ScritturaModi.innesco("via", {"tipo": "tempo", "secondi": 1.0}, [{"tipo": "contraerea", "stato": "fuoco"}, ScritturaModi.radio("atollo", "via", "gregario")])],
		"infinita": {"quota_massima_m": q["quota_caccia_m"], "piste": {"difesa": 12.0, "attacco": 26.0}, "strati": _strati(), "cacciatori": {"gruppi": ["cacciatori", "altri_cacciatori", "terzi_cacciatori"], "quanti": [2, 0.3, 4], "attorno": "giocatore", "m": 2300, "su": 30, "largo": 100, "subito": {"m": 1700, "su": 40, "largo": 18},
				"radio": ["atollo.radio.cacciatori_1", "atollo.radio.cacciatori_2"]},
			"terra": {"torna_s": 110}, "valgono": {"assi": 300}, "nave_persa": ["atollo.radio.nave_persa"], "episodi": episodi, "ricarica_s": 25.0, "riarmato": ["atollo.radio.riarmato"]},
	}


## la guerra sulle isole: carri, jeep, cannoni e mezzi da sbarco che fanno da soli (nucleo/agenti/)
static func _a_terra(q: Dictionary, noi: String, loro: String) -> Array:
	var tutti: Array = []
	for lato: String in ["noi", "loro"]:
		for v: Dictionary in q.get("agenti", {}).get(lato, []):
			tutti.append(v.merged({"parte": noi if lato == "noi" else loro}))
	return tutti


## le navi delle due parti, i loro cannoni e chi le comanda (voci «nave» e «sbarco» degli agenti): la missione dà le acque, il resto lo fanno loro
static func _flotte(q: Dictionary, noi: String, loro: String, caso: Caso, navi: Array, cannoni: Array) -> Array:
	var a: Dictionary = q["navi"][noi]
	var b: Dictionary = q["navi"][loro]
	var f: Dictionary = q["flotta"]
	# squadra → [id, modello, classe, bombe]. La prima guida le altre
	var chi: Dictionary = {
		"noi": [[NOSTRA, ScritturaModi.uno(a["portaerei"], caso), "portaerei", 18], ["nostra_a", a["incrociatore"], "incrociatore", 9], ["nostra_b", a["caccia"], "cacciatorpediniere", 6]],
		"truppe_noi": [["nostro_carico", a["trasporto"], "trasporto", 8]],
		"loro": [["ammiraglia", b["ammiraglia"][0], b["ammiraglia"][1], 7], ["loro_a", b["incrociatore"], "incrociatore", 5], ["loro_b", b["caccia"], "cacciatorpediniere", 3]],
		"truppe_loro": [["loro_truppe", b["trasporto"], "trasporto", 4]],
		"convoglio": [["carico_1", b["trasporto"], "trasporto", 2], ["carico_2", b["petroliera"], "petroliera", 2], ["carico_3", b["trasporto"], "trasporto", 2], ["scorta_convoglio", b["caccia"], "cacciatorpediniere", 3]],
	}
	var voci: Array = []
	for nome: String in chi:
		var v: Dictionary = f[nome]
		var parte: String = noi if nome in ["noi", "truppe_noi"] else loro
		var qui: Array = v["inizio"]
		var i: int = 0
		for x: Array in chi[nome]:
			var posto: Array = v.get("posti", [[0, 0]])[i]
			var p: Array = ScritturaModi.punto(ScritturaModi.punto([qui[0], 0, qui[1]], v["rotta"], posto[0]), v["rotta"] + 90.0, posto[1])
			navi.append({"id": x[0], "tipo": x[1], "classe": x[2], "parte": parte, "pos": p.map(func(n: float) -> float: return roundf(n)), "rotta": v["rotta"], "nodi": 0 if v["compito"] == "sbarca" else v["nodi"], "resiste": x[3],
				"compito": {"tipo": "naviga", "schiva_m": 0 if x[2] in ["trasporto", "petroliera"] else (2500 if x[2] == "portaerei" else 900)}})
			if x[2] in ["portaerei", "corazzata"]:
				cannoni.append({"id": "mitragliere_" + x[0], "parte": parte, "nave": x[0], "arma": q["navi"][parte]["arma"], "portata_m": 1800, "efficacia": 0.05})
			if x[2] in ["incrociatore", "cacciatorpediniere"]:
				cannoni.append({"id": "cannoni_" + x[0], "parte": parte, "nave": x[0], "arma": "cannone_navale_127", "portata_m": 4200, "efficacia": 0.04})
			i += 1
		var voce: Dictionary = v.merged({"id": "flotta_" + nome, "cosa": "nave", "parte": parte, "navi": chi[nome].map(func(x: Array) -> String: return x[0])})
		voci.append(voce)
	return voci


## tutti i gruppi che la regia può mettere in volo: all'inizio aspettano, e quanti sono lo decide lei ogni volta
static func _gruppi(s: Dictionary, noi: String, loro: String, quota: float) -> Array:
	var na: Dictionary = AEREI[noi]
	var la: Dictionary = AEREI[loro]
	var r: Array = [ScritturaModi.compagno(s, noi).merged(ScritturaModi.dopo({}, [0, 0], 105), true)]
	r[0].erase("accanto")
	for v: Array in [
			["caccia_nostri", na["caccia"][0], noi, "caccia", "", {"tipo": "pattuglia", "centro": "mischia", "raggio_m": 1500, "ingaggia_m": 3800}],
			["caccia_loro", la["caccia"][0], loro, "caccia", "", {"tipo": "pattuglia", "centro": "mischia", "raggio_m": 1200, "ingaggia_m": 3800}],
			["cacciatori", la["caccia"][0], loro, "caccia", "", {"tipo": "attacca", "gruppi": ["giocatore", "gregario"], "stile": "duello"}],
			["altri_cacciatori", la["caccia"][-1], loro, "caccia", "", {"tipo": "attacca", "gruppi": ["giocatore", "gregario"], "stile": "duello"}],
			["terzi_cacciatori", la["caccia"][0], loro, "caccia", "", {"tipo": "attacca", "gruppi": ["giocatore", "gregario"], "stile": "duello"}],
			["assi", la["assi"][0], loro, "caccia", "", {"tipo": "attacca", "gruppi": ["giocatore", "gregario"], "stile": "duello"}],
			["siluranti", la["silura"], loro, "silurante", la["siluro"], {"tipo": "silura", "bersagli": [NOSTRA], "aerei_per_bersaglio": 6, "separa_a_m": 3200, "uscita": "casa_loro"}],
			["scorta_siluranti", la["caccia"][0], loro, "caccia", "", {"tipo": "scorta", "gruppo": "siluranti", "scarto": [-200, 90, 220], "ingaggia_m": 2400}],
			["bombardieri", la["bombarda"], loro, "bombardiere", la["bombe"], {"tipo": "bombarda", "bersagli": ["casa_munizioni"], "aerei_per_bersaglio": 6, "separa_a_m": 0, "uscita": "casa_loro", "errore_m": 90}],
			["scorta_bombardieri", la["caccia"][0], loro, "caccia", "", {"tipo": "scorta", "gruppo": "bombardieri", "scarto": [-200, 90, 220], "ingaggia_m": 2600}],
			["tuffatori", la["picchia"], loro, "picchiatore", la["bomba"], {"tipo": "picchiata", "bersagli": ["nostra_a"], "aerei_per_bersaglio": 6, "separa_a_m": 1500, "sgancio_quota_m": 600, "intervallo_s": 4, "errore_m": 45, "uscita": "casa_loro"}],
			["nostri_picchia", na["picchia"], noi, "picchiatore", na["bomba"], {"tipo": "picchiata", "bersagli": ["ammiraglia"], "aerei_per_bersaglio": 6, "separa_a_m": 1500, "sgancio_quota_m": 600, "intervallo_s": 4, "errore_m": 34, "uscita": "casa_noi"}],
			["nostri_siluri", na["silura"], noi, "silurante", na["siluro"], {"tipo": "silura", "bersagli": ["carico_1", "carico_2"], "aerei_per_bersaglio": 2, "separa_a_m": 3200, "uscita": "casa_noi"}]]:
		var g: Dictionary = ScritturaModi.gruppo(v[0], v[1], v[2], 2, v[5], ScritturaModi.dopo({"ruolo": v[3], "esperienza": "asso" if v[0] == "assi" else "normale"}, [0, 0], 95 if v[3] == "caccia" else 86))
		if v[3] == "caccia":
			g["quota_massima_m"] = quota
		if v[4] != "":
			g["carico"] = v[4]
			g["formazione"] = "siluranti_linea" if v[3] == "silurante" else ("chutai" if v[3] == "bombardiere" else "vic")
		if v[2] == noi:
			g["obbedisce"] = v[0] == "gregario"
		r.append(g)
	return r


## chi c'è sempre: quando non ne resta nessuno, dopo la pausa ne arrivano di nuovi
static func _strati() -> Array:
	return [
		{"gruppo": "gregario", "quanti": [1, 0, 1], "attorno": "giocatore", "m": 2600, "su": 30, "dalla": "casa_noi", "largo": 40, "pausa_s": [0, 0]},
		{"gruppo": "caccia_nostri", "quanti": [2, 0.15, 3], "attorno": "mischia", "m": 3300, "su": 50, "dalla": "casa_noi", "largo": 40, "pausa_s": [10, 22]},
		{"gruppo": "caccia_loro", "quanti": [3, 0.25, 5], "attorno": "mischia", "m": 3400, "su": 30, "dalla": "casa_loro", "largo": 45, "pausa_s": [6, 14]},
	]


## il mazzo. `difesa` = il nemico fa qualcosa, `attacco` = tocca a noi: ne è aperto uno per parte, chi gioca sceglie a quale badare
static func _episodi(q: Dictionary) -> Array:
	var eten: Array = q["base_loro"].map(func(x: Dictionary) -> String: return x["id"])
	var porto: Array = q["porto_loro"].map(func(x: Dictionary) -> String: return x["id"])
	var casa: Array = q["base_noi"].map(func(x: Dictionary) -> String: return x["id"])
	var r: Array = [
		{"id": "siluranti", "pista": "difesa", "peso": 3, "punti": 1200, "posti": 3, "servono": [NOSTRA], "ripara": [NOSTRA], "segna": ["siluranti"],
			"entrano": [_arriva("siluranti", [2, 0.45, 5], NOSTRA, 5000, 380), _arriva("scorta_siluranti", [1, 0.25, 3], NOSTRA, 5200, 520)],
			"riesce": _respinti("siluranti", ScritturaModi.non(ScritturaModi.caduto(NOSTRA))), "fallisce": ScritturaModi.una([ScritturaModi.caduto(NOSTRA), ScritturaModi.passati("siluranti", 240.0)])},
		{"id": "bombardieri", "pista": "difesa", "peso": 3, "punti": 1200, "posti": 4, "servono": ["casa_munizioni"], "segna": ["bombardieri"],
			"entrano": [_arriva("bombardieri", [3, 0.35, 6], "spiaggia_noi", 5200, 120), _arriva("scorta_bombardieri", [1, 0.25, 3], "spiaggia_noi", 5400, 150)],
			"riesce": _respinti("bombardieri", {"tipo": "bersagli", "elenco": casa, "in_piedi": {"almeno": 2}}),
			"fallisce": ScritturaModi.una([{"tipo": "bersagli", "elenco": casa, "in_piedi": {"al_massimo": 1}}, ScritturaModi.passati("bombardieri", 260.0)])},
		{"id": "tuffatori", "pista": "difesa", "peso": 2, "punti": 1200, "posti": 4, "dal_grado": 2, "servono": ["nostra_a"], "ripara": ["nostra_a"], "segna": ["tuffatori"],
			"entrano": [_arriva("tuffatori", [3, 0.35, 5], "nostra_a", 5500, 2600)],
			"riesce": _respinti("tuffatori", ScritturaModi.non(ScritturaModi.caduto("nostra_a"))), "fallisce": ScritturaModi.una([ScritturaModi.caduto("nostra_a"), ScritturaModi.passati("tuffatori", 240.0)])},
		{"id": "assi", "pista": "difesa", "peso": 2, "punti": 900, "posti": 2, "segna": ["assi"],
			"entrano": [{"gruppo": "assi", "quanti": [1, 0.25, 3], "attorno": "giocatore", "m": 3300, "su": 80, "largo": 70, "dalla": "casa_loro", "esperti": true}],
			"riesce": ScritturaModi.tutte([ScritturaModi.passati("assi", 2.0), ScritturaModi.finiti(["assi"])]), "fallisce": ScritturaModi.passati("assi", 170.0)},
		# i mezzi da sbarco si fermano a mitraglia: si riesce quando non ne resta uno in acqua. Il tempo è meno di quello che
		# ci mettono ad andare e tornare alla nave: se no chi rientra a bordo conterebbe come affondato
		{"id": "sbarco", "pista": "difesa", "peso": 4, "punti": 1200, "posti": 0, "servono": ["loro_truppe"], "corrono": ["mezzi_loro", 2], "segna": ["mezzi_loro"],
			"riesce": {"tipo": "vivi", "gruppo": "mezzi_loro", "al_massimo": 0}, "fallisce": ScritturaModi.passati("sbarco", 110.0)},
		{"id": "carri", "pista": "attacco", "peso": 3, "punti": 1200, "posti": 0, "agenti": {"presidio": [2, 9], "sbarcati": [1, 9]}, "segna": ["presidio"],
			"riesce": {"tipo": "vivi", "gruppo": "presidio", "al_massimo": 0}, "fallisce": ScritturaModi.passati("carri", 200.0)},
		{"id": "squadra", "pista": "attacco", "peso": 4, "punti": 1500, "posti": 2, "servono": ["ammiraglia"], "segna": ["nostri_picchia", "ammiraglia"],
			"entrano": [_arriva("nostri_picchia", [3, 0.2, 4], "ammiraglia", 5500, 2700, "casa_noi")],
			"riesce": ScritturaModi.caduto("ammiraglia"),
			"fallisce": ScritturaModi.una([ScritturaModi.tutte([ScritturaModi.passati("squadra", 5.0), ScritturaModi.finiti(["nostri_picchia"]), {"tipo": "ordigni", "gruppo": ["nostri_picchia", "giocatore"], "al_massimo": 0}, ScritturaModi.passati("squadra", 150.0)]), ScritturaModi.passati("squadra", 260.0)])},
		{"id": "convoglio", "pista": "attacco", "peso": 4, "punti": 1500, "posti": 2, "servono": ["carico_1", "carico_2"], "segna": ["carico_1", "carico_2"],
			"entrano": [_arriva("nostri_siluri", [3, 0.2, 4], "carico_1", 5200, 420, "casa_noi")],
			"riesce": {"tipo": "vivi", "gruppo": ["carico_1", "carico_2"], "al_massimo": 0}, "fallisce": ScritturaModi.passati("convoglio", 260.0)},
	]
	# tre o quattro bersagli per volta, sempre gli stessi insieme: si capisce subito che cosa manca. I nostri ne prendono qualcuno, il resto tocca a chi gioca
	for v: Array in [["pista", eten.slice(0, 3)], ["hangar", eten.slice(3, 7)], ["porto", porto]]:
		r.append({"id": v[0], "pista": "attacco", "peso": 2, "punti": 1200, "posti": 2, "servono": v[1], "segna": v[1],
			"entrano": [_arriva("nostri_picchia", [2, 0.15, 3], v[1][0], 5500, 2700, "casa_noi").merged({"compito": {"tipo": "picchiata", "bersagli": v[1], "aerei_per_bersaglio": 1, "separa_a_m": 1500,
				"sgancio_quota_m": 600, "intervallo_s": 4, "errore_m": 40, "uscita": "casa_noi"}})],
			"riesce": {"tipo": "bersagli", "elenco": v[1], "in_piedi": {"al_massimo": 0}}, "fallisce": ScritturaModi.passati(v[0], 240.0)})
	for e: Dictionary in r:
		e["via"] = ["atollo.radio.%s_1" % e["id"], "atollo.radio.%s_2" % e["id"]]
		e["bene"] = ["atollo.radio.bene_1", "atollo.radio.bene_2", "atollo.radio.bene_3"]
		e["male"] = ["atollo.radio.male_1", "atollo.radio.male_2"]
	return r


static func _arriva(gruppo: String, quanti: Array, attorno: String, m: float, su: float, dalla: String = "casa_loro") -> Dictionary:
	return {"gruppo": gruppo, "quanti": quanti, "attorno": attorno, "m": m, "su": su, "dalla": dalla, "largo": 55}


## respinti: non ce n'è più, le loro bombe sono cadute, e ciò che difendevamo c'è ancora
static func _respinti(gruppo: String, salvo: Dictionary) -> Dictionary:
	return ScritturaModi.tutte([ScritturaModi.passati(gruppo, 3.0), ScritturaModi.finiti([gruppo]), {"tipo": "ordigni", "gruppo": gruppo, "al_massimo": 0}, salvo])


static func stelle(episodi: int) -> Array:
	return STELLE.map(func(n: int) -> bool: return episodi >= n)
