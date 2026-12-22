extends RefCounted
## Quale ingrandimento del 3D conviene? Stesso istante, scena ferma: per ogni modo e ogni scala il tempo della scheda e una foto; poi quanto
## dura il fotogramma in cui la scala cambia, con e senza le nuvole volumetriche (che a ogni cambio rifanno le loro texture).
## Lo chiama il collaudo al posto di pesi.gd (ingrandimento.json).

const SCALE: Array[float] = [0.85, 0.75, 0.67]
const RIPETI: int = 4                 ## cambi di scala misurati per modo, metà in giù e metà in su
const FOTOGRAMMI_CAMBIO: int = 8      ## il blocco sta nei primi: buffer nuovi, poi la storia che riparte

var foto: String = ""                 ## lo riempie il collaudo: cartella e inizio del nome delle foto

var _assesta: int = 30
var _giro: SceneTree
var _vista: Viewport


func pesa(misura: Callable, assesta: int) -> Array[Dictionary]:
	_assesta = assesta
	_giro = Engine.get_main_loop() as SceneTree
	_vista = _giro.root
	var volo: ScenaVolo = (_giro.current_scene as Principale).attuale as ScenaVolo
	if volo == null:
		push_error("ingrandimento: non si sta volando, la partita è finita prima della misura")
		return []
	var nubi: Object = volo.pezzi[&"nuvole"].get(&"_effetto")
	var com_era: Array = [_vista.scaling_3d_mode, _vista.use_taa, _vista.scaling_3d_scale]
	_giro.paused = true
	var esito: Array[Dictionary] = []
	for modo: Array in _modi():
		for scala: float in SCALE:
			_metti(modo[1], modo[2], scala)
			await _aspetta(_assesta)
			var m: Dictionary = await misura.call()
			esito.append({"parte": "%s a %.2f" % [modo[0], scala], "gpu_ms": m["gpu_ms"], "ms": m["ms"], "chiamate": m["chiamate"], "risparmio_ms": snappedf(esito[0]["gpu_ms"] - m["gpu_ms"], 0.01) if not esito.is_empty() else 0.0})
			await RenderingServer.frame_post_draw
			_vista.get_texture().get_image().save_png("%s-%s-%d.png" % [foto, String(modo[0]).to_lower().replace(" ", "-"), roundi(scala * 100)])
		for accese: bool in [true, false] if nubi != null else [true]:
			if nubi != null:
				nubi.set(&"enabled", accese)
				(volo.pezzi[&"nuvole"] as Node3D).visible = accese
			var durata: float = await _cambio(modo)
			esito.append({"parte": "%s, cambio di scala %s" % [modo[0], "con le nuvole" if accese else "senza nuvole"], "gpu_ms": durata, "ms": durata, "chiamate": 0, "risparmio_ms": 0.0})
		if nubi != null:
			nubi.set(&"enabled", true)
			(volo.pezzi[&"nuvole"] as Node3D).visible = true
	_metti(com_era[0], com_era[1], com_era[2])
	_giro.paused = false
	return esito


## il fotogramma più lungo dopo un cambio fra 0,75 e 0,67: la mediana di alcuni cambi
func _cambio(modo: Array) -> float:
	var peggiori: PackedFloat64Array = []
	_metti(modo[1], modo[2], SCALE[1])
	await _aspetta(_assesta)
	for i: int in (2 if _assesta < 10 else RIPETI):
		_vista.scaling_3d_scale = SCALE[2 if i % 2 == 0 else 1]
		var prima: int = Time.get_ticks_usec()
		var peggiore: float = 0.0
		for f: int in (2 if _assesta < 10 else FOTOGRAMMI_CAMBIO):
			await _giro.process_frame
			var ora: int = Time.get_ticks_usec()
			peggiore = maxf(peggiore, (ora - prima) / 1000.0)
			prima = ora
		peggiori.append(peggiore)
		await _aspetta(_assesta)
	peggiori.sort()
	return snappedf(peggiori[peggiori.size() / 2], 0.1)


func _aspetta(fotogrammi: int) -> void:
	for i: int in fotogrammi:
		await _giro.process_frame


## il TAA del motore e gli ingrandimenti nel tempo si escludono: prima si spegne uno, poi si accende l'altro
func _metti(modo: Viewport.Scaling3DMode, taa: bool, scala: float) -> void:
	_vista.use_taa = false
	_vista.scaling_3d_mode = modo
	_vista.use_taa = taa
	_vista.scaling_3d_scale = scala


## [nome, modo, con il TAA del motore]: solo quelli che la scheda sa fare
func _modi() -> Array[Array]:
	var modi: Array[Array] = [["FSR2", Viewport.SCALING_3D_MODE_FSR2, false], ["FSR1 e TAA", Viewport.SCALING_3D_MODE_FSR, true], ["Semplice e TAA", Viewport.SCALING_3D_MODE_BILINEAR, true]]
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	if rd.has_feature(RenderingDevice.SUPPORTS_METALFX_SPATIAL):
		modi.push_front(["MetalFX spaziale e TAA", Viewport.SCALING_3D_MODE_METALFX_SPATIAL, true])
	if rd.has_feature(RenderingDevice.SUPPORTS_METALFX_TEMPORAL):
		modi.push_front(["MetalFX temporale", Viewport.SCALING_3D_MODE_METALFX_TEMPORAL, false])
	return modi
