class_name StratoAudio
extends RefCounted
## Un suono che dura finché serve (motore, vento, raffica): si regola a ogni fotogramma e si spegne quando non si sente.

const MUTO_DB: float = -55.0
const PAUSA_RUBATA: float = 1.0     ## s: chi ha perso la voce per una sorgente più vicina non la richiede subito
const PAUSA_MASSIMA: float = 9.0    ## s: rubata di nuovo appena ripresa, aspetta il triplo ogni volta. Se no in mezzo alla battaglia un incendio singhiozza
const DURATA_BUONA: float = 4.0     ## s: se è durata così, la prossima volta si riparte dalla pausa corta

var scheda: SchedaSuono
var posizionale: bool
var priorita: int
var voce: VoceAudio
var _riprova: float = 0.0
var _pausa: float = PAUSA_RUBATA / 3.0     ## la prima volta che la perdono aspetta quella corta
var _partita: float = 0.0


func _init(s: SchedaSuono, nel_mondo: bool = false, prio: int = -1) -> void:
	scheda = s
	posizionale = nel_mondo
	priorita = prio


## `guadagno` è lineare e si somma ai dB della scheda
func regola(pool: PoolVoci, guadagno: float, tono: float = 1.0, pos: Vector3 = Vector3.ZERO, db: float = 0.0) -> void:
	var livello: float = (scheda.db if scheda != null else 0.0) + db + linear_to_db(maxf(guadagno, 0.0))
	if livello < MUTO_DB:
		ferma(pool)
		return
	if voce == null or not voce.viva:
		if voce != null:      # rubata: ripartire subito da capo si sente come una raffica
			voce = null
			_pausa = PAUSA_RUBATA if pool.tempo() - _partita >= DURATA_BUONA else minf(_pausa * 3.0, PAUSA_MASSIMA)
			_riprova = pool.tempo() + _pausa
		if pool.tempo() < _riprova:
			return
		voce = pool.avvia(scheda, livello, tono, posizionale, pos, priorita)
		if voce == null:
			return
		_partita = pool.tempo()
	voce.db = livello
	voce.tono = tono
	voce.pos = pos
	if priorita >= 0:
		voce.priorita = priorita
	pool.applica(voce)


func ferma(pool: PoolVoci) -> void:
	if voce != null:
		pool.ferma(voce)
		voce = null


func suona() -> bool:
	return voce != null and voce.viva
