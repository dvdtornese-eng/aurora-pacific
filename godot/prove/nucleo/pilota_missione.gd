class_name PilotaMissione
extends PilotaFinto
## Il pilota finto che sa che cosa chiede una missione: come una mano vera ascolta la radio e fa la cosa del momento. Un copione è un
## elenco di passi; vale il primo che si può fare adesso. Di un passo:
##   dopo, finche   inneschi della missione: il passo comincia col primo e smette col secondo
##   fai            vai (dove, quota sul mare, ruote, piano) | caccia (chi, bassa) | fianco (chi) | bombe (su) | mitraglia (su) | guida (chi, dove, quota)
## Non bara: legge le posizioni che un giocatore vede o si sente dire, e muove gli stessi comandi.

const COPIONI: Dictionary[StringName, Array] = {
	&"op1-m1": [
		{"finche": "veloce", "fai": "vai", "dove": [-2600, 1500], "quota": 330},
		{"dopo": "uno_solo", "finche": "eccolo", "fai": "vai", "dove": "ewa", "quota": 130},
		{"dopo": "uno_solo", "fai": "caccia", "chi": ["solo"], "bassa": 40},
		{"dopo": "rompono", "fai": "vai", "dove": "batteria", "quota": 130},
		{"dopo": "aiuto", "finche": "capo_colpito", "fai": "caccia", "chi": ["zero"]},
		{"fai": "caccia", "chi": ["giro"], "bassa": 25},
	],
	&"op1-m2": [
		{"finche": "brucia", "fai": "bombe", "su": "trasporto"},
		{"finche": "brucia", "fai": "mitraglia", "su": "trasporto"},
		{"dopo": "stagli_davanti", "finche": "sui_sassi", "fai": "guida", "chi": "due", "dove": "spiaggia", "quota": 500},
		{"finche": "siluri_andati", "fai": "mitraglia", "su": "tenryu"},
		{"fai": "vai", "dove": "attesa", "quota": 900},
	],
	&"op1-m3": [
		{"finche": "attacco", "fai": "vai", "dove": "pista", "quota": 4270},
		{"finche": "fatto", "fai": "bombe", "su": ["hangar_sud", "munizioni", "radio", "magazzini", "fila", "hangar_nord"]},
		{"dopo": "passa_basso", "finche": "segnato", "fai": "vai", "dove": "munizioni", "quota": 250},
		{"dopo": "attacco", "fai": "vai", "dove": "sole", "quota": 500},
	],
	&"op1-m4": [
		{"dopo": "gira", "fai": "fianco", "chi": ["capofila"]},
		{"dopo": "nuova", "fai": "fianco", "chi": ["bettyb", "capofila"]},
		{"fai": "fianco", "chi": ["bettya"]},
		{"fai": "vai", "dove": "lexington", "quota": 3800},
	],
	&"op1-s1": [
		{"finche": "letto", "alt": "non_letto", "fai": "vai", "dove": "cisterna", "quota": 250},
		{"finche": "verdi", "fai": "vai", "dove": "barbers", "quota": 250},
		{"finche": "salvi", "fai": "vai", "dove": "barbers", "quota": 38},
		{"finche": "sali", "alt": "trasmittente", "fai": "vai", "dove": [-14000, 12000], "quota": 60},
		{"finche": "ricevuto", "alt": "trasmittente", "fai": "vai", "dove": "nord", "quota": 480},
		{"finche": "ci_sparano", "fai": "vai", "dove": "ford", "quota": 200},
		{"finche": "riconosciuti", "fai": "vai", "dove": "ford", "quota": 200, "ruote": true, "piano": true},
		{"fai": "vai", "dove": "ford", "quota": 150},
	],
	&"op1-s2": [
		{"finche": "onda", "fai": "vai", "dove": "cresta", "quota": 180},
		{"finche": "passa_1", "alt": "siluri", "fai": "vai", "dove": "periscopio", "quota": 110},
		{"finche": "si_allarga", "alt": "siluri", "fai": "avanti", "quota": 130},
		{"finche": "passa_2", "alt": "siluri", "fai": "vai", "dove": "periscopio", "quota": 110},
		{"finche": "sbucano", "fai": "vai", "dove": "attesa", "quota": 1300},
		{"dopo": "blue", "finche": "passa_b", "alt": "siluri_b", "fai": "vai", "dove": "ritorno", "quota": 110},
		{"dopo": "si_stacca", "fai": "fianco", "chi": ["capofila"]},
		{"fai": "fianco", "chi": ["nell", "capofila"]},
	],
}

const LARGO: float = 850.0          ## di quanto si sta di lato a un bombardiere prima di entrare
const SOPRA: float = 450.0
const DAVANTI: float = 500.0
const SBAGLIO_BOMBA: float = 100.0  ## m: di quanto al massimo sbaglia il punto di mira chi ha bravura 0 [stima: nessuna persona misurata]

