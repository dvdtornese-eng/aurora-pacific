class_name PilotaMissione
extends PilotaFinto
## Il pilota finto che sa che cosa chiede una missione: come una mano vera ascolta la radio e fa la cosa del momento. Un copione è un
## elenco di passi; vale il primo che si può fare adesso. Di un passo:
##   dopo, finche   inneschi della missione: il passo comincia col primo e smette col secondo
##   fai            vai (dove, quota sul mare, ruote, piano) | caccia (chi, bassa) | fianco (chi) | bombe (su) | mitraglia (su) | guida (chi, dove, quota)
##                  fila (su, quota): le bombe in volo orizzontale, una per bersaglio, nell'ordine; se ne restano ripassa
##                  rimbalza (su): a pelo d'acqua contro la prima nave dell'elenco ancora a galla: raffica, una bomba, sopra gli alberi, via e di nuovo;
##                  con «armi» le stesse passate anche senza più bombe
##                  silura (su): corsa bassa e un siluro solo | atterra (su: portaerei o pista) e resta fermo | parti: di corsa, da dove si è fermato
##                  posto (chi, scarto): sta in formazione, tanti metri avanti, a destra e in su; non sa di più di ciò che si vede dal suo posto
##                  ali (chi, scarto): va accanto a lui e batte le ali finché serve; chi è meno bravo ci pensa più tardi
##                  ordina (quale, contro): punta il muso su quel gruppo e dà l'ordine ai gregari finché non lo eseguono
## I copioni stanno in prove/campagna/piloti/<missione>.json: { "passi": [ … ] }, oppure { "nave": "kaga", "poi": "casa" } per chi porta il
## carico su quella nave e poi vola a quel punto. Senza file gioca PilotaFinto, che attacca ciò che trova.
## Non bara: legge le posizioni che un giocatore vede o si sente dire, e muove gli stessi comandi.

const CARTELLA: String = "res://prove/campagna/piloti/%s.json"

const LARGO: float = 850.0          ## di quanto si sta di lato a un bombardiere prima di entrare
const SOPRA: float = 450.0
const DAVANTI: float = 500.0
const SBAGLIO_BOMBA: float = 100.0  ## m: di quanto al massimo sbaglia il punto di mira chi ha bravura 0 [stima: nessuna persona misurata]

const SBAGLIO_LANCIO: float = 260.0 ## m: di quanto al massimo sbaglia la distanza chi ha bravura 0, quando fa rimbalzare la bomba [stima]
const DI_LATO: float = 1000.0       ## m dall'asse della pista: oltre, non è ancora un avvicinamento

var _copione: Array = []
var _fase: int = 0                  ## 0 si mette di lato, 1 entra, 2 passa oltre
var _lato: float = 1.0
var _spinta: Vector2 = Vector2.ZERO ## quanto tiene premuto per restare sul bersaglio che scappa
var _da: float = 0.0                ## da quando, s
var _sbaglio: Vector3 = Vector3.ZERO  ## l'errore di mira di questa picchiata
var _bombe_viste: int = -1
var _mirati: Array[String] = []  ## «fila»: i bersagli a cui in questo passaggio ha già dato una bomba
var _oltre: bool = false            ## «fila»: è passato e si allontana prima di tornare
var _da_lasciare: int = -1          ## «rimbalza»: quante bombe aveva, e a che distanza molla la prossima
var _da_quanto: float = 400.0
var passo_ora: int = -1             ## quale riga del copione sta facendo, per chi racconta


## `mano`: chi gioca; mani diverse sbagliano in modo diverso
static func per(missione: StringName, mano: int = 0) -> PilotaFinto:
	if missione == &"scuola":
		return PilotaScuola.new()
	if Modi.ha(missione):
		var chi: PilotaFinto = PilotaModi.new()
		chi._caso = Caso.new(4242 + mano)
		return chi
	if not FileAccess.file_exists(CARTELLA % missione):
		return PilotaFinto.new()
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(CARTELLA % missione))
	var p: PilotaFinto = PilotaFinto.new()
	if dati.has("passi"):
		p = PilotaMissione.new()
		(p as PilotaMissione)._copione = dati["passi"]
		p._caso = Caso.new(4242 + mano)
	p.nave = StringName(dati.get("nave", ""))
	p.poi = StringName(dati.get("poi", ""))
	return p


