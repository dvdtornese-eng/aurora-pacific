extends Node3D
## Nuvole per i telefoni: ogni nuvola è la sua forma intera cotta di lato, da 40 gradi e dall'alto (cuoci.py), su un solo
## cartello; a quelle vicine si aggiungono pochi sbuffi al posto delle gobbe grandi, per dare spessore. Stesso elenco,
## stessi posti e stesse misure delle volumetriche. Tutto in un MultiMesh (una chiamata), ordinato dal più lontano, con un
## tetto a quante volte si ridisegna lo schermo. In più: il coperto del maltempo (un piano) e il bianco dentro la nuvola.

const Meteo := preload("res://nuvole/meteo.gd")
const RISORSE := "res://nuvole/risorse/"
const ORIZZONTE := 28000.0
const TETTO_GRANDI := 1.35          # schermi ridisegnati dalle nuvole che coprono almeno l'1% dello schermo
const TETTO_PICCOLE := 0.45         # e da quelle piccole e lontane
const PICCOLA_AREA := 0.01
const AREA_OTTAGONO := 0.68          # parte del rettangolo davvero disegnata
const SBUFFI_DA := 3000.0            # entro qui le nuvole prendono spessore
const SBUFFI_PIENI := 1700.0
const SBUFFI_PER_NUVOLA := 4
const QUADRETTO := 4000.0
const LATI := 8                      # quadretti per lato del quadrato che si ripete
const PICCOLO := 0.005               # sotto questa mezza altezza sullo schermo non vale la pena disegnare
const LARGO_OTTAGONO := 0.85

var meteo: Meteo
var schermi_ridisegnati: float = 0.0
var disegnati: int = 0
var camera: Camera3D
var _massimo: int = 300
var _multi := MultiMesh.new()
var _cartelli := ShaderMaterial.new()
var _quadretti: Array[Array] = []      # le nuvole divise a quadretti
var _velo: MeshInstance3D
var _dentro: MeshInstance3D


func prepara(m: Meteo, p: ProfiloGrafico) -> void:
	meteo = m
	_massimo = p.nuvole_sagome_max if p.nuvole_sagome_max > 0 else 300
	var materiale: ShaderMaterial = _cartelli
	materiale.shader = load("res://nuvole/sagome/sagoma.gdshader")
	materiale.set_shader_parameter(&"luci_a", load(RISORSE + "atlante_a.png"))
	materiale.set_shader_parameter(&"luci_b", load(RISORSE + "atlante_b.png"))
	materiale.set_shader_parameter(&"rumore", _fetta_rumore())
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
	_monta_dentro()


## il cartello con gli angoli tagliati, soprattutto in alto dove la nuvola non arriva
func _ottagono() -> ArrayMesh:
	const L := LARGO_OTTAGONO
	var orlo: Array[Vector2] = [Vector2(-L + 0.2, -1), Vector2(L - 0.2, -1), Vector2(L, -0.7), Vector2(L, 0.3),
		Vector2(0.35, 0.92), Vector2(-0.35, 0.92), Vector2(-L, 0.3), Vector2(-L, -0.7)]
	var v := PackedVector3Array()
	for k: int in 8:
		for q: Vector2 in [Vector2.ZERO, orlo[k], orlo[(k + 1) % 8]]:
			v.append(Vector3(q.x, q.y, 0.0))
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## una fetta del rumore volumetrico: lo stesso disegno delle altre versioni
func _fetta_rumore() -> ImageTexture:
	var fetta := FileAccess.get_file_as_bytes(RISORSE + "rumore_base.bin").slice(0, 128 * 128)
	var i := Image.create_from_data(128, 128, false, Image.FORMAT_L8, fetta)
	i.generate_mipmaps()
	return ImageTexture.create_from_image(i)


func _monta_velo() -> void:
	var materiale := ShaderMaterial.new()
	materiale.shader = load("res://nuvole/sagome/velo.gdshader")
	materiale.set_shader_parameter(&"rumore", _fetta_rumore())
	materiale.render_priority = -101
	var piano := PlaneMesh.new()
	piano.size = Vector2(110000, 110000)
	piano.subdivide_width = 32
	piano.subdivide_depth = 32
	_velo = MeshInstance3D.new()
	_velo.mesh = piano
	_velo.material_override = materiale
	_velo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_velo)


