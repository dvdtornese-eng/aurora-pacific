class_name PassoVolo
extends RefCounted
## Che cosa fare adesso, in volo: una parola, la frase della missione, quanto è lontano e dove sta. Si ricava dalla partita e dai segni
## dell'HUD, uguale per tutte le missioni e i voli liberi; non cambia niente di come va la partita.
## Fra gli obiettivi aperti parla del più nuovo di quelli che compaiono in volo (è l'urgenza), altrimenti di quello principale. Uno con
## `in_attesa` (la Battaglia aperta fra una cosa e l'altra) conta solo quando non ce ne sono altri: lì si va dove si vuole. Quando gli
## obiettivi sono facoltativi (`Obiettivi.fronti`) parla di quello verso cui chi gioca sta andando.

const Obiettivi := preload("res://interfaccia/hud/obiettivi.gd")

const ARRIVA_M: float = 2000.0       ## m: più vicino di così non si è più «in arrivo»
const PARTE_M: float = 2600.0        ## m: più lontano di così torna la tappa «arrivaci»; lo scarto evita che la parola vada e venga
const DECOLLO_S: float = 120.0       ## s: dopo, stare fermi a terra non è più un decollo
const BASSO_M: float = 35.0          ## m dal suolo: chi comincia più basso di così sta ancora decollando (op1-m1)
const BASSO_S: float = 40.0
const CAPO_M: float = 3000.0


## l'obiettivo di cui parlare, "" se non ce n'è uno aperto
static func corrente(dati: Dictionary, stati: Dictionary) -> String:
	var aperti: Array = stati.keys().filter(func(id: String) -> bool: return stati[id] == 0)
	if aperti.size() > 1:
		aperti = aperti.filter(func(id: String) -> bool: return not in_attesa(dati, id))
	var principale: String = ""
	for i: int in range(aperti.size() - 1, -1, -1):
		var id: String = aperti[i]
		if _genere(dati, id) == "principale":
			principale = id
		else:
			return id
	return principale


static func in_attesa(dati: Dictionary, id: String) -> bool:
	return (dati.get("obiettivi", []) as Array).any(func(o: Dictionary) -> bool: return o["id"] == id and o.get("in_attesa", false))


static func _genere(dati: Dictionary, id: String) -> String:
	for o: Dictionary in dati.get("obiettivi", []):
		if o["id"] == id:
			return str(o.get("genere", ""))
	return "principale"


