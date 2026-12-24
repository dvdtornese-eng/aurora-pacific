class_name PilotaFinto
extends RefCounted
## Un giocatore automatico per le prove: gli stessi comandi di una mano vera (sticks e grilletto), nessun trucco.
## `bravura` 0 = lascia stare i comandi, 1 = mira pulita. Attacca il nemico che `scelta` preferisce (il più vicino se manca).

const GUARDA_AVANTI: Array[float] = [0.0, 1.0, 2.0, 3.0]    ## s
const ALBERI: float = 20.0                  ## m

var bravura: float = 1.0
var preferiti: Array[StringName] = []      ## gruppi da attaccare, nell'ordine; poi chiunque
var comandi: ComandiVolo = ComandiVolo.new()
var preda: Aereo = null
var nave: StringName = &""                  ## se c'è, prima di tutto le porta il carico: col siluro basso sull'acqua, con le bombe in picchiata
var poi: StringName = &""                   ## finito il carico, vola a questo punto della missione

var _giu: bool = false                      ## in picchiata
var _molla: bool = false                    ## la mira era giusta: giù tutto il carico, una bomba dopo l'altra

var una_alla_volta: bool = false            ## una bomba per picchiata, invece di tutto il carico
var _carico: int = 0                        ## quante ne aveva all'inizio della picchiata

var ponte: StringName = &""                 ## finito il resto, torna ad appontare su questa nave
var senza_carrello: bool = false            ## se ne dimentica: per provare che allora non si apponta
var riattaccate: int = 0
var _in_finale: bool = false
var _fermato: bool = false

var _caso: Caso = Caso.new(4242)
var _tremo: Vector2 = Vector2.ZERO


func decidi(b: Battaglia) -> ComandiVolo:
	mira_ferma(b)
	var c: ComandiVolo = comandi
	c.azzera()
	var io: Aereo = b.giocatore
	if bravura <= 0.0 or not io.vivo:
		return c
	if io.modello is Rullaggio:
		return _sul_ponte(io.modello as Rullaggio, c)
	if _spegne(b, io, c):
		return c
	if nave != &"" and io.carico_rimasto > 0 and b.luogo(nave) != Vector3.INF:
		return _attacca_nave(b, io, c)
	if poi != &"":
		c.emergenza = true
		return _in_piano(b, io, c, b.luogo(poi), 80.0)
	if ponte != &"":
		return _apponta(b, io, c, Portaerei.di(b, ponte))
	return _a_caccia(b, io, c, 220.0)


const QUASI_SUL_MIRINO: float = 0.15     ## rad: oltre, il colpo va dove punta il muso

## Il pilota finto è uno che mira bene. Fino al 23/12 ci pensava l'aiuto al tiro del gioco, che Davide ha tolto («mai»): per le prove, e
## solo qui, i colpi appena usciti vanno sull'anticipo di chi è nel cerchio del mirino, se il muso è già quasi lì. Le prove di campagna
## controllano che le missioni funzionino (gruppi, inneschi, esiti), non quanto è difficile mirare: quello lo giudica chi gioca.
## Si chiama prima di ogni passo: i colpi sparati nel passo prima hanno ancora tutta la loro vita, non si sono mossi
## `mira_precisa` si spegne nelle prove che rigiocano la partita dai soli comandi: questa correzione non è un comando e non si rifarebbe
var mira_precisa: bool = true


func mira_ferma(b: Battaglia) -> void:
	var io: Aereo = b.giocatore
	var lui: Aereo = b.presa.bersaglio
	if not mira_precisa or lui == null or not io.vivo or b.postazioni.attivo > 0:
		return
	var bal: Balistica = b.colpi
	for i: int in bal.quanti:
		if bal.padrone[i] != io.id:
			continue
		var w: Armi.Arma = b.armi.elenco[bal.arma[i]]
		if bal.vita[i] < w.vita - 0.001:
			continue
		# dalla sua bocca dritto al punto d'anticipo (senza dadi: così ogni partita di prova si ripete uguale)
		var anticipo: Vector3 = Armi.versore_di_tiro(bal.pos[i], lui.pos, lui.vel, io.vel, w, true)
		if io.avanti().angle_to(anticipo) <= QUASI_SUL_MIRINO:
			bal.vel[i] = io.vel + anticipo * w.velocita


