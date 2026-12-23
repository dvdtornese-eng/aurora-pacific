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

var _parti: Dictionary[StringName, Node3D] = {}
var _riposo: Dictionary[StringName, Basis] = {}
var _angoli: Vector4 = Vector4.ZERO       ## rollio, beccheggio, imbardata, flap smorzati
var _freni: float = 0.0                   ## freni in picchiata: 0 chiusi, 1 aperti
var _anim: AnimationPlayer
var _carrello: float = 0.0
var _pilota: PilotaInCabina
var _equipaggio: Array[PilotaInCabina] = []
var _appesi: Array[Node3D] = []           ## bombe, razzi o siluri ancora attaccati
var _quanti_appesi: int = 0
var _quale_appeso: StringName = &""
var _carico: Array[StringName] = []       ## quello di quando si sono appesi: ricaricando può cambiare
var _andati: int = 0                      ## in questo passo
var _volo_a: Quaternion
var _volo_b: Quaternion
var _volo: Quaternion = Quaternion(0.0, 0.0, 0.0, 0.0)


func categoria() -> StringName:
	return &"aereo"


func _montato() -> void:
	_monta_eliche()
	for n: Node in find_children("*", "Node3D", true, false):
		var nome_parte: StringName = n.name
		if String(nome_parte).get_slice("_", 0) in ["Alettone", "Equilibratore", "Timone", "Flap", "Freno"]:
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
		if mezzo.scritte.has("casco"):
			_pilota.casco(StringName(mezzo.scritte["casco"]))
	for posto: StringName in [&"equipaggio", &"mitragliere"]:
		for occhi: Vector3 in (scheda.punti.get(posto, []) if scheda != null else []):
			var p: PilotaInCabina = PilotaInCabina.per_squadra(mezzo.squadra)
			add_child(p)
			p.mani_ferme = true
			p.siedi(occhi, Vestito.stacco_di(scheda, profilo))
			p.rotation.y = PI if posto == &"mitragliere" else 0.0
			_equipaggio.append(p)


## chi siede ai comandi: la regia gli dice dove guardare, null se il modello non ha un posto per lui
func pilota() -> PilotaInCabina:
	return _pilota


func passo_fatto() -> void:
	super()
	_volo_a = _volo_b
	_volo_b = (mezzo as Aereo).assetto_volo
	if (mezzo as Aereo).carico_rimasto != _quanti_appesi or (mezzo as Aereo).appeso != _quale_appeso:
		_appendi()


## dov'era appeso il prossimo pezzo che se ne va, rispetto all'aereo: chi ne segue la caduta parte da lì. INF se non si vedeva
func lascia() -> Vector3:
	_andati += 1
	return _appesi[_andati - 1].position if _andati <= _appesi.size() else Vector3.INF


## quello che si stacca lo segue VistaOrdigno
func _appendi() -> void:
	var a: Aereo = mezzo as Aereo
	var via: int = _quanti_appesi - a.carico_rimasto
	_quanti_appesi = a.carico_rimasto
	_quale_appeso = a.appeso
	_andati = 0
	# ognuno ha il suo posto: se ne vanno i primi, gli altri non si toccano
	if via > 0 and _appesi.size() == a.carico_rimasto + via and _carico == a.portati:
		for i: int in via:
			(_appesi.pop_front() as Node3D).queue_free()
		return
	for n: Node3D in _appesi:
		n.queue_free()
	_appesi.clear()
	_carico.assign(a.portati)
	if scheda == null or a.carico_rimasto > a.portati.size():
		return
	_appesi = VistaOrdigno.sotto(scheda, a.portati, a.carico_rimasto, profilo)
	for n: Node3D in _appesi:
		add_child(n)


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
	for p: PilotaInCabina in _equipaggio:
		p.segui(a, delta)


func _gira(parte: StringName, asse: Vector3, angolo: float) -> void:
	if _parti.has(parte):
		_parti[parte].basis = _riposo[parte] * Basis(asse, angolo)


## l'animazione «carrello» del modello va da tutto su (inizio) a tutto giù (fine)
func _mostra_carrello() -> void:
	if _anim != null and _anim.has_animation(&"carrello"):
		_anim.play(&"carrello")
		_anim.seek(_carrello * _anim.current_animation_length, true)
		_anim.pause()
