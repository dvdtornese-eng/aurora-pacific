class_name PersonaggiInScena
extends Node3D
## Le persone che nascono durante il volo, fuori dagli aerei: oggi chi si lancia col paracadute. È un pezzo di ScenaVolo come
## effetti e audio (agganci imposta_profilo, imposta_scena, evento, fotogramma). Il pilota in cabina invece sta nella vista dell'aereo.

const QUANTI: int = 6                   ## insieme: da 4.000 m la discesa dura dieci minuti, quindi lascia il posto il più lontano da chi guarda
const VISTO: float = 4000.0             ## m: più in là la calotta è meno di un puntino, e nessuno nasce

var paracadutisti: Array[Paracadutista] = []
var calotta: PackedScene = null         ## una calotta di prova al posto del modello

var _scena: ScenaVolo
var _camera: Camera3D
var _profilo: ProfiloGrafico = ProfiloGrafico.new()
var _prima: float = 0.0


func imposta_profilo(p: ProfiloGrafico) -> void:
	_profilo = p


func imposta_camera(c: Camera3D) -> void:
	_camera = c


func imposta_scena(s: ScenaVolo) -> void:
	_scena = s
	Sessione.partita_iniziata.connect(_partita_iniziata)
	Sessione.partita_chiusa.connect(svuota)


func _partita_iniziata(_p: Partita) -> void:
	svuota()


func evento(e: Evento) -> void:
	if e.tipo != Evento.Tipo.PARACADUTE or (calotta == null and not Paracadutista.pronto()) or _lontano(e.pos) > VISTO:
		return
	var vista: VistaMezzo = _scena.viste.get(e.chi)
	if paracadutisti.size() >= QUANTI:
		var via: Paracadutista = paracadutisti[0]
		for p: Paracadutista in paracadutisti:
			if _lontano(p.position) > _lontano(via.position):
				via = p
		paracadutisti.erase(via)
		via.queue_free()
	var p: Paracadutista = Paracadutista.new()
	_scena.palcoscenico.add_child(p)
	p.prepara(vista.mezzo.squadra if vista != null else Mezzo.USA, e.pos, e.vel, _profilo, calotta)
	p.arrivato.connect(_arrivato)
	paracadutisti.append(p)


## il tempo è quello della partita: in pausa stanno fermi in aria, al rallentatore vanno piano
func fotogramma(_delta: float) -> void:
	var dt: float = clampf(Mondo.tempo - _prima, 0.0, 0.25)
	_prima = Mondo.tempo
	if Sessione.partita == null:
		return
	var mondo: MondoSim = Sessione.partita.mondo
	for i: int in range(paracadutisti.size() - 1, -1, -1):
		var p: Paracadutista = paracadutisti[i]
		p.avanza(dt, mondo.vento, maxf(0.0, mondo.quota_suolo(p.position.x, p.position.z)))
		if p.finito():
			paracadutisti.remove_at(i)
			p.queue_free()


func svuota() -> void:
	for p: Paracadutista in paracadutisti:
		p.queue_free()
	paracadutisti.clear()
	_prima = Mondo.tempo


## metri fra chi guarda e un punto della partita
func _lontano(p: Vector3) -> float:
	return 0.0 if _camera == null else Mondo.in_simulazione(_camera.global_position).distance_to(p)


func _arrivato(pos: Vector3) -> void:
	var effetti: Node = _scena.pezzi.get(&"effetti")
	if effetti != null and pos.y < 0.5:
		effetti.call(&"lancia", &"tuffo", pos, Vector3.UP, 0.12)
