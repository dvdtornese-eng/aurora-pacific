class_name ModoScuola
extends RefCounted
## La scuola di volo: un volo solo, nove passi in un minuto o due (Davide, 17/12). Ogni passo è un innesco (`p_<id>`) che dice la sua frase; quello dopo scatta quando la cosa è
## fatta. I segni davanti al muso, rossi finché non la si fa e verdi mentre la si fa, li disegna SegniScuola leggendo `scuola` qui sotto.
## Nessuno resta fermo su un passo: se proprio non riesce, dopo un po' si va avanti lo stesso.

const RESPIRO: float = 1.6           ## s fra un passo fatto e il prossimo: il tempo di vedere il segno verde
const RIMETTITI: float = 4.0         ## s dopo la schivata, prima del bersaglio: il muso deve tornare avanti, se no lui compare fuori dallo schermo
const TROPPO: float = 45.0           ## s, poi si passa oltre
const TROPPO_CACCIA: float = 100.0   ## s, lo stesso quando c'è da abbattere qualcuno
const QUOTA: float = 1750.0          ## sopra le nuvole, che stanno fra 700 e 1500 metri: a 900 un bersaglio compariva nel bianco
const TENERE: Dictionary[String, float] = {"su": 1.6, "giu": 1.6, "turbo": 2.4, "schivata": 0.3}     ## s: quanto bisogna farlo
const VIRATA: float = 65.0           ## gradi a sinistra, e poi altrettanti a destra della rotta di partenza
const SCARTANO: float = 60.0         ## gradi: di tanto virano, uno di qua e uno di là, i due che insegnano a tirare davanti
const LONTANO: float = 60000.0       ## m: un posto così lontano è una direzione, dovunque si sia
const PISTA: Array = [-5230, 9, 17862]          ## Henderson, sulla mappa di Guadalcanal
const PARTENZA: Array = [-8800, 11800]          ## sul mare, a nord-ovest della pista
const SVELTO: float = 120.0          ## s: la terza stella
const VERSO_CASA_GRADI: int = 16     ## col muso entro tanto dalla pista la strada di casa è imparata: atterra il secondo pilota

## l'ordine in cui si impara; `segno` è ciò che si vede davanti al muso, `chi` i bersagli del passo
const PASSI: Array[Dictionary] = [
	{"id": "sinistra", "segno": "sinistra"},
	{"id": "destra", "segno": "destra"},
	{"id": "su", "segno": "su"},
	{"id": "giu", "segno": "giu"},
	{"id": "turbo", "segno": "turbo"},
	{"id": "schivata", "segno": "schivata"},
	{"id": "mira", "segno": "mira", "chi": ["facile"]},
	{"id": "curva", "segno": "mira", "chi": ["curva_a", "curva_b"]},
	{"id": "casa", "segno": "casa"},
]


