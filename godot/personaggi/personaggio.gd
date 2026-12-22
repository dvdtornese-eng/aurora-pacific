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
const PANNI: NodePath = ^"Scheletro/Skeleton3D/Panni"
const SCHELETRO: NodePath = ^"Scheletro/Skeleton3D"
## oltre questo ritardo dalla voce la bocca salta al punto giusto, sotto lo recupera piano
const SCARTO_MASSIMO: float = 0.08
const PELLE: Shader = preload("res://personaggi/volto.gdshader")
const BOCCA: Shader = preload("res://personaggi/bocca.gdshader")
const BULBO: float = 12.0                               ## raggio dell'occhio, mm
const SGUARDO_LARGO: float = deg_to_rad(26.0)           ## oltre, una persona gira la testa
const SGUARDO_ALTO: float = deg_to_rad(16.0)

@export_file("*.glb") var modello: String = ""
@export_group("Occhi")
@export var mappa_occhi: Texture2D = null
@export var iride: Texture2D = null
## centro dei due occhi nel riquadro di volto.gdshader, in mm
@export var centri: Vector4 = Vector4(20.5, 17.8, 83.2, 17.8)
@export var raggio_iride: float = 5.6
## quanto è scesa la palpebra a occhi aperti: copre il bordo dell'iride, se no lo sguardo è spaventato
@export var palpebra: float = 0.20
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
var _volto: MeshInstance3D = null
var _ossa: Skeleton3D = null
var _testa: int = -1
var _riposo: Quaternion = Quaternion.IDENTITY
var _busto: int = -1
var _busto_riposo: Transform3D = Transform3D.IDENTITY
var _busto_a_riposo: Transform3D = Transform3D.IDENTITY
var _forme: Dictionary[StringName, int] = {}          ## quelle che muove questo script; le altre le muove la battuta
var _tempo: float = 0.0
var _vita: float = 0.0
var _batte_a: float = 1.2
var _umore: StringName = &""                            ## vittoria, sconfitta, o niente
var _posa: Vector3 = Vector3.ZERO                       ## testa: mento in giù, gira, piega (radianti)
var _meta: Vector3 = Vector3.ZERO
var _spinta: Vector3 = Vector3.ZERO
var _nuova_posa: float = 0.0
var _cenno_medio: float = 0.0
var _colpo: float = 0.0
var _ultimo_colpo: float = -10.0
var _fase_fiato: float = 0.0
var _petto: float = 0.0
var _ciglia_su: float = 0.0
var _ciglia_giu: float = 0.05
var _caso_ciglia: float = 0.0
var _sorriso: float = 0.0
var _prossima_frase: int = 0
var _pelle: ShaderMaterial = null
var _panni: ShaderMaterial = null                       ## casco, colletto, giubbotto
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
	_modello = (load(modello) as PackedScene).instantiate() as Node3D
	_modello.name = "Modello"
	add_child(_modello)
	_volto = _modello.get_node(VOLTO) as MeshInstance3D
	_ossa = _modello.get_node(SCHELETRO) as Skeleton3D
	_testa = _ossa.find_bone("Testa")
	_riposo = _ossa.get_bone_rest(_testa).basis.get_rotation_quaternion()
	_testa_a_riposo = _ossa.get_bone_global_rest(_testa).affine_inverse()
	_busto = _ossa.find_bone("Busto")
	_busto_riposo = _ossa.get_bone_rest(_busto)
	_busto_a_riposo = _ossa.get_bone_global_rest(_busto).affine_inverse()
	for nome: StringName in [&"eyeBlink", &"browInnerUp", &"browDown", &"mouthSmile", &"jawOpen"]:
		_forme[nome] = _volto.find_blend_shape_by_name(nome)
	_vesti()


## Dice una battuta. Se ne stava già dicendo una, la interrompe.
func parla(quale: StringName) -> void:
	var b: Battuta = Battuta.carica(quale)
	if b == null:
		finito.emit.call_deferred()
		return
	zitto()
	battuta = b
	var fine: String = String(quale).get_slice("_", String(quale).get_slice_count("_") - 1)
	_umore = StringName(fine) if fine in ["vittoria", "sconfitta"] else &""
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
	_respira(delta)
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
		_nuova_posa = _vita                              # a ogni frase una posa nuova
		_prossima_frase += 1
		if battuta == null:   # chi ascoltava ha detto basta
			return
	if _tempo >= battuta.durata:
		zitto()


