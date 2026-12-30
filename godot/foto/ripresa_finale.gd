class_name RipresaFinale
extends Node
## La giocata migliore: finita bene una missione si rivede il colpo più bello di chi ha giocato, dal davanti e al rallentatore, prima del
## risultato. Nel dogfight è l'ultimo abbattimento. Non è un filmato: è la partita vera rifatta, da un ritratto preso mentre si
## combatteva e coi comandi registrati da lì in poi. Un tocco la salta. Nel browser intanto la pagina ne fa un video da condividere.
##   Principale la tiene accesa; a partita finita:  if pronta(): prepara(); [si vola ancora finché arrivata()]; await mostra(scena, sipario)

const OGNI: int = 600                ## passi fra due ritratti: ognuno costa qualche millisecondo, si fanno solo mentre chi gioca spara
const PRIMA: int = 192               ## passi di partita che si vedono prima del colpo
const DOPO: int = 90                 ## e quelli che ci vogliono dopo, al rallentatore: un aereo che cade
const DOPO_NAVE: int = 160           ## una nave o un deposito che salta
const TROPPO: int = 1800             ## passi da rifare, al massimo: oltre si aspetterebbe troppo
const ORDIGNI: int = 2700            ## dopo uno sgancio si aspetta il colpo per questi passi: un siluro ci mette anche quaranta secondi
const DOPPIETTA: int = 480           ## due colpi entro questi passi valgono di più
const A_TERRA: float = 60.0          ## quanto è largo ciò che si inquadra attorno a un bersaglio a terra
const TEMPO: int = 7000              ## microsecondi a fotogramma per rifarla mentre si vola ancora
const SCATTO: int = 20               ## passi dopo il colpo: l'esplosione è aperta. È la foto per il cinegiornale
const VOLI_SENZA_VITTORIA: Array[StringName] = [&"sopravvivenza", &"atollo"]     ## finiscono sempre con una sconfitta

class Momento extends RefCounted:
	var ritratto: Partita = null
	var preda: int = -1              ## chi è stato colpito, e quando
	var passo: int = -1
	var valore: float = 0.0
	var lunga: float = 0.0           ## di una nave o di un bersaglio a terra, in metri; 0 = è un aereo
	var punto: Vector3 = Vector3.ZERO      ## dove l'ha presa, nel suo riferimento (x destra, y alto, z poppa)
	var lato: Vector2 = Vector2.RIGHT      ## e da che parte di lì sta chi l'ha colpita (x destra, y poppa)

	func dopo() -> int:
		return DOPO_NAVE if lunga > 0.0 else DOPO

var migliore: Momento = null

var _ritratti: Array[Partita] = []   ## i due più recenti
var _chiesto: bool = false
var _ordigni_fino: int = -1
var _colpi: PackedInt32Array = []    ## i passi degli ultimi abbattuti e affondati
var _corre: Partita = null           ## la partita rifatta, mentre si avvicina al momento
var _mia: bool = false               ## la partita in corso è la ripresa stessa


func _ready() -> void:
	Sessione.partita_iniziata.connect(_partita_iniziata)
	Sessione.evento.connect(_evento)
	Impostazioni.cambiata.connect(_impostazione)


## coi danni cambiati a metà volo i ritratti di prima rifarebbero un'altra partita
func _impostazione(_gruppo: StringName, chiave: StringName) -> void:
	if chiave == &"danni_nemici" and Sessione.partita != null and not Sessione.partita.finita:
		dimentica()


func _partita_iniziata(_p: Partita) -> void:
	if not _mia:
		dimentica()
		PaginaWeb.butta_video()


func dimentica() -> void:
	_ritratti.clear()
	_colpi.clear()
	_chiesto = false
	_ordigni_fino = -1
	_corre = null
	migliore = null


# ---------------------------------------------------------------- mentre si gioca

