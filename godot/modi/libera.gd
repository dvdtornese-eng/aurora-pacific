class_name ModoLibera
extends RefCounted
## La battaglia libera: due flotte a dodici chilometri, ognuna con i suoi caccia e i suoi bombardieri. Si vince affondando la loro
## portaerei, da soli con le bombe o aprendo la strada ai nostri; si perde la nostra e si ha perso. È l'unico volo libero con carichi.
## A nord delle flotte c'è l'atollo di Midway, dove si combatte a terra per conto suo (agenti, nucleo/agenti/): non decide l'esito.

const NOI: String = "nostra"
const LORO: String = "loro"
const LONTANE: float = 11000.0       ## m fra le due portaerei
const ISOLA: Array = [-2500, 0, 0]   ## l'isola Sand di Midway, nella sua mappa
const DALL_ISOLA: float = 4500.0     ## m a sud dell'isola: la linea delle flotte, in acqua fonda
## bombe che affondano la loro portaerei: un siluro vale tre, e chi vola per il Giappone attacca coi siluri
const REGGE_LORO: Dictionary[String, int] = {"usa": 5, "giappone": 6}
const REGGE_NOI: int = 16            ## sei siluri su otto: i primi due attacchi da soli, a difficoltà media, non bastano
const LORO_ATTACCHI: Array[float] = [65.0, 165.0, 330.0]     ## s: quando arrivano sulla nostra
const LUNGHE: float = 150.0          ## s: dopo, basta averne abbattuto uno
const SCHIVA: float = 2500.0
const ATTACCHI: int = 7              ## quante volte ripartono i nostri bombardieri finché la loro nave è a galla
const OGNI: float = 60.0             ## s fra un attacco e l'altro
const FLOTTE: Dictionary[String, Dictionary] = {
	"usa": {"portaerei": ["yorktown"], "incrociatore": "minneapolis", "caccia": "sims", "arma": "mitragliere_127"},
	"giappone": {"portaerei": ["hiryu", "soryu", "akagi", "kaga"], "incrociatore": "nagara", "caccia": "fubuki", "arma": "mitragliere_25"},
}
const AEREI: Dictionary[String, Dictionary] = {
	"usa": {"caccia": "f6f", "picchia": "sbd", "bomba": "bomba_1000", "silura": "tbf", "siluro": "siluro_mk13"},
	"giappone": {"caccia": "a6m", "picchia": "", "bomba": "", "silura": "b5n", "siluro": "siluro_91"},
}
## il carico di chi gioca, se l'ha chiesto: quello del suo aereo, o quello di tutti
const CARICHI: Dictionary[String, String] = {"sbd": "bomba_1000", "tbf": "siluro_mk13", "tbd": "siluro_mk13", "f4f": "bombe_100_100",
	"p38": "bombe_500_500", "p51": "bombe_500_500", "pby": "bombe_500_500", "p40": "bomba_500", "b25": "bombe_500_x4", "b26": "bombe_500_x4",
	"b17": "bombe_500_x4", "f4u": "razzi_x8", "f6f": "razzi_x6", "p47": "razzi_x8",
	"b5n": "siluro_91", "b6n": "siluro_91", "g4m": "siluro_91", "g3m": "bombe_250_250", "ki21": "bombe_250_250", "ki43": "bombe_250_250",
	"a6m": "bomba_250", "d3a": "bomba_250", "d4y": "bomba_250", "a5m": "bombe_60_60", "j2m": "bombe_60_60", "j7w": "bombe_60_60", "": "bombe_500_100_100"}