func _monta_dentro() -> void:
	var materiale := ShaderMaterial.new()
	materiale.shader = load("res://nuvole/sagome/dentro.gdshader")
	materiale.render_priority = 100          # sopra tutto: si è dentro la nuvola
	var quadro := QuadMesh.new()
	quadro.size = Vector2(2, 2)
	_dentro = MeshInstance3D.new()
	_dentro.mesh = quadro
	_dentro.material_override = materiale
	_dentro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_dentro.custom_aabb = AABB(Vector3(-1e6, -1e6, -1e6), Vector3(2e6, 2e6, 2e6))
	_dentro.visible = false
	add_child(_dentro)


func rigenera(nuova: bool) -> void:
	if nuova or _quadretti.is_empty():
		_riparti()
	_velo.visible = meteo.strato > 0.01
	(_velo.material_override as ShaderMaterial).set_shader_parameter(&"strato", meteo.strato)
	_cartelli.set_shader_parameter(&"strato", meteo.strato)
	_aggiorna()


func _process(_delta: float) -> void:
	if meteo != null:
		_aggiorna()


## quanta parte di un lato dello schermo (da -1 a 1) copre un tratto con quel centro e quella mezza misura
static func _quota(centro: float, mezza: float) -> float:
	return maxf(minf(centro + mezza, 1.0) - maxf(centro - mezza, -1.0), 0.0) * 0.5


## quante volte si ridisegna lo schermo, e chi svanisce per restare sotto il tetto. Prima le nuvole grandi dalla più
## vicina (quelle dietro sono in gran parte coperte), poi gli sbuffi con quel che avanza; le piccole e lontane, che
## costano poco e fanno l'orizzonte, hanno la loro parte; i cumulonembi si vedono sempre.
func _conta_schermi(lista: Array[Array], ordine: PackedInt64Array, vero: Vector3, avanti: Vector3, tan_mezzo: float, forma: float) -> void:
	var destra: Vector3 = camera.global_basis.x
	var su: Vector3 = camera.global_basis.y
	var grandi: float = 0.0
	var piccole: float = 0.0
	for sbuffi: bool in [false, true]:
		for k: int in ordine.size():
			var s: Array = lista[ordine[k] & 0xFFFF]
			if (int(s[7]) == 1) != sbuffi or float(s[6]) <= 0.01:
				continue
			# solo la parte che sta davvero nello schermo
			var c: Vector3 = (s[1] as Vector3) - Vector3(0.0, vero.y, 0.0)
			var fondo: float = maxf(c.dot(avanti), float(s[2]) * 0.6) * tan_mezzo
			var area: float = _quota(c.dot(destra) / fondo / forma, float(s[2]) / fondo / forma) \
				* _quota(c.dot(su) / fondo, float(s[3]) * 0.5 / fondo) * AREA_OTTAGONO
			if area < PICCOLA_AREA:
				if piccole + area > TETTO_PICCOLE:
					s[6] = 0.0
					continue
				piccole += area
				continue
			if int(s[7]) != 2:
				# chi ci sta si disegna intero, chi sfora di poco svanisce
				s[6] = float(s[6]) * clampf((TETTO_GRANDI - grandi - area) / 0.15 + 1.0, 0.0, 1.0)
			if float(s[6]) > 0.01:
				grandi += area
	schermi_ridisegnati = grandi + piccole


## sfumatura da 0 a 1 fra due distanze
static func _sfuma(a: float, b: float, x: float) -> float:
	return smoothstep(a, b, x)


## le nuvole divise in quadretti di 4 km, per guardare solo quelle davanti
func _riparti() -> void:
	_quadretti.clear()
	for k: int in LATI * LATI:
		_quadretti.append([])
	for n: Dictionary in meteo.nuvole:
		var c: Vector2 = n["centro"]
		_quadretti[(int(c.y / QUADRETTO) % LATI) * LATI + int(c.x / QUADRETTO) % LATI].append(n)