func decidi(b: Battaglia) -> ComandiVolo:
	var c: ComandiVolo = comandi
	c.azzera()
	var io: Aereo = b.giocatore
	if bravura <= 0.0 or not io.vivo or _spegne(b, io, c):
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
			if io.modello is Rullaggio:
				c.rollio = 0.0                       # sul ponte si tiene la riga: mirare a un punto lontano lo faceva uscire di lato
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
			_mira_di_nuovo(io)
			_in_picchiata(b, io, c, m.pos + _sbaglio + Vector3(0.0, n.ponte() if n != null else 4.0, 0.0), m.vel, 14.0 if n != null else 30.0)
		"fila":
			if io.carico_rimasto == 0 or _bersaglio(b, p["su"]) == null:
				return false
			_in_fila(b, io, c, p["su"], p["quota"])
		"rimbalza":
			var n: Nave = _bersaglio(b, p["su"]) as Nave
			if n == null or (io.carico_rimasto == 0 and not p.get("armi", false)):
				return false
			_mira_di_nuovo(io)
			_a_rimbalzo(b, io, c, n)
		"silura":
			var n: Nave = _bersaglio(b, p["su"]) as Nave
			if n == null or io.carico_rimasto == 0:
				return false
			_mira_di_nuovo(io)
			_silura(b, io, c, n, _sbaglio + (_anticipo(io, n) if p.get("anticipa", false) else Vector3.ZERO))
		"atterra":
			var dove: Ponte = Portaerei.di(b, StringName(p["su"]))
			if io.modello is Rullaggio:
				_sul_ponte(io.modello as Rullaggio, c)
			elif not _in_finale and absf(dove.sentiero(io.pos).x) > DI_LATO:
				c.emergenza = true                               # arriva da un'altra parte: prima va dietro, poi si allinea
				_in_piano(b, io, c, dove.punto(0.0, dove.poppa + 2500.0), 110.0)
			else:
				_apponta(b, io, c, dove)
		"parti":
			if not io.modello is Rullaggio:
				return false
			c.carrello = true
			c.emergenza = true
			c.beccheggio = 0.5
		"posto":
			var capo: Aereo = b.primo_di(StringName(p["chi"]))
			if capo == null:
				return false
			_al_posto(b, io, c, capo, p["scarto"])
		"ali":
			var lui: Aereo = b.primo_di(StringName(p["chi"]))
			if lui == null:
				return false
			_al_posto(b, io, c, lui, p["scarto"])
			if (lui.pos - io.pos).length() > 180.0:
				_da = b.secondi() + (1.0 - bravura) * 6.0
			else:
				_batti_le_ali(c, b.secondi() - _da)
		"mitraglia":
			var m: Mezzo = _bersaglio(b, p["su"])
			if m == null:
				return false
			_mitraglia(b, io, c, m)
		"ordina":
			var chi: Aereo = _vicino(b, _tutti(b, [p["contro"]])) if p.has("contro") else null
			if (p.has("contro") and chi == null) or ordina(b, c, p):
				return false
			_in_piano(b, io, c, chi.pos if chi != null else io.pos + io.avanti() * 2000.0, chi.pos.y if chi != null else io.pos.y)
		"guida":
			var chi: Aereo = b.primo_di(StringName(p["chi"]))
			if chi == null:
				return false
			var lontano: float = (chi.pos - io.pos).length()
			c.freno = lontano > 500.0
			c.manetta = 0.7
			_in_piano(b, io, c, _dove(b, p["dove"]) if lontano < 900.0 else chi.pos, p["quota"])
	return true


## di qua, di là e di nuovo dritto, ogni cinque secondi: la leva tutta da una parte per il tempo di piegarsi oltre i 38 gradi
static func _batti_le_ali(c: ComandiVolo, da: float) -> void:
	var t: float = fmod(da, 5.0)
	if da >= 0.0 and t < 1.7:
		c.rollio = 1.0 if t < 0.6 else -1.0


## in formazione: il muso su un punto davanti al proprio posto, motore o freno per non restare indietro e non passare avanti
func _al_posto(b: Battaglia, io: Aereo, c: ComandiVolo, capo: Aereo, scarto: Array) -> void:
	var f: Vector3 = Vector3(capo.vel.x, 0.0, capo.vel.z).normalized()
	var posto: Vector3 = capo.pos + f * float(scarto[0]) + Vector3(-f.z, 0.0, f.x) * float(scarto[1]) + Vector3(0.0, scarto[2], 0.0)
	var manca: float = (posto - io.pos).dot(f)
	c.emergenza = manca > 90.0
	c.freno = manca < -90.0
	_verso(b, io, c, posto + capo.vel * clampf((posto - io.pos).length() / 60.0, 6.0, 12.0), 60.0)


