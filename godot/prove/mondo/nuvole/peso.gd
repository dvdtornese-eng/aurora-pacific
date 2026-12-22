extends Node3D
## Quanto lavora la marcia delle nuvole (Forward+): in punti fissi del cielo conta quante volte ogni punto dell'immagine
## guarda la densità. Il conto non dipende dal computer, quindi due versioni si confrontano anche senza scheda grafica.
##   SCENA=res://prove/mondo/nuvole/peso.tscn strumenti/mondo/scatta.sh --res 640x360 --profilo=high [--foto=CARTELLA]
## Per ogni posto stampa media e 95° percentile degli assaggi per punto calcolato, i milioni di assaggi del fotogramma su uno
## schermo 2880 x 1800 e il tempo di un fotogramma qui. Finisce con «PESO: PASS» se nessun posto supera il tetto.

const TETTO := 24.0              # milioni di assaggi per fotogramma a 2880 x 1800
const SCHERMO := Vector2i(2880, 1800)
const FOTOGRAMMI := 10
const Meteo := preload("res://nuvole/meteo.gd")
const Marcia := preload("res://nuvole/volume/effetto.gd")

var _opzioni: Dictionary[String, String] = {}
var _nuvole: Nuvole

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var profilo := load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	Mondo.scorre = false
	ScenaVolo.applica_profilo(get_viewport(), profilo)
	get_viewport().use_taa = false
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = 1.0
	for nome: String in ["cielo", "oceano", "nuvole"]:
		var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
		add_child(n)
		if n.has_method(&"imposta_profilo"):
			n.call(&"imposta_profilo", profilo)
		if n.has_method(&"imposta_camera"):
			n.call(&"imposta_camera", _camera)
		if n is Nuvole:
			_nuvole = n as Nuvole
	Mondo.tempo = 30.0
	Mondo.imposta(7.0, 0.2)
	await get_tree().process_frame
	var peggio: float = 0.0
	for posto: Array in _posti():
		peggio = maxf(peggio, await _pesa(posto[0], posto[1], posto[2], profilo))
	print("PESO: %s · al massimo %.1f milioni di assaggi, tetto %.0f" % ["PASS" if peggio <= TETTO else "FAIL", peggio, TETTO])
	get_tree().quit(0 if peggio <= TETTO else 1)


## [nome, occhio, dove guarda]: attorno alla nuvola più grande, e i posti della missione
func _posti() -> Array[Array]:
	var grande: Dictionary = {}
	for n: Dictionary in _nuvole.meteo.nuvole:
		if float(n["densa"]) > 0.99 and (grande.is_empty() or float(n["raggio"]) * float(n["alta"]) > float(grande["raggio"]) * float(grande["alta"])):
			grande = n
	var s: Vector2 = _nuvole.spostamento()
	var c: Vector2 = grande["centro"] + s
	var r: float = grande["raggio"]
	var alta: float = grande["alta"]
	var cuore := Vector3(c.x, Meteo.BASE + alta * 0.45, c.y)
	return [
		["a ridosso", cuore + Vector3(r * 1.02, alta * 0.1, 0.0), cuore],
		["la nuvola riempie lo schermo", cuore + Vector3(0.0, 100.0, r * 1.5), cuore],
		["dentro", cuore + Vector3(r * 0.3, 0.0, 0.0), cuore],
		["di striscio", cuore + Vector3(r * 0.95, 0.0, r), cuore + Vector3(r * 0.95, 0.0, -r * 4.0)],
		["in picchiata da 3.500 m", Vector3(c.x + 900.0, 3500.0, c.y + 900.0), Vector3(c.x, 1200.0, c.y)],
		["fra le nuvole a 1.200 m", Vector3(2500.0, 1200.0, 6000.0), Vector3(-9000.0, 1100.0, -4000.0)],
		["dal mare", Vector3(0.0, 60.0, 0.0), Vector3(-9000.0, 1500.0, -4000.0)],
	]


func _pesa(nome: String, occhio: Vector3, dove: Vector3, profilo: ProfiloGrafico) -> float:
	_camera.position = occhio
	_camera.look_at(dove)
	for i: int in 3:
		await get_tree().process_frame
	var da: int = Time.get_ticks_usec()
	for i: int in FOTOGRAMMI:
		await get_tree().process_frame
	var ms: float = (Time.get_ticks_usec() - da) / 1000.0 / FOTOGRAMMI
	if _opzioni.has("foto"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_opzioni["foto"], nome.replace(" ", "-")])
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	var effetto := _camera.compositor.compositor_effects[0] as Marcia
	var conto: Array[PackedByteArray] = []
	RenderingServer.call_on_render_thread(func() -> void: conto.append(rd.texture_get_data(effetto.per_la_prova(), 0)))
	RenderingServer.force_sync()
	var assaggi := PackedFloat32Array()
	for i: int in range(6, conto[0].size(), 8):
		assaggi.append(conto[0].decode_half(i))
	assaggi.sort()
	var somma: float = 0.0
	for a: float in assaggi:
		somma += a
	var media: float = somma / assaggi.size()
	var grande: Vector2i = Marcia.misura_nuvole(SCHERMO, profilo.nuvole_scala, effetto.punti_massimi)
	var milioni: float = media * grande.x * grande.y * 0.5 / 1e6
	print("PESO %-30s assaggi per punto: media %6.1f  95° %6.1f  massimo %6.1f · %5.1f milioni a fotogramma · qui %5.0f ms" % [
		nome, media, assaggi[int(assaggi.size() * 0.95)], assaggi[-1], milioni, ms])
	return milioni
