class_name Personaggio
extends Node3D
## Un volto che parla. La scena <id>.tscn dice solo quale modello usare; qui sta tutto il resto.
## `parla(&"op3-m1_briefing")` fa partire voce e bocca insieme e alla fine manda `finito`.
## La bocca insegue l'orologio della voce, non quello dei fotogrammi: se il telefono perde un colpo resta a tempo.

## comincia la frase con questa chiave nelle traduzioni: è il momento di mostrarne il sottotitolo
signal frase(chiave: StringName)
## la battuta è finita, da sola o con `zitto()`
signal finito

const VOLTO: NodePath = ^"Scheletro/Skeleton3D/Volto"
const SCHELETRO: NodePath = ^"Scheletro/Skeleton3D"
## oltre questo ritardo dalla voce la bocca salta al punto giusto, sotto lo recupera piano
const SCARTO_MASSIMO: float = 0.08
const PROFILI_LEGGERI: Array[StringName] = [&"low", &"mobile", &"web"]
const PELLE: Shader = preload("res://personaggi/volto.gdshader")
const BOCCA: Shader = preload("res://personaggi/bocca.gdshader")
const BULBO: float = 12.0                               ## raggio dell'occhio, mm
const SGUARDO_LARGO: float = deg_to_rad(26.0)           ## oltre, una persona gira la testa
const SGUARDO_ALTO: float = deg_to_rad(16.0)

@export_file("*.glb") var modello_pieno: String = ""
@export_file("*.glb") var modello_leggero: String = ""
@export_group("Occhi")
@export var mappa_occhi: Texture2D = null
@export var iride: Texture2D = null
## centro dei due occhi nel riquadro di volto.gdshader, in mm
@export var centri: Vector4 = Vector4(20.5, 17.8, 83.2, 17.8)
@export var raggio_iride: float = 5.6
## punto fra i due occhi, nello spazio del modello
@export var fra_gli_occhi: Vector3 = Vector3(0.0, -0.129, 0.07)

## quanto la testa accompagna la voce adesso, da 0 a 1: lo muovono le battute
var cenno: float = 0.0
var battuta: Battuta = null
## chi o che cosa guarda; vuoto = la camera, cioè chi gioca
var guarda: Node3D = null
## dove puntano gli occhi rispetto alla testa, in radianti: x verso la sinistra di chi parla, y in alto
var sguardo: Vector2 = Vector2.ZERO
## ritardo della bocca sulla voce nell'ultimo fotogramma, in secondi (lo legge la prova)
var scarto: float = 0.0

var _modello: Node3D = null
var _via_modello: String = ""
var _volto: MeshInstance3D = null
var _ossa: Skeleton3D = null
var _testa: int = -1
var _riposo: Quaternion = Quaternion.IDENTITY
var _palpebre: int = -1
var _tempo: float = 0.0
var _vita: float = 0.0
var _batte_a: float = 1.2
var _prossima_frase: int = 0
var _pelle: ShaderMaterial = null
var _dentro: Array[ShaderMaterial] = []                 ## denti e interno della bocca
var _testa_a_riposo: Transform3D = Transform3D.IDENTITY
var _altrove: Vector2 = Vector2.ZERO
var _cambia_a: float = 1.5
var _tremito: Vector2 = Vector2.ZERO
var _tremito_a: float = 0.0
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()

@onready var _voce: AudioStreamPlayer = $Voce
@onready var _lettore: AnimationPlayer = $Lettore


func _ready() -> void:
	_caso.seed = hash(name)
	_vita = _caso.randf() * 20.0
	_lettore.root_node = ^".."
	_lettore.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	if _modello == null:
		imposta_profilo(Impostazioni.profilo_grafico())


