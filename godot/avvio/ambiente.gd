class_name AmbienteMissione
extends RefCounted
## Dai dati «ambiente» di una missione al mondo che si vede: mappa, ora con il sole vero di quel giorno e di quel posto, tempo, vento.
##   { "mappa": "midway", "data": "1942-06-04", "fuso": -12, "lat": 28.2075, "lon": -177.35, "ora": 6.27, "livello": 0.2, "foschia": 0.15, "vento": [x, y, z], "sole_max": 50 }
## Senza data, fuso, lat e lon l'ora si usa com'è.

## bersagli che un modello non ce l'hanno: un fumogeno è solo il suo fumo. Serbatoi e fusti ci sono dal 22/12
const SENZA_MODELLO: Array[StringName] = [&"fumogeno"]


const PIANTE_FINO_A: float = 600.0     ## m, con le piante rade

## la mappa da caricare: vuota = mare aperto. Una missione senza ambiente (volo libero) si vola a Midway
static func mappa(missione: Dictionary) -> String:
	var id: String = (missione.get("ambiente", {}) as Dictionary).get("mappa", "midway")
	return id if FileAccess.file_exists(MondoSim.MAPPE % [id, "json"]) else ""


## le isole che stanno attorno alla mappa (`ambiente.contorno`), o niente: senza mappa sotto non si posano
static func contorno(missione: Dictionary) -> String:
	var id: String = (missione.get("ambiente", {}) as Dictionary).get("contorno", "")
	return id if id != "" and mappa(missione) != "" and FileAccess.file_exists(MondoSim.MAPPE % [id, "json"]) else ""


## le missioni che si possono giocare davvero: il motore sa leggerne il formato, la loro terra c'è e ogni aereo ha un modello (suo o
## di ripiego), e così ogni cosa da difendere o da colpire a terra: un nemico invisibile è peggio di una missione che manca. Il menu
## mostra solo queste
static func giocabili() -> Array[StringName]:
	return Campagna.giocabili().filter(func(id: StringName) -> bool: return manca(Campagna.missione(id)).is_empty())


## che cosa manca a una missione per entrare nel menu: la mappa, un aereo, una nave o un bersaglio a terra senza modello
static func manca(m: Dictionary) -> PackedStringArray:
	var r: PackedStringArray = []
	var chiesta: String = (m["ambiente"] as Dictionary)["mappa"]
	if not int(m["formato"]) in Partita.FORMATI:
		r.append("formato %d" % int(m["formato"]))
	if chiesta != "mare" and mappa(m) == "":
		r.append("mappa " + chiesta)
	var prima: Dictionary = SchedaMezzo.ripieghi
	SchedaMezzo.ripieghi = m.get("ripiego_modelli", {})
	for g: Dictionary in [m["giocatore"]] + (m["gruppi"] as Array):
		if SchedaMezzo.di(StringName(g["tipo"])) == null:
			r.append(g["tipo"])
	for n: Dictionary in m.get("navi", []):
		if SchedaMezzo.di(StringName(n["tipo"]), &"nave") == null:
			r.append(n["tipo"])
	for v: Dictionary in m.get("agenti", []):
		if TipiAgenti.in_aria(v) and SchedaMezzo.di(TipiAgenti.di(v)) == null:
			r.append(TipiAgenti.di(v))
	SchedaMezzo.ripieghi = prima
	for x: Dictionary in m.get("bersagli", []):
		if VistaTerra.cartella(StringName(x["tipo"])) == &"" and not StringName(x["tipo"]) in SENZA_MODELLO and not VistaParcheggio.ha(StringName(x["tipo"])):
			r.append(x["tipo"])
	return r


## La Battaglia aperta tiene meno piante (Davide, 29/12: la qualità va sugli aerei, non sui cespugli): `ambiente.piante` è la parte
## di alberi e cespugli che resta, e dove restano meno si disegnano anche meno lontano. Il resto del gioco non cambia
static func per_le_piante(missione: Dictionary, p: ProfiloGrafico) -> ProfiloGrafico:
	var quante: float = (missione.get("ambiente", {}) as Dictionary).get("piante", 1.0)
	if quante >= 1.0:
		return p
	var r: ProfiloGrafico = p.duplicate() as ProfiloGrafico
	r.vegetazione = quante
	r.piante_densita *= quante
	r.piante_raggio = minf(r.piante_raggio, PIANTE_FINO_A)
	return r


static func applica(missione: Dictionary) -> void:
	var a: Dictionary = missione.get("ambiente", {})
	if a.is_empty():
		return
	var v: Array = a.get("vento", [0, 0, 0])
	if v[0] != 0 or v[2] != 0:              # vento zero vuol dire «non sposta gli aerei»: onde e nuvole tengono il loro
		Mondo.vento = Vector2(v[0], v[2])
	Mondo.imposta(ora(missione), a.get("livello", 0.0), a.get("foschia", 0.0), azimut(missione))


## l'ora da dare a Mondo perché il sole stia all'altezza vera. `sole_max` (gradi, facoltativo) tiene il sole disegnato e la sua
## luce non più alti di così, per averlo in vista volando: l'azimut resta quello vero e le regole (nucleo) non cambiano
static func ora(missione: Dictionary) -> float:
	var a: Dictionary = missione["ambiente"]
	var massimo: float = a.get("sole_max", 90.0)
	if not a.has_all(["data", "fuso", "lat", "lon"]):
		var h: float = a["ora"]
		if h > 6.0 and h < 18.0 and SoleVero.altezza_di_tavola(h) > massimo:
			return SoleVero.ora_ad_altezza(massimo, h < 12.0)
		return h
	var g: PackedStringArray = (a["data"] as String).split("-")
	return SoleVero.ora_di_tavola(g[0].to_int(), g[1].to_int(), g[2].to_int(), a["ora"], a["fuso"], a["lat"], a["lon"], massimo)


## da che parte sta il sole vero, gradi da nord; NAN se la missione non dice giorno e luogo (vale la tavola di Mondo)
static func azimut(missione: Dictionary) -> float:
	var a: Dictionary = missione["ambiente"]
	if not a.has_all(["data", "fuso", "lat", "lon"]):
		return NAN
	var g: PackedStringArray = (a["data"] as String).split("-")
	return SoleVero.posizione(g[0].to_int(), g[1].to_int(), g[2].to_int(), a["ora"], a["fuso"], a["lat"], a["lon"]).y
