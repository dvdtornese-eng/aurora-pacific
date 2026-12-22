class_name ModoLibera
extends RefCounted
## La battaglia libera: due flotte a dodici chilometri, ognuna con i suoi caccia e i suoi bombardieri. Si vince affondando la loro
## portaerei, da soli con le bombe o aprendo la strada ai nostri; si perde la nostra e si ha perso. È l'unico volo libero con carichi.

const NOI: String = "nostra"
const LORO: String = "loro"
const LONTANE: float = 11000.0       ## m fra le due portaerei
const REGGE_LORO: int = 6
const REGGE_NOI: int = 7
const ATTACCHI: int = 4              ## quante volte ripartono i nostri bombardieri finché la loro nave è a galla
const OGNI: float = 75.0             ## s fra un attacco e l'altro
const FLOTTE: Dictionary[String, Dictionary] = {
	"usa": {"portaerei": ["yorktown"], "incrociatore": "minneapolis", "caccia": "fletcher", "arma": "mitragliere_127"},
	"giappone": {"portaerei": ["hiryu", "soryu", "akagi", "kaga"], "incrociatore": "nagara", "caccia": "fubuki", "arma": "mitragliere_25"},
}
const AEREI: Dictionary[String, Dictionary] = {
	"usa": {"caccia": "f6f", "picchia": "sbd", "bomba": "bomba_1000", "silura": "tbf", "siluro": "siluro_mk13"},
	"giappone": {"caccia": "a6m", "picchia": "", "bomba": "", "silura": "b5n", "siluro": "siluro_91"},
}
## il carico di chi gioca, se l'ha chiesto: quello del suo aereo, o quello di tutti
const CARICHI: Dictionary[String, String] = {"sbd": "bomba_1000", "tbf": "siluro_mk13", "b25": "bombe_500_x4", "b5n": "siluro_91", "g4m": "siluro_91",
	"a6m": "bomba_250", "": "bombe_500_100_100"}


