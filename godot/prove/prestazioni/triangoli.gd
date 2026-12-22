extends RefCounted
## Chi fa i triangoli di un volo? A scena ferma si nasconde un ramo per volta e si riconta: righe «COLLAUDO TRIANGOLI» nel diario. Si
## vola finché sono troppi, ci si ferma e si scende dentro i rami che pesano. Vale per ciò che la camera vede e per le ombre insieme. (triangoli.json)
##   collauda.mjs foto --progetto gioco --formati iphone-lato --profilo web "--grafica=--rendering-method gl_compatibility" --piano prove/prestazioni/triangoli.json

const MINIMO: int = 8000             ## sotto questo peso un ramo non si apre e non si scrive
const FONDO: int = 4                 ## quanto si scende
const SECONDI: int = 40              ## quanto si vola cercando il momento peggiore
const TROPPI: int = 700000           ## se si arriva qui ci si ferma subito e si conta
const PASSO: int = 30                ## fotogrammi fra un conto e l'altro (mezzo secondo di gioco)

var _giro: SceneTree


func pesa(_misura: Callable, _assesta: int) -> Array[Dictionary]:
	_giro = Engine.get_main_loop() as SceneTree
	# pochi punti e nessuna luce: i triangoli restano gli stessi (la distanza dei modelli semplici dipende dalla finestra, non da qui)
	_giro.root.scaling_3d_scale = 0.1
	_giro.root.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	var tutto: int = 0
	for i: int in SECONDI * 60 / PASSO:
		RenderingServer.render_loop_enabled = false    # fra un conto e l'altro si gioca senza disegnare
		for k: int in PASSO:
			await _giro.process_frame
		tutto = await _conta()
		_scrivi("COLLAUDO TRIANGOLI a %4.1f s  %7d" % [(i + 1) * PASSO / 60.0, tutto])
		if tutto > TROPPI:
			break
	_giro.paused = true
	tutto = await _conta()
	var vista: RID = _giro.root.get_viewport_rid()
	_scrivi("COLLAUDO TRIANGOLI %7d  tutto, di cui ombre %d" % [tutto, RenderingServer.viewport_get_render_info(vista,
			RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)])
	await _scendi((_giro.current_scene as Principale).attuale, "", tutto, 0)
	_giro.paused = false
	return []


func _scendi(n: Node, via: String, tutto: int, quanto: int) -> void:
	for f: Node in n.get_children(true):
		var qui: String = via + "/" + String(f.name)
		if not f is Node3D:
			if not f is CanvasItem and quanto < FONDO:
				await _scendi(f, qui, tutto, quanto + 1)
			continue
		if not (f as Node3D).visible:
			continue
		(f as Node3D).visible = false
		var peso: int = tutto - await _conta()
		(f as Node3D).visible = true
		if peso < MINIMO:
			continue
		_scrivi("COLLAUDO TRIANGOLI %7d  %s (%s)" % [peso, qui, f.get_class()])
		if quanto < FONDO:
			await _scendi(f, qui, tutto, quanto + 1)


func _conta() -> int:
	RenderingServer.render_loop_enabled = true
	for i: int in 3:
		await _giro.process_frame
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)


## anche in un file, perché il diario si legge solo alla fine
func _scrivi(riga: String) -> void:
	print(riga)
	var via: String = "user://triangoli.txt"
	var f: FileAccess = FileAccess.open(via, FileAccess.READ_WRITE if FileAccess.file_exists(via) else FileAccess.WRITE)
	f.seek_end()
	f.store_line(riga)
	f.close()
