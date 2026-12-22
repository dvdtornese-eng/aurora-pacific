extends RefCounted
## In volo la risoluzione del 3D cambia da sola (Risoluzione): ogni cambio rifà i buffer dell'immagine, e chi vi si appoggia (le nuvole)
## deve ricollegarsi senza saltare un fotogramma. Se il motore scrive un errore, il collaudo è rosso.

const GRADINI: Array[float] = [0.5, 1.0]
const FOTOGRAMMI: int = 2


func percorri() -> void:
	if RenderingServer.get_rendering_device() == null:      # con OpenGL (simulatori) non c'è niente da ricollegare, e un fotogramma dura 30 s
		return
	var giro: SceneTree = Engine.get_main_loop() as SceneTree
	var vista: Viewport = giro.root
	var profilo: ProfiloGrafico = Impostazioni.profilo_grafico()
	RenderingServer.viewport_set_active(vista.get_viewport_rid(), true)      # durante le azioni il collaudo non disegna
	for scala: float in GRADINI + ([vista.scaling_3d_scale] as Array[float]):
		Risoluzione.metti(vista, profilo, scala)
		for i: int in FOTOGRAMMI:
			await giro.process_frame
	RenderingServer.viewport_set_active(vista.get_viewport_rid(), false)