static func scrivi(s: Dictionary, caso: Caso) -> Dictionary:
	var noi: String = ScritturaModi.parte_di(s["aereo"])
	var loro: String = ScritturaModi.contro(noi)
	var liv: String = s.get("difficolta", "medio")
	var verso: float = roundf(caso.tra(0.0, 359.0))
	var qui: Array = [0, 0, 0]
	var la: Array = ScritturaModi.punto(qui, verso, LONTANE)
	var io: Dictionary = ScritturaModi.giocatore(s, ScritturaModi.punto(qui, verso, 1800.0, 2300.0), verso)
	if s.get("carico", "pulito") != "pulito":
		io["carico"] = CARICHI.get(s["aereo"], CARICHI[""])
	var na: Dictionary = AEREI[noi]
	var la_loro: Dictionary = AEREI[loro]
	var di_piu: int = {"facile": 0, "difficile": 2}.get(liv, 1)
	var gruppi: Array = [
		ScritturaModi.gruppo("gregario", s["aereo"], noi, 1, {"tipo": "segui", "capo": "giocatore"}, {"livrea": s.get("livrea", ""), "esperienza": "veterano",
			"accanto": {"a": "giocatore", "scarto": [-60, 45, 6]}}),
		ScritturaModi.gruppo("nostri_caccia", na["caccia"], noi, 2, {"tipo": "pattuglia", "centro": "sopra_noi", "raggio_m": 1600, "ingaggia_m": 5000},
			{"pos": ScritturaModi.punto(qui, verso + 90.0, 900.0, 2400.0), "rotta": verso, "velocita": 95, "obbedisce": false}),
		ScritturaModi.gruppo("loro_caccia", la_loro["caccia"], loro, 2 + di_piu, {"tipo": "pattuglia", "centro": "sopra_loro", "raggio_m": 1600, "ingaggia_m": 5200},
			{"pos": ScritturaModi.punto(la, verso, 800.0, 2500.0), "rotta": ScritturaModi.giro(verso + 180.0), "velocita": 95}),
	]
	var inneschi: Array = [ScritturaModi.innesco("via", {"tipo": "tempo", "secondi": 1.0}, [ScritturaModi.radio("libera", "via_carico" if io.has("carico") else "via", "gregario")])]
	# i nostri: ogni volta che un attacco è finito, o dopo un po', ne parte un altro, e la loro portaerei prima o poi affonda se la strada è aperta
	var picchia: bool = na["picchia"] != ""
	var ultimo: String = "via"
	var nostri: Array = []
	for k: int in ATTACCHI:
		var id: String = "attacco%d" % (k + 1)
		var chi: Dictionary = {"tipo": "picchiata", "bersagli": [LORO], "aerei_per_bersaglio": 3, "separa_a_m": 1500, "sgancio_quota_m": 600, "intervallo_s": 4, "errore_m": 75, "uscita": "casa"} if picchia \
			else {"tipo": "silura", "bersagli": [LORO], "aerei_per_bersaglio": 3, "separa_a_m": 3000, "uscita": "casa"}
		gruppi.append(ScritturaModi.gruppo(id, na["picchia"] if picchia else na["silura"], noi, 3, chi, ScritturaModi.dopo({"ruolo": "picchiatore" if picchia else "silurante",
			"formazione": "vic", "obbedisce": false, "carico": na["bomba"] if picchia else na["siluro"]}, [0, 0], 95)))
		inneschi.append(ScritturaModi.innesco("parte_" + id, ScritturaModi.passati(ultimo, 6.0 if k == 0 else OGNI), [ScritturaModi.radio("libera", "nostri_%d" % (k % 2 + 1), "gregario"),
			ScritturaModi.entra(id, NOI, 1500.0, 0.0, 3000.0 if picchia else 500.0)]))
		ultimo = "parte_" + id
		nostri.append(id)
	# i loro: due attacchi alla nostra portaerei, il secondo più grosso
	var attaccanti: Array = []
	for k: int in 2:
		var id: String = "siluranti%d" % (k + 1)
		var q: int = 2 + di_piu + k
		gruppi.append(ScritturaModi.gruppo(id, la_loro["silura"], loro, q, {"tipo": "silura", "bersagli": [NOI], "aerei_per_bersaglio": q, "separa_a_m": 3200, "uscita": "via_loro"},
			ScritturaModi.dopo({"ruolo": "silurante", "formazione": "siluranti_linea", "carico": la_loro["siluro"]}, [0, 0], 84)))
		gruppi.append(ScritturaModi.gruppo("scorta%d" % (k + 1), la_loro["caccia"], loro, 1 + di_piu, {"tipo": "scorta", "gruppo": id, "scarto": [-200, 90, 220], "ingaggia_m": 2400},
			ScritturaModi.dopo({"esperienza": "veterano" if k == 1 else "normale"}, [0, 0], 95)))
		var gradi: float = verso - 100.0 + caso.tra(-35.0, 35.0) * (1.0 if k == 0 else -1.0)
		inneschi.append(ScritturaModi.innesco("arrivano%d" % (k + 1), ScritturaModi.passati("via", 40.0 + 110.0 * k), [ScritturaModi.radio("libera", "siluranti", "gregario", true),
			ScritturaModi.entra(id, NOI, 7000.0, gradi, 500.0), ScritturaModi.entra("scorta%d" % (k + 1), NOI, 7300.0, gradi + 2.0, 900.0)]))
		attaccanti.append_array([id, "scorta%d" % (k + 1)])
	var affondata: Dictionary = ScritturaModi.caduto(LORO)
	inneschi.append(ScritturaModi.innesco("in_fiamme", {"tipo": "salute", "chi": LORO, "al_massimo": 0.5}, [ScritturaModi.radio("libera", "in_fiamme", "gregario")]))
	inneschi.append(ScritturaModi.innesco("nostra_presa", {"tipo": "evento", "evento": "NAVE_COLPITA", "chi": NOI, "almeno": 1}, [ScritturaModi.radio("libera", "nostra_presa", "gregario", true)]))
	inneschi.append(ScritturaModi.innesco("affonda", affondata, [ScritturaModi.radio("libera", "affonda", "gregario", true)]))
	inneschi.append(ScritturaModi.innesco("tardi", {"tipo": "tempo", "secondi": 540.0}, []))
	var fn: Dictionary = FLOTTE[noi]
	var fl: Dictionary = FLOTTE[loro]
	var perso: Dictionary = ScritturaModi.una([ScritturaModi.caduto("giocatore"), ScritturaModi.caduto(NOI), ScritturaModi.passati("tardi", 0.0)])
	return {
		"teatro": "mare", "ambiente": ScritturaModi.ambiente(ScritturaModi.uno([&"op3-m3", &"op3-s1", &"op2-m3", &"op8-m2"], caso)), "durata_prevista_s": [180, 540],
		"area": {"centro": [(la[0] as float) * 0.5, (la[2] as float) * 0.5], "raggio_m": 16000, "tetto_m": 5500, "richiamo": "libera.radio.torna"},
		"regole": {"attaccanti_sul_giocatore_max": 2},
		"punti": {"casa": ScritturaModi.punto(qui, verso + 180.0, 6000.0, 1500.0), "sopra_noi": ScritturaModi.punto(qui, 0.0, 0.0, 2400.0),
			"sopra_loro": ScritturaModi.punto(la, 0.0, 0.0, 2500.0), "via_loro": ScritturaModi.punto(la, verso, 6000.0, 1500.0)},
		"giocatore": io, "gruppi": gruppi,
		"navi": _flotta(NOI, noi, fn, ScritturaModi.uno(fn["portaerei"], caso), qui, verso, REGGE_NOI) + _flotta(LORO, loro, fl, ScritturaModi.uno(fl["portaerei"], caso), la, ScritturaModi.giro(verso + 90.0), REGGE_LORO),
		"bersagli": [],
		"contraerea": _cannoni(NOI, noi, fn["arma"], 0.05) + _cannoni(LORO, loro, fl["arma"], 0.10),
		"obiettivi": [
			{"id": "affonda", "genere": "principale", "testo": "libera.obiettivo.affonda", "segna": [LORO], "riesce": affondata, "fallisce": perso},
			{"id": "difendi", "genere": "dinamico", "testo": "libera.obiettivo.difendi", "segna": attaccanti, "quando": ScritturaModi.passati("arrivano1", 0.0),
				"riesce": ScritturaModi.tutte([ScritturaModi.passati("arrivano2", 1.0), ScritturaModi.finiti(["siluranti1", "siluranti2"])]), "fallisce": ScritturaModi.caduto(NOI)}],
		"esito": {"vittoria": {"se": {"tipo": "obiettivo", "id": "affonda", "stato": "riuscito"}, "attesa_s": 14},
			"sconfitta": {"se": {"tipo": "obiettivo", "id": "affonda", "stato": "fallito"}, "attesa_s": 8}},
		"stelle": [
			{"testo": "libera.stella.1", "se": {"tipo": "obiettivo", "id": "affonda", "stato": "riuscito"}},
			{"testo": "libera.stella.2", "se": ScritturaModi.non({"tipo": "evento", "evento": "NAVE_COLPITA", "chi": NOI, "almeno": 1})},
			{"testo": "libera.stella.3", "se": {"tipo": "vivi", "gruppo": "gregario", "almeno": 1}}],
		"inneschi": inneschi,
	}


