class_name Abbaglio
extends MultiMeshInstance3D
## Il sole guardato in faccia (abbaglio.gdshader): raggi che vengono verso chi guarda, velo caldo e riflessi dell'obiettivo, in un
## solo disegno sopra tutto il mondo e sotto l'interfaccia. Lo shader mette ogni cosa al suo posto; qui si decide solo quanto è
## forte: l'ora e il tempo, quanto il sole è vicino al centro dello schermo (o appena fuori) e quanto è libero da isole, nuvole e
## aerei (compreso il proprio). Fuori vista il nodo è spento: nessun disegno. Lo monta cielo/cielo.gd.

const Meteo := preload("res://nuvole/meteo.gd")
const RIFLESSI := 5
const OLTRE := 25.0            # gradi fuori dal bordo dello schermo fino a cui velo e raggi entrano ancora
const SFUMA := 0.15            # s per passare da libero a coperto
const IN_CABINA := 0.5         # attraverso il tettuccio: di meno, mirino e nemici si devono leggere
## quanto si allunga lungo il raggio per cercare il terreno (m)
const PASSI_SUOLO: Array[float] = [60.0, 150.0, 300.0, 550.0, 900.0, 1400.0, 2100.0, 3000.0, 4500.0, 7000.0]

static var libero_ora: float = 1.0    ## l'ultimo `libero` calcolato con il sole in vista: la usa la striscia di raggi.gd

var camera: Camera3D
var scena: ScenaVolo              ## da qui nuvole e mezzi in scena; senza (le prove) si riempiono i campi qui sotto
var meteo: Meteo
var suolo: MondoSim
var viste: Dictionary = {}
var riflessi: bool = true
var libero: float = 0.0           ## 0 = sole coperto, 1 = libero, già ammorbidito
var forza: float = 0.0            ## quella data allo shader
var _materiale := ShaderMaterial.new()
var _acceso: bool = false


func _init() -> void:
	_materiale.shader = load("res://cielo/abbaglio.gdshader")
	_materiale.render_priority = 127
	var quadro := QuadMesh.new()
	quadro.size = Vector2(2, 2)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = quadro
	multimesh.instance_count = 1 + RIFLESSI
	for i: int in 1 + RIFLESSI:
		multimesh.set_instance_transform(i, Transform3D.IDENTITY)
	material_override = _materiale
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3(-1e6, -1e6, -1e6), Vector3(2e6, 2e6, 2e6))
	visible = false


func _exit_tree() -> void:
	libero_ora = 1.0


func _process(delta: float) -> void:
	if scena != null:
		var nuvole: Node = scena.pezzi.get(&"nuvole")
		meteo = nuvole.get(&"meteo") if nuvole != null else null
		suolo = Sessione.partita.mondo if Sessione.partita != null else null
		viste = scena.viste
	aggiorna(delta)


## Dove cade il sole sullo schermo. `verso` è la sua direzione vista dalla camera (-z avanti), `scala` e `largo` sono 1/tan di mezzo
## campo verticale e larghezza/altezza. x = quanti gradi è fuori dal bordo (0 = inquadrato), y = gradi dal centro. Gemella di quella
## nello shader
static func posa(verso: Vector3, scala: float, largo: float) -> Vector2:
	var centro: float = acos(clampf(-verso.z, -1.0, 1.0))
	var d := Vector2(verso.x, verso.y).normalized()
	var bordo: float = minf(largo / maxf(absf(d.x), 1e-4), 1.0 / maxf(absf(d.y), 1e-4))
	return Vector2(maxf(rad_to_deg(centro - atan(bordo / scala)), 0.0), rad_to_deg(centro))


func aggiorna(delta: float) -> void:
	forza = 0.0
	if camera != null and camera.is_inside_tree():
		var sereno: float = Raggi.sereno()
		if sereno > 0.0:
			var sole: Vector3 = Mondo.direzione_sole()
			var verso: Vector3 = sole * camera.global_basis.orthonormalized()
			var p: Projection = camera.get_camera_projection()
			var dove: Vector2 = posa(verso, p.y.y, p.y.y / p.x.x)
			var in_vista: float = 1.0 - smoothstep(0.0, OLTRE, dove.x)
			if in_vista > 0.0:
				var ora_libero: float = sgombro(camera.global_position, sole)
				libero = move_toward(libero, ora_libero, delta / SFUMA) if _acceso else ora_libero
				_acceso = true
				forza = sereno * in_vista * libero
				libero_ora = libero
				_materiale.set_shader_parameter(&"centrato", 1.0 - smoothstep(6.0, 42.0, dove.y))
				_materiale.set_shader_parameter(&"riflessi", (1.0 - smoothstep(0.0, 8.0, dove.x)) if riflessi else 0.0)
			else:
				_acceso = false
				libero_ora = 1.0
		else:
			_acceso = false
	visible = forza > 0.004
	_materiale.set_shader_parameter(&"forza", forza)


