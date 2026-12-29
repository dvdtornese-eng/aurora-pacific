class_name Postazioni
extends RefCounted
## Sui grandi aerei chi gioca può lasciare il posto di pilotaggio e mettersi a una torretta vera, o al traguardo di puntamento (R18-R20).
## Intanto l'aereo lo porta il `Copilota`. Quali posti ha un aereo sta in `postazioni`, in dati/aerei/<id>.json; una torretta che la versione
## di quell'aereo non monta non c'è. Con un posto attivo la barra di `ComandiVolo` muove la mira (o corregge la rotta al traguardo) e
## `fuoco` spara con le canne vere di quella torretta: i mitraglieri degli altri posti continuano a sparare da sé.

const GIRO: float = 3.0                 ## rad/s di torretta col comando a fondo
const ALZO_MAX: float = 1.45
const PORTATA: float = 805.0            ## m: fin qui un aereo sta nel mirino della torretta
const GUARDA_A: float = 1500.0          ## m: entrando, la torretta si volta verso il nemico più vicino entro qui
## rad: quanto vicino al bersaglio basta mirare perché i colpi ci vadano (col suo anticipo)
const CONO: Dictionary[String, float] = {"facile": 0.12, "medio": 0.085, "difficile": 0.05}
const ALZARSI_DA: float = 60.0          ## m sul suolo, oppure
const ALZARSI_A: float = 65.0           ## m/s: sotto tutti e due (decollo, richiamata) il posto di pilotaggio non si lascia


## le canne misurate sui modelli (prove/modelli/prova_bocche.gd)
static var _bocche: Dictionary = DatiAerei.leggi_json("res://nucleo/volo/bocche.json")


class Posto:
	extends RefCounted
	var nome: StringName = &""
	var torretta: int = -1               ## in armamento.torrette; −1 = traguardo di puntamento
	var occhi: Vector3 = Vector3.ZERO    ## assi dell'aereo
	var asse: Vector3 = Vector3.BACK
	var coseno: float = -1.0


var posti: Array[Posto] = []
var attivo: int = 0                     ## 0 = al posto di pilotaggio, 1.. = posti[attivo - 1]
var mira_lato: float = 0.0              ## rad dalla prua, + = a destra
var mira_alzo: float = 0.0              ## rad dall'orizzonte, + = in su
var preso: int = -1                     ## id di chi sta nel mirino: lo accende e fa partire lo sparo automatico
var sparando: bool = false              ## le canne di quel posto stanno sparando
var copilota: Copilota = Copilota.new()
var _di: int = -1                       ## di quale aereo sono i posti
var _attesa: float = 0.0
var _colpi: int = 0


## rad/s della mira con la barra a fondo corsa
func giro() -> float:
	return GIRO


func quanti() -> int:
	return posti.size()


func posto() -> Posto:
	return posti[attivo - 1] if attivo > 0 and attivo <= posti.size() else null


func al_traguardo() -> bool:
	var p: Posto = posto()
	return p != null and p.torretta < 0


## i posti di quell'aereo, con le torrette che monta davvero
func prepara(io: Aereo) -> void:
	if io == null or _di == io.id:
		return
	_di = io.id
	posti.clear()
	attivo = 0
	var d: Danni = io.danni as Danni
	var scritti: Array = DatiAerei.di(io.tipo).get("postazioni", [])
	for x: Dictionary in scritti:
		var p: Posto = Posto.new()
		p.nome = StringName(x["nome"])
		p.occhi = Sagome._v(x["occhi"])
		if String(x.get("tipo", "")) == "sgancio":
			if io.portati.is_empty() and io.carico_rimasto <= 0:
				continue
		else:
			var trovata: int = -1
			for i: int in d.armamento.torrette.size():
				if d.armamento.torrette[i].nome == String(x["torretta"]):
					trovata = i
			if trovata < 0:
				continue
			p.torretta = trovata
			p.asse = Sagome._v(x["asse"]).normalized()
			p.coseno = x["cos"]
		posti.append(p)


## dai comandi ci si può alzare: non appena staccati dal ponte o dalla pista, bassi e lenti, il copilota finirebbe in acqua
func si_puo_alzare(b: Battaglia, io: Aereo) -> bool:
	return io.vivo and not io.a_terra and (attivo > 0 or io.tas >= ALZARSI_A or io.pos.y - b.mondo.quota_suolo(io.pos.x, io.pos.z) >= ALZARSI_DA)


