class_name SpecchioHangar
extends SubViewport
## L'aereo riflesso nel pavimento lucido: lo ridisegna, piccolo, una seconda camera capovolta sotto il pavimento; lo shader del
## pavimento lo mescola al riflesso del portone. Si aggiorna solo quando la camera vera si muove (lo chiede HangarScena).

const STRATO: int = 1 << 18          ## lo strato di disegno dell'aereo: la camera capovolta vede solo quello
const PARTE: float = 0.42            ## lato rispetto allo schermo: il cemento sfuma comunque

var _camera: Camera3D = Camera3D.new()


func _init() -> void:
	name = "Specchio"
	transparent_bg = true
	msaa_3d = Viewport.MSAA_DISABLED
	positional_shadow_atlas_size = 0
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	_camera.cull_mask = STRATO
	add_child(_camera)


## tutte le maglie dell'aereo entrano nello strato dello specchio
static func segna(aereo: Node) -> void:
	for n: Node in aereo.find_children("*", "VisualInstance3D", true, false):
		(n as VisualInstance3D).layers |= STRATO


## una foto nuova da sotto il pavimento, con la camera che ha adesso lo schermo
func segui(vera: Camera3D) -> void:
	var grande: Vector2 = vera.get_viewport().get_visible_rect().size
	var finestra: Vector2i = vera.get_viewport().get(&"size")
	var misura: Vector2i = Vector2i(Vector2(finestra) * PARTE * vera.get_viewport().scaling_3d_scale).clamp(Vector2i(64, 64), Vector2i(960, 960))
	if grande.x <= 0.0:
		return
	if size != misura:
		size = misura
	var t: Transform3D = vera.global_transform
	var b: Basis = t.basis
	# capovolta: destra e profondità si specchiano nel pavimento; l'alto va girato, se no l'immagine verrebbe a rovescio come in uno specchio
	var destra: Vector3 = Vector3(b.x.x, -b.x.y, b.x.z)
	var dietro: Vector3 = Vector3(b.z.x, -b.z.y, b.z.z)
	_camera.transform = Transform3D(Basis(destra, dietro.cross(destra), dietro), Vector3(t.origin.x, -t.origin.y, t.origin.z))
	_camera.fov = vera.fov
	_camera.near = vera.near
	_camera.far = 60.0
	render_target_update_mode = SubViewport.UPDATE_ONCE
