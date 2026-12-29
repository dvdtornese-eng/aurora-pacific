class_name ScritturaModi
extends RefCounted
## Le parti che i voli liberi hanno in comune: dove si vola, chi vola contro chi, le frasi della missione scritte in poche lettere.

const NUVOLE: String = "res://nuvole/risorse/forme_densita.bin"

## i posti: terra, ora, sole e tempo sono quelli di una missione della campagna, così qui non si inventa niente. `centro` è un punto
## sull'acqua accanto alla terra, `quota` dove comincia il volo (m)
const TEATRI: Array[Dictionary] = [
	{"id": "midway", "da": &"op3-m1", "centro": [1000, 3000], "quota": 1500},
	{"id": "guadalcanal", "da": &"op2-m2", "centro": [7600, -16500], "quota": 1700, "esercito": true},
	{"id": "rabaul", "da": &"op6-g2", "centro": [500, 0], "quota": 1800, "esercito": true},
	{"id": "truk", "da": &"op7-m4", "centro": [11500, 9000], "quota": 1600},
	{"id": "saipan", "da": &"op8-m1", "centro": [-9000, 0], "quota": 1700},
	{"id": "leyte", "da": &"op9-s2", "centro": [-12500, -13000], "quota": 1700, "esercito": true},
	{"id": "roi", "da": &"op7-m3", "centro": [2500, 0], "quota": 1500},
]
## dove volavano anche i caccia dell'esercito giapponese (`esercito` nei teatri): Guadalcanal e Rabaul dalla fine del 1942, Leyte nel 1944
const ESERCITO: Array = ["ki43"]
## i caccia di ogni parte: quelli contro cui si vola, e i compagni di chi gioca
const CACCIA: Dictionary[String, Array] = {"usa": ["f6f", "f4u", "p38", "p40"], "giappone": ["a6m"]}
const SCAPPATO_A: float = 2400.0     ## m: un ferito più lontano di così non torna
const PASSO_CHIARO: float = 700.0    ## m: quanto ci si sposta ogni volta cercando un pezzo di cielo libero
const CERCHI_CHIARI: int = 5
const GIAPPONESI: Array[String] = ["a5m", "a6m", "b5n", "b6n", "d3a", "d4y", "g3m", "g4m", "ki21", "ki43", "j2m", "j7w"]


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


## nel browser le nuvole arrivano col pacchetto del volo, dopo che il volo è stato scritto: leggerle prima le perderebbe per tutta la
## seduta (MondoSim le tiene). Il volo si scrive lo stesso, segnato `senza_cielo`, e quando sono arrivate si riscrive (Modi.col_cielo)
static func senza_cielo() -> bool:
	return Pacchetti.deve_arrivare(NUVOLE)


## il posto più vicino a `qui` da cui, andando in `rotta`, si vede qualcosa: niente nuvole addosso nei primi secondi né, se si può, fra
## noi e chi ci aspetta (`mira`, spostamento da `qui`). Con il cielo quasi chiuso si prende il meno coperto
static func in_chiaro(amb: Dictionary, qui: Array, rotta: float, mira: Vector3) -> Array:
	if senza_cielo():
		return qui
	var cielo: MondoSim = MondoSim.new()
	cielo.livello = amb.get("livello", 0.0)
	if amb.has("vento") and (amb["vento"][0] != 0 or amb["vento"][2] != 0):       # come in Battaglia: senza vento le nuvole tengono il loro
		cielo.vento_nuvole = Vector2(amb["vento"][0], amb["vento"][2])
	var avanti: Vector3 = Campagna.verso(rotta)
	var meglio: Array = qui
	var meno: float = INF
	for giro_n: int in CERCHI_CHIARI + 1:
		for k: int in (1 if giro_n == 0 else 6):
			var p: Array = punto(qui, k * 60.0 + giro_n * 30.0, giro_n * PASSO_CHIARO)
			var coperto: float = nubi_davanti(cielo, Vector3(p[0], p[1], p[2]), avanti, mira)
			if coperto < meno:
				meno = coperto
				meglio = p
			if coperto <= 0.0:
				return meglio
	return meglio


## quanta nuvola c'è addosso e davanti nei primi secondi (pesa di più) e lungo lo sguardo fino a `mira`
static func nubi_davanti(cielo: MondoSim, da: Vector3, avanti: Vector3, mira: Vector3 = Vector3.ZERO) -> float:
	var somma: float = 0.0
	for m: int in range(-60, 841, 60):
		for fianco: float in [-50.0, 0.0, 50.0]:
			somma += 5.0 * cielo.nuvola(da + avanti * m + Vector3(-avanti.z, 0.0, avanti.x) * fianco, m / 105.0)
	if mira != Vector3.ZERO:
		for k: int in range(1, 17):
			somma += cielo.nuvola(da + mira * (k / 16.0), 2.0)
	return somma


static func giocatore(s: Dictionary, pos: Array, rotta: float, velocita: float = 105.0) -> Dictionary:
	return {"tipo": s["aereo"], "livrea": s.get("livrea", ""), "parte": parte_di(s["aereo"]), "ruolo": "caccia", "pos": pos, "rotta": rotta,
		"velocita": velocita, "manetta": 0.8}


static func gruppo(id: String, tipo: String, parte: String, quanti: int, compito: Dictionary, altro: Dictionary = {}) -> Dictionary:
	var g: Dictionary = {"id": id, "tipo": tipo, "parte": parte, "ruolo": "caccia", "quanti": quanti, "esperienza": "normale",
		"formazione": "sezione" if quanti <= 2 else "shotai", "compito": compito}
	g.merge(altro, true)
	return g


## il compagno di chi gioca: lo stesso aereo, o un caccia se lui è su un bombardiere. `scarto` = dietro e di fianco
static func compagno(s: Dictionary, parte: String) -> Dictionary:
	var nostri: Array = CACCIA[parte]
	var uguale: bool = nostri.has(s["aereo"])
	return gruppo("gregario", s["aereo"] if uguale else nostri[0], parte, 1, {"tipo": "segui", "capo": "giocatore"},
		{"livrea": s.get("livrea", "") if uguale else "", "esperienza": "asso", "accanto": {"a": "giocatore", "scarto": [-60, 45, 6]}})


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


## Chi è ferito o è rimasto solo scappa e non si gira più: inseguirlo per tutta la mappa non è un duello. Quando è lontano se ne va
## davvero, e l'ondata è finita. `da` è l'innesco con cui era arrivato
static func fuga(gruppo_id: String, da: String, verso: String) -> Dictionary:
	return innesco("fuga_" + gruppo_id, tutte([passati(da, 12.0), {"tipo": "attivi", "gruppo": gruppo_id, "almeno": 1},
		{"tipo": "distanza", "a": "giocatore", "b": gruppo_id, "sopra_m": SCAPPATO_A},
		una([{"tipo": "salute", "chi": gruppo_id, "al_massimo": 0.75}, {"tipo": "abbattuti", "gruppo": gruppo_id, "almeno": 1}, passati(da, 80.0)])]),
		[{"tipo": "compito", "gruppo": gruppo_id, "compito": {"tipo": "rientra", "verso": verso}}])


## il compagno va a prendersi il suo, invece di restare accanto a fare da bersaglio; finita l'ondata torna in ala
static func addosso(gruppi: Array) -> Dictionary:
	return {"tipo": "compito", "gruppo": "gregario", "compito": {"tipo": "attacca", "gruppi": gruppi, "stile": "duello"}}


static func in_ala() -> Dictionary:
	return {"tipo": "compito", "gruppo": "gregario", "compito": {"tipo": "segui", "capo": "giocatore"}}
