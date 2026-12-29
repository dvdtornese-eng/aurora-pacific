class_name Benzina
extends RefCounted
## Il serbatoio di chi gioca e il rifornimento a terra (Davide, 16 e 17/12): si atterra sul ponte o sulla pista dei nostri, ci si ferma,
## si rifornisce, si riparano i danni, si ricarica quel che si era portato e si riparte. Dipende dalla difficoltà: quanto dura il pieno e
## quanto dura la sosta. MAI nel duello (e nemmeno a scuola di volo), e solo se la missione ha una casa dove scendere.
## A secco non si cade: niente TURBO e si va piano, quanto basta per tornare. Conta solo l'aereo di chi gioca.

const MINUTI: Dictionary = {"facile": 20.0, "medio": 14.0, "difficile": 10.0}   ## pieno, a velocità di crociera [scelta di gioco]
const SOSTA_S: Dictionary = {"facile": 4.0, "medio": 6.0, "difficile": 9.0}     ## s fermi a terra per il servizio completo
const TURBO: float = 1.8             ## quanto consuma di più il TURBO (CARBURANTE di volo.js)
const FRENO: float = 0.7
const RISERVA: float = 0.25
const DA_SERVIRE: float = 0.9        ## con più di così, e l'aereo intero e carico, non c'è niente da fare: si riparte subito
const SI_VEDE: float = 0.5           ## sotto questa il serbatoio compare sullo schermo
const SECCO_MANETTA: float = 0.45    ## volo pieno: la manetta che resta a secco

var attiva: bool = false
var livello: float = 1.0             ## 1 = pieno
var servizio: float = -1.0           ## 0..1 mentre si rifornisce; -1 = no
var carico: StringName = &""         ## quello da ricaricare: l'ultimo montato (lo scrive Battaglia.carica)

var riarmato: bool = false           ## in questo passo gli sganci sono tornati in volo
var _vuoto_da: float = -1.0          ## s: da quando non ha più niente da sganciare; -1 = ne ha
var _durata: float = 0.0             ## s di volo col pieno
var _sosta: float = 6.0
var _da: float = 1.0                 ## il livello quando è cominciata la sosta
var _avvisata: bool = false
var _detta_secco: bool = false


func in_riserva() -> bool:
	return attiva and livello <= RISERVA


func secco() -> bool:
	return attiva and livello <= 0.0


func in_servizio() -> bool:
	return servizio >= 0.0


## il livello da mostrare, o -1 se non c'è niente da dire
func da_mostrare() -> float:
	return livello if attiva and (livello < SI_VEDE or in_servizio()) else -1.0


func prepara(b: Battaglia, dati: Dictionary) -> void:
	attiva = b.regole["benzina"] and casa(b) != null
	var serbatoio: float = float((dati["giocatore"] as Dictionary).get("serbatoio", 1.0))   # il potenziamento dell'officina
	_durata = 60.0 * float(MINUTI[b.difficolta]) * maxf(serbatoio, 0.1)
	_sosta = float(SOSTA_S[b.difficolta])


## il ponte o la pista dei nostri più vicino dove questo aereo può scendere; null se non ce n'è
func casa(b: Battaglia) -> Ponte:
	var io: Aereo = b.giocatore
	var meglio: Ponte = null
	var quanto: float = INF
	for p: Ponte in b.ponti:
		if not b.secondo.amica(b, p) or (p.nave != null and (not p.nave.vivo or io.tipo in Rullaggio.SENZA_GANCIO)):
			continue
		var d: float = Compiti.piano(io.pos, p.punto(0.0, 0.0))
		if d < quanto:
			meglio = p
			quanto = d
	return meglio


## sui comandi appena letti: a secco il motore non dà più l'emergenza. A terra non si tocca niente
func comandi(io: Aereo) -> void:
	var a_secco: bool = secco() and not io.a_terra
	if io.modello is VoloArcade:
		(io.modello as VoloArcade).secco = a_secco
	if not a_secco:
		return
	io.comandi.emergenza = false
	if io.modello is VoloFisico:
		io.comandi.manetta = minf(io.comandi.manetta, SECCO_MANETTA)


## finiti gli sganci, dopo `ricarica_s` ne ha altri appesi senza tornare alla base (0 = si ricarica solo a terra)
func _riarma(b: Battaglia) -> void:
	var dopo: float = b.regole["ricarica_s"]
	riarmato = false
	if dopo <= 0.0 or carico == &"" or b.giocatore.carico_rimasto > 0:
		_vuoto_da = -1.0
	elif _vuoto_da < 0.0:
		_vuoto_da = b.secondi()
	elif b.secondi() - _vuoto_da >= dopo:
		b.carica(b.giocatore, carico)
		riarmato = true


func passo(b: Battaglia, dt: float) -> void:
	if b.giocatore.vivo:
		_riarma(b)
	if not attiva or not b.giocatore.vivo:
		return
	var io: Aereo = b.giocatore
	if not io.a_terra:
		servizio = -1.0
		if casa(b) == null:              # la sua nave è andata giù e non c'è altro: il conto si ferma, non resta a secco per sempre
			return
		var k: float = TURBO if io.comandi.emergenza else (FRENO if io.comandi.freno else 1.0)
		livello = maxf(0.0, livello - dt * k / _durata)
		_avvisa(b)
		return
	var r: Rullaggio = io.modello as Rullaggio
	if r == null or r.v > 0.5 or not b.secondo.amica(b, r.ponte):
		return
	if servizio < 0.0:
		if not _serve(io):
			return
		servizio = 0.0
		_da = livello
		_radio(b, "rifornimento")
	servizio = minf(1.0, servizio + dt / _sosta)
	livello = maxf(livello, lerpf(_da, 1.0, servizio))
	if servizio >= 1.0:
		_fatto(b)


func _serve(io: Aereo) -> bool:
	return livello < DA_SERVIRE or io.salute < 0.99 or io.carico_rimasto < io.portati.size()


func _fatto(b: Battaglia) -> void:
	livello = 1.0
	servizio = -1.0
	_avvisata = false
	_detta_secco = false
	var io: Aereo = b.giocatore
	if io.salute < 0.99:
		var prima: Danni = io.danni as Danni
		b.ripara(&"giocatore")
		var dopo: Danni = io.danni as Danni
		dopo.intoccabile = prima.intoccabile             # la riparazione rifà l'aereo, non le regole di questa partita
	if carico != &"" and io.carico_rimasto < io.portati.size():
		b.carica(io, carico)
	_radio(b, "rifornito")


func _avvisa(b: Battaglia) -> void:
	if livello <= 0.0:
		if not _detta_secco:
			_detta_secco = true
			_radio(b, "secco")
	elif livello <= RISERVA and not _avvisata:
		_avvisata = true
		_radio(b, "riserva")


func _radio(b: Battaglia, quale: String) -> void:
	var e: Evento = b.evento(Evento.Tipo.RADIO, b.giocatore.pos)
	e.nome = StringName("comune.radio." + quale)