## Anche zitto è vivo: respira, sposta il peso, batte le palpebre. Quando parla cambia posa a ogni frase, annuisce sugli accenti, prende fiato
## prima di ricominciare; dopo una vittoria l'accenno di un sorriso, dopo una sconfitta lo sguardo pesante.
func _respira(delta: float) -> void:
	var accento: float = maxf(cenno - _cenno_medio, 0.0)
	_cenno_medio = lerpf(_cenno_medio, cenno, 1.0 - exp(-delta * 2.2))
	if _vita >= _nuova_posa:
		_cambia_posa()
	if battuta != null and accento > 0.16 and _vita > _ultimo_colpo + 0.55:
		_ultimo_colpo = _vita
		_colpo = _caso.randf_range(0.45, 1.0)
	var dal_colpo: float = _vita - _ultimo_colpo
	var annuisce: float = _colpo * sin(PI * clampf(dal_colpo / 0.42, 0.0, 1.0)) * exp(-dal_colpo * 1.5)
	# una molla morbida porta la testa da una posa all'altra: parte piano, arriva piano, non si ferma di colpo
	_spinta += ((_meta - _posa) * 34.0 - _spinta * 10.5) * minf(delta, 0.05)
	_posa += _spinta * minf(delta, 0.05)
	var giu: float = _posa.x + deg_to_rad(2.8 * annuisce + 0.5 * sin(_vita * 1.7) + 0.35 * sin(_vita * 2.9 + 0.7))
	var gira: float = _posa.y + deg_to_rad(0.7 * sin(_vita * 0.83) + 0.35 * sin(_vita * 2.1))
	var piega: float = _posa.z + deg_to_rad(0.5 * sin(_vita * 0.61 + 1.0))

	# il fiato: lento quando ascolta; quando parla lo riprende nella pausa prima di ogni frase
	_fase_fiato += delta * (1.35 if battuta == null else 1.9)
	var fiato: float = 0.5 + 0.5 * sin(_fase_fiato)
	if battuta != null and _prossima_frase < battuta.frasi.size():
		var manca: float = battuta.frasi[_prossima_frase] - _tempo
		fiato = maxf(fiato * 0.6, 1.35 * clampf(1.0 - absf(manca) / 0.45, 0.0, 1.0))
	_petto = lerpf(_petto, fiato, 1.0 - exp(-delta * 6.0))
	var inclina: Vector3 = Vector3(deg_to_rad(-0.75 * _petto + 1.4 * cenno + 0.35 * sin(_vita * 0.5)), _posa.y * 0.22 + deg_to_rad(0.6 * sin(_vita * 0.37)),
		_posa.z * 0.25 + deg_to_rad(0.7 * sin(_vita * 0.43 + 2.0)))
	_ossa.set_bone_pose_rotation(_busto, _busto_riposo.basis.get_rotation_quaternion() * Quaternion.from_euler(inclina))
	_ossa.set_bone_pose_position(_busto, _busto_riposo.origin + Vector3(0.0, 0.0032 * _petto, 0.0))
	# il busto porta con sé la testa: il collo ne toglie quasi tutto, come fa chi tiene gli occhi su qualcuno
	_ossa.set_bone_pose_rotation(_testa, _riposo * Quaternion.from_euler(Vector3(giu, gira, piega) - inclina * 0.7))
	_muovi_il_viso(accento, delta)


func _cambia_posa() -> void:
	var parla_ora: bool = battuta != null
	var ampia: float = 1.0 if parla_ora else 0.6
	_meta = Vector3(deg_to_rad(_caso.randf_range(-2.6, 1.8)), deg_to_rad(_caso.randf_range(-6.5, 6.5)), deg_to_rad(_caso.randf_range(-3.0, 3.0))) * ampia
	if _umore == &"sconfitta":
		_meta.x += deg_to_rad(1.8)
	_nuova_posa = _vita + (_caso.randf_range(1.5, 3.4) if parla_ora else _caso.randf_range(3.0, 6.5))
	if _vita > _batte_a + 1.2 and _caso.randf() < 0.6:   # chi gira la testa spesso batte le palpebre
		_batte_a = _vita