var _copione: Array = []
var _fase: int = 0                  ## 0 si mette di lato, 1 entra, 2 passa oltre
var _lato: float = 1.0
var _spinta: Vector2 = Vector2.ZERO ## quanto tiene premuto per restare sul bersaglio che scappa
var _da: float = 0.0                ## da quando, s
var _sbaglio: Vector3 = Vector3.ZERO  ## l'errore di mira di questa picchiata
var _bombe_viste: int = -1
var passo_ora: int = -1             ## quale riga del copione sta facendo, per chi racconta


## `mano`: chi gioca; mani diverse sbagliano in modo diverso
static func per(missione: StringName, mano: int = 0) -> PilotaFinto:
	var p: PilotaMissione = PilotaMissione.new()
	p._caso = Caso.new(4242 + mano)
	p._copione = COPIONI[missione]
	return p


func decidi(b: Battaglia) -> ComandiVolo:
	var c: ComandiVolo = comandi
	c.azzera()
	var io: Aereo = b.giocatore
	if bravura <= 0.0 or not io.vivo:
		return c
	for i: int in _copione.size():
		var p: Dictionary = _copione[i]
		if _scattato(b, p.get("finche", "")) or _scattato(b, p.get("alt", "")) or (p.has("dopo") and not _scattato(b, p["dopo"])):
			continue
		var prima: Aereo = preda
		var fase: int = _fase
		if i != passo_ora:
			preda = null
			_fase = 0
		if _fai(b, io, c, p):
			passo_ora = i
			return c
		preda = prima
		_fase = fase
	return _in_piano(b, io, c, io.pos + io.avanti() * 2000.0, maxf(io.pos.y, 300.0))


func _scattato(b: Battaglia, innesco: String) -> bool:
	return innesco != "" and b.storia.scattati.has(StringName(innesco))


func _fai(b: Battaglia, io: Aereo, c: ComandiVolo, p: Dictionary) -> bool:
	match p["fai"]:
		"vai":
			var d: Vector3 = _dove(b, p["dove"])
			if is_inf(d.x):
				return false
			c.manetta = 0.6 if p.get("piano", false) else 1.0
			c.emergenza = not p.get("piano", false)
			c.freno = p.get("piano", false) and io.tas > 75.0
			c.carrello = p.get("ruote", false)
			_in_piano(b, io, c, d, p["quota"])
		"avanti":
			_in_piano(b, io, c, io.pos + io.avanti() * 2000.0, p["quota"])
		"caccia":
			if _vicino(b, _tutti(b, p["chi"])) == null:
				return false
			preferiti.assign(p["chi"])
			_a_caccia(b, io, c, p.get("bassa", 220.0))
		"fianco":
			if preda == null or not preda.vivo or b.aereo_di(preda.id) == null:
				preda = _vicino(b, _tutti(b, p["chi"]))
				_fase = 0
			if preda == null:
				return false
			_di_fianco(b, io, c)
		"bombe":
			var m: Mezzo = _bersaglio(b, p["su"])
			if m == null or io.carico_rimasto == 0:
				return false
			var n: Nave = m as Nave
			c.manetta = 1.0
			c.emergenza = not _giu
			una_alla_volta = n == null
			if io.carico_rimasto != _bombe_viste:            # una picchiata nuova, un errore nuovo
				_bombe_viste = io.carico_rimasto
				_sbaglio = Vector3.RIGHT.rotated(Vector3.UP, _caso.tra(0.0, TAU)) * sqrt(_caso.numero()) * SBAGLIO_BOMBA * (1.0 - bravura)
			_in_picchiata(b, io, c, m.pos + _sbaglio + Vector3(0.0, n.ponte() if n != null else 4.0, 0.0), m.vel, 14.0 if n != null else 30.0)
		"mitraglia":
			var m: Mezzo = _bersaglio(b, p["su"])
			if m == null:
				return false
			_mitraglia(b, io, c, m)
		"guida":
			var chi: Aereo = b.primo_di(StringName(p["chi"]))
			if chi == null:
				return false
			var lontano: float = (chi.pos - io.pos).length()
			c.freno = lontano > 500.0
			c.manetta = 0.7
			_in_piano(b, io, c, _dove(b, p["dove"]) if lontano < 900.0 else chi.pos, p["quota"])
	return true


func _dove(b: Battaglia, d: Variant) -> Vector3:
	return Vector3(d[0], 0.0, d[1]) if d is Array else b.luogo(StringName(d))


func _tutti(b: Battaglia, chi: Array) -> Array[Aereo]:
	for g: String in chi:
		var t: Array[Aereo] = b.in_scena(StringName(g))
		if not t.is_empty():
			return t
	return []


