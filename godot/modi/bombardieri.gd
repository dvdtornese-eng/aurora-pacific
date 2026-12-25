class_name ModoBombardieri
extends RefCounted
## La battaglia dei bombardieri (R22): in formazione coi gregari verso l'isola nemica, tanta caccia addosso a ondate, e chi gioca parte
## alle mitragliatrici (può sempre tornare ai comandi o andare al traguardo). Si vince respingendo le ondate con almeno un gregario in aria.

## i bombardieri di ogni parte che hanno torrette da occupare; con un altro aereo in hangar si vola quello di casa
const AEREI: Dictionary[String, Array] = {"usa": ["pb4y", "b25", "b29", "b26", "b17"], "giappone": ["g4m", "g3m"]}
const CARICHI: Dictionary[String, String] = {"pb4y": "bombe_500_x4", "b25": "bombe_500_x4", "b29": "bombe_500_x4", "b26": "bombe_500_x4",
	"b17": "bombe_500_x4",
	"g4m": "bombe_250_250", "g3m": "bombe_250_250"}
## dove si va: l'isola, i suoi bersagli e la sua ora sono quelli di una missione della campagna, così qui non si inventa niente
const BERSAGLI: Dictionary[String, Dictionary] = {
	"usa": {"teatro": "roi", "da": &"op1-m3", "quali": ["hangar_nord", "hangar_sud", "fila"], "centro": [340, -230]},
	"giappone": {"teatro": "midway", "da": &"op3-m1", "quali": ["serbatoi", "deposito_nord", "hangar"], "centro": [-3000, 500]},
}
const LONTANO: float = 8000.0        ## m a sud del bersaglio: di qui si parte
const QUOTA: float = 1200.0
const PASSO: float = 82.0
## quanti caccia per ondata, e quanto sono bravi
const ONDATE: Dictionary[String, Array] = {"facile": [3, 3, 4, 4], "medio": [3, 4, 5, 5], "difficile": [4, 5, 6, 6]}
const BRAVURE: Array[String] = ["novellino", "normale", "normale", "veterano"]
## da dove arriva ogni ondata: [gradi dalla prua, m, m più in alto]
const DA_DOVE: Array[Array] = [[30.0, 2400.0, 350.0], [180.0, 2200.0, 250.0], [-90.0, 2300.0, 200.0], [150.0, 2500.0, 500.0]]
const PAUSA: float = 6.0             ## s fra l'ultimo caccia che cade e i prossimi
const TROPPO: float = 55.0           ## s: se un'ondata non finisce, la prossima arriva lo stesso
const FINE: float = 75.0             ## s dopo l'ultima ondata: chi è ancora in aria se ne va
const RAGGIO: float = 20000.0
const SOPRA_L_ISOLA: float = 3500.0  ## m dal centro: da qui il bersaglio è l'urgenza, e il copilota ci passa sopra


static func aereo_di(scelto: String) -> String:
	var parte: String = ScritturaModi.parte_di(scelto)
	return scelto if AEREI[parte].has(scelto) else AEREI[parte][0]


