class_name FisicaRottami
extends RefCounted
## I pezzi degli aerei che toccano qualcosa, con la fisica di Jolt (Davide, 24/12: «dove sta tutta la jolt-physics?»). In aria ogni pezzo
## segue la sua formula (moto.gd) e non costa niente; un attimo prima dell'acqua, della terra o di una nave diventa un corpo rigido con la
## stessa posizione, velocità e rotazione, e da lì rimbalza, striscia, galleggia e affonda. Solo da vedere: la partita non ne sa niente.
##   nuovo(...) -> Corpo       un pezzo (o un'ala intera) diventa un corpo; null se i posti sono finiti
##   passo()                   a ogni passo della fisica: terreno sotto i pezzi, navi che si muovono, acqua, chi ha finito
##   colpi                     dove hanno toccato in questo passo: [posizione, raggio, è terra], li svuota chi li disegna
## Si parla col server, senza nodi: il motore del browser non ha RigidBody3D (strumenti/web/motore). Coordinate VERE.

const TERRA: int = 1                     ## gli strati di project.godot, più l'acqua
const NAVI: int = 2
const ROTTAMI: int = 4
const ACQUA: int = 8
const POSTI_MAX: int = 16                ## quanti ne sa disegnare lo shader per ogni modello
const POSTI_TELEFONO: int = 8
const CELLA: float = 64.0                ## m: il terreno si prepara a riquadri, solo dove c'è un pezzo
const MAGLIE: int = 8                    ## lati di ogni riquadro
const FONDO: float = -4.0                ## m: più giù di così un pezzo affondato non si vede
const GALLEGGIA: float = 5.0             ## s, più un po' a caso
const RESTA: float = 12.0                ## s fermo a terra o su un ponte prima di sparire
const SPARISCE: float = 0.8
const AL_MASSIMO: float = 26.0           ## s: nessun corpo vive di più

class Corpo:
	extends RefCounted
	var rid: RID
	var forma: RID
	var chi: int                         ## il numero dello scoppio (Rottami)
	var pezzo: int
	var raggio: float
	var massa: float
	var nato: float
	var toccato: float = INF             ## quando ha toccato la prima volta
	var in_acqua: float = INF            ## quando ha smesso di rimbalzare e galleggia
	var tocchi: int = 0
	var vel: Vector3
	var prima: Transform3D
	var adesso: Transform3D
	var scala: float = 1.0
	var caso: float

var posti: int = POSTI_MAX
var spazio: RID
var quota: Callable                      ## (x, z) -> quota vera del terreno, anche sotto il mare
var navi: Callable                       ## () -> Array[Nave] in scena
var corpi: Array[Corpo] = []
var colpi: Array[Array] = []
var _celle: Dictionary[Vector2i, Array] = {}     ## riquadro -> [corpo dell'acqua, corpo della terra o RID()]
var _forma_acqua: RID
var _forme_terra: Array[RID] = []
var _scafi: Dictionary[int, Array] = {}          ## nave -> [Nave, corpo, forma dello scafo, forma di ciò che sta sopra]
var _conta: int = 0


## senza Jolt (un motore compilato senza) i pezzi restano com'erano, con la formula fino in fondo
static func c_e() -> bool:
	return ClassDB.class_exists(&"JoltPhysicsServer3D")