## il passo di adesso, vuoto se non c'è niente da dire. `segnati`: chi l'HUD ha già in ambra; `prima`: il passo di un istante fa.
## {id, azione, testo, distanza (-1), quanti (0), meta (Vector3.INF), amico, poi (l'azione che viene dopo «arrivaci»)}
static func ora(p: Partita, dati: Dictionary, obiettivi: Obiettivi, segnati: PackedInt32Array, senza_carico: bool,
		prima: Dictionary = {}) -> Dictionary:
	var io: Aereo = p.giocatore
	if io == null or not io.vivo or p.finita or dati.has("scuola"):      # la scuola di volo ha i suoi segni, un gesto alla volta
		return {}
	var id: String = obiettivi.scelto if obiettivi.scelto != "" else corrente(dati, obiettivi.stati)
	var cose: Dictionary = obiettivi.di(p, dati, id, senza_carico)
	var mezzi: Array[Mezzo] = cose["mezzi"]
	var posti: PackedVector3Array = cose["posti"]
	var passo: Dictionary = {"id": id, "azione": &"esegui", "testo": "", "distanza": -1.0, "quanti": 0, "meta": Vector3.INF, "amico": false, "poi": &"", "lettera": ""}
	for f: Dictionary in obiettivi.fronti:
		if f["id"] == id:
			passo["lettera"] = f["lettera"]
	for o: Dictionary in dati.get("obiettivi", []):
		if o["id"] == id:
			passo["testo"] = TestiMissione.testo(str(o.get("testo", "")))
	# chi attacca quelli che si scortano: il segno ambra è su di loro, ed è di loro che si parla
	var assalto: Array[Mezzo] = []
	if not mezzi.is_empty() and mezzi.all(func(m: Mezzo) -> bool: return not m.pare_nemico(io)):
		for i: int in segnati:
			var m: Mezzo = p.mezzo(i)
			if m is Aereo and m.vivo and m.pare_nemico(io):
				assalto.append(m)
	if not assalto.is_empty():
		mezzi = assalto
	if not mezzi.is_empty():
		var vicino: Mezzo = mezzi[0]
		var nemici: int = 0
		for m: Mezzo in mezzi:
			if io.pos.distance_squared_to(m.pos) < io.pos.distance_squared_to(vicino.pos):
				vicino = m
		for m: Mezzo in mezzi:
			nemici += int(m is Aereo and m.pare_nemico(io))
		passo["meta"] = vicino.pos
		if not vicino.pare_nemico(io):
			passo["azione"] = &"proteggi"
			passo["amico"] = true
		elif vicino is Aereo:
			passo["azione"] = &"abbatti"
			passo["quanti"] = nemici
		elif vicino is Nave:
			passo["azione"] = &"nave"
		else:
			passo["azione"] = &"bombarda" if not senza_carico and (dati.get("giocatore", {}) as Dictionary).has("carico") else &"mitraglia"
	elif not posti.is_empty():
		passo["meta"] = posti[0]
		passo["azione"] = &"casa" if cose["casa"] else &"vai"
		passo["amico"] = cose["casa"]
	if passo["azione"] == &"esegui" and in_attesa(dati, id):
		passo["azione"] = &"libero"
	elif passo["azione"] == &"esegui":
		var capo: Aereo = _capo(p, io)
		if capo != null:                  # in formazione, o in cerca di qualcosa che non si vede ancora: si sta col capo
			passo["azione"] = &"segui"
			passo["meta"] = capo.pos
			passo["amico"] = true
	if passo["meta"] != Vector3.INF:
		passo["distanza"] = io.pos.distance_to(passo["meta"])
	var alto: float = io.pos.y - p.mondo.quota_suolo(io.pos.x, io.pos.z)
	if (io.a_terra and PianoVolo.decollo(dati) and p.secondi() < DECOLLO_S) or (p.secondi() < BASSO_S and alto < BASSO_M and not io.a_terra):
		passo["azione"] = &"decolla"
		passo["distanza"] = -1.0
		passo["quanti"] = 0
	elif passo["azione"] == &"casa" and passo["distanza"] < ARRIVA_M and _vuole_atterrare(dati):
		passo["azione"] = &"atterra"
	elif passo["azione"] not in [&"casa", &"vai", &"esegui", &"segui", &"libero"]:
		var lontano: float = ARRIVA_M if prima.get("azione", &"") == &"raggiungi" and prima.get("id", "") == id else PARTE_M
		if passo["distanza"] > lontano:
			passo["poi"] = passo["azione"]
			passo["azione"] = &"raggiungi"
			passo["quanti"] = 0
	return passo


## la missione si chiude solo posandosi (la scuola e poche altre)
static func _vuole_atterrare(dati: Dictionary) -> bool:
	return _a_terra(dati.get("esito", {})) or _a_terra(dati.get("obiettivi", []))


static func _a_terra(c: Variant) -> bool:
	if c is Dictionary:
		return (c as Dictionary).get("tipo", "") == "a_terra" or (c as Dictionary).values().any(_a_terra)
	return c is Array and (c as Array).any(_a_terra)


## l'aereo amico più vicino, se ce n'è uno a portata d'occhio
static func _capo(p: Partita, io: Aereo) -> Aereo:
	var meglio: Aereo = null
	var quanto: float = CAPO_M * CAPO_M
	for a: Aereo in p.aerei:
		var d: float = a.pos.distance_squared_to(io.pos)
		if a != io and a.vivo and not a.pare_nemico(io) and d < quanto:
			quanto = d
			meglio = a
	return meglio
