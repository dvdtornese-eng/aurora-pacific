class_name Acrobazie
extends RefCounted
## Le figure acrobatiche di chi gioca: guarda la leva, riconosce il gesto, guida VoloArcade finché la figura è finita. Solo leva: dito,
## tastiera e controller fanno lo stesso. La leva dalla parte opposta restituisce subito l'aereo. Numeri in dati/volo/acrobazie.json.
##   botte      diagonale in alto presa di scatto e tenuta, o due colpi dalla stessa parte
##   looping    tirare a fondo finché il muso è ripido: da lì il giro si chiude
##   immelmann  in cima al looping, lasciare la leva o portarla di lato
##   split-S    diagonale in basso presa di scatto e tenuta

const FILE: String = "res://dati/volo/acrobazie.json"
const BOTTE: int = 4                 ## numeri di VoloArcade.manovra: 1-3 sono quelle del tasto
const LOOPING: int = 5
const IMMELMANN: int = 6
const SPLIT_S: int = 7
const DT: float = 1.0 / 60.0

static var _dati: Dictionary = DatiAerei.leggi_json(FILE)

var occupato: bool = false           ## un nemico è nel mirino: la leva serve a mirare (lo dice Battaglia)
var quota: float = INF               ## m sul suolo o sul mare
var stretta: float = 0.0             ## 0..1: da quanto la leva è tutta di lato

var _calma: float = 0.0              ## s da quando la leva non è più a riposo
var _angolo: float = 0.0             ## s in diagonale
var _tira: float = 0.0               ## s a fondo verso di sé
var _colpo_lato: int = 0             ## l'ultimo colpo laterale
var _colpo_da: float = 9.0           ## s fa
var _di_lato: bool = false
var _pausa: float = 0.0
var _lato: float = 1.0
var _fase: int = 0
var _girato: float = 0.0             ## rad di muso (looping, split-S)
var _rollato: float = 0.0            ## rad d'ali
var _t: float = 0.0

# i numeri, letti una volta: qui si passa a ogni passo
var _g: Dictionary = _dati["gesti"]
var _f: Dictionary = _dati["figure"]
var _riposo: float = _g["calma"]
var _diagonale: float = _g["diagonale"]
var _scatto: float = _g["scatto_s"]
var _tiene: float = _g["tiene_s"]
var _pieno: float = _g["colpo"]
var _colpi: float = _g["colpi_s"]


static func volo() -> Dictionary:
	return _dati["volo"]


func azzera() -> void:
	_calma = 9.0
	_angolo = 0.0
	_tira = 0.0
	_colpo_lato = 0
	_colpo_da = 9.0
	_di_lato = false
	_pausa = 0.0
	stretta = 0.0


## quale figura comincia in questo passo, 0 = nessuna. `muso`: altezza del muso (seno), `sopra`: altezza del dorso
func riconosci(sx: float, sy: float, vel: float, crociera: float, muso: float, sopra: float) -> int:
	var lx: float = absf(sx)
	var ly: float = absf(sy)
	stretta = move_toward(stretta, 1.0 if lx > 0.85 else 0.0, (1.2 if lx > 0.85 else 2.5) * DT)
	_calma = 0.0 if lx < _riposo and ly < _riposo else _calma + DT
	_pausa = maxf(0.0, _pausa - DT)
	_colpo_da += DT
	var due_colpi: bool = false
	if lx > _pieno and ly < 0.5:
		if not _di_lato:
			var l: int = 1 if sx > 0.0 else -1
			due_colpi = l == _colpo_lato and _colpo_da < _colpi
			_colpo_lato = l
			_colpo_da = 0.0
			_di_lato = true
	elif lx < _riposo:
		_di_lato = false
	if lx > _diagonale and ly > _diagonale:
		# conta solo se ci è arrivata di scatto: aggiungere beccheggio a una virata già cominciata non è un gesto
		if _angolo > 0.0 or _calma <= _scatto:
			_angolo += DT
	else:
		_angolo = 0.0
	_tira = _tira + DT if sy > float(_g["tira"]) and lx < float(_g["tira_dritto"]) else 0.0
	if _pausa > 0.0 or vel < crociera * float(_g["vel_min"]):
		return 0
	_lato = 1.0 if sx >= 0.0 else -1.0
	if due_colpi and sopra > 0.3:
		return BOTTE
	if occupato:
		return 0
	if _angolo >= _tiene and sopra > 0.3:
		_angolo = -INF                    # una figura per gesto: si riarma lasciando la diagonale
		if sy > 0.0:
			return BOTTE
		return SPLIT_S if quota > float(_g["quota_split_m"]) + maxf(0.0, vel - crociera) * 3.0 else 0
	if _tira >= float(_g["tira_s"]) and muso > float(_g["looping_muso"]):
		return LOOPING
	return 0


