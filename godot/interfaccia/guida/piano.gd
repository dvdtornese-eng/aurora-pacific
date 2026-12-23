class_name PianoVolo
extends RefCounted
## Che cosa si fa in una missione, in poche tappe, letto dai suoi dati (Davide, 22/12: «gli fai capire bene cosa deve fare prima di
## partire durante il gioco. Deve essere tutto facilitato e guidato»). Nessuna missione ha righe scritte apposta: gli obiettivi
## principali dicono il che cosa (`segna`, o le condizioni), la partenza dice se si decolla, un segno `casa` dice se si rientra.
## Lo stesso vocabolario serve al briefing (le tappe) e al volo (il passo di adesso, `PassoVolo`).

const Obiettivi := preload("res://interfaccia/hud/obiettivi.gd")

## azione → la parola a schermo (chiave di lingue/hud.csv)
const PAROLE: Dictionary[StringName, String] = {
	&"decolla": "TAKE OFF NOW", &"raggiungi": "MOVE IN", &"abbatti": "SHOOT THEM DOWN", &"nave": "HIT THE SHIPS",
	&"bombarda": "BOMB THE TARGET", &"mitraglia": "STRAFE THE TARGET", &"proteggi": "COVER THEM", &"vai": "FLY THERE",
	&"casa": "HEAD HOME", &"atterra": "LAND NOW", &"segui": "FOLLOW LEAD", &"esegui": "LISTEN UP",
	&"libero": "FREE HUNT",
}
const LONTANO_M: float = 3000.0      ## m: se il primo bersaglio è più lontano di così, la prima tappa è arrivarci
const TAPPE_MASSIME: int = 4         ## su un telefono di più non si leggono


## le tappe di una missione, in ordine: [{azione, testo (chiave di campagna, "" se non c'è), distanza_m (-1 se non conta)}]
static func tappe(m: Dictionary) -> Array[Dictionary]:
	var v: Array[Dictionary] = []
	if decollo(m):
		v.append(_tappa(&"decolla"))
	var principali: Array = (m.get("obiettivi", []) as Array).filter(func(o: Dictionary) -> bool: return o.get("genere", "") == "principale")
	for o: Dictionary in principali:
		if o.get("in_attesa", false):             # la Battaglia aperta non ha tappe: le cose da fare arrivano mentre si vola
			v.append(_tappa(&"libero", str(o.get("testo", ""))))
			return v
	var casa: bool = rientra(m)
	for i: int in principali.size():
		var o: Dictionary = principali[i]
		var bersaglio: Dictionary = bersaglio_di(o, m)
		var azione: StringName = bersaglio["azione"]
		if i == 0 and azione != &"proteggi" and azione != &"casa" and bersaglio["distanza_m"] > LONTANO_M:
			v.append(_tappa(&"raggiungi", "", bersaglio["distanza_m"]))
		# due obiettivi con la stessa azione non fanno due tappe uguali
		if v.is_empty() or v.back()["azione"] != azione:
			v.append(_tappa(azione, str(o.get("testo", ""))))
	if casa and (v.is_empty() or v.back()["azione"] != &"casa"):
		v.append(_tappa(&"casa"))
	while v.size() > TAPPE_MASSIME:
		v.remove_at(v.size() - 2)           # si tengono l'inizio e il rientro
	return v


static func _tappa(azione: StringName, testo: String = "", distanza_m: float = -1.0) -> Dictionary:
	return {"azione": azione, "testo": testo, "distanza_m": distanza_m}


## si parte fermi (dal ponte o dalla pista)
static func decollo(m: Dictionary) -> bool:
	var g: Dictionary = m.get("giocatore", {})
	return g.has("sul_ponte") or g.has("a_terra") or g.has("sulla_pista")


## c'è un «torna a casa» da qualche parte: in un obiettivo, fra i segni della missione o fra quelli che compaiono dopo
static func rientra(m: Dictionary) -> bool:
	return _con_casa(m.get("obiettivi", [])) or _con_casa(m.get("segna", []))