## quanto del sole si vede da `occhio` (coordinate della scena): 0..1
func sgombro(occhio: Vector3, sole: Vector3) -> float:
	var q: float = 1.0
	for v: Node3D in viste.values():
		var scheda: SchedaMezzo = v.get(&"scheda") if v != null else null
		if scheda == null or scheda.categoria != &"aereo" or not v.visible or not v.is_inside_tree() \
				or v.global_position.distance_squared_to(occhio) > 360000.0:
			continue
		q *= 1.0 - _coperto_da(v.global_transform.affine_inverse(), scheda, occhio, sole)
		if q <= 0.0:
			return 0.0
	var vero: Vector3 = Mondo.in_simulazione(occhio)
	if suolo != null:
		for t: float in PASSI_SUOLO:
			var p: Vector3 = vero + sole * t
			if p.y > 2500.0:
				break
			if suolo.quota_suolo(p.x, p.z) > p.y:
				return 0.0
	return q * (1.0 - _nuvole(vero, sole))


## la densità delle nuvole lungo il raggio, come le vede chi guarda (nel raggio sgombro non si disegnano)
func _nuvole(vero: Vector3, sole: Vector3) -> float:
	if meteo == null or sole.y < 0.02:
		return 0.0
	var spinta: Vector2 = Mondo.vento * Mondo.tempo
	var sgombra: bool = Meteo.sgombro() > 0.0
	var da: float = maxf((Meteo.BASE - vero.y) / sole.y, 0.0)
	var a: float = minf((meteo.cima_massima - vero.y) / sole.y, da + 6000.0)
	# nel raggio sgombro le nuvole non si disegnano: se il raggio esce dalle nubi prima, non c'è niente da cercare
	if sgombra and Vector2(sole.x, sole.z).length() * a < Meteo.SGOMBRO_DA:
		return 0.0
	var passo: float = 150.0
	var somma: float = 0.0
	var t: float = da + passo * 0.5
	while t < a and somma < 1.0:
		var p: Vector3 = vero + sole * t
		var d: float = meteo.densita_meteo(p.x - spinta.x, p.y, p.z - spinta.y)
		if d > 0.0 and sgombra:
			d *= smoothstep(Meteo.SGOMBRO_DA, Meteo.SGOMBRO_A, Vector2(p.x - vero.x, p.z - vero.z).length())
		somma += d * passo / 220.0
		t += passo
	return smoothstep(0.0, 1.0, somma)


## Ali, fusoliera e coda come scatole, dalle misure della scheda: 1 se il raggio le prende, mezzo se le sfiora. In cabina la
## fusoliera non conta (ci si sta dentro) e sotto il bordo del tettuccio ci sono i pannelli
static func _coperto_da(inverso: Transform3D, scheda: SchedaMezzo, occhio: Vector3, sole: Vector3) -> float:
	var o: Vector3 = inverso * occhio
	var d: Vector3 = (inverso.basis * sole).normalized()
	var scatola: Array = scheda.grezza.get("scatola", [])
	if scatola.is_empty():
		return 0.0
	var basso := Vector3(scatola[0][0], scatola[0][1], scatola[0][2])
	var alto := Vector3(scatola[1][0], scatola[1][1], scatola[1][2])
	var dentro: bool = AABB(basso, alto - basso).grow(-0.3).has_point(o)
	var mezza: float = scheda.misure.x * 0.5
	var ala: Vector3 = scheda.punto(&"luci")            # la luce in punta d'ala: quota e posto dell'ala
	var coda: Vector3 = scheda.punto(&"luci", 2)
	var corda: float = mezza * 0.36
	var pezzi: Array[AABB] = [
		AABB(Vector3(-mezza, ala.y - 0.35, ala.z - corda * 0.6), Vector3(mezza * 2.0, 0.5, corda)),
		AABB(Vector3(-mezza * 0.36, coda.y - 0.15, alto.z - 1.8), Vector3(mezza * 0.72, 0.3, 1.6)),
		AABB(Vector3(-0.1, coda.y, alto.z - 1.8), Vector3(0.2, mezza * 0.3, 1.6))]
	if not dentro:
		var r: float = clampf(scheda.misure.y * 0.22, 0.5, 1.4)
		pezzi.append(AABB(Vector3(-r * 0.8, coda.y - r, basso.z + 0.4), Vector3(r * 1.6, r * 2.0, alto.z - basso.z - 0.8)))
	var preso: float = 0.0
	for x: AABB in pezzi:
		if x.intersects_ray(o, d) != null:
			preso = 1.0
			break
		if x.grow(0.3).intersects_ray(o, d) != null:
			preso = 0.5
	if dentro:
		preso = 1.0 - (1.0 - preso) * IN_CABINA * smoothstep(-0.10, -0.03, d.y)
	return preso
