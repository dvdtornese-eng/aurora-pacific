class_name Nuvole
extends Node3D
## Le nuvole del Pacifico. Due strade con la stessa disposizione e le stesse forme (meteo.gd):
##   volumetriche (ProfiloGrafico.nuvole_volumetriche, renderer Forward+): volume/;
##   a sagome cotte (telefoni, renderer Mobile): sagome/.
## In più, per il gioco: ombra delle nuvole (nuvole_ombra), densita(punto) e nubi_vicine(punto, raggio).

const MappaNuvole := preload("res://nuvole/meteo.gd")
const MARCIA := "res://nuvole/volume/effetto.gd"      # si carica solo se serve: nel browser le sue classi non esistono
const RISORSE := "res://nuvole/risorse/"
## i punti dell'immagine delle nuvole non sono mai più di così per ogni passo del profilo: Alto 520.000 (circa 910 x 570),
## qualunque sia lo schermo. Su un Mac Retina la metà dei pixel era un milione e trecentomila, e costava 29 ms
const PUNTI_PER_PASSO := 9300
const OMBRA_LATO := 256             # un periodo di 32 km: 125 m a punto
const OMBRA_AL_LARGO_DA := 520.0    # al largo si segna solo l'ombra delle nuvole da questo raggio in su

## le nuvole messe a mano per la vecchia isola di prova
@export var scenografia: bool = false

var meteo := MappaNuvole.new()
var _profilo: ProfiloGrafico
var _sgombro: float = MappaNuvole.SGOMBRO
var _camera: Camera3D
var _effetto: CompositorEffect       # MARCIA
var _componi: MeshInstance3D
var _sagome: Node3D
var _raggi := Raggi.new()            # raggi crepuscolari fra le nuvole lontane (cielo/raggi.gd)
var _texture: Array[Texture] = []    # tiene vive le texture passate alla scheda video
var _ombra_chiave := ""
static var _ombre: Array[Array] = []  # le ultime ombre disegnate, [chiave, immagine]: come MappaNuvole._fatti


func _ready() -> void:
	_raggi.meteo = meteo
	add_child(_raggi)
	Mondo.cambiato.connect(_aggiorna)


func imposta_camera(c: Camera3D) -> void:
	_camera = c
	_attacca()


func imposta_profilo(p: ProfiloGrafico) -> void:
	_profilo = p
	var volume: bool = p.nuvole_volumetriche and RenderingServer.get_current_rendering_method() == "forward_plus"
	if volume:
		_monta_volume()
	else:
		var via: String = "res://nuvole/sagome/sagome.gd"
		if ResourceLoader.exists(via):
			_sagome = (load(via) as GDScript).new()
			add_child(_sagome)
			_sagome.call(&"prepara", meteo, p)
	_attacca()
	_aggiorna()


## profilo e camera arrivano in un ordine qualsiasi: la camera si collega quando ci sono tutti e due
func _attacca() -> void:
	if _camera == null:
		return
	_raggi.camera = _camera
	if _sagome != null:
		_sagome.set(&"camera", _camera)
	if _effetto != null:
		var c: Compositor = _camera.compositor if _camera.compositor != null else Compositor.new()
		if not c.compositor_effects.has(_effetto):
			c.compositor_effects = c.compositor_effects + ([_effetto] as Array[CompositorEffect])
		_camera.compositor = c


func _monta_volume() -> void:
	_effetto = (load(MARCIA) as GDScript).new()
	_effetto.scala = _profilo.nuvole_scala
	_effetto.passi = _profilo.nuvole_passi
	_effetto.passi_luce = _profilo.nuvole_passi_luce
	_effetto.punti_massimi = _profilo.nuvole_passi * PUNTI_PER_PASSO
	_effetto.rid_base = _rid(_texture_3d(FileAccess.get_file_as_bytes(RISORSE + "rumore_base.bin"), 128, true))
	_effetto.rid_fine = _rid(_texture_3d(FileAccess.get_file_as_bytes(RISORSE + "rumore_fine.bin"), 32, false))
	_effetto.rid_forme = _rid(_texture_forme())
	var blu := Image.create_from_data(64, 64, false, Image.FORMAT_L8, FileAccess.get_file_as_bytes(RISORSE + "blu.bin"))
	_effetto.rid_blu = _rid(ImageTexture.create_from_image(blu))

	var materiale := ShaderMaterial.new()
	materiale.shader = load("res://nuvole/volume/componi.gdshader")
	materiale.render_priority = -100          # prima di fumi e scie, che si disegnano sopra
	var quadro := QuadMesh.new()
	quadro.size = Vector2(2, 2)
	_componi = MeshInstance3D.new()
	_componi.mesh = quadro
	_componi.material_override = materiale
	_componi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_componi.custom_aabb = AABB(Vector3(-1e6, -1e6, -1e6), Vector3(2e6, 2e6, 2e6))
	_componi.visible = false
	add_child(_componi)
	_effetto.al_cambio = _ricollega.bind(materiale)


