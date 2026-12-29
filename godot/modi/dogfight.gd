class_name ModoDogfight
extends RefCounted
## Il duello aereo: niente carichi, niente atterraggio, tre ondate sempre più grosse e un asso nell'ultima. Si è già in mezzo alla
## battaglia al primo secondo; posto, ora, nemici e modo d'incontrarsi cambiano a ogni volo.

const ONDATE: Dictionary[String, Array] = {"facile": [2, 3, 4], "medio": [3, 4, 5], "difficile": [4, 5, 6]}
## quanto sanno volare le tre ondate e il migliore di loro. Chi vola con lo Zero ha davanti aerei più veloci e corazzati: piloti più verdi
const BRAVURE: Dictionary[String, Array] = {"usa": ["normale", "normale", "veterano", "asso"], "giappone": ["novellino", "novellino", "novellino", "veterano"]}
const INCONTRI: Array[String] = ["testa", "alto", "sotto", "coda"]
## [gradi, m, quota, rotta] del primo nemico: a un paio di chilometri, come nel gioco web
const DOVE: Dictionary[String, Array] = {"testa": [0.0, 2200.0, 120.0, 178.0], "alto": [12.0, 1800.0, -600.0, 80.0],
	"sotto": [35.0, 2000.0, 700.0, 215.0], "coda": [0.0, 1200.0, -60.0, 0.0]}
const SVEGLI_A: float = 520.0        ## m: chi ci dava le spalle si accorge di noi
const PAUSA: float = 5.0             ## s fra l'ultimo nemico che cade e i prossimi in arrivo
const TROPPO: float = 100.0          ## s: se un'ondata non finisce, la prossima arriva lo stesso
const RAGGIO: float = 18000.0        ## m: girando in tondo un duello si sposta di qualche chilometro
const SVELTO: float = 270.0          ## s: la terza stella


