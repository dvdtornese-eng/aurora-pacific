class_name Pioggia
extends Node3D
## Pioggia vicino alla camera (una chiamata, `quante` quadratini in 2D sopra la scena) e tende di pioggia lontane (una chiamata, fino a 12
## teli). Tutto dipende da `Mondo.tempo`; il solo stato è la caduta in più presa volando veloce (zero a camera ferma).
## In più le goccioline sulla visuale (una chiamata, `GOCCIOLINE` quadratini piccoli): in cabina e fuori, quando piove.

const LATO := 60.0
const FINE_PIOGGIA := Vector2(750.0, 1500.0)   # quote fra cui la pioggia vicina sparisce: la base delle nuvole è a 650 m
const CADUTA := 34.0            # m/s: più della pioggia vera, si legge meglio
const SCIA := 0.036             # secondi di «otturatore»: in volo la riga deve leggersi anche da dietro l'aereo
const TENDE := 12
const GOCCIOLINE := 72
const COLONNE := 4                 # le tende stanno su una griglia 4x3 con uno scarto: ce n'è in ogni direzione
const STRISCE := 10                # ogni tenda è divisa così: colore e aria si calcolano a questi punti (tende.gdshader)
const FILE := 5
const GIRO := 8000.0            # le tende si ripetono ogni 8 km

var camera: Camera3D
var quante: int = 6000:
	set(v):
		quante = v
		if is_node_ready():
			_gocce.mesh = _maglia_gocce(v)
var tende_max: int = TENDE
var gocce: bool = true          # le righe vicine; false = solo le tende lontane

var _gocce := MeshInstance2D.new()
var _strato := CanvasLayer.new()
var _vista := CanvasLayer.new()       # le gocce sulla visuale: non le spegne la cabina
var _mat_vista: ShaderMaterial
var _tende: MeshInstance3D
var _mat: ShaderMaterial
var _mat_tende: ShaderMaterial
var _prima: Vector3 = Vector3.INF
var _vel: Vector3 = Vector3.ZERO
var _extra: float = 0.0


func _ready() -> void:
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://cielo/pioggia_vicina.gdshader")
	_mat.set_shader_parameter(&"lato", LATO)
	_strato.layer = -1          # sopra la scena 3D, sotto gli strumenti di bordo
	_strato.visible = false
	add_child(_strato)
	_gocce.material = _mat
	_gocce.mesh = _maglia_gocce(quante)
	_strato.add_child(_gocce)
	_mat_vista = ShaderMaterial.new()
	_mat_vista.shader = load("res://cielo/gocce_obiettivo.gdshader")
	_vista.layer = -1          # come le righe: sopra la scena, sotto gli strumenti
	_vista.visible = false
	add_child(_vista)
	var sulla_vista := MeshInstance2D.new()
	sulla_vista.material = _mat_vista
	sulla_vista.mesh = _maglia_gocce(GOCCIOLINE)
	_vista.add_child(sulla_vista)
	_mat_tende = ShaderMaterial.new()
	_mat_tende.shader = load("res://cielo/tende.gdshader")
	_mat_tende.render_priority = 2
	_tende = _istanza(_maglia_tende(), _mat_tende)


func _istanza(maglia: Mesh, mat: Material) -> MeshInstance3D:   # per le tende
	var m := MeshInstance3D.new()
	m.mesh = maglia
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)    # segue la camera: mai scartata
	m.visible = false
	add_child(m)
	return m


## posto di partenza della tenda `i` nel quadrato che si ripete: una cella della griglia, presa a salti perché anche le
## prime poche siano sparse
static func posto_tenda(i: int) -> Vector2:
	var cella: int = (i * 5) % TENDE
	return Vector2((cella % COLONNE + 0.2 + 0.6 * Fulmini.caso(i, 101)) / COLONNE,
			(cella / COLONNE + 0.2 + 0.6 * Fulmini.caso(i, 102)) / (TENDE / COLONNE)) * GIRO


## quadratini in 2D: in `vertex` il seme (x, y), in `uv` l'angolo (di lato -1/1, testa 0 o coda 1)
func _maglia_gocce(n: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var v: PackedVector2Array = []
	var uv: PackedVector2Array = []
	var indici: PackedInt32Array = []
	v.resize(n * 4)
	uv.resize(n * 4)
	indici.resize(n * 6)
	var angoli: Array[Vector2] = [Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 1), Vector2(1, 1)]
	var ordine: Array[int] = [0, 1, 2, 1, 3, 2]
	for i: int in n:
		var seme := Vector2(rng.randf(), rng.randf())
		for k: int in 4:
			v[i * 4 + k] = seme
			uv[i * 4 + k] = angoli[k]
		for k: int in 6:
			indici[i * 6 + k] = i * 4 + ordine[k]
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = indici
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_FLAG_USE_2D_VERTICES)
	return m


