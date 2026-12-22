class_name Rovesci
extends Node3D
## I rovesci di pioggia: sotto le nuvole più grosse scende una colonna grigia che si vede da lontano e in cui si può entrare. Dentro, il
## tempo attorno a chi guarda diventa davvero brutto (cielo grigio, sole spento, pioggia, un chilometro di vista) e fuori torna com'era.
##   prepara(ambiente)   dalla missione: «rovesci» = quanti, oppure un elenco di punti [x, z] (prende la nuvola grossa più vicina a ognuno).
##                       Senza, li decide il livello del tempo: nessuno col sereno, qualcuno col nuvoloso; con la pioggia piove già dovunque
##   quanto(p)           quanta pioggia c'è in quel punto vero (0..1): lo può chiedere anche chi cerca un bersaglio
## Una chiamata per tutti, zero se non ce ne sono. Il tempo di Mondo si cambia solo mentre si disegna il fotogramma: chi lo legge dopo
## (nuvole, simulazione, missione) trova sempre quello vero.

const MASSIMO: int = 12
const ALTO: float = 800.0                ## m: entra un po' nella base delle nuvole (650)
const PIOVE: float = 2.0                 ## livello del tempo nel cuore
const FOSCHIA: float = 20.0              ## in unità di Mondo.foschia: si vede a un chilometro scarso
const OMBRA: float = 0.48                ## quanta luce in meno per chi ci sta dentro
const DAL_NUVOLOSO: float = 0.9
const GIA_PIOVE: float = 1.7
const PERIODO: float = 32000.0           ## il quadrato di nuvole si ripete
const LATI: int = 28

var cielo: Node
var nuvole: Node
var camera: Camera3D
var dentro: float = 0.0                  ## quanto ci sta dentro chi guarda, adesso
var _quali: Array[Dictionary] = []       ## centro (coordinate delle nuvole), raggio, della nuvola, fitta, seme
var _disegno: MultiMeshInstance3D = MultiMeshInstance3D.new()
var _materiale: ShaderMaterial = ShaderMaterial.new()
var _dati: PackedFloat32Array = []
var _vero: Vector2 = Vector2(-1.0, 0.0)  ## livello e foschia di Mondo messi da parte (x < 0 = niente)
var _dato_al_cielo: float = 0.0
var _ora: float = 0.0
var _dov_era: Vector3 = Vector3.INF
var _tende: int = -1                     ## quante tende lontane aveva il cielo (-1 = non toccate)
var _luce: Vector2 = Vector2.ONE         ## l'esposizione voluta dal cielo e quella messa qui


func _init() -> void:
	process_priority = 1000              # dopo il cielo: vedi _process
	_materiale.shader = load("res://effetti/pioggia/rovescio.gdshader")
	_materiale.render_priority = -50     # dopo le nuvole (-100), prima di fumi e fuochi
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = _cilindro()
	mm.instance_count = MASSIMO
	_disegno.multimesh = mm
	_disegno.material_override = _materiale
	_disegno.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_disegno.custom_aabb = AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0)
	_disegno.top_level = true
	_disegno.visible = false
	add_child(_disegno)
	_dati.resize(MASSIMO * 12)


## una superficie di appoggio per lo shader: raggio 1, alta 1; in UV.x quale faccia è (0 parete, 1 coperchio, 2 fondo)
static func _cilindro() -> ArrayMesh:
	var v: PackedVector3Array = []
	var uv: PackedVector2Array = []
	var ind: PackedInt32Array = []
	for i: int in LATI + 1:
		var a: float = TAU * i / LATI
		for giro: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 2)]:      # (altezza, faccia)
			v.append(Vector3(cos(a), giro.x, sin(a)))
			uv.append(Vector2(giro.y, 0.0))
		if i < LATI:
			var o: int = i * 4
			ind.append_array([o, o + 1, o + 4, o + 1, o + 5, o + 4])
			if i > 0:
				ind.append_array([2, o + 2, o + 6, 3, o + 3, o + 7])
	var parti: Array = []
	parti.resize(Mesh.ARRAY_MAX)
	parti[Mesh.ARRAY_VERTEX] = v
	parti[Mesh.ARRAY_TEX_UV] = uv
	parti[Mesh.ARRAY_INDEX] = ind
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, parti)
	return m


func svuota() -> void:
	_quali.clear()
	_disegno.visible = false
	dentro = 0.0
	_dov_era = Vector3.INF
	_rimetti()
	_al_cielo(0.0)


