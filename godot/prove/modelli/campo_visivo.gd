class_name CampoVisivo
extends RefCounted
## Che cosa vede una camera attaccata a un aereo (Regia: dorso, ala, muso, coda, cabina), misurato con dei raggi sulla maglia vera
## del modello, senza disegnare niente. Lo usano la prova delle visuali e la ricerca dei punti buoni (cerca_punti.gd).

const ADDOSSO: float = 0.7                   ## m: una superficie più vicina di così riempie lo schermo ed esce sgranata
const LARGO: int = 17
const ALTO: int = 11
const FORMATO: float = 844.0 / 390.0         ## iPhone coricato: il campo più largo di tutti

var _reti: Array[TriangleMesh] = []
var _pose: Array[Transform3D] = []
var _facce: Array[PackedVector3Array] = []
var _lamiera: Array[bool] = []               ## falso per i dischi delle eliche (nei bimotori il secondo non si chiama «Disco») e per ciò che è nascosto


## la maglia da vicino di un aereo montato, senza le eliche (girano) e senza il pilota (dalla cabina la testa non si disegna)
func _init(v: VistaAereo, coi_vetri: bool = true) -> void:
	var qui: Transform3D = v.global_transform.affine_inverse()
	for n: Node in v.find_children("*", "MeshInstance3D", true, false):
		var m: MeshInstance3D = n as MeshInstance3D
		if not _conta(m, v):
			continue
		var maglia: Mesh = m.mesh if coi_vetri else _senza_vetri(m.mesh)
		if maglia == null:
			continue
		_reti.append(maglia.generate_triangle_mesh())
		_facce.append(_reti[-1].get_faces())
		_lamiera.append(m.visible and not m.mesh is QuadMesh)
		_pose.append((qui * m.global_transform).affine_inverse())


func _conta(m: MeshInstance3D, v: VistaAereo) -> bool:
	if m.mesh == null:
		return false
	var n: Node = m
	while n != null and n != v:
		if n is PilotaInCabina or String(n.name).begins_with("Elica") or String(n.name).begins_with("Disco") or String(n.name) == "Lontano":
			return false
		n = n.get_parent()
	return true


static func _senza_vetri(m: Mesh) -> Mesh:
	var pieni: ArrayMesh = ArrayMesh.new()
	for i: int in m.get_surface_count():
		if m.surface_get_material(i) == null or m.surface_get_material(i).resource_name != "vetro":
			pieni.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(i))
	return pieni if pieni.get_surface_count() > 0 else null


## a quanti metri la prima superficie da `p` verso `dir` (coordinate dell'aereo). INF = niente entro `fino`
func distanza(p: Vector3, dir: Vector3, fino: float = 40.0) -> float:
	var meglio: float = INF
	for i: int in _reti.size():
		var u: Dictionary = _reti[i].intersect_segment(_pose[i] * p, _pose[i] * (p + dir * fino))
		if not u.is_empty():
			meglio = minf(meglio, p.distance_to(_pose[i].affine_inverse() * (u["position"] as Vector3)))
	return meglio


## Da `p` verso `dir` si guarda attraverso una lamiera? Nel gioco le facce hanno un lato solo: una fiancata senza il suo guscio interno,
## vista da dietro, non c'è. Vero se la prima cosa incontrata è un rovescio e la faccia buona non arriva entro `spessore`
func bucato(p: Vector3, dir: Vector3, spessore: float = 0.12, fino: float = 4.0) -> bool:
	var rovescio: float = INF
	var dritto: float = INF
	for i: int in _reti.size():
		if not _lamiera[i]:
			continue
		var a: Vector3 = _pose[i] * p
		var b: Vector3 = _pose[i] * (p + dir * fino)
		var passo: Vector3 = (b - a).normalized()
		var facce: PackedVector3Array = _facce[i]
		for giro: int in 12:
			var u: Dictionary = _reti[i].intersect_segment(a, b)
			if u.is_empty():
				break
			var qui: Vector3 = u["position"]
			var d: float = p.distance_to(_pose[i].affine_inverse() * qui)
			var k: int = int(u["face_index"]) * 3
			if (facce[k + 2] - facce[k]).cross(facce[k + 1] - facce[k]).dot(passo) < 0.0:
				dritto = minf(dritto, d)
				break
			rovescio = minf(rovescio, d)
			a = qui + passo * 0.0005
	return rovescio < dritto - spessore


