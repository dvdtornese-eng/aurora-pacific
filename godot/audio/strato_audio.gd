class_name StratoAudio
extends RefCounted
## Un suono che dura finché serve (motore, vento, raffica): si regola a ogni fotogramma e si spegne quando non si sente.

const MUTO_DB: float = -55.0

var scheda: SchedaSuono
var posizionale: bool
var priorita: int
var voce: VoceAudio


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
		voce = pool.avvia(scheda, livello, tono, posizionale, pos, priorita)
		if voce == null:
			return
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