func nuovo(chi: int, pezzo: int, posa: Transform3D, vel: Vector3, gira: Vector3, scatola: AABB, raggio: float, frena: float, caso: float) -> Corpo:
	if not spazio.is_valid() or (corpi.size() >= posti and not _fai_posto()):
		return null
	var c: Corpo = Corpo.new()
	c.chi = chi
	c.pezzo = pezzo
	c.raggio = raggio
	c.caso = caso
	c.nato = Mondo.tempo
	c.vel = vel
	c.prima = posa
	c.adesso = posa
	var mezzi: Vector3 = (scatola.size * 0.5).max(Vector3.ONE * 0.12)
	c.massa = clampf(mezzi.x * mezzi.y * mezzi.z * 160.0, 15.0, 900.0)
	c.forma = PhysicsServer3D.box_shape_create()
	PhysicsServer3D.shape_set_data(c.forma, mezzi)
	c.rid = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(c.rid, PhysicsServer3D.BODY_MODE_RIGID)
	PhysicsServer3D.body_add_shape(c.rid, c.forma, Transform3D(Basis.IDENTITY, scatola.get_center()))
	PhysicsServer3D.body_set_collision_layer(c.rid, ROTTAMI)
	PhysicsServer3D.body_set_collision_mask(c.rid, TERRA | NAVI | ACQUA)
	for q: Array in [[PhysicsServer3D.BODY_PARAM_MASS, c.massa], [PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, frena], [PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, 0.4],
			[PhysicsServer3D.BODY_PARAM_LINEAR_DAMP_MODE, PhysicsServer3D.BODY_DAMP_MODE_REPLACE], [PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP_MODE, PhysicsServer3D.BODY_DAMP_MODE_REPLACE],
			[PhysicsServer3D.BODY_PARAM_FRICTION, 0.9], [PhysicsServer3D.BODY_PARAM_BOUNCE, 0.0]]:
		PhysicsServer3D.body_set_param(c.rid, q[0], q[1])
	PhysicsServer3D.body_set_enable_continuous_collision_detection(c.rid, true)
	PhysicsServer3D.body_set_state(c.rid, PhysicsServer3D.BODY_STATE_TRANSFORM, posa)
	PhysicsServer3D.body_set_space(c.rid, spazio)
	PhysicsServer3D.body_set_state(c.rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, vel)
	PhysicsServer3D.body_set_state(c.rid, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, gira.limit_length(20.0))
	corpi.append(c)
	_sotto(posa.origin, vel)
	_navi_vicine()
	return c


# chi galleggia o sta fermo da più tempo lascia il posto; chi vola ancora no
func _fai_posto() -> bool:
	var via: Corpo = null
	for c: Corpo in corpi:
		if Mondo.tempo - minf(c.toccato, c.in_acqua) > 2.0 and (via == null or c.toccato < via.toccato):
			via = c
	if via != null:
		_togli(via)
	return via != null


func lascia(c: Corpo) -> void:
	_togli(c)
	if corpi.is_empty():
		_smonta()


func _togli(c: Corpo) -> void:
	PhysicsServer3D.free_rid(c.rid)
	PhysicsServer3D.free_rid(c.forma)
	corpi.erase(c)


func passo() -> void:
	if corpi.is_empty():
		return
	_conta += 1
	if _conta % 20 == 0:
		_navi_vicine()
	for s: Array in _scafi.values():
		var n: Nave = s[0]
		PhysicsServer3D.body_set_state(s[1], PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(n.assetto), n.pos))
	for c: Corpo in corpi.duplicate():
		_muovi(c)
	if corpi.is_empty():
		_smonta()


func _muovi(c: Corpo) -> void:
	c.prima = c.adesso
	c.adesso = PhysicsServer3D.body_get_state(c.rid, PhysicsServer3D.BODY_STATE_TRANSFORM)
	var vel: Vector3 = PhysicsServer3D.body_get_state(c.rid, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY)
	var p: Vector3 = c.adesso.origin
	if not p.is_finite() or p.y < FONDO or Mondo.tempo - c.nato > AL_MASSIMO or c.nato > Mondo.tempo + 0.1:
		_togli(c)
		return
	_sotto(p, vel)
	var sul_mare: bool = float(quota.call(p.x, p.z)) < 0.0 and p.y < c.raggio + 1.5
	if vel.y - c.vel.y > 1.5:                    # la caduta si è interrotta: ha toccato
		c.tocchi += 1
		c.toccato = minf(c.toccato, Mondo.tempo)
		if c.tocchi <= 3 and (sul_mare or p.y < float(quota.call(p.x, p.z)) + c.raggio + 1.5):
			colpi.append([p, c.raggio * (1.0 if c.tocchi == 1 else 0.6), not sul_mare])
	c.vel = vel
	if c.in_acqua < INF:
		_galleggia(c, p)
	elif sul_mare and c.toccato < INF and (c.tocchi >= 3 or vel.length() < 7.0 or Mondo.tempo - c.toccato > 2.0):
		c.in_acqua = Mondo.tempo
		PhysicsServer3D.body_set_collision_mask(c.rid, TERRA | NAVI)
		PhysicsServer3D.body_set_param(c.rid, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, 1.5)
		PhysicsServer3D.body_set_param(c.rid, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, 1.3)
		PhysicsServer3D.body_set_state(c.rid, PhysicsServer3D.BODY_STATE_CAN_SLEEP, false)
	elif Mondo.tempo - c.toccato > RESTA:
		c.scala = 1.0 - (Mondo.tempo - c.toccato - RESTA) / SPARISCE
		if c.scala <= 0.02:
			_togli(c)


