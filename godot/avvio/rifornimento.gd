class_name Rifornimento
extends Node
## In volo, nel browser: chi è partito con la sola sagoma (Pacchetti.in_due_tempi) riceve il modello intero e le sue immagini. Si chiedono
## due pacchetti alla volta, prima quelli di chi è più vicino, e chi è arrivato si veste, uno alla volta perché il fotogramma non inciampi.
## Se la rete cade si riprova più tardi: intanto si vola e si combatte lo stesso, con le sagome.

const OGNI: float = 0.25        ## s fra un giro e l'altro, e fra un cambio d'abito e l'altro
const INSIEME: int = 2
const RIPROVA: float = 6.0      ## s prima di richiedere ciò che non è arrivato

var viste: Dictionary[int, VistaMezzo]
var _da_chiedere: Array[StringName] = []
var _in_viaggio: Array[StringName] = []
var _caduti: Dictionary[StringName, float] = {}      ## quando riprovarli
var _tempo: float = 0.0
var _prossimo: float = 0.0


func _init(quali: Dictionary[int, VistaMezzo] = {}) -> void:
	viste = quali
	_da_chiedere = Pacchetti.mancano(Pacchetti.dopo)
	process_mode = Node.PROCESS_MODE_ALWAYS          # anche in pausa si scarica


func _process(delta: float) -> void:
	_tempo += delta
	if _tempo >= _prossimo:
		_prossimo = _tempo + OGNI
		giro()


func giro() -> void:
	for n: StringName in _in_viaggio.duplicate() as Array[StringName]:
		var esito: int = Pacchetti.monta(n)
		if esito != 0:
			_in_viaggio.erase(n)
			if esito < 0:
				_caduti[n] = _tempo + RIPROVA
	for n: StringName in _caduti.keys():
		if _tempo >= _caduti[n]:
			_caduti.erase(n)
			_da_chiedere.append(n)
	while _in_viaggio.size() < INSIEME and not _da_chiedere.is_empty():
		var n: StringName = _piu_urgente()
		_da_chiedere.erase(n)
		_in_viaggio.append(n)
		Pacchetti.chiedi(n)
	_vesti_uno()
	if _da_chiedere.is_empty() and _in_viaggio.is_empty() and _caduti.is_empty() and not viste.values().any(func(v: VistaMezzo) -> bool: return v.sagoma):
		queue_free()


## quanto è vicina a chi gioca la sagoma più vicina che aspetta questo pacchetto
func _distanza(v: VistaMezzo) -> float:
	var p: Partita = Sessione.partita
	return v.mezzo.pos.distance_squared_to(p.giocatore.pos) if p != null and p.giocatore != null else 0.0


func _piu_urgente() -> StringName:
	var scelto: StringName = _da_chiedere[0]
	var meglio: float = INF
	for v: VistaMezzo in viste.values():
		if not v.sagoma:
			continue
		var d: float = _distanza(v)
		if d >= meglio:
			continue
		for n: StringName in v.serve:
			if n in _da_chiedere:
				scelto = n
				meglio = d
				break
	return scelto


## la sagoma più vicina che ha ormai tutto
func _vesti_uno() -> void:
	var scelta: VistaMezzo = null
	for v: VistaMezzo in viste.values():
		if v.sagoma and not Pacchetti.in_attesa(v.serve) and (scelta == null or _distanza(v) < _distanza(scelta)):
			scelta = v
	if scelta != null:
		scelta.completa()