func comincia(quale: int, muso: float) -> void:
	_fase = 0
	_t = 0.0
	_rollato = 0.0
	_girato = Numeri.arcotan2(muso, sqrt(maxf(0.0, 1.0 - muso * muso))) if quale == LOOPING else 0.0
	_tira = 0.0


## un passo della figura: scrive le velocità angolari volute in v (wr, wp, wy). Falso = finita o interrotta
func guida(v: VoloArcade, sx: float, sy: float, tira: float, muso: float, sopra: float) -> bool:
	_t += DT
	var contro: float = _g["contro"]
	match v.manovra:
		BOTTE:
			if sx * _lato < -contro or not _rolla(v, TAU, float(_f["botte_s"])):
				return _fine()
			_verso(v, float(_f["botte_muso"]))
		LOOPING:
			if sy < -contro:
				return _fine()
			if _girato < 0.6 * PI and sy < 0.4:
				return _fine()                    # ha lasciato prima della cima: era una cabrata
			_girato += v.wp * DT
			if _girato > 0.6 * PI and _girato < 1.15 * PI and (sy < 0.4 or absf(sx) > 0.6):
				if absf(sx) > 0.3:
					_lato = signf(sx)
				v.manovra = IMMELMANN
			elif _girato > 1.5 * PI and muso > -0.06 and sopra > 0.0:
				return _fine()
			v.wr += (0.0 - v.wr) * 0.15
			_verso(v, tira)
		IMMELMANN:
			if sy < -contro:
				return _fine()
			if _fase == 0:
				_girato += v.wp * DT
				v.wr += (0.0 - v.wr) * 0.15
				_verso(v, tira)
				if muso < 0.12:
					_fase = 1
					_t = 0.0
			else:
				_verso(v, 0.0)
				if not _rolla(v, PI, float(_f["rovescia_s"])):
					return _fine()
		SPLIT_S:
			if sx * _lato < -contro or _fase == 0 and sy > contro:
				return _fine()
			if _fase == 0:
				_verso(v, 0.0)
				if not _rolla(v, PI, float(_f["rovescia_s"])):
					_fase = 1
			else:
				_girato += v.wp * DT
				v.wr += (0.0 - v.wr) * 0.15
				_verso(v, tira)
				if _girato > 0.7 * PI and muso > -0.06 and sopra > 0.0:
					return _fine()
	return true


func _fine() -> bool:
	_pausa = _g["pausa_s"]
	_colpo_lato = 0
	return false


## il muso prende la velocità voluta con la sua inerzia, mai di colpo
func _verso(v: VoloArcade, wp: float) -> void:
	v.wp += (wp - v.wp) * minf(1.0, 7.0 * DT)
	v.wy += (0.0 - v.wy) * minf(1.0, 7.0 * DT)


## gira le ali di `quanto` in `dura` secondi, partendo e fermandosi con una rampa. Falso = finito
func _rolla(v: VoloArcade, quanto: float, dura: float) -> bool:
	var rampa: float = _f["rampa_s"]
	var piena: float = quanto / (dura - rampa)
	var resta: float = quanto - _rollato
	# la rampa finale segue quel che resta: così si ferma dritto, non a tempo
	v.wr = _lato * minf(piena * minf(1.0, _t / rampa), maxf(0.6, sqrt(2.0 * piena / rampa * maxf(0.0, resta))))
	_rollato += absf(v.wr) * DT
	return _rollato < quanto
