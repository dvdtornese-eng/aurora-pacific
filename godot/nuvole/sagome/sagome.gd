extends Node3D
## Nuvole per i telefoni: sbuffi cotti, tutti in un MultiMesh (una chiamata), presi dallo stesso elenco di nuvole delle
## volumetriche. A ogni fotogramma sceglie quelli in vista, li ordina dal più lontano e tiene sotto controllo quante
## volte si ridisegna lo schermo (schermi_ridisegnati). Il coperto del maltempo è un secondo piano (velo).

const Meteo := preload("res://nuvole/meteo.gd")
const RISORSE := "res://nuvole/risorse/"
const LATO := 512
const VICINE := 9000.0          # oltre, di ogni nuvola restano uno o due sbuffi grandi
const ORIZZONTE := 30000.0
const TETTO_SCHERMI := 1.25
const AREA_OTTAGONO := 0.83     # parte del quadrato davvero disegnata

var meteo: Meteo
var schermi_ridisegnati: float = 0.0
var camera: Camera3D
var _massimo: int = 300
var _multi := MultiMesh.new()
var _velo: MeshInstance3D
var _vicine: Array[Array] = []   # per nuvola: sbuffi [scostamento Vector3, semilarghezza, semialtezza, variante, specchio]
var _lontane: Array[Array] = []


func prepara(m: Meteo, p: ProfiloGrafico) -> void:
	meteo = m
	_massimo = p.nuvole_sagome_max if p.nuvole_sagome_max > 0 else 300
	var materiale := ShaderMaterial.new()
	materiale.shader = load("res://nuvole/sagome/sagoma.gdshader")
	materiale.set_shader_parameter(&"luci_a", _immagine("sagome_a.bin"))
	materiale.set_shader_parameter(&"luci_b", _immagine("sagome_b.bin"))
	materiale.render_priority = -100
	_multi.transform_format = MultiMesh.TRANSFORM_3D
	_multi.use_custom_data = true
	_multi.mesh = _ottagono()
	_multi.instance_count = _massimo
	_multi.visible_instance_count = 0
	var i := MultiMeshInstance3D.new()
	i.multimesh = _multi
	i.material_override = materiale
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.custom_aabb = AABB(Vector3(-1e6, -1e6, -1e6), Vector3(2e6, 2e6, 2e6))
	add_child(i)
	_monta_velo()


func _immagine(nome: String) -> ImageTexture:
	var i := Image.create_from_data(LATO, LATO, false, Image.FORMAT_RGBA8, FileAccess.get_file_as_bytes(RISORSE + nome))
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func _ottagono() -> ArrayMesh:
	var v := PackedVector3Array()
	const T := 0.45
	var orlo: Array[Vector2] = [Vector2(-T, -1), Vector2(T, -1), Vector2(1, -T), Vector2(1, T),
		Vector2(T, 1), Vector2(-T, 1), Vector2(-1, T), Vector2(-1, -T)]
	for k: int in 8:
		for q: Vector2 in [Vector2.ZERO, orlo[k], orlo[(k + 1) % 8]]:
			v.append(Vector3(q.x, q.y, 0.0))
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _monta_velo() -> void:
	# una fetta del rumore volumetrico: lo stesso disegno delle altre versioni
	var fetta := FileAccess.get_file_as_bytes(RISORSE + "rumore_base.bin").slice(0, 128 * 128)
	var i := Image.create_from_data(128, 128, false, Image.FORMAT_L8, fetta)
	i.generate_mipmaps()
	var materiale := ShaderMaterial.new()
	materiale.shader = load("res://nuvole/sagome/velo.gdshader")
	materiale.set_shader_parameter(&"rumore", ImageTexture.create_from_image(i))
	materiale.render_priority = -101
	var piano := PlaneMesh.new()
	piano.size = Vector2(60000, 60000)
	piano.subdivide_width = 24
	piano.subdivide_depth = 24
	_velo = MeshInstance3D.new()
	_velo.mesh = piano
	_velo.material_override = materiale
	_velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_velo)


func rigenera(nuova: bool) -> void:
	_velo.visible = meteo.strato > 0.01
	(_velo.material_override as ShaderMaterial).set_shader_parameter(&"strato", meteo.strato)
	if not nuova and not _vicine.is_empty():
		_aggiorna()
		return
	_vicine.clear()
	_lontane.clear()
	var caso := RandomNumberGenerator.new()
	caso.seed = Meteo.SEME
	for n: Dictionary in meteo.nuvole:
		var vicine: Array = []
		var c: Vector2 = n["centro"]
		var r: float = n["raggio"]
		var alta: float = float(n["cima"]) - Meteo.BASE
		var cb: bool = n["tipo"] == 1
		var lobi: Array = n["lobi"]
		# lo zoccolo largo (tagliato piatto alla base), poi i lobi più grossi: sbuffi sovrapposti fino alla loro cima.
		# Lo sbuffo cotto occupa circa sei decimi del cartello: i cartelli vanno fatti larghi e accavallati.
		vicine.append([Vector3(0, Meteo.BASE + r * 0.22, 0), r * 1.6, r * 1.05, caso.randi() % 4, 1.0])
		var scelti: Array = lobi.duplicate()
		scelti.sort_custom(func(a: Vector4, b: Vector4) -> bool: return a.z * (a.w - Meteo.BASE) > b.z * (b.w - Meteo.BASE))
		for b: Vector4 in scelti.slice(0, 14 if cb else 6):
			var semi: float = b.z * 1.75
			var cima: float = b.w - Meteo.BASE
			var basso: float = semi * 0.22
			var sommo: float = maxf(cima - semi * 0.5, basso)
			var piani: int = clampi(1 + ceili((sommo - basso) / (semi * 0.55)), 1, 7 if cb else 4)
			for k: int in piani:
				var su: float = 0.0 if piani == 1 else float(k) / (piani - 1)
				var sb: float = semi * (1.0 - 0.22 * su)
				vicine.append([Vector3(b.x - c.x, Meteo.BASE + lerpf(basso, sommo, su), b.y - c.y), sb, sb * 0.92, caso.randi() % 4, 1.0 if caso.randf() < 0.5 else -1.0])
		var lontane: Array = [[Vector3(0, Meteo.BASE + minf(alta * 0.3, r * 0.7), 0), r * 1.7, r * 1.45 * clampf(alta / r * 0.7, 0.8, 1.6), caso.randi() % 4, 1.0]]
		if alta > r * 1.4:
			lontane.append([Vector3(r * 0.1, Meteo.BASE + alta * 0.72, 0), r * 0.95, r * 1.1, caso.randi() % 4, -1.0])
		if cb and float(n["cima"]) > 4600.0:
			var vv: Vector2 = Meteo.VENTO_IN_QUOTA.normalized()
			for k: int in 4:
				var q: Vector2 = vv * r * (0.1 + 0.75 * k)
				var incudine: Array = [Vector3(q.x, 5350.0 + 60.0 * k, q.y), r * (1.25 - 0.1 * k), r * (0.55 - 0.08 * k), k % 4, 1.0]
				vicine.append(incudine)
				lontane.append(incudine)
		_vicine.append(vicine)
		_lontane.append(lontane)
	_aggiorna()