static func _con_casa(c: Variant) -> bool:
	if c is Dictionary:
		if (c as Dictionary).get("casa", false) == true:
			return true
		return (c as Dictionary).values().any(_con_casa)
	return c is Array and (c as Array).any(_con_casa)


## di che cosa si occupa un obiettivo: {azione, distanza_m dal punto di partenza (-1 se non si sa)}
static func bersaglio_di(o: Dictionary, m: Dictionary) -> Dictionary:
	var voci: Array = []
	for x: Variant in o.get("segna", []):
		voci.append(x if x is Dictionary else {"cosa": x})
	if voci.is_empty():
		var nomi: Array = []
		Obiettivi._da_fermare(o.get("riesce", {}), nomi)
		for n: Variant in nomi:
			voci.append({"cosa": n})
	if voci.is_empty():
		var difese: Array = []
		for parte: String in ["riesce", "fallisce"]:
			Obiettivi._bersagli_di(o.get(parte, {}), difese)
		for n: Variant in difese:
			voci.append({"cosa": n})
	for voce: Dictionary in voci:
		if voce.get("casa", false):
			continue
		var azione: StringName = azione_di(str(voce.get("cosa", "")), m)
		if azione != &"esegui":
			return {"azione": azione, "distanza_m": _distanza(str(voce["cosa"]), m)}
	return {"azione": &"casa" if not voci.is_empty() else &"esegui", "distanza_m": -1.0}


## che cosa si fa a chi ha quel nome nei dati: un gruppo, una nave, un bersaglio a terra, un punto
static func azione_di(nome: String, m: Dictionary) -> StringName:
	var io: Dictionary = m.get("giocatore", {})
	var parte: String = str(io.get("parte", ""))
	if nome == Obiettivi.NAVE_VICINA:
		return &"nave"
	if nome == Obiettivi.A_TERRA:
		return &"bombarda" if io.has("carico") else &"mitraglia"
	if (m.get("punti", {}) as Dictionary).has(nome):
		return &"vai"
	for coppia: Array in [["gruppi", &"abbatti"], ["navi", &"nave"], ["bersagli", &"bombarda"], ["contraerea", &"mitraglia"]]:
		for x: Dictionary in m.get(coppia[0], []):
			if str(x.get("id", "")) == nome:
				if str(x.get("parte", "")) == parte:
					return &"proteggi"
				var azione: StringName = coppia[1]
				return &"mitraglia" if azione == &"bombarda" and not io.has("carico") else azione
	return &"esegui"


## quanto è lontano dalla partenza, in pianta
static func _distanza(nome: String, m: Dictionary) -> float:
	var qui: Vector2 = _posto(m.get("giocatore", {}), m)
	var li: Vector2 = Vector2.INF
	var punti: Dictionary = m.get("punti", {})
	if punti.has(nome):
		li = _pianta(punti[nome])
	for lista: String in ["gruppi", "navi", "bersagli", "contraerea"]:
		for x: Dictionary in m.get(lista, []):
			if str(x.get("id", "")) == nome:
				li = _posto(x, m)
	return qui.distance_to(li) if qui.is_finite() and li.is_finite() else -1.0


static func _posto(x: Dictionary, m: Dictionary) -> Vector2:
	if x.has("pos"):
		return _pianta(x["pos"])
	var accanto: Dictionary = x.get("accanto", {})
	if str(accanto.get("a", "")) == "giocatore" and (m.get("giocatore", {}) as Dictionary).has("pos"):
		return _pianta(m["giocatore"]["pos"])
	return Vector2.INF


## [x, z] oppure [x, quota, z]; una stringa è il nome di un punto
static func _pianta(p: Variant) -> Vector2:
	if not p is Array or (p as Array).size() < 2:
		return Vector2.INF
	var a: Array = p
	return Vector2(float(a[0]), float(a[a.size() - 1]))