func _evento(e: Evento) -> void:
	var b: Battaglia = Sessione.partita as Battaglia
	if _mia or Sessione.in_ripresa() or b == null or b.giocatore == null or b.finita:     # finito il filmato la ripresa vola ancora, dietro il sipario
		return
	var io: int = b.giocatore.id
	match e.tipo:
		Evento.Tipo.SPARO:
			_chiesto = _chiesto or e.chi == io      # non adesso: un ritratto svuota gli eventi, e questi li sta ancora leggendo qualcuno
		Evento.Tipo.SGANCIO:
			if e.chi == io:
				_ordigni_fino = b.passo_n + ORDIGNI
		Evento.Tipo.ABBATTUTO, Evento.Tipo.NAVE_COLPITA, Evento.Tipo.NAVE_AFFONDA, Evento.Tipo.ESPLOSIONE:
			if e.da == io and e.chi != io:
				_segna(b, e)
		Evento.Tipo.SALTO:                          # dall'altra parte è un altro posto e un'altra ora: niente riprese a cavallo del taglio
			_ritratti.clear()
			_ordigni_fino = -1
			if migliore != null and b.passo_n < migliore.passo + migliore.dopo():
				migliore = null


func _physics_process(_delta: float) -> void:
	var p: Partita = Sessione.partita
	if _mia or Sessione.in_ripresa() or p == null or p.finita or not (_chiesto or p.passo_n <= _ordigni_fino):
		return
	_chiesto = false
	if not _ritratti.is_empty() and p.passo_n - _ritratti[-1].passo_n < OGNI:
		return
	_ritratti.append(p.istantanea())
	if _ritratti.size() > 2:
		_ritratti.pop_front()


func _segna(b: Battaglia, e: Evento) -> void:
	var m: Mezzo = b.mezzo(e.chi)
	if m != null and m.squadra == b.giocatore.squadra or (e.tipo == Evento.Tipo.ESPLOSIONE and m is not Installazione):
		return                                      # un aereo che esplode è già contato quando cade
	var insieme: int = 0
	for q: int in _colpi:
		insieme += int(b.passo_n - q <= DOPPIETTA and q != b.passo_n)
	if _colpi.is_empty() or _colpi[-1] != b.passo_n:
		_colpi.append(b.passo_n)
	var n: Momento = Momento.new()
	n.ritratto = _da_dove(b.passo_n)
	if n.ritratto == null:
		return
	n.preda = e.chi
	n.passo = b.passo_n
	n.valore = valore(m, insieme, b.giocatore.pos.distance_to(e.pos), b.giocatore.pos.y, m is Aereo and _nemici(b) == 0) - (1.0 if e.tipo == Evento.Tipo.NAVE_COLPITA else 0.0)
	if m is Nave or m is Installazione:
		n.lunga = (m as Nave).lunga() if m is Nave else A_TERRA
		var avanti: Vector3 = m.assetto * Vector3.FORWARD
		var suo: Basis = Basis.looking_at(Vector3(avanti.x, 0.0, avanti.z)).inverse()
		n.punto = suo * (e.pos - m.pos)
		if e.tipo == Evento.Tipo.NAVE_AFFONDA and migliore != null and migliore.preda == m.id and migliore.passo == n.passo:
			n.punto = migliore.punto                # l'affondamento non dice dove: è la bomba di un attimo fa
		var via: Vector3 = suo * (b.giocatore.pos - m.pos) - n.punto
		# mai dritto lungo lo scafo: la camera finirebbe sul ponte
		n.lato = Vector2((1.0 if via.x >= 0.0 else -1.0) * maxf(absf(via.x), 0.7 * absf(via.z) + 1.0), via.z).normalized()
	if migliore == null or n.valore >= migliore.valore:     # a pari merito l'ultimo
		migliore = n


## quanto è bello da rivedere: una portaerei più di un caccia, due in pochi secondi più di uno, da vicino e a pelo d'acqua più che da lontano
static func valore(m: Mezzo, insieme: int, distanza: float, quota: float, ultimo: bool) -> float:
	var v: float = 2.0
	if m is Nave:
		v = 3.0 + (m as Nave).lunga() / 40.0
	elif m is Installazione:
		v = 3.0
	else:
		v += 1.0 if m is Aereo and (m as Aereo).ruolo != &"caccia" else 0.0
		v += 1.0 if distanza < 150.0 else (-1.0 if distanza > 450.0 else 0.0)
	return v + 1.5 * mini(insieme, 2) + (1.0 if quota < 80.0 else 0.0) + (3.0 if ultimo else 0.0)