## l'elenco dei cartelli da disegnare da un punto vero guardando in una direzione.
## Ogni voce: [distanza, centro (x e z relativi alla camera, y vera), semilarghezza, altezza, forma, specchio, opacità,
## genere: 0 cumulo, 1 sbuffo, 2 cumulonembo]. Si può chiamare senza disegnare (lo fanno le prove).
func elenca(vero: Vector3, avanti: Vector3, cono: float, tan_mezzo: float) -> Array[Array]:
	var spinta: Vector2 = Mondo.vento * Mondo.tempo
	var qui := Vector2(vero.x - spinta.x, vero.z - spinta.y)
	var seno: float = sqrt(maxf(1.0 - cono * cono, 0.0))
	var lista: Array[Array] = []
	# il quadrato del meteo si ripete: i quadretti si contano senza tornare da capo, fino all'orizzonte
	for gz: int in range(floori((qui.y - ORIZZONTE) / QUADRETTO), floori((qui.y + ORIZZONTE) / QUADRETTO) + 1):
		for gx: int in range(floori((qui.x - ORIZZONTE) / QUADRETTO), floori((qui.x + ORIZZONTE) / QUADRETTO) + 1):
			var mezzo := Vector3((gx + 0.5) * QUADRETTO - qui.x, 2000.0 - vero.y, (gz + 0.5) * QUADRETTO - qui.y)
			var lontano_q: float = mezzo.length()
			if lontano_q - 6500.0 > ORIZZONTE or mezzo.dot(avanti) < lontano_q * cono - 6500.0 * (seno + 1.0):
				continue
			var spostato := Vector2(floorf(float(gx) / LATI), floorf(float(gz) / LATI)) * Meteo.PERIODO - qui
			for n: Dictionary in _quadretti[posmod(gz, LATI) * LATI + posmod(gx, LATI)]:
				var rel: Vector2 = (n["centro"] as Vector2) + spostato
				var lontano: float = rel.length()
				if lontano > ORIZZONTE:
					continue
				var raggio: float = n["raggio"]
				var alta: float = n["alta"]
				var d := Vector3(rel.x, Meteo.BASE + alta * 0.5 - vero.y, rel.y)
				var dist: float = d.length()
				var grande: float = maxf(raggio, alta * 0.5)
				if d.dot(avanti) < dist * cono - grande * (seno + 1.0):
					continue
				var mezza: float = maxf(alta * 0.5, raggio * 0.5 * absf(d.y) / maxf(dist, 1.0)) / maxf(dist, 1.0) / tan_mezzo
				if mezza < PICCOLO:
					continue
				# vicinissima: il cartello piatto sfuma e restano gli sbuffi e il bianco
				var scalata: float = Vector3(rel.x, (Meteo.BASE + alta * 0.35 - vero.y) * raggio / maxf(alta, 1.0), rel.y).length()
				var opaco: float = _sfuma(raggio * 0.2, raggio * 0.65, scalata) * (1.0 - _sfuma(ORIZZONTE * 0.82, ORIZZONTE, lontano))
				var centro := Vector3(rel.x, Meteo.BASE + alta * 0.5, rel.y)
				var torre: bool = int(n["tipo"]) == 1
				lista.append([dist, centro, raggio, alta, n["forma"], n["specchio"], opaco, 2.0 if torre else 0.0])
				if dist < SBUFFI_DA + raggio and not torre:
					_sbuffi(lista, n, centro, vero.y, 1.0 - _sfuma(SBUFFI_PIENI, SBUFFI_DA, dist - raggio))
	return lista