func _bersaglio(b: Battaglia, su: Variant) -> Mezzo:
	for nome: String in (su if su is Array else [su]):
		var m: Mezzo = b.bersaglio(StringName(nome))
		if m != null and m.vivo:
			return m
	return null


## contro un bombardiere con le mitragliatrici in coda: si sale di lato e un po' davanti, si entra tagliandogli la rotta, si passa oltre
func _di_fianco(b: Battaglia, io: Aereo, c: ComandiVolo) -> void:
	var t: Aereo = preda
	var avanti: Vector3 = Vector3(t.vel.x, 0.0, t.vel.z).normalized()
	var destra: Vector3 = Vector3(-avanti.z, 0.0, avanti.x)
	var d: Vector3 = t.pos - io.pos
	var dist: float = d.length()
	var ora: float = b.secondi()
	c.emergenza = true
	match _fase:
		0:
			_lato = signf((io.pos - t.pos).dot(destra)) if dist > 1200.0 or _da == 0.0 else _lato
			_da = maxf(_da, 0.01)
			var posto: Vector3 = t.pos + destra * _lato * LARGO + Vector3(0.0, SOPRA, 0.0) + avanti * DAVANTI
			var manca: Vector3 = posto - io.pos
			var avanzo: float = (io.pos - t.pos).dot(avanti)
			if manca.length() < 260.0 or (avanzo > 150.0 and dist < 1300.0 and dist > 500.0 and io.pos.y > t.pos.y + 100.0):
				_fase = 1
				_da = ora
			_verso(b, io, c, posto + t.vel * clampf(manca.length() / 160.0, 0.0, 12.0), 250.0)
		1:
			var arrivo: float = dist / 850.0
			var meta: Vector3 = t.pos + (t.vel - io.vel) * arrivo
			if dist > 600.0:
				meta = t.pos + t.vel * (dist / maxf(io.tas + 20.0, 80.0)) * 0.8
			_verso(b, io, c, meta, 100.0)
			var mira: Vector2 = _insegue(io, c, meta)
			c.fuoco = dist < 520.0 and mira.length() < 14.0 / dist
			if dist < 110.0 or ora - _da > 16.0 or (dist < 500.0 and d.dot(io.avanti()) < 0.0):
				_fase = 2
				_da = ora
		2:
			_verso(b, io, c, io.pos + destra * -_lato * 600.0 + Vector3(0.0, -120.0 if ora - _da < 1.5 else 90.0, 0.0) + avanti * 500.0, 200.0)
			if ora - _da > 5.0:
				_lato = signf((io.pos - t.pos).dot(destra))
				_fase = 0


## tiene il muso su un punto che scappa di lato: come una mano vera, se resta indietro tira di più
func _insegue(io: Aereo, c: ComandiVolo, meta: Vector3) -> Vector2:
	var s: Vector2 = _scarto(io, meta)
	if s.length() > 0.25:
		_spinta = Vector2.ZERO
		return s
	_spinta = (_spinta + s * 0.12).clampf(-1.0, 1.0)
	c.rollio = clampf(s.x * 5.0 + _spinta.x, -1.0, 1.0)
	c.beccheggio = clampf(s.y * 5.0 + _spinta.y, -1.0, 1.0)
	return s


## raffiche su una nave: si prende quota lontano, si scende col muso addosso, si richiama
func _mitraglia(b: Battaglia, io: Aereo, c: ComandiVolo, m: Mezzo) -> void:
	var piano: float = Compiti.piano(io.pos, m.pos)
	var ora: float = b.secondi()
	c.emergenza = true
	if _fase == 0:
		if (piano > 1100.0 and io.pos.y > 350.0) or piano > 2500.0:
			_fase = 1
		var via: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
		_verso(b, io, c, io.pos + via * 500.0 + Vector3(0.0, 180.0, 0.0), 60.0)
		return
	var arrivo: float = minf(io.pos.distance_to(m.pos) / maxf(io.tas, 60.0), 3.0)
	var meta: Vector3 = m.pos + Vector3(0.0, 6.0, 0.0) + m.vel * minf(arrivo, io.pos.distance_to(m.pos) / 850.0)
	if piano > 1500.0:
		meta.y = maxf(meta.y, 600.0)
	_verso(b, io, c, meta, 70.0 + maxf(0.0, -io.vel.y) * 1.6)
	var mira: Vector2 = _scarto(io, meta)
	c.fuoco = piano < 900.0 and absf(mira.x) < 0.06 and absf(mira.y) < 0.06
	if piano < 180.0 or (piano < 700.0 and io.pos.y < 110.0):
		_fase = 0
		_da = ora