# l'acqua lo spinge in su quanto è immerso; dopo un po' si riempie e va giù
func _galleggia(c: Corpo, p: Vector3) -> void:
	var pieno: float = smoothstep(0.0, 3.0, Mondo.tempo - c.in_acqua - GALLEGGIA * (0.7 + c.caso))
	var spinta: float = clampf((0.12 - p.y) / 0.35, 0.0, 1.0) * lerpf(1.7, 0.72, pieno)
	PhysicsServer3D.body_apply_central_force(c.rid, Vector3.UP * (c.massa * 9.8 * spinta))


## dove si vede adesso, fra i due ultimi passi della fisica
func posa(c: Corpo) -> Transform3D:
	return c.prima.interpolate_with(c.adesso, clampf(Engine.get_physics_interpolation_fraction(), 0.0, 1.0))


# il terreno sotto un pezzo e dove sta andando: un riquadro d'acqua, e la terra se ce n'è
func _sotto(p: Vector3, vel: Vector3) -> void:
	for q: Vector3 in [p, p + vel * 0.25]:
		var qui: Vector2i = Vector2i(floori(q.x / CELLA), floori(q.z / CELLA))
		if not _celle.has(qui):
			_celle[qui] = _cella(qui)


func _cella(qui: Vector2i) -> Array:
	if not _forma_acqua.is_valid():
		_forma_acqua = PhysicsServer3D.box_shape_create()
		PhysicsServer3D.shape_set_data(_forma_acqua, Vector3(CELLA * 0.5, 5.0, CELLA * 0.5))
	var da: Vector2 = Vector2(qui) * CELLA
	var acqua: RID = _fermo(_forma_acqua, Vector3(da.x + CELLA * 0.5, -5.0, da.y + CELLA * 0.5), ACQUA, 0.45, 0.42)
	var asciutto: bool = false
	for i: int in 9:
		asciutto = asciutto or float(quota.call(da.x + CELLA * 0.5 * (i % 3), da.y + CELLA * 0.5 * floorf(i / 3.0))) > FONDO
	if not asciutto:
		return [acqua, RID()]
	var quote: PackedVector3Array = []
	var lato: float = CELLA / MAGLIE
	for z: int in MAGLIE + 1:
		for x: int in MAGLIE + 1:
			quote.append(Vector3(x * lato, quota.call(da.x + x * lato, da.y + z * lato), z * lato))
	var facce: PackedVector3Array = []
	for z: int in MAGLIE:
		for x: int in MAGLIE:
			var a: int = z * (MAGLIE + 1) + x
			var b: int = a + MAGLIE + 1
			facce.append_array([quote[a], quote[a + 1], quote[b], quote[a + 1], quote[b + 1], quote[b]])
	var forma: RID = PhysicsServer3D.concave_polygon_shape_create()
	PhysicsServer3D.shape_set_data(forma, {"faces": facce, "backface_collision": true})
	_forme_terra.append(forma)
	return [acqua, _fermo(forma, Vector3(da.x, 0.0, da.y), TERRA, 0.8, 0.3)]


