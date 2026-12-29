class_name VistaMezzo
extends Node3D
## Un mezzo della simulazione visto in scena. Legge lo stato e lo disegna morbido fra un passo e l'altro (gli schermi vanno a
## 60 o 120, la simulazione sempre a 60). Non scrive mai nella simulazione. Sta sotto il Palcoscenico: qui dentro la posizione è
## quella della simulazione, lo spostamento dell'origine lo fa il Palcoscenico.

const SI_FERMA_IN: float = 5.0           ## s che ci mette l'elica di un motore piantato [stima]
const GIRI_MAX: float = 150.0            ## rad/s dell'elica a tutta manetta (circa 1.430 giri al minuto)
## Sotto il primo regime (rad/s) si vedono le pale, sopra il secondo il disco; in mezzo resta quello che c'era. Il motore al minimo
## fa 30-37 rad/s, dove l'occhio vede già il disco: a metà strada non ci si ferma mai, se no le pale restano bucherellate.
const PALE_FINO_A: float = 20.0
const DISCO_DA: float = 27.0
const SCAMBIO: float = 0.35              ## s: quanto dura il passaggio dalle pale al disco

static var _avvisati: Dictionary[StringName, bool] = {}   ## tipi senza modello già detti
var mezzo: Mezzo
var scheda: SchedaMezzo
var profilo: ProfiloGrafico
## nel browser: per ora si vede il modello da lontano, quello intero sta ancora arrivando (Rifornimento, poi `completa`)
var sagoma: bool = false
var serve: Array[StringName] = []         ## i pacchetti che gli servono per intero, finché è una sagoma
## lo decide la scena (`Quadro`): falso quando ciò che si muove non si può vedere. Chi usa la vista da solo lo lascia vero
var animata: bool = true                  ## eliche, superfici, piloti, torrette
var minuta: bool = true                   ## le parti piccole, che da lontano sono meno di un punto
var _scritte: Dictionary = {}
var _eliche: Array[Node3D] = []           ## gli aerei, e l'idrovolante che naviga come una nave
var _dischi: Array[MeshInstance3D] = []
var _mosse: PackedFloat32Array = []       ## una per elica: 0 = pale, 1 = disco; −1 = ancora da decidere
var _spento: float = 0.0                  ## quanto ha già rallentato l'elica del motore fermo: 1 = ferma
var _fase: float = 0.0
var _pos_a: Vector3
var _pos_b: Vector3
var _ass_a: Quaternion
var _ass_b: Quaternion


## `scritte` = dipinte solo sulla vista (la livrea di un asso nemico): la simulazione non le sa
func prepara(m: Mezzo, p: ProfiloGrafico, scritte: Dictionary = {}) -> void:
	mezzo = m
	profilo = p
	name = "%s_%d" % [m.tipo, m.id]
	scheda = SchedaMezzo.di(m.tipo, categoria())
	_scritte = scritte if not scritte.is_empty() else m.scritte
	sagoma = scheda != null and _deve_aspettare()
	if sagoma:
		_metti_sagoma()                  # se non c'è ancora neanche lei la mette il rifornimento appena arriva
	else:
		if scheda != null and ResourceLoader.exists(scheda.scena):
			_metti_modello()
		elif not _avvisati.has(m.tipo):          # una volta per tipo: le bombe sono centinaia
			_avvisati[m.tipo] = true
			push_warning("manca il modello di «%s»" % m.tipo)
	_pos_a = m.pos
	_pos_b = m.pos
	_ass_a = m.assetto
	_ass_b = m.assetto
	if not sagoma:
		_montato()


func _deve_aspettare() -> bool:
	if Pacchetti.dopo.is_empty():
		return false
	serve.clear()
	for via: String in Scorta.vie_di(scheda):
		for ridotte: bool in [false, true]:
			serve.append_array(Taglio.con_immagini(Taglio.di(via), ridotte))
	return Pacchetti.in_attesa(serve)