func _ricollega(materiale: ShaderMaterial) -> void:
	for coppia: Array in [[&"nuvole", _effetto.fuori], [&"distanze", _effetto.fuori_dist]]:
		materiale.set_shader_parameter(coppia[0], null)
		materiale.set_shader_parameter(coppia[0], coppia[1])
	_componi.visible = true


func _rid(t: Texture) -> RID:
	_texture.append(t)
	return RenderingServer.texture_get_rd_texture(t.get_rid())


func _texture_3d(byte: PackedByteArray, lato: int, ridotti: bool) -> ImageTexture3D:
	var fette: Array[Image] = []
	var inizio: int = 0
	var n: int = lato
	while n > 0:
		for z: int in n:
			fette.append(Image.create_from_data(n, n, false, Image.FORMAT_L8, byte.slice(inizio, inizio + n * n)))
			inizio += n * n
		n = n >> 1 if ridotti else 0
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_L8, lato, lato, lato, ridotti, fette)
	return t


func _texture_forme() -> ImageTexture3D:
	var largo: int = MappaNuvole.NX * MappaNuvole.COLONNE
	var alto: int = MappaNuvole.NY
	var fondo: int = MappaNuvole.NZ * MappaNuvole.RIGHE
	var volume: PackedByteArray = MappaNuvole.forme_intere()
	var fette: Array[Image] = []
	for z: int in fondo:
		fette.append(Image.create_from_data(largo, alto, false, Image.FORMAT_RG8, volume.slice(z * largo * alto * 2, (z + 1) * largo * alto * 2)))
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RG8, largo, alto, fondo, false, fette)
	return t


func _aggiorna() -> void:
	if _profilo == null:
		return
	meteo.scenografia = scenografia
	var nuova: bool = meteo.genera(Mondo.livello, Mondo.vento)
	if _effetto != null:
		if nuova:
			meteo.prepara_scheda()
			_effetto.rid_mappa = RenderingServer.texture_get_rd_texture(meteo.texture.get_rid())
			_effetto.rid_distanze = RenderingServer.texture_get_rd_texture(meteo.distanze.get_rid())
			_effetto.metti_nuvole(meteo.dati.to_byte_array(), meteo.cima_massima)
		_effetto.strato = meteo.strato
		_effetto.sole = Mondo.direzione_sole()
	var chiave: String = "%d %s" % [int(Mondo.livello * 20.0), Mondo.direzione_sole().snapped(Vector3.ONE * 0.02)]
	if _profilo.ombra_nuvole and (nuova or chiave != _ombra_chiave):
		_ombra_chiave = chiave
		_metti_ombra("%s %s %s %d" % [chiave, Mondo.vento, scenografia, int(MappaNuvole.sgombro())])
	if _sagome != null:
		_sagome.call(&"rigenera", nuova)
	_raggi.rigenera()
	_segui()


func _process(_delta: float) -> void:
	if _profilo != null:
		_segui()


## spostamento del vento: tutto quello che cambia nel tempo
func spostamento() -> Vector2:
	return Mondo.vento * Mondo.tempo


func _segui() -> void:
	# una missione in cui ci si nasconde (o la prima dopo) cambia il raggio sgombro: si ridisegna tutto
	if MappaNuvole.sgombro() != _sgombro:
		_sgombro = MappaNuvole.sgombro()
		_ombra_chiave = ""
		_aggiorna()
		return
	var s: Vector2 = spostamento()
	var o: Vector3 = Mondo.origine
	if _effetto != null:
		_effetto.spostamento = s - Vector2(o.x, o.z)      # la marcia lavora con la posizione di scena
		_effetto.sgombro = _sgombro
	RenderingServer.global_shader_parameter_set(&"nuvole_ombra_rettangolo", rettangolo_ombra())