## arriva dritto alla quota detta e lascia una bomba per bersaglio, quando cadrebbe lì; chi è meno bravo tiene la linea peggio e preme fuori tempo.
## Passato l'ultimo si allontana per due chilometri e mezzo, si volta e ripassa su ciò che è rimasto in piedi
func _in_fila(b: Battaglia, io: Aereo, c: ComandiVolo, su: Array, quota: float) -> void:
	var m: Mezzo = null
	var quale: String = ""
	for x: String in su:
		if m == null and x not in _mirati:
			m = _bersaglio(b, x)
			quale = x
	var fine: Vector3 = _bersaglio(b, su).pos
	if m == null or (Compiti.piano(io.pos, m.pos) < 700.0 and (m.pos - io.pos).dot(io.vel) < 0.0):
		_oltre = true
	if _oltre:
		_oltre = Compiti.piano(io.pos, fine) < 2500.0
		if not _oltre:
			_mirati.clear()
		_in_piano(b, io, c, io.pos + io.vel * 20.0, quota)
		return
	if io.carico_rimasto != _bombe_viste:
		_bombe_viste = io.carico_rimasto
		_sbaglio = Vector3(_caso.tra(-1.0, 1.0), 0.0, _caso.tra(-1.0, 1.0)) * SBAGLIO_BOMBA * (1.0 - bravura)
	var t: float = Ordigno.tempo_di_caduta(io.pos.y - m.pos.y, io.vel.y)
	var corsa: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z)
	var manca: Vector3 = m.pos + _sbaglio - (io.pos + corsa * t)
	manca.y = 0.0
	c.manetta = 1.0
	c.emergenza = io.pos.y < quota - 40.0
	_in_piano(b, io, c, m.pos + corsa.normalized() * 1500.0, quota)
	c.sgancio = manca.dot(corsa) <= 0.0 and manca.length() < 160.0 and b.passo_n % 12 < 4
	if c.sgancio:
		_mirati.append(quale)


## basso e veloce contro la fiancata: raffiche sul ponte, una bomba, poi su sopra gli alberi. Dopo ogni passata si allontana, si volta e torna.
## Chi è meno bravo tiene la linea peggio e molla troppo presto o troppo tardi
func _a_rimbalzo(b: Battaglia, io: Aereo, c: ComandiVolo, n: Nave) -> void:
	var piano: float = Compiti.piano(io.pos, n.pos)
	var via: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
	var verso: float = Vector3(n.pos.x - io.pos.x, 0.0, n.pos.z - io.pos.z).normalized().dot(via)
	c.emergenza = true
	if io.carico_rimasto != _da_lasciare:                # appena sganciata, o all'inizio
		_oltre = _da_lasciare > io.carico_rimasto and _da_lasciare > 0
		_da_lasciare = io.carico_rimasto
		_da_quanto = 400.0 + _caso.tra(-1.0, 1.0) * SBAGLIO_LANCIO * (1.0 - bravura)
	if not _oltre and piano < _da_quanto - 150.0:         # troppo sotto per mollare: si passa sopra e si rifà
		_oltre = true
	if _oltre:
		_oltre = piano < 1600.0 or (verso > 0.0 and piano < 2000.0 and verso < 0.9)
		_in_piano(b, io, c, io.pos + io.vel * 20.0, 62.0)
		return
	var la: Vector3 = n.pos + n.vel * (piano / maxf(io.tas, 60.0)) + _sbaglio
	if piano > 900.0 or piano < 520.0:
		_in_piano(b, io, c, la, 34.0 if piano < 2500.0 else 60.0)
	else:
		_verso(b, io, c, Vector3(la.x, 10.0, la.z), 26.0)
	var mira: float = absf(_scarto(io, la).x)
	c.fuoco = piano < 900.0 and mira < 0.07
	c.sgancio = piano < _da_quanto and mira < 0.09 and io.pos.y < 75.0 and b.passo_n % 20 < 3


## una picchiata nuova o un altro siluro, un errore nuovo
func _mira_di_nuovo(io: Aereo) -> void:
	if io.carico_rimasto != _bombe_viste:
		_bombe_viste = io.carico_rimasto
		_sbaglio = Vector3.RIGHT.rotated(Vector3.UP, _caso.tra(0.0, TAU)) * sqrt(_caso.numero()) * SBAGLIO_BOMBA * (1.0 - bravura)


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
		if m != null and m.vivo and not (m is Nave and (m as Nave).affonda):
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
	if io.modello is VoloFisico:
		ManoFisica.verso(io, c, meta, _tremo)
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


## contro una nave di traverso il conto di _silura (corsa = distanza dalla nave adesso) dà troppo anticipo: qui la corsa è fino al punto
## d'incontro, tolti i primi due secondi per aria. È quanto manca fra i due punti
func _anticipo(io: Aereo, n: Nave) -> Vector3:
	var corre: float = Ordigno.SILURI[&"siluro_mk13"][0]
	var piano: float = Compiti.piano(io.pos, n.pos)
	if piano >= 1500.0:
		return Vector3.ZERO
	var t: float = 0.0
	for i: int in 5:
		t = 2.3 + maxf(Compiti.piano(io.pos, n.pos + n.vel * t) - 2.3 * io.tas, 0.0) / corre
	return n.vel * (t - piano / corre)
