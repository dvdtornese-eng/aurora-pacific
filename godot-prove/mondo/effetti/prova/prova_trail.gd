extends Node3D
## Prova del nodo Trail3D di Godot 4.8: due estremità alari che virano; una foto e la lunghezza misurata.
##   godot --path . res://effetti/prova/prova_trail.tscn --fixed-fps 30 -- --foto=/tmp/x

var _nodi: Array[Node3D] = []
var _scie: Array[Trail3D] = []
var _t: float = 0.0
var _foto: String = "/tmp"


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--foto="):
			_foto = a.substr(7)
	add_child((load("res://prove/luce_ripiego.tscn") as PackedScene).instantiate())
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0, 70, 90), Vector3.ZERO)
	var curva := Curve.new()
	curva.add_point(Vector2(0, 1))
	curva.add_point(Vector2(1, 0.2))
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.8))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	for i: int in 2:
		var n := Node3D.new()
		add_child(n)
		var s := Trail3D.new()
		s.lifetime = 2.0
		s.width = 0.8
		s.width_curve = curva
		s.color_gradient = grad
		s.min_section_length = 0.5
		n.add_child(s)
		_nodi.append(n)
		_scie.append(s)


func _process(delta: float) -> void:
	_t += delta
	for i: int in 2:
		var r: float = 34.0 + i * 11.0
		_nodi[i].position = Vector3(cos(_t * 1.6) * r, sin(_t * 1.1) * 6.0, sin(_t * 1.6) * r)
	if _t > 3.0:
		set_process(false)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_foto + "/trail.png")
		print("LUNGHEZZA ", _scie[0].get_current_length(), " / attesa circa ", 34.0 * 1.6 * 2.0)
		get_tree().quit()
