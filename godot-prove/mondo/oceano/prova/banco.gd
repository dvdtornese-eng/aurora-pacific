extends Node3D
## Banco di prova del mare (solo foto: si accende con `--fondale-finto`). Mette una mappa del fondale inventata
## (isola con laguna e barriera a ovest, atollo) con un terreno grossolano, e, se manca il componente «cielo», un
## cielo uguale a quello di comune/aria con il sole dove dice Mondo. Non fa parte del mare.

const CENTRO := Vector2(2500, -3000)
const ATOLLO := Vector2(-3800, -4900)
const LATO_MAPPA := 1024

var _rumore := FastNoiseLite.new()
var _sole: DirectionalLight3D


func _ready() -> void:
	_rumore.seed = 1942
	_rumore.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_rumore.frequency = 1.0
	_rumore.fractal_octaves = 4
	var scena: Node = get_tree().current_scene
	if scena.get_node_or_null("Isole") == null:
		_mappa()
		_terreno(CENTRO, 2500.0, 250)
		_terreno(ATOLLO, 2100.0, 210)
	if scena.get_node_or_null("Cielo") == null:
		_cielo.call_deferred()
		Mondo.cambiato.connect(_luce)


func _fbm(p: Vector2, scala: float) -> float:
	return _rumore.get_noise_2d(p.x / scala, p.y / scala)


## quota, distanza con segno dalla costa (positiva al largo), corallo
func _punto(p: Vector2) -> Vector3:
	var d: Vector2 = p - CENTRO
	var r: float = d.length()
	var costa: float = 1960.0 + _fbm(p, 800.0) * 330.0 + _fbm(p, 210.0) * 70.0
	# piana costiera a sud-ovest (dove il patto mette la pista): lì la riva rientra e la terra resta bassa
	var piana: float = smoothstep(0.90, 0.995, d.normalized().dot(Vector2(-0.83, 0.556)))
	costa = lerpf(costa, 1655.0 + _fbm(p, 90.0) * 40.0, piana)
	var fuori: float = r - costa
	var quota: float = -60.0
	var corallo: float = 0.0
	var distanza: float = fuori
	if fuori <= 0.0:
		var t: float = clampf(-fuori / costa, 0.0, 1.0)
		quota = minf(2.6, -fuori * 0.07) + pow(maxf(t - 0.05 - 0.22 * piana, 0.0) / 0.95, 1.7) * 780.0 * (1.0 + 0.35 * _fbm(p, 420.0))
	else:
		# laguna e barriera a ovest e sud-ovest
		var lato: float = smoothstep(0.15, 0.6, d.normalized().dot(Vector2(-0.8, 0.6)))
		var cresta: float = 2660.0 + _fbm(p, 500.0) * 140.0 + _fbm(p, 130.0) * 35.0
		var ripido: float = -minf(60.0, fuori * 0.22 + 0.3 * maxf(fuori - 40.0, 0.0))
		var laguna: float = -(0.4 + 7.5 * smoothstep(0.0, 230.0, fuori) + 8.0 * _fbm(p, 330.0) * smoothstep(40.0, 200.0, fuori))
		var teste: float = smoothstep(0.16, 0.42, _fbm(p, 120.0))
		laguna = lerpf(laguna, -0.9, teste * smoothstep(90.0, 250.0, fuori))
		var oltre: float = r - cresta
		laguna = lerpf(laguna, -0.7 + 0.5 * _fbm(p, 45.0), smoothstep(-170.0, -35.0, oltre))
		laguna = lerpf(laguna, -60.0, smoothstep(30.0, 230.0, oltre))
		quota = lerpf(ripido, laguna, lato)
		corallo = lato * maxf(teste * 0.9, smoothstep(-200.0, -40.0, oltre) * (1.0 - smoothstep(60.0, 200.0, oltre)))
		corallo = maxf(corallo, (1.0 - lato) * (1.0 - smoothstep(30.0, 160.0, fuori)) * 0.8)
	var da: Vector2 = p - ATOLLO
	var ra: float = da.length()
	if ra < 2600.0:
		var anello: float = 1750.0 + _fbm(p, 600.0) * 260.0
		var q: float = ra - anello
		var interno: float = -(9.0 + 5.0 * _fbm(p, 300.0))
		interno = lerpf(interno, -1.2, smoothstep(0.2, 0.45, _fbm(p, 140.0)))
		var orlo: float = -0.8 + 3.4 * smoothstep(0.02, 0.3, _fbm(p, 420.0))
		var h: float = lerpf(interno, orlo, exp(-pow(q / 150.0, 2.0)) if q < 0.0 else exp(-pow(q / 70.0, 2.0)))
		if q > 0.0:
			h = lerpf(h, -60.0, smoothstep(60.0, 300.0, q))
		quota = maxf(quota, h)
		corallo = maxf(corallo, smoothstep(-320.0, -60.0, q) * (1.0 - smoothstep(60.0, 220.0, q)) * 0.85)
		var riva: float = absf(q) - 60.0 if orlo > 0.2 else absf(q) + 200.0
		if absf(riva) < absf(distanza):
			distanza = riva
	return Vector3(quota, distanza, clampf(corallo, 0.0, 1.0))


