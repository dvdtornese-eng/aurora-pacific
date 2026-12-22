class_name VistaAereo
extends VistaMezzo
## Un aereo in scena: elica, superfici di controllo, carrello. Le parti mobili si trovano per NOME nella scena del modello, col
## perno già sulla cerniera (contratto dei nomi: CONTRATTI.md, «Modelli»). Una parte che manca resta semplicemente ferma.

const ALETTONE: float = deg_to_rad(18.0)
const EQUILIBRATORE: float = deg_to_rad(22.0)
const TIMONE: float = deg_to_rad(20.0)
const FLAP: float = deg_to_rad(40.0)
const GIRI_MAX: float = 150.0            ## rad/s dell'elica a tutta manetta (circa 1.430 giri al minuto)
const SECONDI_CARRELLO: float = 6.0

var _eliche: Array[Node3D] = []
var _parti: Dictionary[StringName, Node3D] = {}
var _riposo: Dictionary[StringName, Basis] = {}
var _angoli: Vector4 = Vector4.ZERO       ## rollio, beccheggio, imbardata, flap smorzati
var _anim: AnimationPlayer
var _carrello: float = 0.0
var _pilota: PilotaInCabina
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
		elif String(nome_parte).get_slice("_", 0) in ["Alettone", "Equilibratore", "Timone", "Flap"]:
			_parti[nome_parte] = n as Node3D
			_riposo[nome_parte] = (n as Node3D).basis
	var trovati: Array[Node] = find_children("*", "AnimationPlayer", true, false)
	if not trovati.is_empty():
		_anim = trovati[0] as AnimationPlayer
	_carrello = 1.0 if (mezzo as Aereo).comandi.carrello else 0.0
	_volo_a = (mezzo as Aereo).assetto_volo
	_volo_b = _volo_a
	_mostra_carrello()
	if scheda != null and scheda.punti.has(&"occhi"):
		_pilota = PilotaInCabina.per_squadra(mezzo.squadra)
		add_child(_pilota)
		_pilota.siedi(punto(&"occhi"))


## chi siede ai comandi: la regia gli dice dove guardare, null se il modello non ha un posto per lui
func pilota() -> PilotaInCabina:
	return _pilota


func passo_fatto() -> void:
	super()
	_volo_a = _volo_b
	_volo_b = (mezzo as Aereo).assetto_volo


func disegna(f: float, delta: float) -> void:
	super(f, delta)
	if _volo_a.length_squared() > 0.5 and _volo_b.length_squared() > 0.5:
		_volo = _volo_a.slerp(_volo_b, f)


func assetto_volo() -> Quaternion:
	return _volo


func _anima(delta: float) -> void:
	var a: Aereo = mezzo as Aereo
	for e: Node3D in _eliche:
		e.rotate_object_local(Vector3.BACK, -a.giri * GIRI_MAX * delta * (scheda.elica_verso if scheda != null else 1))
	var voluti: Vector4 = Vector4(a.comandi.rollio, a.comandi.beccheggio, a.comandi.imbardata, a.comandi.flap)
	_angoli = _angoli.lerp(voluti, 1.0 - exp(-12.0 * delta))
	# x del perno verso destra, bordo d'uscita verso +z: un angolo positivo abbassa il bordo d'uscita
	_gira(&"Alettone_dx", Vector3.RIGHT, -_angoli.x * ALETTONE)
	_gira(&"Alettone_sx", Vector3.RIGHT, _angoli.x * ALETTONE)
	_gira(&"Equilibratore", Vector3.RIGHT, -_angoli.y * EQUILIBRATORE)
	_gira(&"Timone", Vector3.UP, _angoli.z * TIMONE)
	_gira(&"Flap_sx", Vector3.RIGHT, _angoli.w * FLAP)
	_gira(&"Flap_dx", Vector3.RIGHT, _angoli.w * FLAP)
	var giu: float = 1.0 if a.comandi.carrello else 0.0
	if _carrello != giu:
		_carrello = move_toward(_carrello, giu, delta / SECONDI_CARRELLO)
		_mostra_carrello()
	if _pilota != null:
		_pilota.segui(a, delta)


func _gira(parte: StringName, asse: Vector3, angolo: float) -> void:
	if _parti.has(parte):
		_parti[parte].basis = _riposo[parte] * Basis(asse, angolo)


## l'animazione «carrello» del modello va da tutto su (inizio) a tutto giù (fine)
func _mostra_carrello() -> void:
	if _anim != null and _anim.has_animation(&"carrello"):
		_anim.play(&"carrello")
		_anim.seek(_carrello * _anim.current_animation_length, true)
		_anim.pause()
