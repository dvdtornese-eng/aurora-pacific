extends RefCounted
## Chi fa i triangoli di un volo? A scena ferma si nasconde un ramo per volta e si riconta: righe «COLLAUDO TRIANGOLI» nel diario, dal
## più pesante. Si scende dentro i rami che pesano. Vale per ciò che la camera vede e per le ombre insieme. (triangoli.json)
##   collauda.mjs foto --progetto gioco --formati iphone-lato --profilo web "--grafica=--rendering-method gl_compatibility" --piano prove/prestazioni/triangoli.json

const MINIMO: int = 4000             ## sotto questo peso un ramo non si apre e non si scrive
const FONDO: int = 4                 ## quanto si scende

var _giro: SceneTree
var _righe: Array[Array] = []


func pesa(_misura: Callable, _assesta: int) -> Array[Dictionary]:
	_giro = Engine.get_main_loop() as SceneTree
	var volo: Node = (_giro.current_scene as Principale).attuale
	_giro.paused = true
	var tutto: int = await _conta()
	print("COLLAUDO TRIANGOLI %7d  tutto" % tutto)
	await _scendi(volo, "", tutto, 0)
	_righe.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for r: Array in _righe:
		print("COLLAUDO TRIANGOLI %7d  %s" % r)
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
		_righe.append([peso, "%s (%s)" % [qui, f.get_class()]])
		if quanto < FONDO:
			await _scendi(f, qui, tutto, quanto + 1)


func _conta() -> int:
	for i: int in 2:
		await _giro.process_frame
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