## quanti nemici restano, contando quelli che devono ancora arrivare
static func _nemici(b: Battaglia) -> int:
	var n: int = 0
	for g: GruppoMissione in b.gruppi.values():
		if g.squadra != b.giocatore.squadra:
			for a: Aereo in g.membri:
				n += int(a.vivo and not g.tolto.has(a.id))
	return n


## il ritratto da cui ripartire: il più recente che lasci vedere come ci si è arrivati
func _da_dove(passo: int) -> Partita:
	var scelto: Partita = null
	for r: Partita in _ritratti:
		if r.passo_n < passo and passo - r.passo_n <= TROPPO and (scelto == null or r.passo_n <= passo - PRIMA):
			scelto = r
	return scelto


# ---------------------------------------------------------------- a partita finita

## c'è qualcosa da rivedere, e chi gioca non ha spento le riprese
func pronta() -> bool:
	var p: Partita = Sessione.partita
	if _mia or p == null or migliore == null or not bool(Impostazioni.leggi("gioco/riprese")):
		return false
	return p.esito == &"vittoria" or (p.esito == &"sconfitta" and p.missione in VOLI_SENZA_VITTORIA)


## si comincia a rifare la partita, un po' a ogni fotogramma, mentre chi gioca vola ancora: così al buio non si aspetta
func prepara() -> void:
	_corre = migliore.ritratto.istantanea()


func arrivata() -> bool:
	return _corre != null and _corre.passo_n >= migliore.passo - PRIMA and Sessione.registrazione.passi() >= migliore.passo + migliore.dopo()


func _process(_delta: float) -> void:
	if _corre != null and not _mia and not get_tree().paused:
		_avanti(TEMPO)


## rifà la partita per un po' (microsecondi), fin dove comincia la ripresa
func _avanti(tempo: int) -> void:
	var fine: int = Time.get_ticks_usec() + tempo
	while _corre.passo_n < migliore.passo - PRIMA and Time.get_ticks_usec() < fine:
		Sessione.rifai_un_passo(_corre)


## chi cade viene verso la camera con chi spara dietro, poi al rallentatore mentre cade
static func filmato(preda: int, secondi_prima: float) -> Filmato:
	var chi: String = "id:%d" % preda
	return Filmato.da_dizionario({"id": "ripresa_finale", "inquadrature": [
		{"dura": maxf(Filmato.MINIMA, secondi_prima - 0.4), "camera": "legata", "chi": chi, "assetto": "rotta", "resta": true, "mano": 0.5, "fov": [40.0, 34.0], "guarda": [0.0, 1.0, 14.0],
			"da": [9.0, 2.5, -19.0], "a": [-5.0, 3.5, -16.0], "in_piedi": {"da": [6.0, 5.0, -26.0], "a": [-3.0, 6.0, -22.0], "fov": [48.0, 42.0]}},
		{"dura": 4.2, "camera": "legata", "chi": chi, "assetto": "rotta", "resta": true, "tempo": 0.35, "mano": 0.4, "fov": [40.0, 46.0],
			"da": [-14.0, 3.0, -13.0], "a": [-21.0, 7.0, 6.0], "in_piedi": {"da": [-12.0, 6.0, -24.0], "a": [-20.0, 11.0, 12.0]}}]})