func _muovi_il_viso(accento: float, delta: float) -> void:
	if _vita >= _batte_a + 0.26:
		_batte_a = _vita + (0.12 if _caso.randf() < 0.12 else _caso.randf_range(1.7, 4.8))
	var t: float = _vita - _batte_a
	# la palpebra scende in un attimo e risale piano; chi guarda in basso la abbassa
	var batte: float = clampf(minf(t / 0.075, (0.26 - t) / 0.16), 0.0, 1.0)
	batte = batte * batte * (3.0 - 2.0 * batte)
	var chiusura: float = maxf(batte, palpebra + clampf(-sguardo.y / SGUARDO_ALTO, -0.6, 1.0) * 0.22 + 0.10 * _ciglia_giu)
	_forma(&"eyeBlink", chiusura)
	_pelle.set_shader_parameter(&"chiusura", chiusura)
	var alza: float = clampf(accento * 2.2, 0.0, 0.7) if _caso_ciglia > 0.45 else 0.0
	if accento < 0.03:
		_caso_ciglia = _caso.randf()                    # non ogni accento alza le sopracciglia
	var aggrotta: float = 0.05 + 0.20 * cenno - alza * 0.5
	match _umore:
		&"vittoria": aggrotta -= 0.08
		&"sconfitta": alza = maxf(alza, 0.32)
	_ciglia_su = lerpf(_ciglia_su, alza, 1.0 - exp(-delta * 10.0))
	_ciglia_giu = lerpf(_ciglia_giu, maxf(aggrotta, 0.0), 1.0 - exp(-delta * 5.0))
	_forma(&"browInnerUp", _ciglia_su)
	_forma(&"browDown", _ciglia_giu)
	var sorriso: float = 0.30 if _umore == &"vittoria" else 0.0
	_sorriso = lerpf(_sorriso, sorriso * (0.6 if battuta != null else 1.0), 1.0 - exp(-delta * 1.8))
	_forma(&"mouthSmile", _sorriso)
	var aperta: float = _volto.get_blend_shape_value(_forme[&"jawOpen"])
	for m: ShaderMaterial in _dentro:
		m.set_shader_parameter(&"aperta", smoothstep(0.05, 0.5, aperta))


func _forma(nome: StringName, quanto: float) -> void:
	_volto.set_blend_shape_value(_forme[nome], quanto)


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
	_mostra_sguardo(testa.basis, (_ossa.global_transform * _ossa.get_bone_global_pose(_busto) * _busto_a_riposo).basis.orthonormalized())


func _mostra_sguardo(testa: Basis, busto: Basis) -> void:
	_pelle.set_shader_parameter(&"sguardo", Vector2(sin(sguardo.x), sin(sguardo.y)) * BULBO)
	var girata: Basis = testa.orthonormalized()
	_pelle.set_shader_parameter(&"testa", girata)
	_panni.set_shader_parameter(&"testa", girata)
	_pelle.set_shader_parameter(&"busto", busto)
	_panni.set_shader_parameter(&"busto", busto)
	for m: ShaderMaterial in _dentro:
		m.set_shader_parameter(&"testa", girata)


## Pelle e busto prendono lo shader con la luce del palco e gli occhi, denti e bocca il loro. Le texture restano quelle del modello.
func _vesti() -> void:
	_dentro.clear()
	_pelle = _materiale(_volto.mesh.surface_get_material(0) as StandardMaterial3D, PELLE, {&"occhi": mappa_occhi, &"iride": iride,
		&"centri": centri, &"raggio_iride": raggio_iride})
	_volto.set_surface_override_material(0, _pelle)
	for i: int in range(1, _volto.mesh.get_surface_count()):
		var m: StandardMaterial3D = _volto.mesh.surface_get_material(i) as StandardMaterial3D
		var denti: bool = m.resource_name == "Denti"
		_dentro.append(_materiale(m, BOCCA, {&"passa": 0.62 if denti else 0.8, &"bagnato": 0.35 if denti else 0.0}))
		_volto.set_surface_override_material(i, _dentro.back())
	var busto: MeshInstance3D = _modello.get_node(PANNI) as MeshInstance3D
	_panni = _materiale(busto.mesh.surface_get_material(0) as StandardMaterial3D, PELLE, {&"pelle": 0.0})
	busto.set_surface_override_material(0, _panni)


func _materiale(m: StandardMaterial3D, quale: Shader, altro: Dictionary[StringName, Variant]) -> ShaderMaterial:
	var nuovo: ShaderMaterial = ShaderMaterial.new()
	nuovo.shader = quale
	nuovo.set_shader_parameter(&"colore", m.albedo_texture)
	if quale == PELLE:
		nuovo.set_shader_parameter(&"orm", m.roughness_texture)
		nuovo.set_shader_parameter(&"normali", m.normal_texture)
	for nome: StringName in altro:
		nuovo.set_shader_parameter(nome, altro[nome])
	return nuovo