func _fermo(forma: RID, dove: Vector3, strato: int, attrito: float, rimbalzo: float) -> RID:
	var b: RID = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
	PhysicsServer3D.body_add_shape(b, forma)
	PhysicsServer3D.body_set_collision_layer(b, strato)
	PhysicsServer3D.body_set_collision_mask(b, 0)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, attrito)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_BOUNCE, rimbalzo)
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis.IDENTITY, dove))
	PhysicsServer3D.body_set_space(b, spazio)
	return b


## la nave su cui può finire un pezzo che arriva lì; null se è mare aperto
func nave_a(p: Vector3, margine: float) -> Nave:
	for n: Nave in navi.call():
		var q: Vector3 = n.dentro(p)
		if absf(q.x) < n.baglio() * 0.5 + margine and absf(q.z) < n.lunga() * 0.5 + margine:
			return n
	return null


# le navi vicine ai pezzi: lo scafo fino al ponte e, sopra, l'isola o la plancia (le stesse scatole di Nave.taglia)
func _navi_vicine() -> void:
	var servono: Dictionary[int, bool] = {}
	for n: Nave in navi.call():
		for c: Corpo in corpi:
			if n.pos.distance_squared_to(c.adesso.origin) < pow(n.lunga() * 0.5 + 90.0, 2.0):
				servono[n.id] = true
				if not _scafi.has(n.id):
					_scafi[n.id] = _scafo(n)
				break
	for id: int in _scafi.keys():
		if not servono.has(id):
			_via_scafo(id)


func _scafo(n: Nave) -> Array:
	var l: float = n.lunga() * 0.5
	var s: float = n.baglio() * 0.5
	var ponte: float = n.ponte()
	var porta: bool = n.classe == &"portaerei"
	var su: AABB = AABB(Vector3(s * 0.5, ponte, -l * 0.15), Vector3(s * 0.5, n.alta() - ponte, l * 0.27)) if porta \
			else AABB(Vector3(-s * 0.55, ponte, -l * 0.5), Vector3(s * 1.1, maxf(n.alta() * 0.75 - ponte, 1.0), l * 0.9))
	var b: RID = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_KINEMATIC)
	var forme: Array[RID] = []
	for box: AABB in [AABB(Vector3(-s, -Nave.IMMERSIONE, -l), Vector3(s * 2.0, ponte + Nave.IMMERSIONE, l * 2.0)), su]:
		var f: RID = PhysicsServer3D.box_shape_create()
		PhysicsServer3D.shape_set_data(f, (box.size * 0.5).abs())
		PhysicsServer3D.body_add_shape(b, f, Transform3D(Basis.IDENTITY, box.get_center()))
		forme.append(f)
	PhysicsServer3D.body_set_collision_layer(b, NAVI)
	PhysicsServer3D.body_set_collision_mask(b, 0)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_FRICTION, 0.6)
	PhysicsServer3D.body_set_param(b, PhysicsServer3D.BODY_PARAM_BOUNCE, 0.35)
	PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, Transform3D(Basis(n.assetto), n.pos))
	PhysicsServer3D.body_set_space(b, spazio)
	return [n, b, forme[0], forme[1]]


func _via_scafo(id: int) -> void:
	for r: RID in _scafi[id].slice(1):
		PhysicsServer3D.free_rid(r)
	_scafi.erase(id)


# finiti i pezzi non resta niente: né terreno né navi
func _smonta() -> void:
	for id: int in _scafi.keys():
		_via_scafo(id)
	for c: Array in _celle.values():
		for r: RID in c:
			if r.is_valid():
				PhysicsServer3D.free_rid(r)
	_celle.clear()
	for f: RID in _forme_terra:
		PhysicsServer3D.free_rid(f)
	_forme_terra.clear()
	if _forma_acqua.is_valid():
		PhysicsServer3D.free_rid(_forma_acqua)
	_forma_acqua = RID()


func svuota() -> void:
	for c: Corpo in corpi.duplicate():
		_togli(c)
	colpi.clear()
	_smonta()
