class_name ScritturaModi
extends RefCounted
## Le parti che i voli liberi hanno in comune: dove si vola, chi vola contro chi, le frasi della missione scritte in poche lettere.

## i posti: terra, ora, sole e tempo sono quelli di una missione della campagna, così qui non si inventa niente. `centro` è un punto
## sull'acqua accanto alla terra, `quota` dove comincia il volo (m)
const TEATRI: Array[Dictionary] = [
	{"id": "midway", "da": &"op3-m1", "centro": [1000, 3000], "quota": 1500},
	{"id": "guadalcanal", "da": &"op2-m2", "centro": [7600, -16500], "quota": 1700},
	{"id": "rabaul", "da": &"op6-g2", "centro": [500, 0], "quota": 1800},
	{"id": "truk", "da": &"op7-m4", "centro": [11500, 9000], "quota": 1600},
	{"id": "saipan", "da": &"op8-m1", "centro": [-9000, 0], "quota": 1700},
	{"id": "leyte", "da": &"op9-s2", "centro": [-12500, -13000], "quota": 1700},
	{"id": "roi", "da": &"op7-m3", "centro": [2500, 0], "quota": 1500},
]
## i caccia contro cui si vola, dall'altra parte di chi gioca
const CACCIA: Dictionary[String, Array] = {"usa": ["f6f", "f4u", "p38", "p40"], "giappone": ["a6m"]}
const GIAPPONESI: Array[String] = ["a5m", "a6m", "b5n", "b6n", "d3a", "d4y", "g3m", "g4m", "ki21", "ki43", "j2m"]


static func parte_di(aereo: String) -> String:
	return "giappone" if GIAPPONESI.has(aereo) else "usa"


static func contro(parte: String) -> String:
	return "usa" if parte == "giappone" else "giappone"


static func uno(da: Array, caso: Caso) -> Variant:
	return da[mini(int(caso.numero() * da.size()), da.size() - 1)]


## l'ambiente di una missione della campagna, senza ciò che appartiene alla sua storia (fumi, scrosci in posti precisi)
static func ambiente(da: StringName) -> Dictionary:
	var a: Dictionary = Campagna.missione(da)["ambiente"]
	a.erase("fumi")
	a.erase("rovesci")
	return a


static func giocatore(s: Dictionary, pos: Array, rotta: float, velocita: float = 105.0) -> Dictionary:
	return {"tipo": s["aereo"], "livrea": s.get("livrea", ""), "parte": parte_di(s["aereo"]), "ruolo": "caccia", "pos": pos, "rotta": rotta,
		"velocita": velocita, "manetta": 0.8}


static func gruppo(id: String, tipo: String, parte: String, quanti: int, compito: Dictionary, altro: Dictionary = {}) -> Dictionary:
	var g: Dictionary = {"id": id, "tipo": tipo, "parte": parte, "ruolo": "caccia", "quanti": quanti, "esperienza": "normale",
		"formazione": "sezione" if quanti <= 2 else "shotai", "compito": compito}
	g.merge(altro, true)
	return g


## chi entra più tardi: finché non entra il suo posto non conta, ma il formato lo vuole
static func dopo(altro: Dictionary, centro: Array, velocita: float) -> Dictionary:
	var g: Dictionary = {"in_attesa": true, "pos": [centro[0], 2000, centro[1]], "rotta": 0, "velocita": velocita}
	g.merge(altro, true)
	return g


## il punto a `m` metri da `p` verso `gradi` (bussola), `su` metri più in alto
static func punto(p: Array, gradi: float, m: float, su: float = 0.0) -> Array:
	var v: Vector3 = Campagna.verso(gradi)
	return [p[0] + v.x * m, p[1] + su, p[2] + v.z * m]


static func giro(gradi: float) -> float:
	return fposmod(gradi, 360.0)


# ---- condizioni e azioni ----

static func innesco(id: String, se: Dictionary, allora: Array) -> Dictionary:
	return {"id": id, "se": se, "allora": allora}


static func passati(innesco_id: String, secondi: float) -> Dictionary:
	return {"tipo": "dopo", "innesco": innesco_id, "secondi": secondi}


static func finiti(gruppi: Array) -> Dictionary:
	return {"tipo": "attivi", "gruppo": gruppi, "al_massimo": 0}


static func caduto(chi: String) -> Dictionary:
	return {"tipo": "vivi", "gruppo": chi, "al_massimo": 0}


static func tutte(di: Array) -> Dictionary:
	return {"tipo": "tutte", "di": di}


static func una(di: Array) -> Dictionary:
	return {"tipo": "una", "di": di}


static func non(di: Dictionary) -> Dictionary:
	return {"tipo": "non", "di": di}


static func radio(modo: String, quale: String, da: String = "", urgente: bool = false) -> Dictionary:
	var a: Dictionary = {"tipo": "radio", "battuta": "%s.radio.%s" % [modo, quale]}
	if da != "":
		a["da"] = da
	if urgente:
		a["urgente"] = true
	return a


## un gruppo entra a `m` metri da qualcuno, da quella parte e più in alto di tanto (Battaglia.entra)
static func entra(chi: String, da: String, m: float, gradi: float, su: float) -> Dictionary:
	return {"tipo": "entra", "gruppo": chi, "arriva": {"a": da, "m": m, "gradi": gradi, "su": su}}