static func scrivi(s: Dictionary, caso: Caso) -> Dictionary:
	var parte: String = ScritturaModi.parte_di(s["aereo"])
	var loro: String = ScritturaModi.contro(parte)
	var tipo: String = aereo_di(s["aereo"])
	if tipo != s["aereo"]:
		s["aereo"] = tipo
		s["livrea"] = ""
	var quanti: Array = ONDATE.get(s.get("difficolta", "medio"), ONDATE["medio"])
	var meta: Dictionary = BERSAGLI[parte]
	var dati: Dictionary = Campagna.missione(meta["da"])
	var centro: Array = meta["centro"]
	var bersagli: Array = (dati["bersagli"] as Array).filter(func(x: Dictionary) -> bool: return meta["quali"].has(x["id"])).duplicate(true)
	for x: Dictionary in bersagli:
		x["bombe_per_cadere"] = 1
	var qui: Array = [centro[0] + caso.tra(-600.0, 600.0), QUOTA, centro[1] + LONTANO]
	var caccia: String = ScritturaModi.uno(ScritturaModi.CACCIA[loro], caso)
	var attacca: Dictionary = {"tipo": "attacca", "gruppi": ["giocatore", "formazione"], "stile": "passata"}
	var io: Dictionary = ScritturaModi.giocatore(s, qui, 0.0, PASSO)
	io.merge({"ruolo": "bombardiere", "carico": CARICHI[tipo], "posto": "dorsale"}, true)
	var gruppi: Array = [
		ScritturaModi.gruppo("formazione", tipo, parte, 4, {"tipo": "segui", "capo": "giocatore"},
			{"ruolo": "bombardiere", "formazione": "vic", "esperienza": "veterano", "obbedisce": false, "accanto": {"a": "giocatore", "scarto": [-80, 45, 4]}}),
	]
	var tutte: Array = []
	for i: int in quanti.size():
		var id: String = "ondata%d" % (i + 1)
		tutte.append(id)
		gruppi.append(ScritturaModi.gruppo(id, caccia, loro, quanti[i], attacca, ScritturaModi.dopo({"esperienza": BRAVURE[i]}, centro, 110)))
	var inneschi: Array = [ScritturaModi.innesco("via", {"tipo": "tempo", "secondi": 1.0}, [ScritturaModi.radio("bombardieri", "via", "formazione")])]
	var prima: String = "via"
	for i: int in quanti.size():
		var id: String = tutte[i]
		var quando: Dictionary = ScritturaModi.passati("via", 5.0) if i == 0 else ScritturaModi.passati("libero%d" % i, PAUSA)
		var d: Array = DA_DOVE[i]
		inneschi.append(ScritturaModi.innesco("arriva%d" % (i + 1), quando, [ScritturaModi.radio("bombardieri", "ondata%d" % (i + 1), "formazione", true),
			ScritturaModi.entra(id, "giocatore", d[1], d[0] + caso.tra(-20.0, 20.0), d[2])]))
		if i < quanti.size() - 1:
			inneschi.append(ScritturaModi.innesco("libero%d" % (i + 1), ScritturaModi.una([ScritturaModi.tutte([ScritturaModi.passati("arriva%d" % (i + 1), 3.0), ScritturaModi.finiti([id])]),
				ScritturaModi.passati("arriva%d" % (i + 1), TROPPO)]), []))
		inneschi.append(ScritturaModi.fuga(id, "arriva%d" % (i + 1), "lontano"))
		prima = "arriva%d" % (i + 1)
	inneschi.append(ScritturaModi.innesco("passata", ScritturaModi.una([ScritturaModi.tutte([ScritturaModi.passati(prima, 3.0), ScritturaModi.finiti(tutte)]),
		ScritturaModi.passati(prima, FINE)]), [ScritturaModi.radio("bombardieri", "finita", "formazione")]))
	var distrutti: Dictionary = {"tipo": "bersagli", "elenco": meta["quali"], "in_piedi": {"al_massimo": 0}}
	return {
		"teatro": meta["teatro"], "ambiente": ScritturaModi.ambiente(meta["da"]), "durata_prevista_s": [150, 300],
		"area": {"centro": centro, "raggio_m": RAGGIO, "tetto_m": 6000, "richiamo": "bombardieri.radio.torna"},
		"regole": {"attaccanti_sul_giocatore_max": 2}, "punti": {"lontano": [centro[0], 2500, centro[1] - RAGGIO - 4000.0], "isola": [centro[0], 0, centro[1]]},
		"giocatore": io, "gruppi": gruppi, "navi": [], "bersagli": bersagli, "contraerea": [],
		"obiettivi": [
			{"id": "difendi", "genere": "principale", "testo": "bombardieri.obiettivo.difendi", "segna": tutte,
				"riesce": ScritturaModi.passati("passata", 0.0), "fallisce": ScritturaModi.caduto("formazione")},
			# compare sopra l'isola: prima si parla dei caccia, lì si passa al traguardo
			{"id": "colpisci", "genere": "secondario", "testo": "bombardieri.obiettivo.colpisci", "segna": meta["quali"], "riesce": distrutti,
				"quando": {"tipo": "distanza", "a": "giocatore", "b": "isola", "sotto_m": SOPRA_L_ISOLA},
				"fallisce": {"tipo": "tempo", "secondi": 100000}},
		],
		"esito": {"vittoria": {"se": {"tipo": "obiettivo", "id": "difendi", "stato": "riuscito"}, "attesa_s": 8},
			"sconfitta": {"se": ScritturaModi.una([ScritturaModi.caduto("giocatore"), {"tipo": "obiettivo", "id": "difendi", "stato": "fallito"}]), "attesa_s": 6}},
		"stelle": [
			{"testo": "bombardieri.stella.1", "se": {"tipo": "esito", "stato": "vittoria"}},
			{"testo": "bombardieri.stella.2", "se": {"tipo": "vivi", "gruppo": "formazione", "almeno": 4}},
			{"testo": "bombardieri.stella.3", "se": distrutti},
		],
		"inneschi": inneschi,
	}