## passa al posto chiesto, se si può: in volo, da vivi
func cambia(b: Battaglia, io: Aereo, chiesto: int) -> void:
	prepara(io)
	var n: int = chiesto if chiesto >= 0 and chiesto <= posti.size() and si_puo_alzare(b, io) else 0
	if n == attivo:
		return
	attivo = n
	preso = -1
	sparando = false
	_attesa = 0.15
	var d: Danni = io.danni as Danni
	var p: Posto = posto()
	d.armamento.torrette_occupate = 1 << p.torretta if p != null and p.torretta >= 0 else 0
	if attivo == 0:
		copilota.lascia()
	elif p.torretta >= 0:
		_punta_entrando(b, io, p)


## la direzione di mira nel mondo. L'orizzonte resta dritto: la torretta non rolla con l'aereo
func direzione(io: Aereo) -> Vector3:
	var lato: float = _prua(io) + mira_lato
	var piano: float = Numeri.coseno(mira_alzo)
	return Vector3(Numeri.sen(lato) * piano, Numeri.sen(mira_alzo), -Numeri.coseno(lato) * piano)


## dal traguardo di puntamento: dove cadrebbe la bomba lasciata ora, da quella quota
func verso_bersaglio(io: Aereo, quota: float) -> Vector3:
	var avanti: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z)
	return (avanti * Ordigno.tempo_di_caduta(quota, io.vel.y) + Vector3.DOWN * quota).normalized()


## un passo alla torretta: la barra la gira, le canne sparano dove puntano, appena girate verso chi sta nel mirino come quelle sulle ali
func tiro(b: Battaglia, io: Aereo, c: ComandiVolo) -> void:
	var p: Posto = posto()
	preso = -1
	sparando = false
	if p == null or p.torretta < 0 or not io.vivo:
		return
	mira_lato = wrapf(mira_lato + c.rollio * GIRO * Partita.DT, -Numeri.PIG, Numeri.PIG)
	mira_alzo = clampf(mira_alzo + c.beccheggio * GIRO * Partita.DT, -ALZO_MAX, ALZO_MAX)
	var assi: Quaternion = _assi(io)
	var dove: Vector3 = direzione(io)
	var asse: Vector3 = assi * p.asse
	var quanto: float = dove.dot(asse)
	if quanto < p.coseno:                                   # oltre il settore la torretta si ferma sul bordo
		var fuori: Vector3 = dove - asse * quanto
		if fuori.length_squared() > 1e-8:
			dove = asse * p.coseno + fuori.normalized() * sqrt(maxf(0.0, 1.0 - p.coseno * p.coseno))
			_rivolgi(io, dove)
	var d: Danni = io.danni as Danni
	var t: Armi.Torretta = d.armamento.torrette[p.torretta]
	if (d.armamento.torrette_fuori & (1 << p.torretta)) == 0:
		t.verso = dove
	var canne: PackedVector3Array = punte(io.tipo, t, io.assetto.inverse() * dove)
	var mezzo: Vector3 = Vector3.ZERO
	for x: Vector3 in canne:
		mezzo += x
	var bocca: Vector3 = io.pos + io.assetto * (mezzo / canne.size())
	var meglio: float = INF
	var tiro_a_lui: Vector3 = dove
	var aiuto: float = 0.0
	var cono: float = CONO[b.difficolta]
	for z: Aereo in b.aerei:
		if z.squadra == io.squadra or not z.vivo or z.a_terra or not z.pare_nemico(io):
			continue
		var r: Vector3 = z.pos - bocca
		var dist: float = r.length()
		if dist > PORTATA or dist < 2.0:
			continue
		var la: Vector3 = Armi.versore_di_tiro(bocca, z.pos, z.vel, io.vel, t.arma, true)
		# vale mirare l'aereo o il suo anticipo; da vicino l'aereo è grande e basta meno
		var vicino: float = maxf(dove.dot(r / dist), dove.dot(la))
		if vicino > Numeri.coseno(cono + 8.0 / dist) and 1.0 - vicino < meglio and la.dot(asse) >= p.coseno:
			meglio = 1.0 - vicino
			tiro_a_lui = la
			aiuto = Presa.si_spegne(minf((dove - la).length(), (dove - r / dist).length()) / (cono + 8.0 / dist))
			preso = z.id
	_attesa -= Partita.DT
	var premuto: bool = c.fuoco or (c.fuoco_automatico and preso >= 0)
	if not premuto or (d.armamento.torrette_fuori & (1 << p.torretta)) != 0:
		_attesa = maxf(_attesa, 0.0)
		return
	sparando = true
	var w: Armi.Arma = t.arma
	var intervallo: float = float(w.veri_per_colpo) * 60.0 / (w.cadenza_vera * float(t.canne))
	while _attesa <= 0.0:
		_attesa += intervallo
		_colpi += 1
		var versore: Vector3 = Armi.disperdi(Presa.gira(dove, tiro_a_lui, b.presa.quota * aiuto, b.presa.piega), w.dispersione, b.caso)
		b.armi.colpo_di_torretta(io, b.colpi, b.coda_eventi(), w, io.pos + io.assetto * canne[_colpi % canne.size()], versore, _colpi)


