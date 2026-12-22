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
const PROFILI_LEGGERI: Array[StringName] = [&"low", &"mobile"]

@export_file("*.glb") var modello_pieno: String = ""
@export_file("*.glb") var modello_leggero: String = ""

## quanto la testa accompagna la voce adesso, da 0 a 1: lo muovono le battute
var cenno: float = 0.0
var battuta: Battuta = null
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
	var via: String = modello_leggero if p.nome in PROFILI_LEGGERI and modello_leggero != "" else modello_pieno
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
	_palpebre = _volto.find_blend_shape_by_name(&"eyeBlink")
	_denti_leggibili()


## Dice una battuta. Se ne stava già dicendo una, la interrompe. Lingua vuota = quella del gioco.
func parla(quale: StringName, lingua: String = "") -> void:
	var b: Battuta = Battuta.carica(quale, lingua)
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
	_volto.set_blend_shape_value(_palpebre, clampf(minf(t / 0.07, (0.21 - t) / 0.11), 0.0, 1.0))
	var su: float = deg_to_rad(3.6 * cenno + 0.9 * sin(_vita * 1.7))
	var gira: float = deg_to_rad(3.4 * sin(_vita * 0.95) + 1.1 * sin(_vita * 2.3))
	var piega: float = deg_to_rad(1.4 * sin(_vita * 1.25 + 1.0))
	_ossa.set_bone_pose_rotation(_testa, _riposo * Quaternion.from_euler(Vector3(su, gira, piega)))


## I denti stanno all'ombra del labbro: senza ombre portate si leggono anche su uno schermo piccolo.
func _denti_leggibili() -> void:
	for i: int in _volto.mesh.get_surface_count():
		var m: StandardMaterial3D = _volto.mesh.surface_get_material(i) as StandardMaterial3D
		if m != null and m.resource_name == "Denti":
			m.disable_receive_shadows = true
