class_name PalcoBriefing
extends Node3D
## Il set di un briefing: luci, fondale e inquadratura attorno a un personaggio. L'interfaccia gli sta sopra e ci mette testi e tasti:
##   var palco: PalcoBriefing = preload("res://personaggi/palco/palco.tscn").instantiate()
##   palco.frase.connect(mostra_sottotitolo) ; palco.finito.connect(avanti) ; palco.presenta(&"op3-m1_briefing")
## In piedi il volto è al centro e il testo va nel quarto basso; di lato il volto sta a destra e il testo a sinistra in basso.

signal frase(chiave: StringName)
signal finito

## altezza degli occhi dei modelli sotto la cima del casco: chi l'ha più bassa si alza, così l'inquadratura è una sola
const ALZATA: Dictionary[StringName, float] = {&"pilota-usa": 0.0, &"pilota-giap": 0.022}

var personaggio: Personaggio = null
var _bordi_di_prima: Viewport.MSAA = Viewport.MSAA_DISABLED

@onready var _voce: VoceFuoriCampo = VoceFuoriCampo.new()
@onready var _camera: Camera3D = $Camera
@onready var _velo: CanvasLayer = $Velo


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


func imposta_profilo(p: ProfiloGrafico) -> void:
	if personaggio != null:
		personaggio.imposta_profilo(p)


## Entra chi deve dire la battuta e comincia a parlare.
func presenta(battuta: StringName, lingua: String = "") -> void:
	var b: Battuta = Battuta.carica(battuta, lingua)
	if b == null:
		finito.emit.call_deferred()
		return
	salta()
	if b.movimenti == null:   # chi parla non ha un volto: resta il fondale con la voce fuori campo
		_senza_volto()
		_voce.parla(battuta, lingua)
		return
	metti(b.chi)
	personaggio.parla(battuta, lingua)


## Mette in scena un personaggio, zitto.
func metti(chi: StringName) -> void:
	if personaggio != null:
		if personaggio.name == String(chi):
			return
		_senza_volto()
	personaggio = (load("res://personaggi/%s/%s.tscn" % [chi, chi]) as PackedScene).instantiate() as Personaggio
	personaggio.name = String(chi)
	personaggio.position.y = ALZATA.get(chi, 0.0)
	add_child(personaggio)
	personaggio.frase.connect(frase.emit)
	personaggio.finito.connect(finito.emit)


func salta() -> void:
	if personaggio != null:
		personaggio.zitto()
	_voce.zitto()


func _senza_volto() -> void:
	if personaggio != null:
		personaggio.queue_free()
		personaggio = null


func inquadra() -> void:
	var misura: Vector2 = get_viewport().get_visible_rect().size
	var largo: float = misura.x / maxf(misura.y, 1.0)
	var in_piedi: bool = largo < 1.0
	_velo.visible = in_piedi   # sfuma il taglio del busto e fa da fondo al testo
	_camera.keep_aspect = Camera3D.KEEP_WIDTH if in_piedi else Camera3D.KEEP_HEIGHT
	_camera.fov = 25.0 if in_piedi else 24.0
	_camera.v_offset = -0.03 if in_piedi else 0.0
	# il volto sta a destra; più lo schermo è stretto, meno
	_camera.h_offset = 0.195 if in_piedi else lerpf(0.07, 0.0, clampf(inverse_lerp(1.33, 1.78, largo), 0.0, 1.0))
