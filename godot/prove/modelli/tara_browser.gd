extends Node3D
## Taratura della vernice nel browser (mezzi/materiali/browser.gdshaderinc): tre sfere, opaca grigia, nera lucida e metallo, viste alla
## stessa ora dai due renderer. Il primo giro (Mobile) scrive i colori in un file, il secondo (OpenGL, come nel browser) li confronta.
## Si lancia con strumenti/modelli/tara_browser.sh. Opzioni: --dove=<cartella> --senza_ombre (il sole nel browser non fa ombra: i colori
## devono restare gli stessi)

const SFERE: Array[Array] = [["opaca", Color(0.5, 0.5, 0.5), Color(1.0, 0.95, 0.0)], ["nera", Color.BLACK, Color(1.0, 0.5, 0.0)], ["metallo", Color(0.7, 0.7, 0.7), Color(1.0, 0.6, 1.0)]]
## ora, livello del tempo (0 sereno, 3 temporale)
const MONDI: Array[Array] = [[10.5, 0.0], [6.6, 0.0], [17.6, 0.0], [22.0, 0.0], [12.0, 1.0], [12.0, 3.0]]
const PUNTI: Dictionary[String, Vector2] = {"su": Vector2(0.0, 0.8), "fronte": Vector2(0.0, 0.0), "sin": Vector2(-0.75, 0.0), "des": Vector2(0.75, 0.0), "giu": Vector2(0.0, -0.8)}
const PASSO: float = 1.1
const LONTANO: float = 9.0
## quanto può scostarsi la sfera opaca, in parti del bianco dello schermo (la vernice vera è quasi tutta così)
const SCARTO: float = 0.09


func _tinta(c: Color) -> ImageTexture:
	var i: Image = Image.create(4, 4, false, Image.FORMAT_RGBA8)
	i.fill(c)
	return ImageTexture.create_from_image(i)


func _ready() -> void:
	var dove: String = "user://"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--dove="):
			dove = a.trim_prefix("--dove=") + "/"
	var web: bool = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var profilo: ProfiloGrafico = load("res://profili/%s.tres" % ("web" if web else "mobile")) as ProfiloGrafico
	ScenaVolo.applica_profilo(get_viewport(), profilo)
	get_viewport().scaling_3d_scale = 1.0
	Mondo.scorre = false
	Mondo.metti_origine(Vector3(0.0, 600.0, 0.0))
	Mondo.tempo = 30.0
	var camera: Camera3D = Camera3D.new()
	camera.fov = 20.0
	camera.position.z = LONTANO
	add_child(camera)
	var cielo: Node = (load("res://cielo/cielo.tscn") as PackedScene).instantiate()
	add_child(cielo)
	cielo.call(&"imposta_profilo", profilo)
	cielo.call(&"imposta_camera", camera)
	if web and "--senza_ombre" in OS.get_cmdline_user_args():
		(cielo.get(&"_sole") as DirectionalLight3D).shadow_enabled = false
	for k: int in SFERE.size():
		var s: MeshInstance3D = MeshInstance3D.new()
		s.mesh = SphereMesh.new()
		var v: ShaderMaterial = ShaderMaterial.new()
		v.shader = Vestito.VERNICE
		v.set_shader_parameter(&"colore", _tinta(SFERE[k][1]))
		v.set_shader_parameter(&"orm", _tinta(SFERE[k][2]))
		v.set_shader_parameter(&"normali", _tinta(Color(0.5, 0.5, 1.0)))
		s.material_override = v
		s.position.x = float(k - 1) * PASSO
		add_child(s)
	var visti: Dictionary = {}
	for m: Array in MONDI:
		Mondo.imposta(m[0], m[1])
		for i: int in 12:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var foto: Image = get_viewport().get_texture().get_image()
		foto.save_png("%s%s-ore%s-tempo%s.png" % [dove, "browser" if web else "mobile", m[0], m[1]])
		var px: float = foto.get_height() / 2.0 / (LONTANO * tan(deg_to_rad(10.0)))
		for k: int in SFERE.size():
			for q: String in PUNTI:
				var p: Vector2 = Vector2(foto.get_width() / 2.0 + float(k - 1) * PASSO * px, foto.get_height() / 2.0) + PUNTI[q] * Vector2(0.5, -0.5) * px
				var c: Color = foto.get_pixelv(Vector2i(p))
				visti["ore %s tempo %s %s %s" % [m[0], m[1], SFERE[k][0], q]] = [c.r, c.g, c.b]
	if web:
		_confronta(JSON.parse_string(FileAccess.get_file_as_string(dove + "mobile.json")), visti)
	else:
		FileAccess.open(dove + "mobile.json", FileAccess.WRITE).store_string(JSON.stringify(visti))
	get_tree().quit()


func _confronta(mobile: Dictionary, browser: Dictionary) -> void:
	var fuori: int = 0
	for chi: String in browser:
		var a: Array = mobile[chi]
		var b: Array = browser[chi]
		var scarto: float = maxf(maxf(absf(a[0] - b[0]), absf(a[1] - b[1])), absf(a[2] - b[2]))
		var male: bool = "opaca" in chi and scarto > SCARTO
		fuori += int(male)
		print("TARA %s  mobile %.2f %.2f %.2f  browser %.2f %.2f %.2f  scarto %.2f%s" % [chi.rpad(34), a[0], a[1], a[2], b[0], b[1], b[2], scarto, "  FUORI" if male else ""])
	print("TARA: %s, %d punti fuori" % ["PASS" if fuori == 0 else "FAIL", fuori])
