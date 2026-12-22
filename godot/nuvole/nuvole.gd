class_name Nuvole
extends Node3D
## Le nuvole del Pacifico. Due strade con la stessa disposizione (meteo.gd):
##   volumetriche (ProfiloGrafico.nuvole_volumetriche, renderer Forward+): volume/;
##   a sagome cotte (telefoni, renderer Mobile): sagome/.
## In più: ombra delle nuvole (nuvole_ombra) e densita(punto) per il gioco.

const MappaNuvole := preload("res://nuvole/meteo.gd")
const MarciaNuvole := preload("res://nuvole/volume/effetto.gd")
const RISORSE := "res://nuvole/risorse/"
const OMBRA_LATO := 256             # un periodo di 32 km: 125 m a punto
const OMBRA_QUOTE: Array[float] = [900.0, 1300.0, 1900.0, 3000.0, 4900.0]
const OMBRA_SPESSORI: Array[float] = [350.0, 500.0, 800.0, 1500.0, 1800.0]

var meteo := MappaNuvole.new()
var _profilo: ProfiloGrafico
var _camera: Camera3D
var _effetto: MarciaNuvole
var _componi: MeshInstance3D
var _sagome: Node3D
var _base := PackedByteArray()       # 128^3 (più i livelli ridotti)
var _fine := PackedByteArray()
var _texture: Array[Texture] = []    # tiene vive le texture passate alla scheda video
var _ombra_chiave := ""


func _ready() -> void:
	_base = FileAccess.get_file_as_bytes(RISORSE + "rumore_base.bin")
	_fine = FileAccess.get_file_as_bytes(RISORSE + "rumore_fine.bin")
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
	if _sagome != null:
		_sagome.set(&"camera", _camera)
	if _effetto != null:
		var c: Compositor = _camera.compositor if _camera.compositor != null else Compositor.new()
		if not c.compositor_effects.has(_effetto):
			c.compositor_effects = c.compositor_effects + ([_effetto] as Array[CompositorEffect])
		_camera.compositor = c


func _monta_volume() -> void:
	_effetto = MarciaNuvole.new()
	_effetto.scala = _profilo.nuvole_scala
	_effetto.passi = _profilo.nuvole_passi
	_effetto.passi_luce = _profilo.nuvole_passi_luce
	_effetto.rid_base = _rid(_texture_3d(_base, 128, true))
	_effetto.rid_fine = _rid(_texture_3d(_fine, 32, false))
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


func _aggiorna() -> void:
	if _profilo == null:
		return
	var nuova: bool = meteo.genera(Mondo.livello, Mondo.vento)
	if _effetto != null:
		_effetto.rid_meteo = RenderingServer.texture_get_rd_texture(meteo.texture.get_rid())
		_effetto.strato = meteo.strato
		_effetto.sole = Mondo.direzione_sole()
	var chiave: String = "%d %s" % [int(Mondo.livello * 20.0), Mondo.direzione_sole().snapped(Vector3.ONE * 0.02)]
	if _profilo.ombra_nuvole and (nuova or chiave != _ombra_chiave):
		_ombra_chiave = chiave
		_disegna_ombra()
	if _sagome != null:
		_sagome.call(&"rigenera", nuova)
	_segui()


func _process(_delta: float) -> void:
	if _profilo != null:
		_segui()


## spostamento del vento: tutto quello che cambia nel tempo
func spostamento() -> Vector2:
	return Mondo.vento * Mondo.tempo


func _segui() -> void:
	var s: Vector2 = spostamento()
	var o: Vector3 = Mondo.origine
	if _effetto != null:
		_effetto.spostamento = s - Vector2(o.x, o.z)      # la marcia lavora con la posizione di scena
	RenderingServer.global_shader_parameter_set(&"nuvole_ombra_rettangolo", rettangolo_ombra())


## il quadro delle ombre (un periodo e mezzo) attorno alla camera, in coordinate vere: x, z, lati
func rettangolo_ombra() -> Vector4:
	var s: Vector2 = spostamento()
	var p: float = MappaNuvole.PERIODO
	var qui: Vector3 = Mondo.in_simulazione(_camera.global_position) if _camera != null and _camera.is_inside_tree() else Mondo.origine
	var centro: Vector2 = s + Vector2(roundf((qui.x - s.x) / p), roundf((qui.z - s.y) / p)) * p
	return Vector4(centro.x - 0.75 * p, centro.y - 0.75 * p, 1.5 * p, 1.5 * p)


