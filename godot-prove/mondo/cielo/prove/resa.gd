extends Node3D
## Che cosa disegna davvero il renderer in uso: accende un effetto alla volta su una scenetta e conta quanti pixel
## cambiano. Uso (dalla cartella del progetto): godot --rendering-method mobile res://cielo/prove/resa.tscn

var _a := Environment.new()
var _cam := CameraAttributesPractical.new()


func _ready() -> void:
	var mondo := WorldEnvironment.new()
	mondo.environment = _a
	mondo.camera_attributes = _cam
	_a.background_mode = Environment.BG_COLOR
	_a.background_color = Color(0.3, 0.4, 0.5)
	_a.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_a.ambient_light_color = Color(0.5, 0.5, 0.5)
	add_child(mondo)
	var luce := DirectionalLight3D.new()
	luce.rotation_degrees = Vector3(-35, 40, 0)
	add_child(luce)
	var c := Camera3D.new()
	add_child(c)
	c.look_at_from_position(Vector3(0, 4, 9), Vector3.ZERO)
	var lucido := StandardMaterial3D.new()
	lucido.roughness = 0.08
	lucido.metallic = 0.6
	var acceso := StandardMaterial3D.new()
	acceso.emission_enabled = true
	acceso.emission = Color(1, 0.6, 0.2)
	acceso.emission_energy_multiplier = 8.0
	_blocco(Vector3(0, -1.5, 0), Vector3(30, 1, 40), lucido)
	for i: int in 5:
		_blocco(Vector3(i * 2.0 - 4.0, 0.0, -i), Vector3(1.4, 2, 1.4), null)
	_blocco(Vector3(0, 2.5, -2), Vector3(1, 1, 1), acceso)
	var prima: Image = await _scatto()
	var prove: Dictionary[String, Array] = {
		"ssao": [_a, &"ssao_enabled"], "ssil": [_a, &"ssil_enabled"], "ssr": [_a, &"ssr_enabled"],
		"nebbia_volumetrica": [_a, &"volumetric_fog_enabled"], "bagliore": [_a, &"glow_enabled"],
		"profondita_campo": [_cam, &"dof_blur_far_enabled"],
	}
	_cam.dof_blur_far_distance = 6.0
	_cam.dof_blur_far_transition = 2.0
	_a.volumetric_fog_density = 0.08
	_a.ssao_radius = 2.0
	_a.ssao_intensity = 4.0
	for nome: String in prove:
		var o: Object = prove[nome][0]
		o.set(prove[nome][1], true)
		var dopo: Image = await _scatto()
		o.set(prove[nome][1], false)
		var diversi: int = 0
		for y: int in range(0, dopo.get_height(), 2):
			for x: int in range(0, dopo.get_width(), 2):
				var p: Color = prima.get_pixel(x, y)
				var q: Color = dopo.get_pixel(x, y)
				if absf(p.r - q.r) + absf(p.g - q.g) + absf(p.b - q.b) > 0.03:
					diversi += 1
		print("RESA %s %s: pixel cambiati %.1f%%" % [RenderingServer.get_current_rendering_method(), nome, diversi * 400.0 / (dopo.get_width() * dopo.get_height())])
	get_tree().quit()


func _blocco(pos: Vector3, misura: Vector3, mat: Material) -> void:
	var m := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = misura
	m.mesh = b
	m.material_override = mat
	m.position = pos
	add_child(m)


func _scatto() -> Image:
	for i: int in 12:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()
