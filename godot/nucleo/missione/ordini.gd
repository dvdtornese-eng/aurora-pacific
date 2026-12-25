class_name Ordini
extends RefCounted
## Gli ordini del giocatore ai gregari (ComandiVolo.ordine, 1..6): ogni ordine è un compito nuovo per i gruppi che lo ascoltano.
## La missione può dare un altro compito dopo: vale sempre l'ultimo.
##   COVER resta con me e ammazza chi mi viene in coda · ATTACK attacca il gruppo nemico più vicino · FORM UP in formazione, non si lascia
##   il posto · MY TARGET attacca il gruppo che ho davanti al muso · BREAK ognuno per sé, vicino a me · GO HOME torna alla partenza

enum Ordine { NESSUNO, COPRIMI, ATTACCA, IN_FORMAZIONE, IL_MIO_BERSAGLIO, SCIOGLIETE, A_CASA }

const NOMI: Array[StringName] = [&"", &"COVER", &"ATTACK", &"FORM UP", &"MY TARGET", &"BREAK", &"GO HOME"]   ## per l'Evento ORDINE

const TASTO: int = 7              ## ComandiVolo.ordine del tasto del telefono: «attacca», oppure «copri» se sta già attaccando per te
const SENTE: float = 6000.0        ## m: più lontano di così il gregario non risponde
const DAVANTI: float = 0.9         ## coseno di circa 25 gradi: il bersaglio indicato col muso
const MIRA: float = 7000.0         ## m: fin dove si può indicare
const IN_VISTA: float = 3000.0     ## m da chi gioca: nella Battaglia aperta «attacca» vale per chi è qui attorno, e se scappa più in là il gregario torna


## i gruppi che ascoltano il giocatore: il gregario e i caccia della sua parte, in volo e a portata di radio, se la missione non dice di no
static func gregari(b: Battaglia) -> Array[GruppoMissione]:
	var t: Array[GruppoMissione] = []
	for g: GruppoMissione in b.elenco:
		if g.squadra != b.giocatore.squadra or (g.ruolo != &"caccia" and not g.gregario) or not g.obbedisce or not g.in_volo or g.via or g.sq == null \
				or g.compito.get("tipo", "") == "guida":
			continue
		var primo: Aereo = b.primo_di(g.nome)
		if primo != null and (resta_in_vista(b, g) or (primo.pos - b.giocatore.pos).length_squared() < SENTE * SENTE):
			t.append(g)
	return t


## «gregari sempre presenti»: nella Battaglia aperta il compagno ti sente ovunque sia e non insegue nessuno fuori dalla tua vista. Prima
## stava dietro a chi scappava anche per 6 km, e da lì «copri» non lo sentiva più (25/12). Le missioni aspettano il sì di Davide
static func resta_in_vista(b: Battaglia, g: GruppoMissione) -> bool:
	return g.gregario and b.infinita != null


## chi vale la pena di attaccare restando con chi gioca
static func a_portata(b: Battaglia, o: Aereo) -> bool:
	return b.infinita == null or o.pos.distance_squared_to(b.giocatore.pos) < IN_VISTA * IN_VISTA


## l'aereo più vicino al giocatore fra quelli che ascoltano: è lui che risponde
static func vicino(b: Battaglia, chi: Array[GruppoMissione]) -> Aereo:
	var scelto: Aereo = null
	var meglio: float = INF
	for g: GruppoMissione in chi:
		var a: Aereo = b.primo_di(g.nome)
		var d: float = (a.pos - b.giocatore.pos).length_squared()
		if d < meglio:
			meglio = d
			scelto = a
	return scelto


## chi sta attaccando per ordine del giocatore quel gruppo, -1 se nessuno: è il segno sul suo bersaglio (Segni)
static func preda(b: Battaglia, g: GruppoMissione) -> int:
	if (g.ordinato != Ordine.ATTACCA and g.ordinato != Ordine.IL_MIO_BERSAGLIO) or g.sq.capo == null:
		return -1
	if g.sq.capo.intento.bersaglio >= 0:
		return g.sq.capo.intento.bersaglio
	var nomi: Array = g.compito.get("gruppi", [])
	var primo: Aereo = b.primo_di(StringName(nomi[0])) if not nomi.is_empty() else null
	return primo.id if primo != null else -1


## vero se un gregario sta attaccando perché glielo hai detto: decide che cosa fa e che cosa dice il tasto del telefono
static func attacca_per_me(b: Battaglia) -> bool:
	return gregari(b).any(func(g: GruppoMissione) -> bool: return preda(b, g) >= 0)


## vero se qualcuno ha sentito e può obbedire
static func dai(b: Battaglia, ordine: Ordine) -> bool:
	var chi: Array[GruppoMissione] = gregari(b)
	if chi.is_empty() or not b.giocatore.vivo:
		return false
	var compito: Dictionary = {}
	match ordine:
		Ordine.COPRIMI:
			compito = {"tipo": "segui", "capo": "giocatore"}
		Ordine.ATTACCA:
			compito = _attacca(b, _vicino(b))
		Ordine.IL_MIO_BERSAGLIO:
			compito = _attacca(b, _davanti(b))
		Ordine.SCIOGLIETE:
			compito = {"tipo": "libero"}
		Ordine.A_CASA:
			compito = {"tipo": "rientra", "verso": "partenza"}
	if compito.is_empty() and ordine != Ordine.IN_FORMAZIONE:
		return false
	for g: GruppoMissione in chi:
		if ordine == Ordine.IN_FORMAZIONE:
			var s: Vector3 = Compiti._posto(b, g, &"giocatore")
			g.assegna({"tipo": "scorta", "gruppo": "giocatore", "scarto": [s.x, s.y, s.z], "ingaggia_m": 0}, b.passo_n)
		else:
			g.assegna(compito, b.passo_n)
		g.ordinato = ordine
	return true


static func _attacca(b: Battaglia, chi: Aereo) -> Dictionary:
	return {"tipo": "attacca", "gruppi": [String(b.gruppo_di(chi.id))]} if chi != null else {}


static func _vicino(b: Battaglia) -> Aereo:
	var scelto: Aereo = null
	var meglio: float = INF
	for o: Aereo in b.nemici_di(b.giocatore.squadra):
		var d: float = (o.pos - b.giocatore.pos).length_squared()
		if d < meglio and a_portata(b, o):
			meglio = d
			scelto = o
	return scelto


static func _davanti(b: Battaglia) -> Aereo:
	var io: Aereo = b.giocatore
	var scelto: Aereo = null
	var meglio: float = DAVANTI
	for o: Aereo in b.nemici_di(io.squadra):
		var d: Vector3 = o.pos - io.pos
		var quanto: float = io.avanti().dot(d.normalized())
		if quanto > meglio and d.length() < MIRA:
			meglio = quanto
			scelto = o
	return scelto
