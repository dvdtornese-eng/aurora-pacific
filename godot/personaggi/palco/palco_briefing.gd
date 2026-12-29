class_name PalcoBriefing
extends Node3D
## Il set di un briefing: fondale e inquadratura attorno a un personaggio (la luce è già nei colori: palco/luce.gdshaderinc). L'interfaccia gli sta sopra e ci mette testi e tasti:
##   var palco: PalcoBriefing = preload("res://personaggi/palco/palco.tscn").instantiate()
##   palco.frase.connect(mostra_sottotitolo) ; palco.finito.connect(avanti) ; palco.presenta(&"op3-m1_briefing")
## In piedi il volto è al centro e il testo va nel quarto basso; di lato il volto sta a destra e il testo a sinistra in basso.

signal frase(chiave: StringName)
signal finito

## altezza degli occhi dei modelli sotto la cima del casco: chi l'ha più bassa si alza, così l'inquadratura è una sola
const ALZATA: Dictionary[StringName, float] = {&"pilota-usa": 0.0, &"pilota-giap": 0.022}

## dietro a chi parla c'è il posto da cui si parte: il ponte della sua portaerei o il suo campo di volo. Lo dice la battuta
const SFONDO: String = "res://personaggi/palco/%s-%s.webp"
const AVVICINA: float = 0.045     ## m: di quanto la camera si fa avanti durante la battuta
const IN_QUANTO: float = 26.0     ## s

var personaggio: Personaggio = null
var _atteso: StringName = &""             ## chi deve stare in scena: se il suo volto arriva dopo, non entra al posto di un altro
var _dietro: StringName = &"ponte"
var _tempo: float = 0.0
var _avanti: float = 0.0
var _bordi_di_prima: Viewport.MSAA = Viewport.MSAA_DISABLED

@onready var _voce: VoceFuoriCampo = VoceFuoriCampo.new()
@onready var _camera: Camera3D = $Camera
@onready var _velo: CanvasLayer = $Velo
@onready var _fondale: MeshInstance3D = $Fondale
@onready var _posto: Transform3D = _camera.transform


func _ready() -> void:
	add_child(_voce)
	_voce.frase.connect(frase.emit)
	_voce.finito.connect(finito.emit)
	get_viewport().size_changed.connect(inquadra)
	inquadra()


## Un volto fermo in primo piano vuole bordi lisci, e una scena così vuota se lo può permettere anche sul telefono.
func _enter_tree() -> void:
	_bordi_di_prima = get_viewport().msaa_3d
	get_viewport().msaa_3d = Viewport.MSAA_4X


func _exit_tree() -> void:
	get_viewport().msaa_3d = _bordi_di_prima


## Il volto è uno solo per tutti i dispositivi: qui non cambia niente, ma chi monta la scena lo dice a tutti i pezzi.
func imposta_profilo(_p: ProfiloGrafico) -> void:
	pass


## La camera è tenuta a mano: respira appena e si avvicina piano a chi parla. Lo sfondo, più lontano, si sposta meno del volto.
func _process(delta: float) -> void:
	_tempo += delta
	if personaggio != null and personaggio.sta_parlando():
		_avanti = minf(_avanti + delta / IN_QUANTO, 1.0)
	var mano: Vector3 = Vector3(sin(_tempo * 0.63) + 0.5 * sin(_tempo * 1.37 + 1.0), sin(_tempo * 0.81 + 2.0) + 0.4 * sin(_tempo * 1.73), 0.0) * 0.0016
	mano.z = -AVVICINA * smoothstep(0.0, 1.0, _avanti)
	var gira: Vector3 = Vector3(sin(_tempo * 0.71 + 0.5), sin(_tempo * 0.53), 0.6 * sin(_tempo * 0.47 + 1.0)) * deg_to_rad(0.09)
	_camera.transform = _posto * Transform3D(Basis.from_euler(gira), mano)


