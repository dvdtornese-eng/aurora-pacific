class_name VistaAereo
extends VistaMezzo
## Un aereo in scena: elica, superfici di controllo, carrello. Le parti mobili si trovano per NOME nella scena del modello, col
## perno già sulla cerniera (contratto dei nomi: CONTRATTI.md, «Modelli»). Una parte che manca resta semplicemente ferma.

const ALETTONE: float = deg_to_rad(18.0)
const EQUILIBRATORE: float = deg_to_rad(22.0)
const TIMONE: float = deg_to_rad(20.0)
const FLAP: float = deg_to_rad(40.0)
## freni in picchiata dell'SBD: i pannelli di sotto (gli stessi del flap) scendono di 42 gradi, quelli di sopra salgono di 37,5 (Profile Publications 196)
const FRENO_GIU: float = deg_to_rad(42.0)
const FRENO_SU: float = deg_to_rad(37.5)
const FRENO_LENTO: float = 2.5            ## 1/s: i martinetti ci mettono un paio di secondi
const SI_FERMA_IN: float = 5.0           ## s che ci mette l'elica di un motore piantato [stima]
const GIRI_MAX: float = 150.0            ## rad/s dell'elica a tutta manetta (circa 1.430 giri al minuto)
## Sotto il primo regime (rad/s) si vedono le pale, sopra il secondo il disco; in mezzo resta quello che c'era. Il motore al minimo
## fa 30-37 rad/s, dove l'occhio vede già il disco: a metà strada non ci si ferma mai, se no le pale restano bucherellate.
const PALE_FINO_A: float = 20.0
const DISCO_DA: float = 27.0
const SCAMBIO: float = 0.35              ## s: quanto dura il passaggio dalle pale al disco

var _eliche: Array[Node3D] = []
var _spento: float = 0.0                  ## quanto ha già rallentato l'elica del motore fermo: 1 = ferma
var _dischi: Array[MeshInstance3D] = []
var _mosse: PackedFloat32Array = []       ## una per elica: 0 = pale, 1 = disco; −1 = ancora da decidere
var _fase: float = 0.0
var _parti: Dictionary[StringName, Node3D] = {}
var _riposo: Dictionary[StringName, Basis] = {}
var _angoli: Vector4 = Vector4.ZERO       ## rollio, beccheggio, imbardata, flap smorzati
var _freni: float = 0.0                   ## freni in picchiata: 0 chiusi, 1 aperti
var _anim: AnimationPlayer
var _carrello: float = 0.0
var _pilota: PilotaInCabina
var _appeso: Node3D                       ## la bomba o il siluro sotto la pancia, finché c'è
var _quale_appeso: StringName = &""
var _volo_a: Quaternion
var _volo_b: Quaternion
var _volo: Quaternion = Quaternion(0.0, 0.0, 0.0, 0.0)


func categoria() -> StringName:
	return &"aereo"


func _montato() -> void:
	for n: Node in find_children("*", "Node3D", true, false):
		var nome_parte: StringName = n.name
		if String(nome_parte).begins_with("Elica"):
			_eliche.append(n as Node3D)
			var d: MeshInstance3D = Vestito.disco(scheda)
			if d != null:
				n.get_parent().add_child(d)
				d.position = (n as Node3D).position
				d.visibility_range_end = Vestito.stacco_di(scheda, profilo)
				_dischi.append(d)
				_mosse.append(-1.0)
		elif String(nome_parte).get_slice("_", 0) in ["Alettone", "Equilibratore", "Timone", "Flap", "Freno"]:
			_parti[nome_parte] = n as Node3D
			_riposo[nome_parte] = (n as Node3D).basis
	var trovati: Array[Node] = find_children("*", "AnimationPlayer", true, false)
	if not trovati.is_empty():
		_anim = trovati[0] as AnimationPlayer
	_carrello = 1.0 if (mezzo as Aereo).comandi.carrello else 0.0
	_volo_a = (mezzo as Aereo).assetto_volo
	_volo_b = _volo_a
	_mostra_carrello()
	_appendi()
	if scheda != null and scheda.punti.has(&"occhi"):
		_pilota = PilotaInCabina.per_squadra(mezzo.squadra)
		add_child(_pilota)
		_pilota.siedi(punto(&"occhi"), Vestito.stacco_di(scheda, profilo))