## l'aereo brucia, e la spia mostra la fiamma con le frecce in giù: chi gioca picchia finché non si spegne, se c'è posto sotto
static func _spegne(b: Battaglia, io: Aereo, c: ComandiVolo) -> bool:
	if not io.modello is VoloArcade or (io.danni as Danni).fuoco <= 0.0 or io.pos.y - _suolo_davanti(b, io) < 170.0 - io.vel.y * 2.5:
		return false
	c.beccheggio = -1.0 if io.vel.y > -40.0 else 0.0
	return true


## dietro al nemico, senza scendere sotto `libera` metri dal suolo
func _a_caccia(b: Battaglia, io: Aereo, c: ComandiVolo, libera: float) -> ComandiVolo:
	if preda == null or not preda.vivo or b.aereo_di(preda.id) == null or b.passo_n % 90 == 0:
		preda = _scegli(b)
	var meta: Vector3 = io.pos + io.avanti() * 1000.0
	var dist: float = INF
	if preda != null:
		var d: Vector3 = preda.pos - io.pos
		dist = d.length()
		var t: float = dist / 850.0
		meta = preda.pos + (preda.vel - io.vel) * t if dist < 900.0 else preda.pos + Vector3(0.0, 60.0, 0.0)
		c.emergenza = dist > 380.0
		c.freno = dist < 130.0
		# troppo vicino e troppo svelto: chiunque tira su, se no finisce addosso a chi insegue
		if dist < 30.0 + 1.0 * maxf((io.vel - preda.vel).dot(d / maxf(dist, 1.0)), 0.0):
			c.freno = true
			return _verso(b, io, c, preda.pos + preda.vel * 1.5 + Vector3(0.0, 120.0, 0.0), libera)
	else:
		# niente nemici: segue il capo, se c'è
		var capo: Aereo = b.primo_di(&"rosso1")
		if capo != null:
			meta = capo.pos + Vector3(-60.0, 10.0, 60.0)
			c.emergenza = (meta - io.pos).length() > 400.0
	_verso(b, io, c, meta, libera + maxf(0.0, -io.vel.y) * 3.0)
	var mira: Vector2 = _scarto(io, meta)
	c.fuoco = dist < 420.0 and absf(mira.x) < 0.05 and absf(mira.y) < 0.05
	return c


## porta il muso su un punto, senza scendere sotto `libera` metri dal suolo
func _verso(b: Battaglia, io: Aereo, c: ComandiVolo, dove: Vector3, libera: float) -> ComandiVolo:
	var meta: Vector3 = dove
	if io.modello is VoloFisico:
		libera += ManoFisica.richiamata(io)
	if io.pos.y - _suolo_davanti(b, io) < libera:
		meta = io.pos + Vector3(io.vel.x, 60.0, io.vel.z)
	if b.passo_n % 25 == 0:
		_tremo = Vector2(_caso.tra(-1.0, 1.0), _caso.tra(-1.0, 1.0)) * (0.004 + 0.05 * (1.0 - bravura))
	if io.modello is VoloFisico:
		ManoFisica.verso(io, c, meta, _tremo, preda.vel if preda != null and meta.distance_to(preda.pos) < 300.0 else Vector3.INF)
		return c
	var s: Vector2 = _scarto(io, meta)
	c.rollio = clampf(s.x * 3.2, -1.0, 1.0)
	c.beccheggio = clampf(s.y * 3.2, -1.0, 1.0) if absf(s.x) < 2.2 else 0.4
	return c


## il terreno più alto fra qui e dove si sarà fra tre secondi: chi guarda fuori vede la collina prima di averla sotto le ruote.
## Sulla terra si tiene un margine in più per gli alberi
static func _suolo_davanti(b: Battaglia, io: Aereo) -> float:
	var alto: float = 0.0
	for s: float in GUARDA_AVANTI:
		alto = maxf(alto, b.mondo.quota_suolo(io.pos.x + io.vel.x * s, io.pos.z + io.vel.z * s))
	return alto + (ALBERI if alto > 2.0 else 0.0)


