extends RefCounted
## Le nuvole ricordano i fotogrammi di prima: se la memoria resta dove un aereo si è appena spostato, gli coprono le ali o lasciano una macchia.
## Si fotografa lo stesso istante due volte: appena arrivati volando, e dopo un po' a scena ferma, quando la memoria è pulita. Attorno agli
## aerei le due foto devono essere quasi uguali. Lo chiama la tappa «folla» del piano, solo in formato mac; le due foto servono anche all'occhio.

const AMMESSO_GIOCO: float = 12.0     ## qui cambiano anche i bordi, che l'antialias sfuma: a posto al massimo 6,6
const VOLA: int = 12                  ## fotogrammi disegnati in movimento prima della foto
const FERMA: int = 24                 ## a scena ferma prima del confronto
const VICINO: float = 900.0           ## metri: più in là un aereo è pochi pixel
const DIVERSO: float = 0.10           ## differenza di luce (0-1) che si vede
const AMMESSO: float = 3.5            ## centesimi del riquadro. Nuvole a posto: al massimo 2,4; con il difetto da 4 a 12

var foto: String = ""                 ## lo riempie il collaudo: cartella e inizio del nome delle foto


func pesa(_misura: Callable, _assesta: int) -> Array[Dictionary]:
	var giro: SceneTree = Engine.get_main_loop() as SceneTree
	var volo: ScenaVolo = (giro.current_scene as Principale).attuale as ScenaVolo
	if volo == null:
		push_error("fantasmi: non si sta volando, la partita è finita prima della foto")
		return []
	# l'antialias nel tempo sfuma da sé i bordi di chi si muove: qui si giudicano solo le nuvole
	var vista: Viewport = giro.root
	var com_era: Array = [vista.use_taa, vista.scaling_3d_mode]
	vista.use_taa = false
	vista.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	var schermo: CanvasLayer = volo.pezzi.get(&"interfaccia") as CanvasLayer
	if schermo != null:
		schermo.visible = false
	for i: int in VOLA:
		await giro.process_frame
	await RenderingServer.frame_post_draw
	var in_volo: Image = _foto(giro)
	giro.paused = true
	for i: int in FERMA:
		await giro.process_frame
	await RenderingServer.frame_post_draw
	var fermo: Image = _foto(giro)
	# e con l'antialias del gioco: il suo tremolio non deve confondere le distanze delle nuvole
	vista.scaling_3d_mode = com_era[1]
	vista.use_taa = com_era[0]
	for i: int in FERMA:
		await giro.process_frame
	await RenderingServer.frame_post_draw
	var gioco: Image = _foto(giro)
	var esito: Array[Dictionary] = _confronta(volo, in_volo, fermo, "appena la scena si ferma", AMMESSO)
	esito.append_array(_confronta(volo, gioco, fermo, "con l'antialias del gioco", AMMESSO_GIOCO))
	gioco.save_png(foto + "-gioco.png")
	in_volo.save_png(foto + "-in-volo.png")
	fermo.save_png(foto + "-fermo.png")
	giro.paused = false
	if schermo != null:
		schermo.visible = true
	return esito


func _foto(giro: SceneTree) -> Image:
	var i: Image = giro.root.get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	return i


## per ogni aereo vicino: quanta parte del suo riquadro (in centesimi) è cambiata
func _confronta(volo: ScenaVolo, a: Image, b: Image, quando: String, ammesso: float) -> Array[Dictionary]:
	var camera: Camera3D = volo.get_viewport().get_camera_3d()
	var esito: Array[Dictionary] = []
	for v: VistaMezzo in volo.viste.values():
		var dove: Vector3 = v.global_position
		var lontano: float = camera.global_position.distance_to(dove)
		if v is not VistaAereo or lontano > VICINO or camera.is_position_behind(dove):
			continue
		var centro: Vector2 = camera.unproject_position(dove) * (Vector2(a.get_size()) / camera.get_viewport().get_visible_rect().size)
		var mezzo: float = 8.0 / (lontano * tan(deg_to_rad(camera.fov * 0.5))) * a.get_height() * 0.5
		var r: Rect2i = Rect2i(Rect2(centro - Vector2.ONE * mezzo, Vector2.ONE * mezzo * 2.0)).intersection(Rect2i(Vector2i.ZERO, a.get_size()))
		if r.size.x < 12 or r.size.y < 12:
			continue
		var cambiati: int = 0
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				if absf(a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance()) > DIVERSO:
					cambiati += 1
		var quota: float = snappedf(100.0 * cambiati / r.get_area(), 0.1)
		if quota > ammesso:
			push_error("fantasmi: le nuvole sporcano l'aereo a %d m, %.1f%% del riquadro %s cambia %s" % [roundi(lontano), quota, r, quando])
		esito.append({"parte": "aereo a %d m, riquadro %s, centesimi che cambiano %s" % [roundi(lontano), r, quando], "gpu_ms": quota, "ms": 0.0, "chiamate": 0, "risparmio_ms": 0.0})
	if esito.is_empty():
		push_error("fantasmi: nessun aereo vicino da controllare")
	return esito