## chi siede ai comandi: la regia gli dice dove guardare, null se il modello non ha un posto per lui
func pilota() -> PilotaInCabina:
	return _pilota


func passo_fatto() -> void:
	super()
	_volo_a = _volo_b
	_volo_b = (mezzo as Aereo).assetto_volo
	if (mezzo as Aereo).appeso != _quale_appeso:
		_appendi()


## sotto la pancia c'è il prossimo a staccarsi; da qui in giù lo segue VistaOrdigno
func _appendi() -> void:
	if _appeso != null:
		_appeso.queue_free()
		_appeso = null
	_quale_appeso = (mezzo as Aereo).appeso
	if _quale_appeso == &"" or scheda == null or not scheda.punti.has(&"carichi"):
		return
	_appeso = VistaOrdigno.sotto(scheda, _quale_appeso, profilo)
	if _appeso != null:
		add_child(_appeso)


func disegna(f: float, delta: float) -> void:
	super(f, delta)
	if _volo_a.length_squared() > 0.5 and _volo_b.length_squared() > 0.5:
		_volo = _volo_a.slerp(_volo_b, f)


func assetto_volo() -> Quaternion:
	return _volo


func _anima(delta: float) -> void:
	var a: Aereo = mezzo as Aereo
	_gira_eliche(a.giri * GIRI_MAX, delta, (a.danni as Danni).motore_fermo if a.danni is Danni else 0)
	var voluti: Vector4 = Vector4(a.comandi.rollio, a.comandi.beccheggio, a.comandi.imbardata, a.comandi.flap)
	_angoli = _angoli.lerp(voluti, 1.0 - exp(-12.0 * delta))
	# x del perno verso destra, bordo d'uscita verso +z: un angolo positivo abbassa il bordo d'uscita
	_gira(&"Alettone_dx", Vector3.RIGHT, -_angoli.x * ALETTONE)
	_gira(&"Alettone_sx", Vector3.RIGHT, _angoli.x * ALETTONE)
	_gira(&"Equilibratore", Vector3.RIGHT, -_angoli.y * EQUILIBRATORE)
	_gira(&"Timone", Vector3.UP, _angoli.z * TIMONE)
	_gira(&"Timone_2", Vector3.UP, _angoli.z * TIMONE)       # il secondo, a sinistra, di chi ha due derive (B-25)
	var flap: float = _angoli.w * FLAP
	if _parti.has(&"Freno_dx"):
		_freni = lerpf(_freni, 1.0 if a.comandi.freni_picchiata else 0.0, 1.0 - exp(-FRENO_LENTO * delta))
		_gira(&"Freno_sx", Vector3.RIGHT, -_freni * FRENO_SU)
		_gira(&"Freno_dx", Vector3.RIGHT, -_freni * FRENO_SU)
		flap = maxf(flap, _freni * FRENO_GIU)
	_gira(&"Flap_sx", Vector3.RIGHT, flap)
	_gira(&"Flap_dx", Vector3.RIGHT, flap)
	var giu: float = 1.0 if a.comandi.carrello or a.secondi_carrello <= 0.0 else 0.0
	if _carrello != giu:
		_carrello = move_toward(_carrello, giu, delta / maxf(a.secondi_carrello, 0.1))
		_mostra_carrello()
	if _pilota != null:
		_pilota.segui(a, delta)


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


func _gira(parte: StringName, asse: Vector3, angolo: float) -> void:
	if _parti.has(parte):
		_parti[parte].basis = _riposo[parte] * Basis(asse, angolo)


## l'animazione «carrello» del modello va da tutto su (inizio) a tutto giù (fine)
func _mostra_carrello() -> void:
	if _anim != null and _anim.has_animation(&"carrello"):
		_anim.play(&"carrello")
		_anim.seek(_carrello * _anim.current_animation_length, true)
		_anim.pause()