static func scrivi(s: Dictionary, caso: Caso) -> Dictionary:
	var noi: String = ScritturaModi.parte_di(s["aereo"])
	var loro: String = ScritturaModi.contro(noi)
	var liv: String = s.get("difficolta", "medio")
	var verso: float = 90.0 if caso.numero() < 0.5 else 270.0      # le flotte corrono da est a ovest, lungo l'isola
	var qui: Array = ScritturaModi.punto(ScritturaModi.punto(ISOLA, 180.0, DALL_ISOLA), verso + 180.0, LONTANE * 0.5)
	var la: Array = ScritturaModi.punto(qui, verso, LONTANE)
	var io: Dictionary = ScritturaModi.giocatore(s, ScritturaModi.punto(qui, verso, 1800.0, 2300.0), verso)
	if s.get("carico", "pulito") != "pulito":
		io["carico"] = CARICHI.get(s["aereo"], CARICHI[""])
	var na: Dictionary = AEREI[noi]
	var la_loro: Dictionary = AEREI[loro]
	var di_piu: int = {"facile": 0, "difficile": 2}.get(liv, 1)
	# chi vola con lo Zero ha davanti aerei più veloci e corazzati: uno di meno, e piloti più verdi (come nel dogfight)
	var in_guardia: int = (1 if noi == "giappone" else 2) + di_piu
	var verdi: String = "novellino" if noi == "giappone" else "normale"
	var gruppi: Array = [
		ScritturaModi.compagno(s, noi),
		ScritturaModi.gruppo("nostri_caccia", na["caccia"], noi, 2, {"tipo": "scorta", "gruppo": "giocatore", "scarto": [-140, -70, 60], "ingaggia_m": 3000},
			{"accanto": {"a": "giocatore", "scarto": [-140, -70, 60]}, "obbedisce": false}),
		ScritturaModi.gruppo("loro_caccia", la_loro["caccia"], loro, in_guardia, {"tipo": "pattuglia", "centro": "sopra_loro", "raggio_m": 1600, "ingaggia_m": 5200},
			{"esperienza": verdi, "pos": ScritturaModi.punto(la, verso, 800.0, 2500.0), "rotta": ScritturaModi.giro(verso + 180.0), "velocita": 95}),
	]
	var inneschi: Array = [ScritturaModi.innesco("via", {"tipo": "tempo", "secondi": 1.0}, [ScritturaModi.radio("libera", "via_carico" if io.has("carico") else "via", "gregario")])]
	# i nostri partono quando la strada è aperta: i loro caccia fuori gioco (o almeno uno, se si va per le lunghe), o la nave già ferita da chi gioca. Poi ne parte un gruppo al minuto
	inneschi.append(ScritturaModi.fuga("loro_caccia", "via", "via_loro"))
	var aperta: Dictionary = ScritturaModi.tutte([ScritturaModi.passati("via", 6.0), ScritturaModi.una([ScritturaModi.finiti(["loro_caccia"]), {"tipo": "salute", "chi": LORO, "al_massimo": 0.7},
		ScritturaModi.tutte([ScritturaModi.passati("via", LUNGHE), {"tipo": "abbattuti", "gruppo": "loro_caccia", "almeno": 1}])])])
	var picchia: bool = na["picchia"] != ""
	var ultimo: String = ""
	var nostri: Array = []
	for k: int in ATTACCHI:
		var id: String = "attacco%d" % (k + 1)
		var chi: Dictionary = {"tipo": "picchiata", "bersagli": [LORO], "aerei_per_bersaglio": 3, "separa_a_m": 1500, "sgancio_quota_m": 600, "intervallo_s": 4, "errore_m": 38, "uscita": "casa"} if picchia \
			else {"tipo": "silura", "bersagli": [LORO], "aerei_per_bersaglio": 3, "separa_a_m": 3000, "uscita": "casa"}
		gruppi.append(ScritturaModi.gruppo(id, na["picchia"] if picchia else na["silura"], noi, 3, chi, ScritturaModi.dopo({"ruolo": "picchiatore" if picchia else "silurante",
			"formazione": "vic", "obbedisce": false, "carico": na["bomba"] if picchia else na["siluro"]}, [0, 0], 95)))
		inneschi.append(ScritturaModi.innesco("parte_" + id, aperta if k == 0 else ScritturaModi.passati(ultimo, OGNI), [ScritturaModi.radio("libera", "nostri_%d" % (k % 2 + 1), "gregario"),
			ScritturaModi.entra(id, NOI, 4500.0, 0.0, 3000.0 if picchia else 500.0)]))
		ultimo = "parte_" + id
		nostri.append(id)
	# i loro: tre attacchi alla nostra portaerei, il primo più piccolo
	var attaccanti: Array = []
	for k: int in LORO_ATTACCHI.size():
		var id: String = "siluranti%d" % (k + 1)
		var q: int = 1 + di_piu + mini(k, 1)
		gruppi.append(ScritturaModi.gruppo(id, la_loro["silura"], loro, q, {"tipo": "silura", "bersagli": [NOI], "aerei_per_bersaglio": q, "separa_a_m": 3200, "uscita": "via_loro"},
			ScritturaModi.dopo({"ruolo": "silurante", "formazione": "siluranti_linea", "carico": la_loro["siluro"]}, [0, 0], 84)))
		gruppi.append(ScritturaModi.gruppo("scorta%d" % (k + 1), la_loro["caccia"], loro, 1 + di_piu, {"tipo": "scorta", "gruppo": id, "scarto": [-200, 90, 220], "ingaggia_m": 2400},
			ScritturaModi.dopo({"esperienza": "veterano" if k >= 1 and noi == "usa" else verdi}, [0, 0], 95)))
		var gradi: float = verso - 100.0 + caso.tra(-35.0, 35.0) * (-1.0 if k == 1 else 1.0)
		inneschi.append(ScritturaModi.innesco("arrivano%d" % (k + 1), ScritturaModi.passati("via", LORO_ATTACCHI[k]), [ScritturaModi.radio("libera", "siluranti", "gregario", true),
			ScritturaModi.entra(id, NOI, 7000.0, gradi, 500.0), ScritturaModi.entra("scorta%d" % (k + 1), NOI, 7300.0, gradi + 2.0, 900.0)]))
		attaccanti.append_array([id, "scorta%d" % (k + 1)])
		# senza più nessuno da scortare i caccia tornano a casa: uno solo, rimasto lì, abbatteva tutti i nostri attacchi appena partiti
		inneschi.append(ScritturaModi.innesco("a_casa%d" % (k + 1), ScritturaModi.tutte([ScritturaModi.passati("arrivano%d" % (k + 1), 5.0), ScritturaModi.finiti([id])]),
			[{"tipo": "compito", "gruppo": "scorta%d" % (k + 1), "compito": {"tipo": "rientra", "verso": "via_loro"}}]))
	var affondata: Dictionary = ScritturaModi.caduto(LORO)
	inneschi.append(ScritturaModi.innesco("in_fiamme", {"tipo": "salute", "chi": LORO, "al_massimo": 0.5}, [ScritturaModi.radio("libera", "in_fiamme", "gregario")]))
	inneschi.append(ScritturaModi.innesco("nostra_presa", {"tipo": "evento", "evento": "NAVE_COLPITA", "chi": NOI, "almeno": 1}, [ScritturaModi.radio("libera", "nostra_presa", "gregario", true)]))
	inneschi.append(ScritturaModi.innesco("affonda", affondata, [ScritturaModi.radio("libera", "affonda", "gregario", true)]))
	inneschi.append(ScritturaModi.innesco("tardi", {"tipo": "tempo", "secondi": 600.0}, []))
	var fn: Dictionary = FLOTTE[noi]
	var fl: Dictionary = FLOTTE[loro]
	var perso: Dictionary = ScritturaModi.una([ScritturaModi.caduto("giocatore"), ScritturaModi.caduto(NOI), ScritturaModi.passati("tardi", 0.0)])
	var amb: Dictionary = ScritturaModi.ambiente(ScritturaModi.uno([&"op3-m3", &"op3-s1", &"op2-m3"], caso))
	amb["mappa"] = "midway"
	io["pos"] = ScritturaModi.in_chiaro(amb, io["pos"], verso, Vector3.ZERO)
	return {
		"teatro": "mare", "ambiente": amb, "durata_prevista_s": [180, 600],
		"area": {"centro": [(la[0] as float) * 0.5, (la[2] as float) * 0.5], "raggio_m": 16000, "tetto_m": 5500, "richiamo": "libera.radio.torna"},
		"regole": {"attaccanti_sul_giocatore_max": 2},
		"punti": {"casa": ScritturaModi.punto(qui, verso + 180.0, 6000.0, 1500.0), "sopra_noi": ScritturaModi.punto(qui, verso - 100.0, 1500.0, 1500.0),
			"sopra_loro": ScritturaModi.punto(la, 0.0, 0.0, 2500.0), "via_loro": ScritturaModi.punto(la, verso, 6000.0, 1500.0),
			"isola": ScritturaModi.punto(ISOLA, 0.0, 0.0, 700.0), "difesa": ScritturaModi.punto(ISOLA, 0.0, 250.0), "spiaggia": ScritturaModi.punto(ISOLA, 180.0, 700.0)},
		"agenti": _agenti(noi, loro, na["caccia"], la_loro["caccia"], verdi),
		"giocatore": io, "gruppi": gruppi,
		"navi": _flotta(NOI, noi, fn, ScritturaModi.uno(fn["portaerei"], caso), qui, verso, REGGE_NOI) + _flotta(LORO, loro, fl, ScritturaModi.uno(fl["portaerei"], caso), la, 180.0, REGGE_LORO[noi]),
		"bersagli": [],
		"contraerea": _cannoni(NOI, noi, fn["arma"], 0.05) + _cannoni(LORO, loro, fl["arma"], 0.10),
		"obiettivi": [
			{"id": "affonda", "genere": "principale", "testo": "libera.obiettivo.affonda", "segna": [LORO], "riesce": affondata, "fallisce": perso},
			{"id": "difendi", "genere": "dinamico", "testo": "libera.obiettivo.difendi", "segna": attaccanti, "quando": ScritturaModi.passati("arrivano1", 0.0),
				"riesce": ScritturaModi.tutte([ScritturaModi.passati("arrivano3", 1.0), ScritturaModi.finiti(["siluranti1", "siluranti2", "siluranti3"])]), "fallisce": ScritturaModi.caduto(NOI)}],
		"esito": {"vittoria": {"se": {"tipo": "obiettivo", "id": "affonda", "stato": "riuscito"}, "attesa_s": 14},
			"sconfitta": {"se": {"tipo": "obiettivo", "id": "affonda", "stato": "fallito"}, "attesa_s": 8}},
		"stelle": [
			{"testo": "libera.stella.1", "se": {"tipo": "obiettivo", "id": "affonda", "stato": "riuscito"}},
			{"testo": "libera.stella.2", "se": ScritturaModi.non({"tipo": "evento", "evento": "NAVE_COLPITA", "chi": NOI, "almeno": 1})},
			{"testo": "libera.stella.3", "se": {"tipo": "vivi", "gruppo": "gregario", "almeno": 1}}],
		"inneschi": inneschi,
	}


