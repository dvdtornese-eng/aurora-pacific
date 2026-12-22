class_name AmbienteMissione
extends RefCounted
## Dai dati «ambiente» di una missione al mondo che si vede: mappa, ora con il sole vero di quel giorno e di quel posto, tempo, vento.
##   { "mappa": "midway", "data": "1942-06-04", "fuso": -12, "ora": 6.27, "livello": 0.2, "foschia": 0.15, "vento": [x, y, z] }
## Senza «data» e «fuso», o su una mappa senza coordinate, l'ora si usa com'è.


## la mappa da caricare: vuota = mare aperto. Una missione senza ambiente (volo libero) si vola a Midway
static func mappa(missione: Dictionary) -> String:
	var id: String = (missione.get("ambiente", {}) as Dictionary).get("mappa", "midway")
	return id if FileAccess.file_exists(MondoSim.MAPPE % [id, "json"]) else ""


static func applica(missione: Dictionary) -> void:
	var a: Dictionary = missione.get("ambiente", {})
	if a.is_empty():
		return
	var v: Array = a.get("vento", [0, 0, 0])
	if v[0] != 0 or v[2] != 0:              # vento zero vuol dire «non sposta gli aerei»: onde e nuvole tengono il loro
		Mondo.vento = Vector2(v[0], v[2])
	Mondo.imposta(ora(missione), a.get("livello", 0.0), a.get("foschia", 0.0))


## l'ora da dare a Mondo perché il sole stia all'altezza vera
static func ora(missione: Dictionary) -> float:
	var a: Dictionary = missione["ambiente"]
	var id: String = mappa(missione)
	if id == "" or not a.has("data") or not a.has("fuso"):
		return a["ora"]
	var posto: Dictionary = MondoSim.leggi_mappa(id).get("origine_geografica", {})
	if posto.is_empty():
		return a["ora"]
	var g: PackedStringArray = (a["data"] as String).split("-")
	return SoleVero.ora_di_tavola(g[0].to_int(), g[1].to_int(), g[2].to_int(), a["ora"], a["fuso"], posto["lat"], posto["lon"])