## il quadro delle ombre (un periodo e mezzo) attorno alla camera, in coordinate vere: x, z, lati
func rettangolo_ombra() -> Vector4:
	var s: Vector2 = spostamento()
	var p: float = MappaNuvole.PERIODO
	var qui: Vector3 = Mondo.in_simulazione(_camera.global_position) if _camera != null and _camera.is_inside_tree() else Mondo.origine
	var centro: Vector2 = s + Vector2(roundf((qui.x - s.x) / p), roundf((qui.z - s.y) / p)) * p
	return Vector4(centro.x - 0.75 * p, centro.y - 0.75 * p, 1.5 * p, 1.5 * p)


func _metti_ombra(chiave: String) -> void:
	var i: int = _ombre.find_custom(func(o: Array) -> bool: return o[0] == chiave)
	var questa: Array = _ombre.pop_at(i) if i >= 0 else [chiave, _disegna_ombra()]
	_ombre.push_front(questa)
	_ombre.resize(mini(_ombre.size(), MappaNuvole.RICORDATI))
	Mondo.mappa(&"nuvole_ombra", ImageTexture.create_from_image(questa[1]))


## ogni nuvola lascia a terra la sua impronta, spostata dalla parte opposta al sole
func _disegna_ombra() -> Image:
	var sole: Vector3 = Mondo.direzione_sole()
	var verso := Vector2(sole.x, sole.z) / maxf(sole.y, 0.18)
	var passo: float = MappaNuvole.PERIODO / OMBRA_LATO
	var spessore := PackedFloat32Array()
	spessore.resize(OMBRA_LATO * OMBRA_LATO)
	spessore.fill(meteo.strato * 2.2)
	# senza nuvole sopra, niente chiazze d'ombra a terra (rosso): resta solo quella uniforme del cielo coperto. Le nuvole al
	# largo però l'ombra sul mare ce l'hanno: sta nel verde, e la legge solo il mare oltre il raggio sgombro (mare.gdshader)
	var al_largo: bool = MappaNuvole.sgombro() > 0.0
	var lontano := spessore.duplicate()
	for n: Dictionary in meteo.nuvole:
		var r: float = n["raggio"]
		if al_largo and r < OMBRA_AL_LARGO_DA:
			continue
		var c: Vector2 = (n["centro"] as Vector2) - verso * (MappaNuvole.BASE + float(n["alta"]) * 0.35)
		var impronta: Array = meteo.forme[int(n["forma"])]["impronta"]
		var specchio: float = n["specchio"]
		var forza: float = (0.5 + float(n["alta"]) * 0.0022) * float(n["densa"])
		# quattro assaggi per punto (due colonne per due righe): l'orlo dell'ombra viene morbido. Le colonne della forma sono le
		# stesse per ogni riga: si cercano una volta. FUORI è un bit che in una riga della forma, larga 20, è sempre spento
		const FUORI := 1 << 30
		var x0: int = floori((c.x - r) / passo)
		var colonne := PackedInt32Array()
		for x: int in range(x0 * 2, (floori((c.x + r) / passo) + 1) * 2):
			var lx: float = ((x * 0.5 + 0.25) * passo - c.x) / r * specchio
			colonne.append(1 << int((lx * 0.5 + 0.5) * 20.0) if absf(lx) < 1.0 else FUORI)
		for y: int in range(floori((c.y - r) / passo), floori((c.y + r) / passo) + 1):
			var l0: float = ((y + 0.25) * passo - c.y) / r
			var l1: float = ((y + 0.75) * passo - c.y) / r
			var r0: int = int(impronta[int((l0 * 0.5 + 0.5) * 20.0)]) if absf(l0) < 1.0 else 0
			var r1: int = int(impronta[int((l1 * 0.5 + 0.5) * 20.0)]) if absf(l1) < 1.0 else 0
			if r0 | r1 == 0:
				continue
			var riga: int = posmod(y, OMBRA_LATO) * OMBRA_LATO
			for k: int in range(0, colonne.size(), 2):
				var due: int = colonne[k] | colonne[k + 1]
				if (r0 | r1) & due == 0:
					continue
				var quanti: int = int(r0 & colonne[k] != 0) + int(r0 & colonne[k + 1] != 0) + int(r1 & colonne[k] != 0) + int(r1 & colonne[k + 1] != 0)
				lontano[riga + posmod(x0 + (k >> 1), OMBRA_LATO)] += forza * quanti / 4.0
	if not al_largo:
		spessore = lontano
	var out := PackedByteArray()
	out.resize(OMBRA_LATO * OMBRA_LATO * 2)
	for i: int in OMBRA_LATO * OMBRA_LATO:
		out[i * 2] = int(255.0 * (0.12 + 0.88 * exp(-spessore[i])))
		out[i * 2 + 1] = int(255.0 * (0.12 + 0.88 * exp(-lontano[i])))
	var uno := Image.create_from_data(OMBRA_LATO, OMBRA_LATO, false, Image.FORMAT_RG8, out)
	# il periodo ripetuto su un quadrato una volta e mezzo, così attorno all'origine non ci sono mai bordi
	var lato: int = OMBRA_LATO * 3 / 2
	var tutto := Image.create_empty(lato, lato, false, Image.FORMAT_RG8)
	# il quadro parte da -0,75 periodi: l'immagine va messa un quarto di periodo indietro, e ripetuta
	for y: int in [-OMBRA_LATO / 4, OMBRA_LATO * 3 / 4]:
		for x: int in [-OMBRA_LATO / 4, OMBRA_LATO * 3 / 4]:
			tutto.blit_rect(uno, Rect2i(0, 0, OMBRA_LATO, OMBRA_LATO), Vector2i(x, y))
	return tutto