## la guerra sull'atollo: loro lo tengono, i nostri sbarcano da sud; sopra, i caccia delle due parti si cercano. Chi cade ritorna
static func _agenti(noi: String, loro: String, caccia: String, loro_caccia: String, verdi: String) -> Array:
	return [
		{"id": "presidio", "cosa": "carro", "parte": loro, "quanti": 4, "punto": "difesa", "compito": "difendi", "raggio_m": 450, "sparsi_m": 400, "rinasce_s": 35},
		{"id": "presidio_jeep", "cosa": "jeep", "parte": loro, "quanti": 2, "punto": "isola", "compito": "pattuglia", "raggio_m": 700, "sparsi_m": 500, "rinasce_s": 30},
		{"id": "cannoni_isola", "cosa": "contraerea", "parte": loro, "quanti": 3, "punto": "difesa", "compito": "difendi", "sparsi_m": 700, "rinasce_s": 90},
		{"id": "flak_isola", "cosa": "contraerea", "tipo": "flak_76", "parte": loro, "quanti": 1, "punto": "difesa", "compito": "difendi", "sparsi_m": 300, "rinasce_s": 90},
		{"id": "sbarco_carri", "cosa": "carro", "parte": noi, "quanti": 5, "da": "spiaggia", "punto": "difesa", "compito": "attacca", "raggio_m": 300, "rinasce_s": 25},
		{"id": "sbarco_jeep", "cosa": "jeep", "parte": noi, "quanti": 2, "da": "spiaggia", "punto": "difesa", "compito": "attacca", "raggio_m": 400, "rinasce_s": 30},
		{"id": "isola_loro", "cosa": "caccia", "parte": loro, "tipo": loro_caccia, "quanti": 2, "punto": "isola", "raggio_m": 1200, "ingaggia_m": 2200, "rinasce_s": 40, "esperienza": verdi},
		{"id": "isola_noi", "cosa": "caccia", "parte": noi, "tipo": caccia, "quanti": 2, "punto": "isola", "raggio_m": 1200, "ingaggia_m": 2200, "rinasce_s": 40},
	]


