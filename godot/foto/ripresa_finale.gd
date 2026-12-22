class_name RipresaFinale
extends Node
## L'ultimo abbattimento rivisto dal davanti e al rallentatore, prima del risultato (nel dogfight). È la partita vera rifatta: un ritratto
## preso mentre si colpiva l'ultimo nemico e i comandi registrati da lì in poi. Un tocco la salta.
##   Principale la tiene accesa; a partita finita:  if ripresa.pronta(): await ripresa.mostra(scena, sipario)

const VOLI: Array[StringName] = [&"dogfight"]
const OGNI: int = 240                ## passi fra due ritratti: ognuno costa qualche millisecondo, si fanno solo quando un colpo va a segno
const PRIMA: int = 192               ## passi di partita che si vedono prima dell'abbattimento
const DOPO: int = 72                 ## e quelli che ci vogliono dopo, al rallentatore
const TROPPO: int = 1800             ## passi da rifare al buio, al massimo: oltre si aspetterebbe troppo
const AL_BUIO: int = 60              ## passi rifatti a ogni fotogramma mentre è buio

var _ritratti: Array[Partita] = []   ## i due più recenti
var _chiesto: bool = false
var _preda: int = -1                 ## l'ultimo abbattuto da chi gioca, e quando
var _passo: int = -1
var _mia: bool = false               ## la partita in corso è la ripresa stessa


func _ready() -> void:
	Sessione.partita_iniziata.connect(_partita_iniziata)
	Sessione.evento.connect(_evento)


func _partita_iniziata(_p: Partita) -> void:
	if not _mia:
		dimentica()


func dimentica() -> void:
	_ritratti.clear()
	_chiesto = false
	_preda = -1
	_passo = -1


func _evento(e: Evento) -> void:
	var b: Battaglia = Sessione.partita as Battaglia
	if _mia or b == null or b.giocatore == null or e.da != b.giocatore.id or not VOLI.has(b.missione):
		return
	if e.tipo == Evento.Tipo.COLPO_AEREO and _nemici(b) <= 1 and (_ritratti.is_empty() or b.passo_n - _ritratti[-1].passo_n >= OGNI):
		_chiesto = true                  # non adesso: un ritratto svuota gli eventi, e questi li sta ancora leggendo qualcuno
	elif e.tipo == Evento.Tipo.ABBATTUTO:
		_preda = e.chi
		_passo = b.passo_n


## quanti nemici restano, contando quelli che devono ancora arrivare
static func _nemici(b: Battaglia) -> int:
	var n: int = 0
	for g: GruppoMissione in b.gruppi.values():
		if g.squadra != b.giocatore.squadra:
			for a: Aereo in g.membri:
				n += int(a.vivo and not g.tolto.has(a.id))
	return n


func _physics_process(_delta: float) -> void:
	if not _chiesto:
		return
	_chiesto = false
	if Sessione.partita == null or Sessione.partita.finita:
		return
	_ritratti.append(Sessione.partita.istantanea())
	if _ritratti.size() > 2:
		_ritratti.pop_front()


## il ritratto da cui ripartire: il più recente che lasci vedere come ci si è arrivati
func _da_dove() -> Partita:
	var scelto: Partita = null
	for r: Partita in _ritratti:
		if r.passo_n < _passo and _passo - r.passo_n <= TROPPO and (scelto == null or r.passo_n <= _passo - PRIMA):
			scelto = r
	return scelto


## c'è qualcosa da rivedere: si è vinto, l'ultimo l'ha abbattuto chi gioca e c'è da dove ripartire
func pronta() -> bool:
	var b: Battaglia = Sessione.partita as Battaglia
	return not _mia and b != null and b.esito == &"vittoria" and _preda >= 0 and Sessione.registrazione.passi() >= _passo + DOPO and bool(Impostazioni.leggi("gioco/riprese")) and _nemici(b) == 0 and _da_dove() != null


## la preda viene verso la camera con chi spara dietro, poi al rallentatore mentre cade
static func filmato(preda: int, secondi_prima: float) -> Filmato:
	var chi: String = "id:%d" % preda
	return Filmato.da_dizionario({"id": "ripresa_finale", "inquadrature": [
		{"dura": maxf(Filmato.MINIMA, secondi_prima - 0.4), "camera": "legata", "chi": chi, "assetto": "rotta", "mano": 0.5, "fov": [40.0, 34.0], "guarda": [0.0, 1.0, 14.0],
			"da": [9.0, 2.5, -19.0], "a": [-5.0, 3.5, -16.0], "in_piedi": {"da": [6.0, 5.0, -26.0], "a": [-3.0, 6.0, -22.0], "fov": [48.0, 42.0]}},
		{"dura": 4.2, "camera": "legata", "chi": chi, "assetto": "rotta", "tempo": 0.35, "mano": 0.4, "fov": [40.0, 46.0],
			"da": [-14.0, 3.0, -13.0], "a": [-21.0, 7.0, 6.0], "in_piedi": {"da": [-12.0, 6.0, -24.0], "a": [-20.0, 11.0, 12.0]}}]})


## la fa vedere e torna quando è finita o l'hanno saltata. Restituisce falso se la partita rifatta non è venuta uguale
func mostra(scena: ScenaVolo, sipario: Sipario) -> bool:
	await sipario.chiudi()
	if not is_inside_tree() or not is_instance_valid(scena) or not scena.is_inside_tree():
		return false
	var p: Partita = _da_dove().istantanea()
	_mia = true
	Sessione.rigioca(p)
	var pronto: int = _passo - PRIMA
	Sessione.set_block_signals(true)
	while p.passo_n < pronto and Sessione.partita == p:
		for n: int in mini(AL_BUIO, pronto - p.passo_n):
			Sessione.un_passo()
		if is_inside_tree():
			await get_tree().process_frame
	Sessione.set_block_signals(false)
	if Sessione.partita != p or not is_inside_tree():
		_mia = false
		return false
	scena.riallinea()
	var regia: Regia = scena.regia
	regia.proietta(filmato(_preda, (_passo - p.passo_n) * Partita.DT))
	sipario.apri()
	while Sessione.partita == p and is_inside_tree() and (regia.filmato != null or get_tree().paused):      # in pausa si aspetta
		await get_tree().process_frame
	var caduto: Mezzo = p.cerca("id:%d" % _preda)
	_mia = false
	dimentica()
	return caduto == null or not caduto.vivo
