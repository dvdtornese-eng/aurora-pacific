class_name AmbienteMissione
extends RefCounted
## Dai dati «ambiente» di una missione al mondo che si vede: mappa, ora con il sole vero di quel giorno e di quel posto, tempo, vento.
##   { "mappa": "midway", "data": "1942-06-04", "fuso": -12, "lat": 28.2075, "lon": -177.35, "ora": 6.27, "livello": 0.2, "foschia": 0.15, "vento": [x, y, z] }
## Senza data, fuso, lat e lon l'ora si usa com'è.

## bersagli ancora senza modello con cui si gioca lo stesso: a Midway fuoco e fumo dicono dove sono. Da togliere quando arrivano [DA VERIFICARE]
const SENZA_MODELLO: Array[StringName] = [&"serbatoi_carburante", &"deposito_carburante"]


## la mappa da caricare: vuota = mare aperto. Una missione senza ambiente (volo libero) si vola a Midway
static func mappa(missione: Dictionary) -> String:
	var id: String = (missione.get("ambiente", {}) as Dictionary).get("mappa", "midway")
	return id if FileAccess.file_exists(MondoSim.MAPPE % [id, "json"]) else ""


## le missioni che si possono giocare davvero: il motore sa leggerne il formato, la loro terra c'è e ogni aereo ha un modello (suo o
## di ripiego), e così ogni cosa da difendere o da colpire a terra: un nemico invisibile è peggio di una missione che manca. Il menu
## mostra solo queste
static func giocabili() -> Array[StringName]:
	var pronte: Array[StringName] = []
	for id: StringName in Campagna.giocabili():
		var m: Dictionary = Campagna.missione(id)
		var chiesta: String = (m["ambiente"] as Dictionary)["mappa"]
		if int(m["formato"]) in Partita.FORMATI and (chiesta == "mare" or mappa(m) != "") and _si_vedono(m):
			pronte.append(id)
	return pronte


static func _si_vedono(m: Dictionary) -> bool:
	var prima: Dictionary = SchedaMezzo.ripieghi
	SchedaMezzo.ripieghi = m.get("ripiego_modelli", {})
	var tutti: bool = SchedaMezzo.di(StringName((m["giocatore"] as Dictionary)["tipo"])) != null
	for g: Dictionary in m["gruppi"]:
		tutti = tutti and SchedaMezzo.di(StringName(g["tipo"])) != null
	for n: Dictionary in m.get("navi", []):
		tutti = tutti and SchedaMezzo.di(StringName(n["tipo"]), &"nave") != null
	for x: Dictionary in m.get("bersagli", []):
		tutti = tutti and (VistaTerra.cartella(StringName(x["tipo"])) != &"" or StringName(x["tipo"]) in SENZA_MODELLO)
	SchedaMezzo.ripieghi = prima
	return tutti


static func applica(missione: Dictionary) -> void:
	var a: Dictionary = missione.get("ambiente", {})
	if a.is_empty():
		return
	var v: Array = a.get("vento", [0, 0, 0])
	if v[0] != 0 or v[2] != 0:              # vento zero vuol dire «non sposta gli aerei»: onde e nuvole tengono il loro
		Mondo.vento = Vector2(v[0], v[2])
	Mondo.imposta(ora(missione), a.get("livello", 0.0), a.get("foschia", 0.0), azimut(missione))


## l'ora da dare a Mondo perché il sole stia all'altezza vera
static func ora(missione: Dictionary) -> float:
	var a: Dictionary = missione["ambiente"]
	if not a.has_all(["data", "fuso", "lat", "lon"]):
		return a["ora"]
	var g: PackedStringArray = (a["data"] as String).split("-")
	return SoleVero.ora_di_tavola(g[0].to_int(), g[1].to_int(), g[2].to_int(), a["ora"], a["fuso"], a["lat"], a["lon"])


## da che parte sta il sole vero, gradi da nord; NAN se la missione non dice giorno e luogo (vale la tavola di Mondo)
static func azimut(missione: Dictionary) -> float:
	var a: Dictionary = missione["ambiente"]
	if not a.has_all(["data", "fuso", "lat", "lon"]):
		return NAN
	var g: PackedStringArray = (a["data"] as String).split("-")
	return SoleVero.posizione(g[0].to_int(), g[1].to_int(), g[2].to_int(), a["ora"], a["fuso"], a["lat"], a["lon"]).y