## dove escono i colpi della torretta puntata verso `d` (assi dell'aereo), nei suoi assi: le punte delle canne del modello (bocche.json),
## che girano e si alzano come le muove la vista. Un aereo senza misure spara davanti al perno scritto nei dati
static func punte(tipo: StringName, t: Armi.Torretta, d: Vector3) -> PackedVector3Array:
	var m: Variant = (_bocche.get(String(tipo), {}) as Dictionary).get(t.nome)
	d.y = clampf(d.y, -0.98, 0.98)
	d = d.normalized()
	if m == null:
		var davanti: Vector3 = t.pos + d * 1.2
		var lato: Vector3 = d.cross(Vector3.UP).normalized() * 0.22
		return PackedVector3Array([davanti] if t.canne < 2 else [davanti + lato, davanti - lato])
	var riposo: Array = m["riposo"]
	var piano: Vector2 = Vector2(d.x, d.z).normalized()
	var c: float = float(riposo[0]) * piano.x + float(riposo[1]) * piano.y
	var s: float = float(riposo[1]) * piano.x - float(riposo[0]) * piano.y
	var giro: Basis = Basis(Vector3(c, 0.0, -s), Vector3.UP, Vector3(s, 0.0, c))
	var perno: Vector3 = Sagome._v(m["torretta"]) + giro * Sagome._v(m["canne"])
	var lungo: Vector3 = Vector3.UP.cross(-d).normalized()
	var canne: Basis = Basis(lungo, (-d).cross(lungo), -d)       # come le gira la vista, senza la matematica del sistema
	var fuori: PackedVector3Array = PackedVector3Array()
	for p: Array in m["punte"]:
		fuori.append(perno + canne * Sagome._v(p))
	return fuori


func _punta_entrando(b: Battaglia, io: Aereo, p: Posto) -> void:
	var assi: Quaternion = _assi(io)
	var asse: Vector3 = assi * p.asse
	var meglio: Aereo = null
	var q: float = GUARDA_A * GUARDA_A
	for z: Aereo in b.aerei:
		if z.squadra == io.squadra or not z.vivo or z.a_terra or not z.pare_nemico(io):
			continue
		var r: Vector3 = z.pos - io.pos
		var d2: float = r.length_squared()
		if d2 < q and r.dot(asse) >= p.coseno * sqrt(d2):
			meglio = z
			q = d2
	if meglio != null:
		_rivolgi(io, (meglio.pos - io.pos).normalized())
	elif absf(p.asse.y) > 0.9:            # torretta in alto o in basso: di partenza guarda indietro, da dove arrivano
		mira_lato = Numeri.PIG
		mira_alzo = 0.25 * signf(p.asse.y)
	else:
		_rivolgi(io, asse)


func _rivolgi(io: Aereo, dove: Vector3) -> void:
	mira_lato = wrapf(Numeri.arcotan2(dove.x, -dove.z) - _prua(io), -Numeri.PIG, Numeri.PIG)
	mira_alzo = clampf(Numeri.arcotan2(dove.y, sqrt(dove.x * dove.x + dove.z * dove.z)), -ALZO_MAX, ALZO_MAX)


## l'aereo senza l'inclinazione di virata, se il modello di volo lo sa: la mira non balla quando il copilota vira
static func _assi(io: Aereo) -> Quaternion:
	return io.assetto if io.assetto_volo == Quaternion(0.0, 0.0, 0.0, 0.0) else io.assetto_volo


static func _prua(io: Aereo) -> float:
	var f: Vector3 = _assi(io) * Vector3.FORWARD
	return Numeri.arcotan2(f.x, -f.z)
