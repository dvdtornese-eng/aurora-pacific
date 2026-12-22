extends Node3D
## Banco di prova degli effetti da vicino: un effetto per volta, a passo fisso, con la sua camera.
##   effetti/prova/scatta.sh --foto=/tmp/cartella [--profilo=high] [--tipi=flak,incendio] [--tempi=0.05,0.6,2.5]

## per tipo: camera, punto guardato, posto dell'effetto, verso, scala, terreno sotto
const SCENE: Dictionary[String, Array] = {
	"esplosione_aria": [Vector3(0, 300, 110), Vector3(0, 300, 0), Vector3(0, 300, 0), Vector3(1, 0.1, 0), 1.0, false],
	"flak": [Vector3(0, 300, 55), Vector3(0, 300, 0), Vector3(0, 300, 0), Vector3.UP, 1.0, false],
	"esplosione_terra": [Vector3(0, 25, 150), Vector3(0, 28, 0), Vector3.ZERO, Vector3.UP, 1.0, true],
	"esplosione_nave": [Vector3(0, 30, 160), Vector3(0, 32, 0), Vector3(0, 8, 0), Vector3.UP, 1.0, true],
	"incendio": [Vector3(0, 60, 420), Vector3(-90, 110, 0), Vector3.ZERO, Vector3.UP, 1.0, true],
	"colonna_acqua": [Vector3(0, 14, 90), Vector3(0, 18, 0), Vector3.ZERO, Vector3.UP, 1.0, true],
	"tracciante": [Vector3(60, 318, 30), Vector3(0, 300, -70), Vector3(0, 300, 0), Vector3(0, 0, -1), 1.0, false],
}

var _op: Dictionary[String, String] = {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_op[kv[0]] = kv[1] if kv.size() > 1 else "1"
	var p := load("res://profili/%s.tres" % _op.get("profilo", "high")) as ProfiloGrafico
	var via: String = "res://cielo/cielo.tscn" if ResourceLoader.exists("res://cielo/cielo.tscn") else "res://prove/luce_ripiego.tscn"
	if _op.has("senza-luci"):
		p.luci_lampo_max = 0
	var cielo: Node = (load(via) as PackedScene).instantiate()
	add_child(cielo)
	var cam := Camera3D.new()
	cam.fov = 50.0
	cam.far = 40000.0
	add_child(cam)
	cam.current = true
	if cielo.has_method(&"imposta_camera"):
		cielo.call(&"imposta_camera", cam)
	if cielo.has_method(&"imposta_profilo"):
		cielo.call(&"imposta_profilo", p)
	var terra := MeshInstance3D.new()
	var piano := PlaneMesh.new()
	piano.size = Vector2(4000, 4000)
	terra.mesh = piano
	var m := StandardMaterial3D.new()
	terra.material_override = m
	add_child(terra)
	var eff := Effetti.new()
	add_child(eff)
	eff.imposta_profilo(p)
	Mondo.imposta(float(_op.get("ora", "15")), 0.0)
	var tipi: PackedStringArray = _op.get("tipi", ",".join(SCENE.keys())).split(",", false)
	for tipo: String in tipi:
		var s: Array = SCENE[tipo]
		cam.look_at_from_position(s[0], s[1], Vector3.UP)
		terra.visible = s[5]
		m.albedo_color = Color(0.03, 0.12, 0.2) if tipo == "colonna_acqua" else Color(0.22, 0.2, 0.13)
		Mondo.tempo = 30.0
		for i: int in 4:
			await get_tree().process_frame
		var e: Effetto = eff.lancia(StringName(tipo), s[2], s[3], s[4])
		var t0: float = Mondo.tempo
		for st: String in _op.get("tempi", "0.05,0.15,0.3,0.6,1.2,2.5").split(",", false):
			while Mondo.tempo - t0 < float(st) - 0.001:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s-%05.2fs.png" % [_op["foto"], tipo, float(st)])
		eff.spegni(e)
		print("FATTO ", tipo)
	get_tree().quit()