func _maglia_tende() -> ArrayMesh:
	var v: PackedVector3Array = []
	var indici: PackedInt32Array = []
	for i: int in TENDE:
		var primo: int = v.size()
		for r: int in FILE + 1:
			for k: int in STRISCE + 1:
				v.append(Vector3(2.0 * k / STRISCE - 1.0, float(r) / FILE, i))
		for r: int in FILE:
			for k: int in STRISCE:
				var qui: int = primo + r * (STRISCE + 1) + k
				var su: int = qui + STRISCE + 1
				indici.append_array([qui, qui + 1, su, qui + 1, su + 1, su])
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = indici
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func aggiorna(delta: float, tempo: float, livello: float, vento: Vector2, tinta: Color) -> void:
	# sopra le nuvole non piove: le righe si diradano salendo dentro lo strato
	var quota: float = Mondo.in_simulazione(camera.global_position).y if camera != null else 0.0
	var forza: float = smoothstep(1.35, 2.0, livello)
	var vicina: float = forza * (1.0 - smoothstep(FINE_PIOGGIA.x, FINE_PIOGGIA.y, quota))
	var piove: bool = forza > 0.01 and camera != null
	_strato.visible = piove and gocce and vicina > 0.01
	_vista.visible = piove and vicina > 0.01
	# da dentro un rovescio le tende lontane, fatte per quando piove dovunque, disegnerebbero altra pioggia dietro la parete
	_tende.visible = piove and Mondo.qui == 0.0
	if not piove:
		_prima = Vector3.INF
		return
	var c: Vector3 = Mondo.in_simulazione(camera.global_position)      # posizione vera: allo scatto dell'origine le gocce restano ferme
	# velocità della camera (un salto netto è un cambio di inquadratura, non volo)
	if _prima != Vector3.INF and delta > 0.0 and c.distance_to(_prima) < 400.0 * delta:
		_vel = _vel.lerp((c - _prima) / delta, minf(1.0, delta * 8.0))
	else:
		_vel = Vector3.ZERO
	_prima = c
	var piana: float = Vector2(_vel.x, _vel.z).length()
	_extra = fposmod(_extra + 0.6 * piana * delta, LATO)
	var caduta := Vector3(vento.x, -(CADUTA + 0.6 * piana), vento.y)
	var ancora: Vector3 = (c - Vector3(vento.x * tempo, -(CADUTA * tempo + _extra), vento.y * tempo)) / LATO
	_mat.set_shader_parameter(&"vista", camera.get_camera_projection() * Projection(Transform3D(camera.global_basis.inverse(), Vector3.ZERO)))
	_mat.set_shader_parameter(&"schermo", get_viewport().get_visible_rect().size)
	_mat.set_shader_parameter(&"tinta", tinta)
	_mat.set_shader_parameter(&"ancora", Vector3(fposmod(ancora.x, 1.0), fposmod(ancora.y, 1.0), fposmod(ancora.z, 1.0)))
	_mat.set_shader_parameter(&"davanti", -camera.global_basis.z * LATO * 0.34)
	_mat.set_shader_parameter(&"scia", (_vel - caduta) * SCIA)
	_mat.set_shader_parameter(&"quanta", vicina * (0.55 + 0.45 * smoothstep(2.0, 3.0, livello)))
	_mat_vista.set_shader_parameter(&"schermo", get_viewport().get_visible_rect().size)
	_mat_vista.set_shader_parameter(&"tempo", tempo)
	# in cabina il vetro è già bagnato (effetti/pioggia/gocce_vetro.gd): sopra se ne mettono meno
	_mat_vista.set_shader_parameter(&"quanta", vicina * (0.7 + 0.3 * smoothstep(2.0, 3.0, livello)) * (1.0 if gocce else 0.5))
	_mat_vista.set_shader_parameter(&"fuga", smoothstep(30.0, 140.0, piana))
	_mat_vista.set_shader_parameter(&"tinta", Vector3(tinta.r, tinta.g, tinta.b))
	_posa_tende(c, tempo, forza, livello, vento)


func _posa_tende(c: Vector3, tempo: float, forza: float, livello: float, vento: Vector2) -> void:
	var quanti: int = mini(tende_max, int(round(forza * (5.0 + 7.0 * smoothstep(2.0, 3.0, livello)))))
	var base: PackedVector4Array = []
	for i: int in TENDE:
		# posti sparsi ma ripetibili, portati dal vento
		var p: Vector2 = posto_tenda(i) + vento * tempo
		var x: float = c.x + fposmod(p.x - c.x + GIRO * 0.5, GIRO) - GIRO * 0.5
		var z: float = c.z + fposmod(p.y - c.z + GIRO * 0.5, GIRO) - GIRO * 0.5
		base.append(Vector4(x - Mondo.origine.x, z - Mondo.origine.z, 300.0 + 600.0 * Fulmini.caso(i, 103), forza if i < quanti else 0.0))
	_mat_tende.set_shader_parameter(&"base", base)