## una nave o un bersaglio a terra: prima chi l'ha colpito, visto dal davanti mentre si allontana; poi il colpo, dalla parte verso cui vola:
## l'aereo viene incontro alla camera e il bersaglio gli salta alle spalle
static func filmato_bersaglio(m: Momento, secondi_prima: float) -> Filmato:
	var l: float = clampf(m.lunga, 40.0, 260.0)
	var dove: Callable = func(quanto: float, giro: float, alto: float) -> Array:
		var v: Vector2 = m.lato.rotated(giro * signf(m.lato.x * m.lato.y)) * (50.0 + 0.3 * l) * quanto      # girando si allontana dall'asse dello scafo
		return [m.punto.x + v.x, 5.0 + alto * l, m.punto.z + v.y]
	var guarda: Callable = func(su: float) -> Array:
		return [m.punto.x, m.punto.y + su * (50.0 + 0.3 * l), m.punto.z]
	return Filmato.da_dizionario({"id": "ripresa_finale", "inquadrature": [
		{"dura": maxf(Filmato.MINIMA, secondi_prima - 0.5), "camera": "legata", "chi": "giocatore", "assetto": "volo", "mano": 0.6, "fov": [44.0, 38.0], "guarda": [0.0, 0.6, 6.0],
			"da": [8.0, 2.5, -17.0], "a": [-5.0, 1.5, -15.0], "in_piedi": {"da": [6.0, 4.5, -24.0], "a": [-3.5, 3.5, -20.0], "fov": [50.0, 46.0]}},
		{"dura": 5.4, "camera": "legata", "chi": "id:%d" % m.preda, "assetto": "rotta", "tempo": 0.5, "mano": 0.5, "fov": [48.0, 54.0], "guarda": guarda.call(0.10),
			"da": dove.call(1.0, -0.1, 0.03), "a": dove.call(1.15, -0.4, 0.10),
			"in_piedi": {"da": dove.call(1.4, -0.1, 0.06), "a": dove.call(1.6, -0.4, 0.14), "fov": [60.0, 64.0], "guarda": guarda.call(0.35)}}]})


## la fa vedere e torna quando è finita o l'hanno saltata. Restituisce falso se la partita rifatta non è venuta uguale
func mostra(scena: ScenaVolo, sipario: Sipario) -> bool:
	var vera: Partita = Sessione.partita
	var m: Momento = migliore
	if _corre == null:
		prepara()
	await sipario.chiudi()
	while is_inside_tree() and Sessione.partita == vera and _corre.passo_n < m.passo - PRIMA:
		_avanti(TEMPO * 4)
		await get_tree().process_frame
	if not is_inside_tree() or Sessione.partita != vera or not is_instance_valid(scena) or not scena.is_inside_tree():
		return false
	var p: Partita = _corre
	_mia = true
	Sessione.rigioca(p)
	scena.riallinea()
	var regia: Regia = scena.regia
	var prima: float = (m.passo - p.passo_n) * Partita.DT
	regia.proietta(filmato_bersaglio(m, prima) if m.lunga > 0.0 else filmato(m.preda, prima))
	sipario.apri()
	PaginaWeb.gira(true)
	var scattata: bool = false
	while Sessione.partita == p and is_inside_tree() and (regia.filmato != null or get_tree().paused):      # in pausa si aspetta
		await get_tree().process_frame
		if not scattata and not get_tree().paused and p.passo_n >= m.passo + SCATTO and Sessione.partita == p:
			scattata = true
			await _fotografa(p, m)
	PaginaWeb.gira(false)
	var caduto: Mezzo = p.cerca("id:%d" % m.preda)
	_mia = false
	dimentica()
	return caduto == null or ((caduto as Nave).bombe > 0 if caduto is Nave else not caduto.vivo)


## la foto che la missione lascia al cinegiornale della sua operazione
func _fotografa(p: Partita, m: Momento) -> void:
	if StatoCampagna.operazione_di(p.missione) == 0 or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	if is_inside_tree():
		Cinegiornale.ricorda(p.missione, m.valore, specie(p.cerca("id:%d" % m.preda), m.lunga > 0.0), get_viewport().get_texture().get_image())


static func specie(m: Mezzo, a_terra_o_nave: bool) -> String:
	if m is Nave:
		return "portaerei" if (m as Nave).classe == &"portaerei" else "nave"
	return "terra" if a_terra_o_nave else "aereo"