## vola verso un punto tenendo una quota; se è alle spalle vira in piano, senza impennarsi
func _in_piano(b: Battaglia, io: Aereo, c: ComandiVolo, dove: Vector3, quota: float) -> ComandiVolo:
	var d: Vector3 = Vector3(dove.x - io.pos.x, 0.0, dove.z - io.pos.z).normalized()
	var ora: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
	if d.dot(ora) < 0.2:
		d = Vector3(-ora.z, 0.0, ora.x) * (1.0 if d.dot(Vector3(-ora.z, 0.0, ora.x)) > 0.0 else -1.0)
	return _verso(b, io, c, Vector3(io.pos.x + d.x * 500.0, quota, io.pos.z + d.z * 500.0), 20.0)


## di quanto il muso è fuori da un punto: di lato e in su, rad
## preme l'ordine una volta al secondo; vero quando i gregari lo stanno eseguendo
static func ordina(b: Battaglia, c: ComandiVolo, x: Dictionary) -> bool:
	var vuole: Dictionary = {"tipo": "ordine", "quale": x["quale"]}
	if x.has("contro"):
		vuole["contro"] = x["contro"]
	if b.storia.vera(vuole, b):
		return true
	if b.passo_n % 60 == 0:
		c.ordine = Ordini.NOMI.find(StringName(x["quale"]))
	return false


func _scarto(io: Aereo, meta: Vector3) -> Vector2:
	var l: Vector3 = (io.assetto_volo if io.assetto_volo.length_squared() > 0.5 else io.assetto).inverse() * (meta - io.pos).normalized()
	return Vector2(Numeri.arcotan2(l.x, -l.z) + _tremo.x, l.y + _tremo.y)


func _attacca_nave(b: Battaglia, io: Aereo, c: ComandiVolo) -> ComandiVolo:
	var n: Nave = b.per_nave[nave]
	if io.ruolo == &"silurante":
		return _silura(b, io, c, n)
	return _in_picchiata(b, io, c, n.pos + Vector3(0.0, n.ponte(), 0.0), n.vel)


## la corsa col siluro: si punta dove la nave sarà quando il siluro arriva; negli ultimi 2,5 km basso sull'acqua e piano
func _silura(b: Battaglia, io: Aereo, c: ComandiVolo, n: Nave, sbaglio: Vector3 = Vector3.ZERO) -> ComandiVolo:
	var piano: float = Compiti.piano(io.pos, n.pos)
	var tocco: bool = b.passo_n % 20 < 3                 # il tasto si preme e si lascia
	var corre: float = Ordigno.SILURI[&"siluro_mk13"][0]
	var la: Vector3 = (n.pos + n.vel * (piano / corre) if piano < 1500.0 else n.pos) + sbaglio
	var quota: float = 28.0 if piano < 3000.0 else maxf(90.0, (piano - 3000.0) * 0.12)
	_in_piano(b, io, c, la, quota)
	c.emergenza = piano > 3500.0
	c.freno = piano < 2500.0 and io.tas > 84.0
	c.sgancio = tocco and piano < 900.0 and absf(_scarto(io, la).x) < 0.06 and io.pos.y < 45.0
	return c


## in picchiata: si arriva quasi sopra, poi il muso sul punto dove la bomba deve cadere; molla quando cadrebbe entro `largo` metri
func _in_picchiata(b: Battaglia, io: Aereo, c: ComandiVolo, ponte: Vector3, va: Vector3, largo: float = 14.0) -> ComandiVolo:
	var piano: float = Compiti.piano(io.pos, ponte)
	if not _giu:
		_molla = false
		_carico = io.carico_rimasto
		_giu = piano < (io.pos.y - ponte.y) * 0.45 and io.pos.y > 1200.0
		return _in_piano(b, io, c, ponte, maxf(io.pos.y, 1500.0))
	var t: float = Ordigno.tempo_di_caduta(io.pos.y - ponte.y, io.vel.y)
	var manca: Vector3 = ponte + va * t - (io.pos + io.vel * t)
	manca.y = 0.0
	if io.pos.y < ponte.y + 420.0:
		_giu = false                                     # troppo basso: si richiama e si riprova
	c.freni_picchiata = true
	_molla = _molla or (io.pos.y < ponte.y + 900.0 and manca.length() < largo)
	if not una_alla_volta or io.carico_rimasto == _carico:
		c.sgancio = _molla and b.passo_n % 6 < 3
	var arrivo: float = minf(io.pos.distance_to(ponte) / maxf(io.tas, 60.0), 5.0)
	return _verso(b, io, c, ponte + va * arrivo + Vector3(0.0, 0.5 * Numeri.G * arrivo * arrivo, 0.0), 420.0)