func _mappa() -> void:
	var img := Image.create(LATO_MAPPA, LATO_MAPPA, false, Image.FORMAT_RGBAH)
	img.fill(Color(0.0, 1.0, 0.0, 0.0))
	for j: int in LATO_MAPPA:
		for i: int in LATO_MAPPA:
			var p := Vector2(-8000.0 + (i + 0.5) * 16000.0 / LATO_MAPPA, -8000.0 + (j + 0.5) * 16000.0 / LATO_MAPPA)
			if p.distance_squared_to(CENTRO) > 3500.0 * 3500.0 and p.distance_squared_to(ATOLLO) > 2600.0 * 2600.0:
				continue
			var v: Vector3 = _punto(p)
			img.set_pixel(i, j, Color((v.x + 60.0) / 1260.0, clampf(0.5 + v.y / 1024.0, 0.0, 1.0), v.z, 1.0))
	Mondo.mappa(&"fondale_mappa", ImageTexture.create_from_image(img))


func _terreno(centro: Vector2, mezzo: float, n: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var passo: float = 2.0 * mezzo / n
	var quote: PackedFloat32Array = []
	for j: int in n + 1:
		for i: int in n + 1:
			var p: Vector2 = centro + Vector2(i * passo - mezzo, j * passo - mezzo)
			var h: float = maxf(_punto(p).x, -5.0)
			quote.append(h)
			var verde: Color = Color(0.035, 0.085, 0.025).lerp(Color(0.09, 0.14, 0.04), _fbm(p, 90.0) + 0.5)
			var c: Color = Color(0.55, 0.47, 0.31).lerp(verde, smoothstep(1.6, 3.5, h))
			st.set_color(c.lerp(Color(0.12, 0.10, 0.09), smoothstep(520.0, 700.0, h)))
			st.add_vertex(Vector3(p.x, h, p.y))
	for j: int in n:
		for i: int in n:
			var a: int = j * (n + 1) + i
			if maxf(quote[a], maxf(quote[a + 1], maxf(quote[a + n + 1], quote[a + n + 2]))) < -1.5:
				continue
			for k: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]:
				st.add_index(k)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 1.0
	m.material_override = mat
	add_child(m)


func _cielo() -> void:
	var scena: Node = get_tree().current_scene
	for a: WorldEnvironment in scena.find_children("*", "WorldEnvironment", true, false):
		var sh := Shader.new()
		sh.code = "shader_type sky;\n#include \"res://comune/aria.gdshaderinc\"\nvoid sky() {\n\tvec3 d = normalize(vec3(EYEDIR.x, max(EYEDIR.y, 0.0), EYEDIR.z));\n\tCOLOR = cielo_colore(d) + sole_colore * smoothstep(0.99996, 0.99999, dot(EYEDIR, sole_dir)) * 12.0 * (1.0 - smoothstep(0.5, 0.9, copertura));\n}\n"
		var sm := ShaderMaterial.new()
		sm.shader = sh
		a.environment.sky.sky_material = sm
	for s: DirectionalLight3D in scena.find_children("*", "DirectionalLight3D", true, false):
		_sole = s
	_luce()


func _luce() -> void:
	var d: Vector3 = Mondo.direzione_sole()
	var caldo: float = smoothstep(0.03, 0.45, d.y)
	var colore := Vector3(1.0, 0.50, 0.22).lerp(Vector3(1.0, 0.95, 0.87), caldo)
	var forza: float = lerpf(1.5, 2.1, caldo) * (1.0 - 0.75 * smoothstep(0.55, 0.95, Mondo.copertura())) * (1.0 - 0.93 * Mondo.buio())
	RenderingServer.global_shader_parameter_set(&"sole_colore", colore * forza)
	if _sole != null:
		_sole.look_at_from_position(d * 100.0, Vector3.ZERO, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT)
		_sole.light_color = Color(colore.x, colore.y, colore.z).linear_to_srgb()
		_sole.light_energy = forza