func imposta_profilo(p: ProfiloGrafico) -> void:
	var via: String = modello_per(p.nome)
	if via == _via_modello:
		return
	if _modello != null:
		remove_child(_modello)
		_modello.queue_free()
	_via_modello = via
	_modello = (load(via) as PackedScene).instantiate() as Node3D
	_modello.name = "Modello"
	add_child(_modello)
	_volto = _modello.get_node(VOLTO) as MeshInstance3D
	_ossa = _modello.get_node(SCHELETRO) as Skeleton3D
	_testa = _ossa.find_bone("Testa")
	_riposo = _ossa.get_bone_rest(_testa).basis.get_rotation_quaternion()
	_testa_a_riposo = _ossa.get_bone_global_rest(_testa).affine_inverse()
	_palpebre = _volto.find_blend_shape_by_name(&"eyeBlink")
	_vesti()


## Il modello per questo profilo. Un pacchetto può portarne uno solo (il browser ha i leggeri): se il suo manca si usa l'altro.
func modello_per(profilo: StringName) -> String:
	var leggero: bool = profilo in PROFILI_LEGGERI
	var suo: String = modello_leggero if leggero else modello_pieno
	var altro: String = modello_pieno if leggero else modello_leggero
	return suo if ResourceLoader.exists(suo) or not ResourceLoader.exists(altro) else altro


## Dice una battuta. Se ne stava già dicendo una, la interrompe.
func parla(quale: StringName) -> void:
	var b: Battuta = Battuta.carica(quale)
	if b == null:
		finito.emit.call_deferred()
		return
	zitto()
	battuta = b
	_tempo = 0.0
	_prossima_frase = 0
	var libreria: AnimationLibrary = AnimationLibrary.new()
	libreria.add_animation(&"battuta", b.movimenti)
	_lettore.add_animation_library(&"", libreria)
	_lettore.play(&"battuta")
	_voce.stream = b.voce
	_voce.play()


func zitto() -> void:
	if battuta == null:
		return
	battuta = null
	_voce.stop()
	_lettore.stop()
	_lettore.remove_animation_library(&"")
	for i: int in _volto.get_blend_shape_count():
		_volto.set_blend_shape_value(i, 0.0)
	cenno = 0.0
	finito.emit()


func sta_parlando() -> bool:
	return battuta != null


func _process(delta: float) -> void:
	_vita += delta
	if battuta != null:
		_segui_la_voce(delta)
	_respira()
	_guarda_intorno(delta)


func _segui_la_voce(delta: float) -> void:
	var passo: float = delta
	if _voce.playing:
		var ora: float = _voce.get_playback_position()
		if not OS.has_feature("movie"):   # nei filmati il suono si calcola a fotogrammi e l'orologio vero non c'entra
			ora += AudioServer.get_time_since_last_mix() * _voce.pitch_scale - AudioServer.get_output_latency()
		scarto = ora - (_tempo + passo)
		passo += scarto if absf(scarto) > SCARTO_MASSIMO else scarto * 0.15
	passo = maxf(passo, 0.0)
	_tempo += passo
	_lettore.advance(passo)
	while _prossima_frase < battuta.frasi.size() and _tempo >= battuta.frasi[_prossima_frase]:
		frase.emit(battuta.chiave_frase(_prossima_frase))
		_prossima_frase += 1
		if battuta == null:   # chi ascoltava ha detto basta
			return
	if _tempo >= battuta.durata:
		zitto()


## Anche zitto è vivo: batte le palpebre, sposta appena la testa. Quando parla la testa accompagna gli accenti.
func _respira() -> void:
	if _vita >= _batte_a + 0.21:
		_batte_a = _vita + (0.12 if _caso.randf() < 0.15 else _caso.randf_range(1.9, 4.6))
	var t: float = _vita - _batte_a
	# chi guarda in basso abbassa anche la palpebra
	var chiusura: float = maxf(clampf(minf(t / 0.07, (0.21 - t) / 0.11), 0.0, 1.0), clampf(-sguardo.y / SGUARDO_ALTO, 0.0, 1.0) * 0.3)
	_volto.set_blend_shape_value(_palpebre, chiusura)
	_pelle.set_shader_parameter(&"chiusura", chiusura)
	var su: float = deg_to_rad(3.6 * cenno + 0.9 * sin(_vita * 1.7))
	var gira: float = deg_to_rad(3.4 * sin(_vita * 0.95) + 1.1 * sin(_vita * 2.3))
	var piega: float = deg_to_rad(1.4 * sin(_vita * 1.25 + 1.0))
	_ossa.set_bone_pose_rotation(_testa, _riposo * Quaternion.from_euler(Vector3(su, gira, piega)))


