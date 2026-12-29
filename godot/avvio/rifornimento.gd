class_name Rifornimento
extends Node
## In volo, nel browser: chi è partito con la sola sagoma (Pacchetti.in_due_tempi) riceve il modello intero e le sue immagini quando si
## avvicina: chi resta lontano non costa dati (la sagoma è lo stesso modello che quello intero mostrerebbe da laggiù). Si chiedono due
## pacchetti alla volta, prima quelli di chi è più vicino, e chi è arrivato si veste, uno alla volta perché il fotogramma non inciampi.
## Se la rete cade si riprova più tardi: intanto si vola e si combatte lo stesso, con le sagome.

const OGNI: float = 0.25        ## s fra un giro e l'altro, e fra un cambio d'abito e l'altro
const INSIEME: int = 2
const RIPROVA: float = 6.0      ## s prima di richiedere ciò che non è arrivato
## m da chi gioca (o dalla camera) entro cui si chiede il modello intero: ben oltre `lontano_da` delle schede, perché faccia in tempo
## ad arrivare anche con la rete lenta. Un aereo di fronte si avvicina a 250 m/s, una nave si raggiunge a poco più di cento
const ENTRO: Dictionary[StringName, float] = {&"aereo": 2500.0, &"nave": 4500.0, &"terra": 2500.0}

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
		if n == &"":
			break
		_da_chiedere.erase(n)
		_in_viaggio.append(n)
		Pacchetti.chiedi(n)
	_metti_sagome()
	_vesti_uno()
	if _da_chiedere.is_empty() and _in_viaggio.is_empty() and _caduti.is_empty() and not viste.values().any(func(v: VistaMezzo) -> bool: return v.sagoma):
		queue_free()


## m da chi gioca o dalla camera, ciò che è più vicino (le viste sulla bomba e sul bersaglio stanno lontano dall'aereo)
func _distanza(v: VistaMezzo) -> float:
	var p: Partita = Sessione.partita
	var d: float = v.mezzo.pos.distance_to(p.giocatore.pos) if p != null and p.giocatore != null else INF
	var c: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if c != null:
		d = minf(d, v.mezzo.pos.distance_to(c.global_position))
	return d if d < INF else 0.0


## chi è comparso senza nemmeno la sagoma la riceve appena c'è
func _metti_sagome() -> void:
	for v: VistaMezzo in viste.values():
		if v.senza_niente():
			v._metti_sagoma()


## prima le sagome che mancano (pesano poco, e senza non si vede niente); poi il pacchetto della sagoma più vicina fra quelle arrivate
## a tiro; poi ciò che non è di un mezzo (il volto). Vuoto: per ora niente
func _piu_urgente() -> StringName:
	for n: StringName in _da_chiedere:
		if String(n).ends_with(Taglio.LONTANO):
			return n
	var scelto: StringName = &""
	var meglio: float = INF
	for v: VistaMezzo in viste.values():
		if not v.sagoma:
			continue
		var d: float = _distanza(v)
		if d >= meglio or d > ENTRO.get(v.categoria(), ENTRO[&"terra"]):
			continue
		for n: StringName in v.serve:
			if n in _da_chiedere:
				scelto = n
				meglio = d
				break
	if scelto != &"":
		return scelto
	for n: StringName in _da_chiedere:
		if not Taglio.CON_IMMAGINI.any(func(c: String) -> bool: return String(n).begins_with(c + "-")):
			return n
	return &""


## la sagoma più vicina che ha ormai tutto
func _vesti_uno() -> void:
	var attesa: Dictionary[StringName, bool] = {}
	for n: StringName in Pacchetti.mancano(Pacchetti.dopo):
		attesa[n] = true
	var scelta: VistaMezzo = null
	var meglio: float = INF
	for v: VistaMezzo in viste.values():
		if not v.sagoma or v.serve.any(func(n: StringName) -> bool: return attesa.has(n)):
			continue
		var d: float = _distanza(v)
		if d < meglio:
			scelta = v
			meglio = d
	if scelta != null:
		scelta.completa()