static func scrivi(s: Dictionary, caso: Caso) -> Dictionary:
	var t: Dictionary = ScritturaModi.uno(ScritturaModi.TEATRI, caso)
	var parte: String = ScritturaModi.parte_di(s["aereo"])
	var loro: String = ScritturaModi.contro(parte)
	var quanti: Array = ONDATE.get(s.get("difficolta", "medio"), ONDATE["medio"])
	if parte == "giappone":
		quanti = quanti.map(func(x: int) -> int: return maxi(x - 1, 1))
	var rotta: float = roundf(caso.tra(0.0, 359.0))
	var amb: Dictionary = ScritturaModi.ambiente(t["da"])
	var bravi: Array = BRAVURE[parte]
	var incontro: String = ScritturaModi.uno(INCONTRI, caso)
	var nemico: String = ScritturaModi.uno(ScritturaModi.CACCIA[loro] + (ScritturaModi.ESERCITO if loro == "giappone" and t.get("esercito", false) else []), caso)
	var attacca: Dictionary = {"tipo": "attacca", "gruppi": ["giocatore", "gregario"], "stile": "duello"}
	var li: Array = DOVE[incontro]       # il primo nemico visto da noi: di lato, lontano, più in alto, verso dove va
	var la: Array = ScritturaModi.punto([0, 0, 0], rotta + li[0], li[1], li[2])
	var qui: Array = ScritturaModi.in_chiaro(amb, [t["centro"][0], t["quota"], t["centro"][1]], rotta, Vector3(la[0], la[1], la[2]))
	var prima: Dictionary = {"pos": ScritturaModi.punto(qui, rotta + li[0], li[1], li[2]), "rotta": ScritturaModi.giro(rotta + li[3]), "velocita": 88}
	prima["esperienza"] = bravi[0]
	var sveglia: Array = []
	if incontro in ["coda", "alto"]:       # non ci hanno visti: volano dritto finché non siamo addosso
		var dritto: Array = ScritturaModi.punto(prima["pos"], prima["rotta"], 9000.0)
		prima["compito"] = {"tipo": "rotta", "punti": [dritto], "poi": "gira"}
		sveglia = [ScritturaModi.innesco("visti", ScritturaModi.una([{"tipo": "distanza", "a": "giocatore", "b": "ondata1", "sotto_m": SVEGLI_A},
			{"tipo": "abbattuti", "gruppo": "ondata1", "almeno": 1}, {"tipo": "tempo", "secondi": 25}]),
			[{"tipo": "compito", "gruppo": "ondata1", "compito": attacca}])]
	var gruppi: Array = [
		ScritturaModi.compagno(s, parte),
		ScritturaModi.gruppo("amici", ScritturaModi.compagno(s, parte)["tipo"], parte, 2, {"tipo": "scorta", "gruppo": "giocatore", "scarto": [-140, -70, 60], "ingaggia_m": 2600},
			{"accanto": {"a": "giocatore", "scarto": [-140, -70, 60]}}),
		ScritturaModi.gruppo("ondata1", nemico, loro, quanti[0], attacca, prima),
		ScritturaModi.gruppo("ondata2", nemico, loro, quanti[1], attacca, ScritturaModi.dopo({"esperienza": bravi[1]}, t["centro"], 95)),
		ScritturaModi.gruppo("ondata3", nemico, loro, quanti[2] - 1, attacca, ScritturaModi.dopo({"esperienza": bravi[2]}, t["centro"], 95)),
		ScritturaModi.gruppo("asso", nemico, loro, 1, attacca, ScritturaModi.dopo({"esperienza": bravi[3]}, t["centro"], 100)),
	]
	var lato: float = 1.0 if caso.numero() < 0.5 else -1.0
	var da_dove: Array = ["destra", "sinistra"] if lato > 0.0 else ["sinistra", "destra"]
	var inneschi: Array = [ScritturaModi.innesco("via", {"tipo": "tempo", "secondi": 1.0}, [ScritturaModi.radio("dogfight", "via_" + incontro, "gregario")]),
		ScritturaModi.innesco("addosso", ScritturaModi.passati("visti" if incontro in ["coda", "alto"] else "via", 2.0), [ScritturaModi.addosso(["ondata1"])])]
	inneschi.append_array(sveglia)
	inneschi.append_array([
		ScritturaModi.innesco("libero1", ScritturaModi.una([_finita(["ondata1"], TROPPO, "via"), {"tipo": "abbattuti", "gruppo": "ondata1", "almeno": quanti[0] - 1}]), []),
		ScritturaModi.innesco("arriva2", ScritturaModi.passati("libero1", PAUSA), [ScritturaModi.radio("dogfight", "arrivano_" + da_dove[0], "gregario", true),
			ScritturaModi.entra("ondata2", "giocatore", 3300.0, lato * caso.tra(35.0, 65.0), caso.tra(150.0, 450.0)), ScritturaModi.addosso(["ondata1", "ondata2"])]),
		ScritturaModi.innesco("libero2", ScritturaModi.una([_finita(["ondata1", "ondata2"], TROPPO, "arriva2"), {"tipo": "abbattuti", "gruppo": "ondata2", "almeno": quanti[1] - 1}]), []),
		ScritturaModi.innesco("arriva3", ScritturaModi.passati("libero2", PAUSA), [ScritturaModi.radio("dogfight", "ultimi_" + da_dove[1], "gregario", true),
			ScritturaModi.entra("ondata3", "giocatore", 3400.0, -lato * caso.tra(25.0, 55.0), caso.tra(-200.0, 300.0)),
			ScritturaModi.entra("asso", "giocatore", 3900.0, -lato * caso.tra(60.0, 80.0), 600.0), ScritturaModi.addosso(["ondata1", "ondata2", "ondata3"])]),
		ScritturaModi.innesco("asso_solo", ScritturaModi.tutte([ScritturaModi.passati("arriva3", 0.0), ScritturaModi.finiti(["ondata3"]), {"tipo": "vivi", "gruppo": "asso", "almeno": 1}]),
			[ScritturaModi.radio("dogfight", "asso", "gregario"), ScritturaModi.in_ala()]),
		ScritturaModi.innesco("tardi", ScritturaModi.tutte([{"tipo": "tempo", "secondi": SVELTO}, ScritturaModi.non(ScritturaModi.passati("pulito", 0.0))]), []),
		ScritturaModi.innesco("pulito", {"tipo": "obiettivo", "id": "cielo", "stato": "riuscito"}, [ScritturaModi.radio("dogfight", "pulito", "gregario")]),
	])
	var tutti: Array = ["ondata1", "ondata2", "ondata3", "asso"]
	for x: Array in [["ondata1", "via"], ["ondata2", "arriva2"], ["ondata3", "arriva3"], ["asso", "arriva3"]]:
		inneschi.append(ScritturaModi.fuga(x[0], x[1], "lontano"))
	return {
		"teatro": t["id"], "ambiente": amb, "durata_prevista_s": [150, 330],
		"area": {"centro": t["centro"], "raggio_m": RAGGIO, "tetto_m": 5000, "richiamo": "dogfight.radio.torna"},
		"regole": {"attaccanti_sul_giocatore_max": 2, "benzina": false}, "punti": {"lontano": ScritturaModi.punto([t["centro"][0], 2500, t["centro"][1]], rotta, RAGGIO + 4000.0)},
		"giocatore": ScritturaModi.giocatore(s, qui, rotta),
		"gruppi": gruppi, "navi": [], "bersagli": [], "contraerea": [],
		"obiettivi": [{"id": "cielo", "genere": "principale", "testo": "dogfight.obiettivo.cielo", "segna": tutti,
			"riesce": ScritturaModi.tutte([ScritturaModi.passati("arriva3", 0.0), ScritturaModi.finiti(tutti)]), "fallisce": ScritturaModi.caduto("giocatore")}],
		"esito": {"vittoria": {"se": {"tipo": "obiettivo", "id": "cielo", "stato": "riuscito"}, "attesa_s": 7},
			"sconfitta": {"se": ScritturaModi.caduto("giocatore"), "attesa_s": 6}},
		"stelle": [
			{"testo": "dogfight.stella.1", "se": {"tipo": "obiettivo", "id": "cielo", "stato": "riuscito"}},
			{"testo": "dogfight.stella.2", "se": {"tipo": "vivi", "gruppo": "gregario", "almeno": 1}},
			{"testo": "dogfight.stella.3", "se": ScritturaModi.non(ScritturaModi.passati("tardi", 0.0))}],
		"inneschi": inneschi,
	}


## l'ondata è finita: non ne resta nessuno, oppure è passato troppo tempo da quando è arrivata
static func _finita(gruppi: Array, troppo: float, da: String) -> Dictionary:
	return ScritturaModi.una([ScritturaModi.finiti(gruppi), ScritturaModi.passati(da, troppo)])