func quanti() -> int:
	return _quali.size()


func prepara(ambiente: Dictionary) -> void:
	svuota()
	if nuvole == null:
		return
	var grosse: Array[Dictionary] = []
	for n: Dictionary in nuvole.get(&"meteo").get(&"nuvole"):
		if float(n["densa"]) > 0.9 and float(n["raggio"]) > 900.0:
			grosse.append(n)
	grosse.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["raggio"]) * float(a["alta"]) > float(b["raggio"]) * float(b["alta"]))
	var chiesti: Variant = ambiente.get("rovesci")
	if chiesti is Array:
		for p: Array in chiesti as Array:
			_sotto(_la_piu_vicina(grosse, Vector2(p[0], p[1])))
	else:
		var n: int = int(chiesti) if chiesti != null else per_livello(Mondo.livello)
		for i: int in mini(n, grosse.size()):
			_sotto(grosse[i])


## dove battono sul mare adesso (x, z, raggio), vicino a chi guarda: per prove e filmati
func dove() -> Array[Vector3]:
	var t: Array[Vector3] = []
	var qui: Vector3 = Mondo.in_simulazione(camera.global_position) if camera != null and camera.is_inside_tree() else Mondo.origine
	for r: Dictionary in _quali:
		var c: Vector2 = _qui(r["centro"], Vector2(qui.x, qui.z)) - _pende() * ALTO
		t.append(Vector3(c.x, c.y, r["raggio"]))
	return t


static func per_livello(livello: float) -> int:
	return 0 if livello < DAL_NUVOLOSO or livello >= GIA_PIOVE else roundi(remap(livello, DAL_NUVOLOSO, GIA_PIOVE, 3.0, 8.0))


func _la_piu_vicina(grosse: Array[Dictionary], p: Vector2) -> Dictionary:
	var meglio: Dictionary = {}
	var quanto_dista: float = INF
	for n: Dictionary in grosse:
		var d: float = (_qui(n["centro"], p) - p).length() - float(n["raggio"]) * 0.8       # a pari distanza la più grossa
		if d < quanto_dista:
			quanto_dista = d
			meglio = n
	return meglio


func _sotto(n: Dictionary) -> void:
	if n.is_empty() or _quali.size() >= MASSIMO:
		return
	for q: Dictionary in _quali:
		if q["centro"] == n["centro"]:
			return
	var r: float = n["raggio"]
	_quali.append({"centro": n["centro"], "raggio": clampf(r * 0.85, 750.0, 2000.0), "della_nuvola": r, "fitta": clampf(1250.0 / r, 0.75, 1.2),
		"seme": fposmod(r * 0.6180340, 1.0)})


## dove sta adesso, fra le copie che si ripetono, quella più vicina a `p`
static func _qui(centro: Vector2, p: Vector2) -> Vector2:
	var c: Vector2 = centro + Mondo.vento * Mondo.tempo
	return c + Vector2(roundf((p.x - c.x) / PERIODO), roundf((p.y - c.y) / PERIODO)) * PERIODO


## la pioggia arriva a terra più indietro di dove parte: metri di traverso per ogni metro di quota
static func _pende() -> Vector2:
	return Mondo.vento / 34.0


func quanto(p: Vector3) -> float:
	if p.y >= ALTO or _quali.is_empty():
		return 0.0
	var q := Vector2(p.x, p.z)
	var piu: float = 0.0
	for r: Dictionary in _quali:
		var c: Vector2 = _qui(r["centro"], q) - _pende() * (ALTO - p.y)
		piu = maxf(piu, 1.0 - q.distance_squared_to(c) / pow(r["raggio"], 2.0))
	return piu * (1.0 - smoothstep(ALTO * 0.8, ALTO, p.y))


## uno solo, lì, senza nuvole né cambio di tempo (Effetti.mostra)
func mostra(centro: Vector3) -> void:
	_quali = [{"centro": Vector2(centro.x, centro.z), "raggio": 300.0, "della_nuvola": 1.0, "fitta": 1.0, "seme": 0.0}]
	_disegna(centro)
	_quali.clear()