## densità delle nuvole in un punto vero (0 fuori, 1 nel cuore): per scuotere l'aereo, il velo in cabina e l'IA.
## Stessa forma della marcia in volume/marcia.comp, senza le increspature fini.
func densita(punto: Vector3) -> float:
	var s: Vector2 = spostamento()
	var x: float = punto.x - s.x
	var z: float = punto.z - s.y
	var y: float = punto.y
	var d: float = meteo.densita_meteo(x, y, z)
	if d > 0.0 and MappaNuvole.sgombro() > 0.0 and _camera != null and _camera.is_inside_tree():
		var occhio: Vector3 = Mondo.in_simulazione(_camera.global_position)
		d *= smoothstep(MappaNuvole.SGOMBRO_DA, MappaNuvole.SGOMBRO_A, Vector2(punto.x - occhio.x, punto.z - occhio.z).length())
	if meteo.strato > 0.0 and y > 850.0 and y < 1750.0:
		var h: float = (y - 850.0) / 900.0
		var sp: float = smoothstep(0.0, 0.2, h) * (1.0 - smoothstep(0.35, 1.0, h))
		var n: float = meteo.rumore(Vector3(x, y * 2.3, z) / 4600.0) + (meteo.rumore(Vector3(x, y * 1.5, z) / 1500.0) - 0.5) * 0.3
		d = maxf(d, clampf((sp * meteo.strato * 1.35 - (1.0 - n) * 0.85) * 2.2, 0.0, 1.0) * 0.55)
	return d


## le nuvole vicine in cui ci si può nascondere: centro vero (x, y, z) e raggio della massa più grossa, dalla più vicina
func nubi_vicine(p: Vector3, raggio: float) -> Array[Vector4]:
	var s: Vector2 = spostamento()
	var trovate: Array[Vector4] = []
	for n: Dictionary in meteo.nuvole:
		var r: float = n["raggio"]
		var rel: Vector2 = MappaNuvole.giro((n["centro"] as Vector2) + s - Vector2(p.x, p.z))
		if rel.length() > raggio + r:
			continue
		if float(n["densa"]) < 0.99:
			continue        # in uno sbuffo velato non ci si nasconde
		var forma: Dictionary = meteo.forme[int(n["forma"])]
		var g: Array = forma["gobbe"][0]
		# un poco sopra il piede, che è sfrangiato
		var su: float = clampf(float(g[1]) / float(forma["aspetto"]), 0.3, 0.7)
		var cuore := Vector3(p.x + rel.x + float(g[0]) * float(n["specchio"]) * r,
			MappaNuvole.BASE + su * float(n["alta"]), p.z + rel.y + float(g[2]) * r)
		var grande: float = float(g[3]) * r
		if cuore.distance_to(p) <= raggio + grande:
			trovate.append(Vector4(cuore.x, cuore.y, cuore.z, grande))
	trovate.sort_custom(func(a: Vector4, b: Vector4) -> bool:
		return Vector3(a.x, a.y, a.z).distance_squared_to(p) < Vector3(b.x, b.y, b.z).distance_squared_to(p))
	return trovate
