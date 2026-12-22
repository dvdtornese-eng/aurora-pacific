extends Node3D
## Sequenza in volo a 120 m/s fra le nuvole, a 30 fotogrammi al secondo: salva i fotogrammi e l'assetto della camera, per
## cercare scatti (nuvole che compaiono o cambiano di colpo) e, con --virata, i fantasmi della storia temporale (rollio
## 60 gradi al secondo, imbardata 15). Poi rifà ferme le stesse pose dei fotogrammi 8, 16 e 23, per confronto.
##   SCENA=res://prove/mondo/nuvole/volo.tscn strumenti/mondo/scatta.sh --res 640x360 --profilo=mobile --foto=CARTELLA [--virata]
## Il confronto compensato per la rotazione lo fa prove/mondo/nuvole/scatti.py CARTELLA.

const QUANTI := 24
const FERMI: Array[int] = [8, 16, 23]

var _opzioni: Dictionary[String, String] = {}
var _pose: Array[Dictionary] = []

@onready var _camera: Camera3D = $Camera


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var profilo := load("res://profili/%s.tres" % _opzioni.get("profilo", "mobile")) as ProfiloGrafico
	Mondo.scorre = false
	ScenaVolo.applica_profilo(get_viewport(), profilo)
	for nome: String in ["cielo", "nuvole"]:
		var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
		n.name = nome.capitalize()
		add_child(n)
		if n.has_method(&"imposta_profilo"):
			n.call(&"imposta_profilo", profilo)
		if n.has_method(&"imposta_camera"):
			n.call(&"imposta_camera", _camera)
	Mondo.imposta(10.0, 0.3)
	_camera.fov = 62.0
	# si parte sfiorando un cumulo grande: passa vicino, di lato, mentre si vola
	var rotta: float = 0.45
	var qui := Vector3(-4607.0, 1100.0, -2615.0)
	var nuvole := get_node("Nuvole") as Nuvole
	for n: Dictionary in nuvole.meteo.nuvole:
		if float(n["raggio"]) > 1100.0:
			var c: Vector2 = (n["centro"] as Vector2) + Mondo.vento * 30.0
			var avanti := Vector3(sin(rotta), 0.0, -cos(rotta))
			qui = Vector3(c.x, 1050.0, c.y) - avanti * 1600.0 + avanti.cross(Vector3.UP) * float(n["raggio"]) * 1.1
			break
	var rollio: float = 0.0
	Mondo.metti_origine(qui)
	for k: int in QUANTI:
		if _opzioni.has("virata"):
			rotta += deg_to_rad(15.0 / 30.0)
			rollio += deg_to_rad(60.0 / 30.0)
		var verso := Vector3(sin(rotta), 0.0, -cos(rotta))
		qui += verso * 120.0 / 30.0
		_pose.append({"qui": qui, "rotta": rotta, "rollio": rollio, "tempo": 30.0 + k / 30.0})
	_metti(0)
	for i: int in 20:
		await get_tree().process_frame
	for k: int in QUANTI:
		_metti(k)
		await get_tree().process_frame
		await _salva("volo-%02d" % k)
	for k: int in FERMI:
		_metti(k)
		for i: int in 24:
			await get_tree().process_frame
		await _salva("fermo-%02d" % k)
	var elenco: Array = []
	for p: Dictionary in _pose:
		var b: Basis = _base(p)
		elenco.append([b.x.x, b.x.y, b.x.z, b.y.x, b.y.y, b.y.z, b.z.x, b.z.y, b.z.z])
	var f: FileAccess = FileAccess.open(_opzioni["foto"].path_join("pose.json"), FileAccess.WRITE)
	f.store_string(JSON.stringify({"fov": _camera.fov, "basi": elenco}))
	get_tree().quit()


func _base(p: Dictionary) -> Basis:
	var verso := Vector3(sin(float(p["rotta"])), -0.03, -cos(float(p["rotta"])))
	return Basis.looking_at(verso, Vector3.UP) * Basis(Vector3.BACK, float(p["rollio"]))


func _metti(k: int) -> void:
	var p: Dictionary = _pose[k]
	Mondo.tempo = p["tempo"]
	_camera.global_transform = Transform3D(_base(p), Mondo.in_scena(p["qui"]))


func _salva(nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_opzioni["foto"].path_join(nome + ".png"))