func _disegna_ombra() -> void:
	var sole: Vector3 = Mondo.direzione_sole()
	var verso := Vector2(sole.x, sole.z) / maxf(sole.y, 0.18)
	var passo: float = MappaNuvole.PERIODO / OMBRA_LATO
	var scala: float = MappaNuvole.LATO / MappaNuvole.PERIODO
	var maschera: int = MappaNuvole.LATO - 1
	var dati: PackedByteArray = meteo.dati
	var out := PackedByteArray()
	out.resize(OMBRA_LATO * OMBRA_LATO)
	for y: int in OMBRA_LATO:
		var wz: float = -0.75 * MappaNuvole.PERIODO + (y + 0.5) * passo
		for x: int in OMBRA_LATO:
			var wx: float = -0.75 * MappaNuvole.PERIODO + (x + 0.5) * passo
			var od: float = meteo.strato * 2.2
			for k: int in 5:
				var h: float = OMBRA_QUOTE[k]
				var i: int = ((floori((wz + verso.y * h) * scala) & maschera) * MappaNuvole.LATO + (floori((wx + verso.x * h) * scala) & maschera)) * 4
				if dati[i] > 40 and MappaNuvole.FONDO + dati[i + 1] * (MappaNuvole.CIELO - MappaNuvole.FONDO) / 255.0 > h:
					od += (dati[i] - 40) / 215.0 * OMBRA_SPESSORI[k] * 0.0022
			out[y * OMBRA_LATO + x] = int(255.0 * (0.12 + 0.88 * exp(-od)))
	var uno := Image.create_from_data(OMBRA_LATO, OMBRA_LATO, false, Image.FORMAT_L8, out)
	# il periodo ripetuto su un quadrato una volta e mezzo, così attorno all'origine non ci sono mai bordi
	var lato: int = OMBRA_LATO * 3 / 2
	var tutto := Image.create_empty(lato, lato, false, Image.FORMAT_L8)
	for y: int in 2:
		for x: int in 2:
			tutto.blit_rect(uno, Rect2i(0, 0, OMBRA_LATO, OMBRA_LATO), Vector2i(x, y) * OMBRA_LATO)
	Mondo.mappa(&"nuvole_ombra", ImageTexture.create_from_image(tutto))


## densità delle nuvole in un punto vero (0 fuori, 1 nel cuore): per scuotere l'aereo, il velo in cabina e l'IA.
## Stessa forma della marcia in volume/marcia.comp, senza le increspature fini.
func densita(punto: Vector3) -> float:
	var s: Vector2 = spostamento()
	var x: float = punto.x - s.x
	var z: float = punto.z - s.y
	var y: float = punto.y
	var w: Vector3 = meteo.leggi(x, z)
	var d: float = 0.0
	if w.x > 0.003 and y > MappaNuvole.BASE - 30.0 and y < w.y:
		var hr: float = clampf((y - MappaNuvole.BASE) / maxf(w.y - MappaNuvole.BASE, 120.0), 0.0, 1.0)
		var profilo: float = smoothstep(-15.0, 70.0, y - MappaNuvole.BASE) * (1.0 - smoothstep(lerpf(0.55, 0.82, smoothstep(2400.0, 4200.0, w.y)), 1.0, hr))
		var forma: float = w.x * (0.25 + 0.75 * profilo) * smoothstep(0.0, 0.12, profilo)
		var n: float = rumore(Vector3(x, y, z) / 2100.0)
		n = clampf(n + (rumore(Vector3(z, y, x) / 714.0 + Vector3(0.37, 0.11, 0.71)) - 0.5) * 0.38, 0.0, 1.0)
		d = clampf((forma * 1.28 - (1.0 - n) * 0.95) * 3.4, 0.0, 1.0)
	if meteo.strato > 0.0 and y > 850.0 and y < 1750.0:
		var h: float = (y - 850.0) / 900.0
		var sp: float = smoothstep(0.0, 0.2, h) * (1.0 - smoothstep(0.35, 1.0, h))
		var n: float = rumore(Vector3(x, y * 2.3, z) / 4600.0) + (rumore(Vector3(x, y * 1.5, z) / 1500.0) - 0.5) * 0.3
		d = maxf(d, clampf((sp * meteo.strato * 1.35 - (1.0 - n) * 0.85) * 2.2, 0.0, 1.0) * 0.55)
	var basso: float = 5750.0 - 1900.0 * w.z * w.z
	if w.z > 0.003 and y > basso:
		var sp: float = smoothstep(basso, basso + 420.0, y) * (1.0 - smoothstep(5720.0, 5960.0, y))
		var n: float = rumore(Vector3(x / 3900.0, y / 800.0, z / 2400.0))
		d = maxf(d, clampf((w.z * 1.75 * sp - (1.0 - n) * 1.0) * 1.7, 0.0, 1.0) * 0.24)
	return d


## il rumore base letto dal processore come lo legge la scheda video (trilineare, ripetuto)
func rumore(p: Vector3) -> float:
	var q: Vector3 = p * 128.0 - Vector3(0.5, 0.5, 0.5)
	var i := Vector3i(q.floor())
	var f: Vector3 = q - q.floor()
	var tot: float = 0.0
	for k: int in 8:
		var o := Vector3i(k & 1, (k >> 1) & 1, k >> 2)
		var c := Vector3i((i.x + o.x) & 127, (i.y + o.y) & 127, (i.z + o.z) & 127)
		var peso: float = (f.x if o.x == 1 else 1.0 - f.x) * (f.y if o.y == 1 else 1.0 - f.y) * (f.z if o.z == 1 else 1.0 - f.z)
		tot += _base[c.z * 16384 + c.y * 128 + c.x] * peso
	return tot / 255.0