func fotogramma() -> void:
	_rimetti()
	var dt: float = clampf(Mondo.tempo - _ora, 0.0, 0.1)
	_ora = Mondo.tempo
	if _quali.is_empty() or camera == null or not camera.is_inside_tree():
		_disegno.visible = false
		return
	var occhio: Vector3 = Mondo.in_simulazione(camera.global_position)
	var ora_qui: float = smoothstep(0.03, 0.55, quanto(occhio))
	# volando ci si entra un po' alla volta; un cambio di inquadratura è un taglio netto
	dentro = ora_qui if occhio.distance_to(_dov_era) > 60.0 else move_toward(dentro, ora_qui, dt * 0.7)
	_dov_era = occhio
	_disegna(occhio)
	_al_cielo(dentro)
	if dentro > 0.0:
		_vero = Vector2(Mondo.livello, Mondo.foschia)
		Mondo.livello = lerpf(Mondo.livello, maxf(Mondo.livello, PIOVE), dentro)
		Mondo.foschia += FOSCHIA * dentro
		_aria()


func _disegna(occhio: Vector3) -> void:
	var n: int = 0
	for r: Dictionary in _quali:
		var p := Vector2(occhio.x, occhio.z)
		var c: Vector2 = _qui(r["centro"], p) - _pende() * ALTO
		var raggio: float = r["raggio"]
		var o: int = n * 12
		_dati[o] = c.x
		_dati[o + 4] = c.y
		_dati[o + 8] = raggio
		_dati[o + 1] = ALTO
		_dati[o + 5] = r["fitta"]
		_dati[o + 9] = r["della_nuvola"]
		_dati[o + 2] = _pende().x
		_dati[o + 6] = _pende().y
		_dati[o + 10] = r["seme"]
		# un margine: la parete vicina non deve mai tagliarsi contro l'occhio
		_dati[o + 3] = 1.0 if (p - c - _pende() * occhio.y).length() < raggio * 1.06 + 40.0 and occhio.y < ALTO else 0.0
		n += 1
	_disegno.visible = true
	_disegno.multimesh.visible_instance_count = n
	RenderingServer.multimesh_set_buffer(_disegno.multimesh.get_rid(), _dati)
	_materiale.set_shader_parameter(&"dentro", dentro)


## Le due cose che gli shader leggono dalle variabili globali e che dipendono da livello e foschia. Le scrive Mondo.aggiorna(), che però
## avvisa tutti (e le nuvole si rifarebbero): qui cambiano a ogni fotogramma e solo per chi guarda, con le stesse formule.
func _aria() -> void:
	RenderingServer.global_shader_parameter_set(&"copertura", lerpf(Mondo.copertura(), 1.0, dentro))      # sotto la nuvola il cielo è tutto grigio
	RenderingServer.global_shader_parameter_set(&"nebbia_densita", 1.0 + 0.45 * Mondo.livello + 3.0 * Mondo.foschia)
	if camera == null or not camera.is_inside_tree() or camera.get_world_3d().environment == null:
		return
	var a: Environment = camera.get_world_3d().environment
	if not is_equal_approx(a.tonemap_exposure, _luce.y):
		_luce.x = a.tonemap_exposure     # l'ha appena scritta il cielo
	_luce.y = _luce.x * (1.0 - OMBRA * dentro * (1.0 - Mondo.buio()))
	a.tonemap_exposure = _luce.y


## sole, luce d'ambiente e toni: li rifà il cielo, a gradini, perché costano
func _al_cielo(quanto_dentro: float) -> void:
	_le_tende(quanto_dentro > 0.0)
	if quanto_dentro == _dato_al_cielo or (absf(quanto_dentro - _dato_al_cielo) < 0.07 and quanto_dentro > 0.0 and quanto_dentro < 1.0):
		return
	_dato_al_cielo = quanto_dentro
	var livello: float = Mondo.livello
	Mondo.livello = lerpf(livello, maxf(livello, PIOVE), quanto_dentro)
	if cielo != null:
		cielo.call(&"aggiorna")
	Mondo.livello = livello
	_aria()


## le tende di pioggia lontane del cielo sono fatte per quando piove dovunque: da dentro un rovescio non si vedrebbero
func _le_tende(via: bool) -> void:
	if via == (_tende >= 0) or cielo == null:
		return
	for p: Node in cielo.get_children():
		if p is Pioggia:
			var c: int = (p as Pioggia).tende_max
			(p as Pioggia).tende_max = 0 if via else _tende
			_tende = c if via else -1


func _rimetti() -> void:
	if _vero.x >= 0.0:
		Mondo.livello = _vero.x
		Mondo.foschia = _vero.y
		_vero.x = -1.0


## il cielo ha già disegnato la sua pioggia e la sua foschia: Mondo torna com'era
func _process(_delta: float) -> void:
	_rimetti()


func _exit_tree() -> void:
	svuota()