## vero se la sagoma è attesa e non ancora messa
func senza_niente() -> bool:
	return sagoma and get_node_or_null(^"Sagoma") == null


## il modello da lontano, da solo e visibile a ogni distanza. Falso se non c'è neanche quello
func _metti_sagoma() -> bool:
	var via: String = "%s/%s_lontano.glb" % [scheda.scena.get_base_dir(), scheda.id]
	if Pacchetti.deve_arrivare(via) or not ResourceLoader.exists(via):
		return false
	var modello: Node3D = Node3D.new()
	modello.name = "Sagoma"
	var lontano: Node = (load(via) as PackedScene).instantiate()
	lontano.name = "Lontano"
	modello.add_child(lontano)
	Vestito.metti(modello, scheda, profilo, mezzo.livrea)
	Vestito.sempre(lontano)
	add_child(modello)
	_montata_sagoma(modello)
	return true


func _metti_modello() -> void:
	var modello: Node = (load(scheda.scena) as PackedScene).instantiate()
	Vestito.metti(modello, scheda, profilo, mezzo.livrea)
	add_child(modello)
	move_child(modello, 0)                # VistaTerra lo cerca lì
	if not _scritte.is_empty():
		ScritteAereo.metti(modello as Node3D, scheda, _scritte, mezzo.squadra)


## il modello intero è arrivato e prende il posto della sagoma. Il nodo resta lui, con chi lo guarda e ciò che gli sta attaccato
func completa() -> void:
	if not sagoma:
		return
	sagoma = false
	var vecchia: Node = get_node_or_null(^"Sagoma")
	if vecchia != null:
		remove_child(vecchia)
		vecchia.queue_free()
	_metti_modello()
	_montato()


func categoria() -> StringName:
	return &"terra"


## agganci per le viste particolari
func _montata_sagoma(_modello: Node3D) -> void:
	pass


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
			_dischi.append(d)
			_mosse.append(-1.0)


## `fermo`: il lato del motore che non gira più. La sua elica rallenta fino a mostrare le pale, ferme
func _gira_eliche(giri: float, delta: float, fermo: int = 0) -> void:
	_spento = move_toward(_spento, 1.0, delta / SI_FERMA_IN) if fermo != 0 else 0.0
	# le strisce scorrono piano nel verso dell'elica, come le vede l'occhio
	_fase = fposmod(_fase - 5.0 * delta, TAU)
	for i: int in _eliche.size():
		var e: Node3D = _eliche[i]
		var suoi: float = _giri_di(e, giri, fermo)
		e.rotate_object_local(Vector3.BACK, -suoi * delta * verso_di(e))
		if i >= _dischi.size():
			continue
		_mosse[i] = quanto_mossa(_mosse[i], suoi, delta)
		if e is GeometryInstance3D:
			(e as GeometryInstance3D).set_instance_shader_parameter(&"sparita", _mosse[i])
		var d: MeshInstance3D = _dischi[i]
		d.visible = _mosse[i] > 0.0
		if d.visible:
			d.set_instance_shader_parameter(&"forza", _mosse[i])
			d.set_instance_shader_parameter(&"fase", _fase * verso_di(e))


func _giri_di(elica: Node3D, giri: float, fermo: int) -> float:
	return giri * (1.0 - _spento) if fermo != 0 and elica.position.x * fermo > 0.0 else giri


## quanto le pale hanno lasciato il posto al disco, da `prima`: 0 o 1, e in mezzo solo per il tempo dello scambio
static func quanto_mossa(prima: float, giri: float, delta: float) -> float:
	var arrivo: float = 1.0 if giri > DISCO_DA or (giri > PALE_FINO_A and prima > 0.5) else 0.0
	return arrivo if prima < 0.0 else move_toward(prima, arrivo, delta / SCAMBIO)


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
	if animata:
		_anima(delta)