static func _flotta(id: String, parte: String, f: Dictionary, portaerei: String, dove: Array, rotta: float, regge: int) -> Array:
	var r: Array = [{"id": id, "tipo": portaerei, "classe": "portaerei", "parte": parte, "pos": dove, "rotta": rotta, "nodi": 16, "resiste": regge, "compito": {"tipo": "naviga", "schiva_m": SCHIVA if id == NOI or parte == "usa" else 0.0}}]
	for v: Array in [["incrociatore", f["incrociatore"], "incrociatore", 40.0, 1300.0], ["caccia_a", f["caccia"], "cacciatorpediniere", 130.0, 1200.0], ["caccia_b", f["caccia"], "cacciatorpediniere", 250.0, 1400.0]]:
		r.append({"id": "%s_%s" % [id, v[0]], "tipo": v[1], "classe": v[2], "parte": parte, "pos": ScritturaModi.punto(dove, rotta + v[3], v[4]), "rotta": rotta, "nodi": 16, "compito": {"tipo": "naviga", "schiva_m": 0}})
	return r


static func _cannoni(id: String, parte: String, arma: String, efficacia: float) -> Array:
	return [{"id": "fuoco_" + id, "parte": parte, "nave": id, "arma": arma, "portata_m": 2000, "efficacia": efficacia},
		{"id": "fuoco_%s_incrociatore" % id, "parte": parte, "nave": id + "_incrociatore", "arma": "cannone_navale_127", "portata_m": 4500, "efficacia": efficacia}]