func _sbuffi(lista: Array[Array], n: Dictionary, centro: Vector3, quota: float, quanto: float) -> void:
	var forma: Dictionary = meteo.forme[int(n["forma"])]
	var raggio: float = n["raggio"]
	var alta: float = n["alta"]
	var gobbe: Array = forma["gobbe"]
	for k: int in mini(SBUFFI_PER_NUVOLA, gobbe.size()):
		var g: Array = gobbe[k]
		var semi: float = float(g[3]) * raggio * 1.1
		var p := Vector3(centro.x + float(g[0]) * float(n["specchio"]) * raggio,
			Meteo.BASE + float(g[1]) / float(forma["aspetto"]) * alta, centro.z + float(g[2]) * raggio)
		var dist: float = (p - Vector3(0.0, quota, 0.0)).length()
		var opaco: float = quanto * _sfuma(semi * 0.4, semi * 1.6, dist)
		if opaco > 0.02:
			# forme diverse e girate, così non si ripetono
			lista.append([dist, p, semi, semi * 0.82, (k + int(n["seme"])) % 4, -float(n["specchio"]) if k % 2 == 0 else float(n["specchio"]), opaco * 0.85, 1.0])


func _aggiorna() -> void:
	if camera == null or not camera.is_inside_tree():
		return
	var occhio: Vector3 = camera.global_position
	var vero: Vector3 = Mondo.in_simulazione(occhio)
	var avanti: Vector3 = -camera.global_basis.z
	var tan_mezzo: float = tan(deg_to_rad(camera.fov) * 0.5)
	var forma: float = get_viewport().get_visible_rect().size.aspect()
	var cono: float = cos(minf(atan(tan_mezzo * sqrt(1.0 + forma * forma)) + 0.06, 1.5))
	var lista: Array[Array] = elenca(vero, avanti, cono, tan_mezzo)
	# ordinate per distanza; se sono troppe si tengono le più grandi sullo schermo (chiavi intere: l'ordine è svelto)
	var ordine := PackedInt64Array()
	ordine.resize(lista.size())
	if lista.size() > _massimo:
		for i: int in lista.size():
			ordine[i] = (int(float(lista[i][3]) / maxf(lista[i][0], 1.0) * 1e7) << 16) | i
		ordine.sort()
		ordine = ordine.slice(ordine.size() - _massimo)
	else:
		for i: int in lista.size():
			ordine[i] = i
	for k: int in ordine.size():
		var i: int = ordine[k] & 0xFFFF
		ordine[k] = (int(lista[i][0]) << 16) | i
	ordine.sort()
	# conto degli schermi ridisegnati dal più vicino: raggiunto il tetto, i cartelli grandi che stanno dietro (in gran
	# parte coperti) svaniscono; quelli piccoli e lontani costano poco e restano
	_conta_schermi(lista, ordine, vero, avanti, tan_mezzo, forma)
	var dati := PackedFloat32Array()
	dati.resize(_massimo * 16)
	var n: int = 0
	for k: int in range(ordine.size() - 1, -1, -1):
		var s: Array = lista[ordine[k] & 0xFFFF]
		if float(s[6]) <= 0.01:
			continue
		var p: Vector3 = s[1]
		var o: int = n * 16
		dati[o] = s[2]
		dati[o + 3] = p.x + occhio.x
		dati[o + 5] = s[3]
		dati[o + 7] = p.y
		dati[o + 10] = 1.0
		dati[o + 11] = p.z + occhio.z
		dati[o + 12] = s[4]
		dati[o + 13] = s[5]
		dati[o + 14] = s[6]
		dati[o + 15] = s[7]
		n += 1
	disegnati = n
	_multi.buffer = dati
	_multi.visible_instance_count = n
	_velo.global_position = Vector3(occhio.x, 1150.0, occhio.z)
	# dentro una nuvola: tutto diventa bianco
	var spinta: Vector2 = Mondo.vento * Mondo.tempo
	# anche quella subito davanti, così ci si entra per gradi
	var fitta: float = 0.0
	for k: int in 3:
		var p: Vector3 = vero + avanti * (k * 70.0)
		fitta = maxf(fitta, meteo.densita_meteo(p.x - spinta.x, p.y, p.z - spinta.y) * (1.0 - 0.3 * k))
	_dentro.visible = fitta > 0.01
	if _dentro.visible:
		(_dentro.material_override as ShaderMaterial).set_shader_parameter(&"quanto", smoothstep(0.0, 0.9, fitta))
	if OS.has_environment("NUVOLE_CONTA"):
		print("NUVOLE sagome %d, schermi ridisegnati %.2f" % [n, schermi_ridisegnati])
