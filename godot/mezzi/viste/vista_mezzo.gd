class_name VistaMezzo
extends Node3D
## Un mezzo della simulazione visto in scena. Legge lo stato e lo disegna morbido fra un passo e l'altro (gli schermi vanno a
## 60 o 120, la simulazione sempre a 60). Non scrive mai nella simulazione. Sta sotto il Palcoscenico: qui dentro la posizione è
## quella della simulazione, lo spostamento dell'origine lo fa il Palcoscenico.

const SI_FERMA_IN: float = 5.0           ## s che ci mette l'elica di un motore piantato [stima]
const GIRI_MAX: float = 150.0            ## rad/s dell'elica a tutta manetta (circa 1.430 giri al minuto)
## fra questi due regimi (rad/s) le pale lasciano il posto al disco
const PALE_FINO_A: float = 22.0
const DISCO_DA: float = 55.0

static var _avvisati: Dictionary[StringName, bool] = {}   ## tipi senza modello già detti
var mezzo: Mezzo
var scheda: SchedaMezzo
var profilo: ProfiloGrafico
var _eliche: Array[Node3D] = []           ## gli aerei, e l'idrovolante che naviga come una nave
var _dischi: Array[MeshInstance3D] = []
var _spento: float = 0.0                  ## quanto ha già rallentato l'elica del motore fermo: 1 = ferma
var _fase: float = 0.0
var _pos_a: Vector3
var _pos_b: Vector3
var _ass_a: Quaternion
var _ass_b: Quaternion


func prepara(m: Mezzo, p: ProfiloGrafico) -> void:
	mezzo = m
	profilo = p
	name = "%s_%d" % [m.tipo, m.id]
	scheda = SchedaMezzo.di(m.tipo, categoria())
	if scheda != null and ResourceLoader.exists(scheda.scena):
		var modello: Node = (load(scheda.scena) as PackedScene).instantiate()
		Vestito.metti(modello, scheda, p, m.livrea)
		add_child(modello)
	else:
		if not _avvisati.has(m.tipo):          # una volta per tipo: le bombe sono centinaia
			_avvisati[m.tipo] = true
			push_warning("manca il modello di «%s»" % m.tipo)
	_pos_a = m.pos
	_pos_b = m.pos
	_ass_a = m.assetto
	_ass_b = m.assetto
	_montato()


func categoria() -> StringName:
	return &"terra"


## agganci per le viste particolari
func _montato() -> void:
	pass


func _anima(_delta: float) -> void:
	pass


## i nodi «Elica…» del modello, ognuna col suo disco per quando gira forte
func _monta_eliche() -> void:
	for n: Node in find_children("Elica*", "Node3D", true, false):
		_eliche.append(n as Node3D)
		var d: MeshInstance3D = Vestito.disco(scheda)
		if d != null:
			n.get_parent().add_child(d)
			d.position = (n as Node3D).position
			d.visibility_range_end = Vestito.stacco_di(scheda, profilo)
			_dischi.append(d)


## `fermo`: il lato del motore che non gira più. La sua elica rallenta fino a mostrare le pale, ferme
func _gira_eliche(giri: float, delta: float, fermo: int = 0) -> void:
	_spento = move_toward(_spento, 1.0, delta / SI_FERMA_IN) if fermo != 0 else 0.0
	for e: Node3D in _eliche:
		var suoi: float = _giri_di(e, giri, fermo)
		e.rotate_object_local(Vector3.BACK, -suoi * delta * verso_di(e))
		if e is GeometryInstance3D and not _dischi.is_empty():
			(e as GeometryInstance3D).set_instance_shader_parameter(&"sparita", smoothstep(PALE_FINO_A, DISCO_DA, suoi))
	# le strisce scorrono piano nel verso dell'elica, come le vede l'occhio
	_fase = fposmod(_fase - 5.0 * delta, TAU)
	for i: int in _dischi.size():
		var d: MeshInstance3D = _dischi[i]
		var mosso: float = smoothstep(PALE_FINO_A, DISCO_DA, _giri_di(_eliche[i], giri, fermo))
		d.visible = mosso > 0.0
		if d.visible:
			d.set_instance_shader_parameter(&"forza", mosso)
			d.set_instance_shader_parameter(&"fase", _fase * verso_di(_eliche[i]))


func _giri_di(elica: Node3D, giri: float, fermo: int) -> float:
	return giri * (1.0 - _spento) if fermo != 0 and elica.position.x * fermo > 0.0 else giri


## 1 = oraria vista dalla cabina. Sul P-38 l'elica di sinistra gira al contrario, così le due coppie si annullano
func verso_di(elica: Node3D) -> int:
	if scheda == null:
		return 1
	return -scheda.elica_verso if scheda.eliche_opposte and elica.position.x < 0.0 else scheda.elica_verso


## dopo ogni passo della simulazione
func passo_fatto() -> void:
	_pos_a = _pos_b
	_ass_a = _ass_b
	_pos_b = mezzo.pos
	_ass_b = mezzo.assetto


## il mezzo è saltato altrove (azione «salto»): lo si disegna là, non a metà strada fra i due posti
func stacca() -> void:
	_pos_a = mezzo.pos
	_pos_b = mezzo.pos
	_ass_a = mezzo.assetto
	_ass_b = mezzo.assetto


## l'assetto senza la bancata, se il mezzo lo sa (vedi Aereo.assetto_volo); tutto zero se non lo sa
func assetto_volo() -> Quaternion:
	return Quaternion(0.0, 0.0, 0.0, 0.0)


func misure() -> Vector3:
	return scheda.misure if scheda != null else Vector3(12.0, 4.0, 10.0)


## il centro della scatola rispetto allo zero del modello
func centro() -> Vector3:
	return scheda.centro if scheda != null else Vector3.ZERO


## un punto del mezzo, in metri. Se la scheda non lo dice si usa un punto ragionevole ricavato dalle misure
func punto(nome_punto: StringName) -> Vector3:
	if scheda != null and scheda.punti.has(nome_punto):
		return scheda.punto(nome_punto)
	var m: Vector3 = misure()
	match nome_punto:
		&"occhi": return Vector3(0.0, m.y * 0.28, m.z * 0.02)
		&"dorso": return Vector3(0.0, m.y * 0.42, m.z * 0.22)
		&"ala": return Vector3(m.x * 0.30, m.y * 0.10, m.z * 0.05)
		&"muso": return Vector3(0.0, m.y * 0.10, -m.z * 0.62)
		&"coda": return Vector3(0.0, m.y * 0.62, m.z * 0.62)
	return Vector3.ZERO


## una volta per fotogramma, prima della camera. f = quanto manca al passo dopo, 0..1
func disegna(f: float, delta: float) -> void:
	transform = Transform3D(Basis(_ass_a.slerp(_ass_b, f)), _pos_a.lerp(_pos_b, f))
	_anima(delta)