static func _flotta(id: String, parte: String, f: Dictionary, portaerei: String, dove: Array, rotta: float, regge: int) -> Array:
	var r: Array = [{"id": id, "tipo": portaerei, "classe": "portaerei", "parte": parte, "pos": dove, "rotta": rotta, "nodi": 14, "resiste": regge, "compito": {"tipo": "naviga", "schiva_m": 0}}]
	for v: Array in [["incrociatore", f["incrociatore"], "incrociatore", 40.0, 1300.0], ["caccia_a", f["caccia"], "cacciatorpediniere", 130.0, 1200.0], ["caccia_b", f["caccia"], "cacciatorpediniere", 250.0, 1400.0]]:
		r.append({"id": "%s_%s" % [id, v[0]], "tipo": v[1], "classe": v[2], "parte": parte, "pos": ScritturaModi.punto(dove, rotta + v[3], v[4]), "rotta": rotta, "nodi": 14, "compito": {"tipo": "naviga", "schiva_m": 0}})
	return r


static func _cannoni(id: String, parte: String, arma: String, efficacia: float) -> Array:
	return [{"id": "fuoco_" + id, "parte": parte, "nave": id, "arma": arma, "portata_m": 2000, "efficacia": efficacia},
		{"id": "fuoco_%s_incrociatore" % id, "parte": parte, "nave": id + "_incrociatore", "arma": "cannone_navale_127", "portata_m": 4500, "efficacia": efficacia}]