## con le ruote giù: di corsa per partire, o per ripartire quando nessun cavo l'ha preso; fermo se il cavo l'ha preso
func _sul_ponte(r: Rullaggio, c: ComandiVolo) -> ComandiVolo:
	_fermato = _fermato or r.cavo > 0 or (r.ponte.nave == null and _in_finale)    # su una pista non ci sono cavi: si frena
	_in_finale = false
	c.carrello = true
	c.freno = _fermato
	c.emergenza = not _fermato and not r.atterra
	c.beccheggio = 0.5 if c.emergenza else 0.0
	return c


## il giro di pista: a sinistra della nave verso poppa, poi dietro di lei sul sentiero dei 3,5 gradi, col freno, fino al tocco.
## È avvicina() di strumenti/prova-portaerei.mjs. Chi a 150 m dalla poppa è fuori posto dà motore e rifà il giro, come vuole l'ufficiale di segnalazione
func _apponta(b: Battaglia, io: Aereo, c: ComandiVolo, p: Ponte) -> ComandiVolo:
	var s: Vector3 = p.sentiero(io.pos - Vector3(0.0, Rullaggio.ruote(io.tipo), 0.0))
	if not _in_finale:
		_in_finale = s.z > 1300.0
		var avanti: Vector3 = Vector3(Numeri.sen(p.rotta), 0.0, -Numeri.coseno(p.rotta))
		var lato: Vector3 = Vector3(-avanti.z, 0.0, avanti.x)
		c.emergenza = s.z < 200.0 and io.pos.y < 80.0
		return _in_piano(b, io, c, p.punto(0.0, 0.0) - avanti * 2500.0 - lato * 700.0, 110.0)
	if s.z < 160.0 and s.z > 120.0 and (absf(s.x) > 9.0 or s.y < -5.0 or s.y > 9.0):
		_in_finale = false
		riattaccate += 1
		return c
	c.freno = true
	c.carrello = not senza_carrello
	if b.passo_n % 25 == 0:
		_tremo = Vector2(_caso.tra(-1.0, 1.0), _caso.tra(-1.0, 1.0)) * (0.004 + 0.05 * (1.0 - bravura))
	# di lato: si punta un po' avanti sulla mezzeria
	var storto: float = Navigazione._giro(Numeri.arcotan2(io.vel.x, -io.vel.z) - p.rotta)
	var voluto: float = Numeri.arcotan2(-s.x, clampf(absf(s.x) * 2.0, 90.0, 600.0)) + _tremo.x
	c.rollio = clampf(1.5 * Navigazione._giro(voluto - storto), -0.6, 0.6)
	# in su e in giù: vicino si guarda dove sarà il ponte, che col mare sale e scende
	var chiude: float = maxf(io.tas - p.velocita(0.0, 0.0).length(), 10.0)
	var tocco: float = (s.z + p.poppa - p.contatto) / chiude
	var alto: float = s.y
	if tocco < 10.0:
		alto -= p.punto(p.corsia, p.contatto).y - p.quota + p.velocita(p.corsia, p.contatto).y * clampf(tocco, 0.0, 2.5)
	var scende: float = -Ponte.PENDENZA * chiude - (alto * 0.35 if tocco > 0.0 else 0.0)
	c.beccheggio = clampf(clampf(scende / io.tas, -0.14, 0.06) + _tremo.y - io.vel.y / io.tas, -1.0, 1.0)
	return c


func _scegli(b: Battaglia) -> Aereo:
	for g: StringName in preferiti:
		var t: Aereo = _vicino(b, b.in_scena(g))
		if t != null:
			return t
	return _vicino(b, b.nemici_di(b.giocatore.squadra))


func _vicino(b: Battaglia, fra: Array[Aereo]) -> Aereo:
	var meglio: Aereo = null
	var vicino: float = INF
	for a: Aereo in fra:
		var d: float = (a.pos - b.giocatore.pos).length()
		if d < vicino:
			vicino = d
			meglio = a
	return meglio
