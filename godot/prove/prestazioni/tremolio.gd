extends RefCounted
## Una foto ferma non dice se l'immagine trema. Si vola per qualche fotogramma con ogni ingrandimento del 3D e si misura quanto ogni punto
## va avanti e indietro (|prima - 2 × ora + dopo|): una cosa che si sposta con regolarità conta poco, una che lampeggia conta molto.
## Zone: il mare lontano sotto l'orizzonte e tutta l'immagine. Restano quattro foto di fila per modo, per l'occhio. (tremolio.json)

const Ingrandimento := preload("res://prove/prestazioni/ingrandimento.gd")
const SCALE: Array[float] = [0.75, 0.67]
const ASSESTA: int = 20
const SEGUITO: int = 8                ## fotogrammi di fila misurati
const PASSO: int = 3                  ## un punto ogni tanti
const DA_VEDERE: int = 4

var foto: String = ""


func pesa(_misura: Callable, _assesta: int) -> Array[Dictionary]:
	var giro: SceneTree = Engine.get_main_loop() as SceneTree
	var vista: Viewport = giro.root
	var volo: ScenaVolo = (giro.current_scene as Principale).attuale as ScenaVolo
	if volo == null:
		push_error("tremolio: non si sta volando, la partita è finita prima della misura")
		return []
	var schermo: CanvasLayer = volo.pezzi.get(&"interfaccia") as CanvasLayer
	schermo.visible = false
	var com_era: Array = [vista.scaling_3d_mode, vista.use_taa, vista.scaling_3d_scale]
	var aiuto: RefCounted = Ingrandimento.new()
	aiuto.set(&"_vista", vista)
	var esito: Array[Dictionary] = []
	var modi: Array[Array] = aiuto.call(&"_modi")
	modi.append(["Senza antialias", Viewport.SCALING_3D_MODE_BILINEAR, false])
	for modo: Array in modi:
		for scala: float in SCALE:
			aiuto.call(&"_metti", modo[1], modo[2], scala)
			for i: int in ASSESTA:
				await giro.process_frame
			var seguito: Array[Image] = []
			for i: int in SEGUITO:
				await RenderingServer.frame_post_draw
				var f: Image = vista.get_texture().get_image()
				if i < DA_VEDERE:
					f.save_png("%s-%s-%d-%d.png" % [foto, String(modo[0]).to_lower().replace(" ", "-"), roundi(scala * 100), i])
				f.convert(Image.FORMAT_L8)
				seguito.append(f)
			var camera: Camera3D = vista.get_camera_3d()
			var orizzonte: float = camera.unproject_position(camera.global_position + (-camera.global_basis.z * Vector3(1, 0, 1)).normalized() * 50000.0).y / vista.get_visible_rect().size.y
			var alto: int = seguito[0].get_height()
			var mare: Vector2i = Vector2i(clampi(int((orizzonte + 0.01) * alto), 0, alto), clampi(int((orizzonte + 0.12) * alto), 0, alto))
			esito.append({"parte": "%s a %.2f, mare lontano" % [modo[0], scala], "gpu_ms": _trema(seguito, mare), "ms": 0.0, "chiamate": 0, "risparmio_ms": 0.0})
			esito.append({"parte": "%s a %.2f, tutto" % [modo[0], scala], "gpu_ms": _trema(seguito, Vector2i(0, alto)), "ms": 0.0, "chiamate": 0, "risparmio_ms": 0.0})
	aiuto.call(&"_metti", com_era[0], com_era[1], com_era[2])
	schermo.visible = true
	return esito


## media, in millesimi di luce, di quanto ogni punto torna indietro
func _trema(seguito: Array[Image], righe: Vector2i) -> float:
	var largo: int = seguito[0].get_width()
	var somma: int = 0
	var quanti: int = 0
	for i: int in range(1, seguito.size() - 1):
		var a: PackedByteArray = seguito[i - 1].get_data()
		var b: PackedByteArray = seguito[i].get_data()
		var c: PackedByteArray = seguito[i + 1].get_data()
		for y: int in range(righe.x, righe.y, PASSO):
			for x: int in range(y * largo, (y + 1) * largo, PASSO):
				somma += absi(a[x] - 2 * b[x] + c[x])
				quanti += 1
	return snappedf(1000.0 * somma / (255.0 * maxi(quanti, 1)), 0.01)
