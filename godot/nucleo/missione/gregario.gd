class_name Gregario
extends RefCounted
## «Gregari sempre presenti, un po' davanti» (Davide): ogni missione di campagna ha un compagno vero, che esegue gli ordini.
## Se la missione ne ha già uno (chi ti segue col tuo aereo, o un caccia accanto a te) è lui, anche se la storia non lo faceva
## obbedire; se no ne nasce uno del tuo aereo.
## La missione in cui la storia ti vuole solo lo scrive nei dati: "senza_gregario": "perché".
## Quella in cui il posto del compagno fa parte della storia: "gregario_al_suo_posto": "perché" (lì non si sposta davanti).

const NOME: StringName = &"gregario_tuo"
const POSTO := Vector3(40.0, 12.0, 4.0)        ## avanti, destra, su; con chi si segue il giocatore vale 1,6 volte (Compiti._segui)
const ACCANTO: Array = [64.0, 19.0, 6.0]       ## lo stesso posto, per chi ci nasce o ci viene portato
const PESANTI: Array[StringName] = [&"bombardiere", &"silurante"]   ## restano in formazione: si difendono coi mitraglieri
const IN_LOTTA := Vector3(-80.0, 45.0, 4.0)     ## con un nemico addosso si scosta dietro e di lato: davanti starebbe fra te e chi insegui
const LOTTA: float = 1200.0                    ## m: un aereo nemico più vicino di così e si combatte
const VICINO: float = 2500.0                   ## m
const DECOLLATO: float = 600.0                 ## m dalla partenza, staccato da terra: allora arriva chi aspettava che tu decollassi
const DA_DIETRO: Array = [-180.0, 35.0, 30.0]  ## e arriva da dietro, non compare davanti agli occhi


static func in_lotta(b: Battaglia) -> bool:
	var io: Aereo = b.giocatore
	return b.aerei.any(func(o: Aereo) -> bool: return o.vivo and o.squadra != io.squadra and o.pos.distance_squared_to(io.pos) < LOTTA * LOTTA)


static func combatte(g: GruppoMissione) -> bool:
	return g.ruolo == &"caccia" or (g.gregario and g.ruolo not in PESANTI)


static func assicura(b: Battaglia, dati: Dictionary) -> void:
	if dati.has("senza_gregario") or not String(dati.get("id", "")).begins_with("op"):
		return
	var io: Aereo = b.giocatore
	var segue: GruppoMissione = null
	var accanto: bool = false
	for g: GruppoMissione in b.elenco:
		if g.squadra != io.squadra or not g.in_volo or g.nome in b.si_scortano:
			continue
		var capo: Aereo = g.sq.capo
		if g.compito.get("tipo", "") == "segui" and StringName(g.compito.get("capo", "")) == &"giocatore" \
				and g.membri.size() <= 3 and (capo.tipo == io.tipo or g.ruolo == &"caccia"):
			if segue == null or (segue.sq.capo.tipo != io.tipo and capo.tipo == io.tipo):
				segue = g
		elif g.obbedisce and g.ruolo == &"caccia" and g.compito.get("tipo", "") != "guida" and capo.pos.distance_to(io.pos) < VICINO:
			accanto = true
	if segue != null:
		segue.obbedisce = true             # anche quello della storia: da qui i tuoi ordini li esegue
		if dati.has("gregario_al_suo_posto"):     # la missione lo vuole dov'è (lo scrive nei dati, col perché): obbedisce e basta
			return
		segue.gregario = true
		if segue.sq.capo.pos.distance_to(io.pos) < VICINO:
			_porta_avanti(b, segue)
	elif not accanto:
		_nasce(b, dati)


static func _nasce(b: Battaglia, dati: Dictionary) -> void:
	var io: Dictionary = dati["giocatore"]
	var d: Dictionary = {"id": String(NOME), "tipo": io["tipo"], "parte": io["parte"], "ruolo": io["ruolo"], "quanti": 1,
			"formazione": "sezione", "esperienza": "normale",
			"compito": {"tipo": "segui", "capo": "giocatore"}, "in_attesa": b.giocatore.a_terra or io.has("sul_ponte")}
	var f: Vector3 = b.verso_iniziale      # non «accanto»: chi parte da terra o dal ponte non ha una rotta da copiare
	var p: Vector3 = b.giocatore.pos + f * ACCANTO[0] + f.cross(Vector3.UP) * ACCANTO[1] + Vector3.UP * ACCANTO[2]
	d["pos"] = [p.x, p.y, p.z]
	d["verso"] = f
	for k: String in ["livrea", "versione"]:
		if io.has(k):
			d[k] = io[k]
	var tutti: Array = (dati["gruppi"] as Array).duplicate()
	tutti.append(d)
	b._dati = dati.duplicate()             # la copia della battaglia (chi ce l'ha data non cambia): Campagna.partenza lo deve trovare
	b._dati["gruppi"] = tutti
	b._metti_gruppo(d)
	(b.gruppi[NOME] as GruppoMissione).gregario = true


static func _porta_avanti(b: Battaglia, g: GruppoMissione) -> void:
	b._porta_accanto(g, {"a": "giocatore", "scarto": ACCANTO})


## il giocatore è partito da terra o dal ponte: chi lo aspettava entra quando è in volo
static func passo(b: Battaglia) -> void:
	var g: GruppoMissione = b.gruppi.get(NOME)
	if g == null or g.in_volo or g.via or not b.giocatore.vivo or b.giocatore.a_terra:
		return
	if b.giocatore.pos.distance_to(b.inizio_giocatore) > DECOLLATO:
		b.entra(NOME, {"a": "giocatore", "scarto": DA_DIETRO})


## il giocatore è stato portato altrove (azione «salto»): il gregario va con lui
static func segui_il_salto(b: Battaglia) -> void:
	for g: GruppoMissione in b.elenco:
		if g.gregario and g.in_volo and not g.via and b.primo_di(g.nome) != null:
			_porta_avanti(b, g)