## Entra chi deve dire la battuta e comincia a parlare.
func presenta(battuta: StringName) -> void:
	var b: Battuta = Battuta.carica(battuta)
	if b == null:
		finito.emit.call_deferred()
		return
	salta()
	_avanti = 0.0
	_dietro = b.sfondo
	_metti_sfondo(&"giap" if b.lingua == "ja" else &"usa")
	if b.movimenti == null:   # chi parla non ha un volto: resta il fondale con la voce fuori campo
		_senza_volto()
		_voce.parla(battuta)
		return
	metti(b.chi)
	if personaggio == null:                # il volto non è ancora arrivato: intanto parla la voce
		_voce.parla(battuta)
		return
	personaggio.parla(battuta)


## Mette in scena un personaggio, zitto.
func metti(chi: StringName) -> void:
	if personaggio != null:
		if personaggio.name == String(chi):
			return
		_senza_volto()
	var via: String = "res://personaggi/%s/%s.tscn" % [chi, chi]
	_atteso = chi
	if Pacchetti.deve_arrivare(via):
		_quando_arriva(chi, via)
		return
	personaggio = (load(via) as PackedScene).instantiate() as Personaggio
	personaggio.name = String(chi)
	_metti_sfondo(&"giap" if String(chi).ends_with("giap") else &"usa")
	personaggio.position.y = ALZATA.get(chi, 0.0)
	add_child(personaggio)
	personaggio.frase.connect(frase.emit)
	personaggio.finito.connect(finito.emit)


## Nel browser, sul telefono, il volto di una battaglia libera scende a volo cominciato: se il rapporto arriva prima, entra appena c'è
func _quando_arriva(chi: StringName, via: String) -> void:
	if await Pacchetti.prendi([Taglio.di(via)] as Array[StringName]) and is_inside_tree() and _atteso == chi and personaggio == null:
		metti(chi)


## In scena senza niente da dire (missione interrotta, o ancora senza voce): il pilota di quella missione, nel posto da cui si parte.
func accogli(missione: Dictionary) -> void:
	var sua: StringName = StringName("%s_briefing" % missione.get("id", ""))
	_dietro = Battuta.carica(sua).sfondo if Battuta.lingua_di(sua) != "" else &"ponte"
	var chi: StringName = Scorta.volto(missione)
	metti(chi)
	_metti_sfondo(&"giap" if String(chi).ends_with("giap") else &"usa")


func _metti_sfondo(di_chi: StringName) -> void:
	((_fondale.mesh as QuadMesh).material as ShaderMaterial).set_shader_parameter(&"foto", load(SFONDO % [_dietro, di_chi]) as Texture2D)


func immagine_alle_spalle() -> String:
	return (((_fondale.mesh as QuadMesh).material as ShaderMaterial).get_shader_parameter(&"foto") as Texture2D).resource_path


func salta() -> void:
	if personaggio != null:
		personaggio.zitto()
	_voce.zitto()


func _senza_volto() -> void:
	_atteso = &""
	if personaggio != null:
		personaggio.queue_free()
		personaggio = null


func inquadra() -> void:
	var misura: Vector2 = get_viewport().get_visible_rect().size
	var largo: float = misura.x / maxf(misura.y, 1.0)
	var in_piedi: bool = largo < 1.0
	_velo.visible = in_piedi   # sfuma il taglio del busto e fa da fondo al testo
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if in_piedi else Camera3D.KEEP_HEIGHT
	# in piedi il volto è largo quanto lo schermo: in una finestra quasi quadrata il casco finirebbe sotto il titolo, quindi la camera si allarga
	_camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(12.5)) * maxf(1.0, largo / 0.70))) if in_piedi else 24.0
	_camera.v_offset = -0.03 if in_piedi else 0.0
	# il volto sta a destra; più lo schermo è stretto, meno
	_camera.h_offset = 0.195 if in_piedi else lerpf(0.07, 0.0, clampf(inverse_lerp(1.33, 1.78, largo), 0.0, 1.0))