func _process(_delta: float) -> void:
	if meteo != null:
		_aggiorna()


func _aggiorna() -> void:
	if camera == null or not camera.is_inside_tree():
		return
	var occhio: Vector3 = camera.global_position
	var vero: Vector3 = Mondo.in_simulazione(occhio)
	var avanti: Vector3 = -camera.global_basis.z
	var vento: Vector2 = Mondo.vento * Mondo.tempo
	var tan_mezzo: float = tan(deg_to_rad(camera.fov) * 0.5)
	var forma: float = get_viewport().get_visible_rect().size.aspect()
	var cono: float = cos(minf(atan(tan_mezzo * sqrt(1.0 + forma * forma)) + 0.06, 1.5))
	var seno: float = sqrt(1.0 - cono * cono)
	var lista: Array[Array] = []
	for i: int in meteo.nuvole.size():
		var rel: Vector2 = Meteo._giro((meteo.nuvole[i]["centro"] as Vector2) + vento - Vector2(vero.x, vero.z))
		var lontananza: float = rel.length()
		if lontananza > ORIZZONTE:
			continue
		var all_orizzonte: float = 1.0 - smoothstep(ORIZZONTE * 0.75, ORIZZONTE, lontananza)
		for s: Array in (_vicine[i] if lontananza < VICINE else _lontane[i]):
			var p: Vector3 = (s[0] as Vector3) + Vector3(occhio.x + rel.x, 0.0, occhio.z + rel.y)
			var d: Vector3 = p - occhio
			var dist: float = d.length()
			var grande: float = maxf(s[1], s[2])
			var lungo: float = d.dot(avanti)
			# fuori dal cono di vista
			if lungo < dist * cono - grande * (seno + 1.0):
				continue
			# metà altezza del cartello rispetto a metà schermo
			var sullo_schermo: float = float(s[2]) / maxf(dist, 1.0) / tan_mezzo
			lista.append([dist, p, s, sullo_schermo, all_orizzonte])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	if lista.size() > _massimo:
		lista.resize(_massimo)
	# conto degli schermi ridisegnati dal più vicino: raggiunto il tetto, i cartelli grandi che stanno dietro (in gran
	# parte coperti) svaniscono; quelli piccoli e lontani costano poco e restano. Chi riempirebbe lo schermo sfuma.
	var opacita := PackedFloat32Array()
	opacita.resize(lista.size())
	schermi_ridisegnati = 0.0
	for i: int in lista.size():
		var s: Array = lista[i][2]
		var h: float = lista[i][3]
		var a: float = (1.0 - smoothstep(1.1, 1.9, h)) * smoothstep(float(s[1]) * 0.4, float(s[1]) * 1.3, lista[i][0]) * float(lista[i][4])
		var area: float = minf(h, 1.0) * minf(h * float(s[1]) / float(s[2]) / forma, 1.0) * AREA_OTTAGONO
		if area > 0.002:
			a *= clampf((TETTO_SCHERMI - schermi_ridisegnati) / 0.25, 0.0, 1.0)
		opacita[i] = a
		if a > 0.01:
			schermi_ridisegnati += area
	var dati := PackedFloat32Array()
	dati.resize(_massimo * 16)
	var n: int = 0
	for i: int in range(lista.size() - 1, -1, -1):
		if opacita[i] <= 0.01:
			continue
		var p: Vector3 = lista[i][1]
		var s: Array = lista[i][2]
		var k: int = n * 16
		dati[k] = s[1]
		dati[k + 3] = p.x
		dati[k + 5] = s[2]
		dati[k + 7] = p.y
		dati[k + 10] = 1.0
		dati[k + 11] = p.z
		dati[k + 12] = s[3]
		dati[k + 13] = s[4]
		dati[k + 14] = opacita[i]
		dati[k + 15] = Meteo.BASE
		n += 1
	_multi.buffer = dati
	_multi.visible_instance_count = n
	_velo.global_position = Vector3(occhio.x, 1150.0, occhio.z)
	if OS.has_environment("NUVOLE_CONTA"):
		print("NUVOLE sagome %d, schermi ridisegnati %.2f" % [n, schermi_ridisegnati])