## Gli occhi stanno su chi ascolta anche se la testa si muove; ogni tanto vanno altrove, come chi cerca una parola o guarda la carta sul tavolo.
func _guarda_intorno(delta: float) -> void:
	if _vita >= _cambia_a:
		if _altrove == Vector2.ZERO:
			_altrove = Vector2(_caso.randf_range(7.0, 15.0) * (1.0 if _caso.randf() < 0.5 else -1.0), _caso.randf_range(-11.0, 3.0)) * (PI / 180.0)
			_cambia_a = _vita + _caso.randf_range(0.5, 1.2)
		else:
			_altrove = Vector2.ZERO
			_cambia_a = _vita + _caso.randf_range(2.4, 6.0)
	if _vita >= _tremito_a:   # nemmeno fissando qualcuno gli occhi stanno del tutto fermi
		_tremito = Vector2(_caso.randf_range(-0.9, 0.9), _caso.randf_range(-0.5, 0.5)) * (PI / 180.0)
		_tremito_a = _vita + _caso.randf_range(0.35, 1.3)
	var testa: Transform3D = _ossa.global_transform * _ossa.get_bone_global_pose(_testa) * _testa_a_riposo
	var meta: Vector2 = _altrove + _tremito
	var bersaglio: Node3D = guarda if guarda != null else get_viewport().get_camera_3d()
	if bersaglio != null:
		var verso: Vector3 = testa.affine_inverse() * bersaglio.global_position - fra_gli_occhi
		meta += Vector2(atan2(verso.x, verso.z), atan2(verso.y, Vector2(verso.x, verso.z).length()))
	meta = meta.clamp(Vector2(-SGUARDO_LARGO, -SGUARDO_ALTO), Vector2(SGUARDO_LARGO, SGUARDO_ALTO))
	sguardo = sguardo.lerp(meta, 1.0 - exp(-delta * 38.0))   # uno scatto di un ventesimo di secondo
	_mostra_sguardo(testa.basis)


func _mostra_sguardo(testa: Basis) -> void:
	_pelle.set_shader_parameter(&"sguardo", Vector2(sin(sguardo.x), sin(sguardo.y)) * BULBO)
	var girata: Basis = testa.orthonormalized()
	_pelle.set_shader_parameter(&"testa", girata)
	for m: ShaderMaterial in _dentro:
		m.set_shader_parameter(&"testa", girata)


## La pelle prende lo shader con gli occhi, denti e bocca quello con la luce che passa fra le labbra. Le texture restano quelle del modello.
func _vesti() -> void:
	_dentro.clear()
	for i: int in _volto.mesh.get_surface_count():
		var m: StandardMaterial3D = _volto.mesh.surface_get_material(i) as StandardMaterial3D
		var nuovo: ShaderMaterial = ShaderMaterial.new()
		var valori: Dictionary[StringName, Variant] = {&"colore": m.albedo_texture}
		if m.resource_name == "Volto":
			nuovo.shader = PELLE
			valori.merge({&"orm": m.roughness_texture, &"normali": m.normal_texture, &"occhi": mappa_occhi, &"iride": iride,
				&"centri": centri, &"raggio_iride": raggio_iride})
			_pelle = nuovo
		else:
			nuovo.shader = BOCCA
			var denti: bool = m.resource_name == "Denti"
			valori.merge({&"passa": 0.62 if denti else 0.8, &"bagnato": 0.35 if denti else 0.2})
			_dentro.append(nuovo)
		for nome: StringName in valori:
			nuovo.set_shader_parameter(nome, valori[nome])
		_volto.set_surface_override_material(i, nuovo)