static func scrivi(s: Dictionary, caso: Caso) -> Dictionary:
	var parte: String = ScritturaModi.parte_di(s["aereo"])
	var loro: String = ScritturaModi.contro(parte)
	var nemico: String = ScritturaModi.CACCIA[loro][0]
	var rotta: float = roundf(caso.tra(300.0, 360.0))          # verso il largo: davanti c'è solo mare
	var amb: Dictionary = ScritturaModi.ambiente(&"op2-m2")
	var qui: Array = ScritturaModi.in_chiaro(amb, [PARTENZA[0], QUOTA, PARTENZA[1]], rotta, Vector3.ZERO)
	var via_a: Array = ScritturaModi.punto(qui, rotta - VIRATA, LONTANO)
	var via_b: Array = ScritturaModi.punto(qui, rotta + VIRATA, LONTANO)
	var gruppi: Array = [
		ScritturaModi.compagno(s, parte),
		ScritturaModi.gruppo("facile", nemico, loro, 1, _va(via_b), ScritturaModi.dopo({"esperienza": "novellino"}, PARTENZA, 72)),
		ScritturaModi.gruppo("curva_a", nemico, loro, 1, _va(ScritturaModi.punto(qui, rotta + VIRATA - SCARTANO, LONTANO)), ScritturaModi.dopo({"esperienza": "novellino"}, PARTENZA, 78)),
		ScritturaModi.gruppo("curva_b", nemico, loro, 1, _va(ScritturaModi.punto(qui, rotta + VIRATA + SCARTANO, LONTANO)), ScritturaModi.dopo({"esperienza": "novellino"}, PARTENZA, 78)),
	]
	var fatto: Dictionary[String, Dictionary] = {
		"sinistra": {"tipo": "punta", "chi": "giocatore", "verso": "a_sinistra", "entro_gradi": 18},
		"destra": {"tipo": "punta", "chi": "giocatore", "verso": "a_destra", "entro_gradi": 18},
		"mira": ScritturaModi.finiti(["facile"]),
		"curva": ScritturaModi.finiti(["curva_a", "curva_b"]),
	}
	for x: String in TENERE:
		fatto[x] = {"tipo": "comando", "quale": x, "da": "p_" + x, "secondi": TENERE[x]}
	var entrano: Dictionary[String, Array] = {
		"mira": [_davanti("facile", 620, 0, 0)],
		"curva": [_davanti("curva_a", 600, -110, 20), _davanti("curva_b", 660, 130, 40)],
	}
	var inneschi: Array = []
	var prima: Dictionary = {}
	for p: Dictionary in PASSI:
		var id: String = p["id"]
		var se: Dictionary = {"tipo": "tempo", "secondi": 1.5}
		if not prima.is_empty():
			var innesco_prima: String = "p_%s" % prima["id"]
			inneschi.append(ScritturaModi.innesco("fatto_%s" % prima["id"], ScritturaModi.tutte([ScritturaModi.passati(innesco_prima, 1.0), fatto[prima["id"]]]), []))
			se = ScritturaModi.una([ScritturaModi.passati("fatto_%s" % prima["id"], RIMETTITI if id == "mira" else RESPIRO),
				ScritturaModi.passati(innesco_prima, TROPPO_CACCIA if prima.has("chi") else TROPPO)])
		var allora: Array = [ScritturaModi.radio("scuola", id, "gregario", true)]
		allora.append_array(entrano.get(id, []))
		inneschi.append(ScritturaModi.innesco("p_" + id, se, allora))
		prima = p
	var a_terra: Dictionary = {"tipo": "a_terra", "chi": "giocatore", "dove": "pista"}
	var verso_casa: Dictionary = {"tipo": "punta", "chi": "giocatore", "verso": "pista", "entro_gradi": VERSO_CASA_GRADI}
	inneschi.append_array([
		ScritturaModi.innesco("fatto_casa", ScritturaModi.una([ScritturaModi.tutte([ScritturaModi.passati("p_casa", 3.0), verso_casa]),
			ScritturaModi.tutte([ScritturaModi.passati("p_casa", 0.0), a_terra]), ScritturaModi.passati("p_casa", 25.0)]),
			[ScritturaModi.radio("scuola", "fine", "gregario", true)]),
		ScritturaModi.innesco("tardi", ScritturaModi.tutte([{"tipo": "tempo", "secondi": SVELTO}, ScritturaModi.non(ScritturaModi.passati("p_casa", 0.0))]), []),
	])
	return {
		"teatro": "guadalcanal", "ambiente": amb, "durata_prevista_s": [60, 150],
		"area": {"centro": [PARTENZA[0], PARTENZA[1]], "raggio_m": 50000, "tetto_m": 5000, "richiamo": "scuola.radio.torna"},   # largo: chi non vira fa 45 km in una lezione
		"regole": {"attaccanti_sul_giocatore_max": 1, "benzina": false},
		"strada": false,          # i «tratti vuoti in fretta» porterebbero fuori area chi sta imparando
		"punti": {"a_sinistra": via_a, "a_destra": via_b, "pista": PISTA, "largo": ScritturaModi.punto(qui, rotta, 26000.0)},
		"giocatore": ScritturaModi.giocatore(s, qui, rotta),
		"gruppi": gruppi, "navi": [], "bersagli": [], "contraerea": [],
		"scuola": PASSI.duplicate(true),
		"obiettivi": [
			{"id": "lezione", "genere": "principale", "testo": "scuola.obiettivo.lezione", "segna": ["facile", "curva_a", "curva_b"],
				"riesce": ScritturaModi.passati("fatto_casa", 0.0), "fallisce": ScritturaModi.caduto("giocatore")},
			{"id": "casa", "genere": "dinamico", "testo": "scuola.segno.casa", "segna": [{"cosa": "pista", "casa": true}], "quando": ScritturaModi.passati("p_casa", 0.0),
				"riesce": ScritturaModi.passati("fatto_casa", 0.0), "fallisce": ScritturaModi.caduto("giocatore")}],
		"esito": {"vittoria": {"se": {"tipo": "obiettivo", "id": "lezione", "stato": "riuscito"}, "attesa_s": 5},
			"sconfitta": {"se": ScritturaModi.caduto("giocatore"), "attesa_s": 6}},
		"stelle": [
			{"testo": "scuola.stella.1", "se": {"tipo": "obiettivo", "id": "lezione", "stato": "riuscito"}},
			{"testo": "scuola.stella.2", "se": {"tipo": "abbattuti", "gruppo": ["facile", "curva_a", "curva_b"], "almeno": 3, "da": "giocatore"}},
			{"testo": "scuola.stella.3", "se": ScritturaModi.non(ScritturaModi.passati("tardi", 0.0))}],
		"inneschi": inneschi,
	}


## vola dritto verso un posto lontano, senza combattere: è lì per farsi prendere
static func _va(dove: Array) -> Dictionary:
	return {"tipo": "rotta", "punti": [dove], "poi": "gira", "docile": true}


static func _davanti(chi: String, avanti: float, a_destra: float, su: float) -> Dictionary:
	return {"tipo": "entra", "gruppo": chi, "accanto": {"a": "giocatore", "scarto": [avanti, a_destra, su]}}


## il passo in corso (indice in PASSI, −1 = non è ancora cominciata) e se è appena stato fatto, dagli inneschi scattati
static func a_che_punto(scattati: Dictionary) -> Dictionary:
	var n: int = -1
	for i: int in PASSI.size():
		if scattati.has("p_%s" % PASSI[i]["id"]):
			n = i
	return {"passo": n, "fatto": n >= 0 and scattati.has("fatto_%s" % PASSI[n]["id"])}