## Vero se da `p` verso `dir` non si incontra nessuna faccia dal verso buono: sullo schermo lì c'è il cielo o il mare
func nel_vuoto(p: Vector3, dir: Vector3, fino: float = 30.0) -> bool:
	for i: int in _reti.size():
		if not _lamiera[i]:
			continue
		var a: Vector3 = _pose[i] * p
		var b: Vector3 = _pose[i] * (p + dir * fino)
		var passo: Vector3 = (b - a).normalized()
		var facce: PackedVector3Array = _facce[i]
		for giro: int in 12:
			var u: Dictionary = _reti[i].intersect_segment(a, b)
			if u.is_empty():
				break
			var qui: Vector3 = u["position"]
			var k: int = int(u["face_index"]) * 3
			if (facce[k + 2] - facce[k]).cross(facce[k + 1] - facce[k]).dot(passo) < 0.0:
				return false
			a = qui + passo * 0.0005
	return true


## vero se da `p` verso `dir` si guarda attraverso la lamiera. Le facce hanno un lato solo e di spalle non si disegnano: se la prima è di
## spalle, e la prima che si vede davvero non c'è o sta più di un metro oltre, sullo schermo c'è un buco col cielo o col mare
func trapassa(p: Vector3, dir: Vector3, fino: float = 30.0) -> bool:
	var prima: float = INF
	var fatti: float = 0.0
	for passo: int in 12:
		var meglio: float = INF
		var davanti: bool = false
		for i: int in _reti.size():
			var u: Dictionary = _reti[i].intersect_segment(_pose[i] * (p + dir * fatti), _pose[i] * (p + dir * fino))
			if u.is_empty():
				continue
			var d: float = p.distance_to(_pose[i].affine_inverse() * (u["position"] as Vector3))
			if d < meglio:
				var t: int = int(u["face_index"]) * 3
				meglio = d
				davanti = Plane(_facce[i][t], _facce[i][t + 1], _facce[i][t + 2]).normal.dot(_pose[i].basis * dir) < 0.0
		if meglio == INF:
			return prima != INF
		if davanti:
			return prima != INF and meglio - prima > 1.0
		prima = minf(prima, meglio)
		fatti = meglio + 0.0002
	return false


## la più vicina in assoluto, provando tutt'intorno
func libero(p: Vector3) -> float:
	var meglio: float = INF
	for i: int in 60:
		var y: float = 1.0 - 2.0 * (i + 0.5) / 60.0
		var r: float = sqrt(1.0 - y * y)
		meglio = minf(meglio, distanza(p, Vector3(r * cos(i * 2.39996), y, r * sin(i * 2.39996)), 3.0))
	return meglio


## Le quote dello schermo (0..1): `addosso` coperto da qualcosa entro ADDOSSO, `sopra` metà alta coperta, `mezzo` il quarto centrale
## coperto, `pieno` coperto in tutto. `giu` e `fov` sono quelli della Regia
func schermo(p: Vector3, vista: Regia.Vista) -> Dictionary[StringName, float]:
	var meta: float = tan(deg_to_rad(Regia.FOV[vista]) * 0.5)
	var b: Basis = Basis(Vector3.RIGHT, -Regia.GIU[vista])
	var addosso: int = 0
	var sopra: int = 0
	var mezzo: int = 0
	var pieno: int = 0
	var nel_mezzo: int = 0
	for iy: int in ALTO:
		for ix: int in LARGO:
			var x: float = 2.0 * (ix + 0.5) / LARGO - 1.0
			var y: float = 1.0 - 2.0 * (iy + 0.5) / ALTO
			var d: float = distanza(p, b * Vector3(x * meta * FORMATO, y * meta, -1.0).normalized())
			var dentro: bool = absf(x) < 0.5 and absf(y) < 0.5
			nel_mezzo += int(dentro)
			if d == INF:
				continue
			pieno += 1
			addosso += int(d < ADDOSSO)
			sopra += int(y > 0.05)
			mezzo += int(dentro)
	var tutti: float = LARGO * ALTO
	return { &"addosso": addosso / tutti, &"sopra": sopra / (LARGO * floorf(ALTO * 0.5)), &"mezzo": float(mezzo) / nel_mezzo, &"pieno": pieno / tutti }
