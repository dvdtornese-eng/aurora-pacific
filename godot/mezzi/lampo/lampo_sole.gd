class_name LampoSole
extends MeshInstance3D
## Il lampo di sole negli occhi: quando in virata un'ala o la carlinga passano per l'angolo giusto fra sole e telecamera, il metallo
## manda un bagliore breve verso chi guarda. L'angolo viene dalla geometria vera (sole, telecamera, assetto dell'aereo): la lamiera
## è presa come un cilindro lungo il suo asse, e lampeggia nell'istante in cui il mezzo vettore luce-occhio gli passa di traverso.
## La tolleranza sull'inclinazione è larga apposta: con uno specchio perfetto, visto da dietro non si vedrebbe quasi mai.
## Niente di notte, col temporale, col sole dietro una nuvola, né sopra il centro dello schermo (mirino e bersaglio).

const DURATA: float = 0.36         ## s, da acceso a spento
const RIARMO: float = 0.14         ## quanto l'asse deve allontanarsi dall'angolo prima di poter lampeggiare di nuovo
const PAUSA: float = 0.7           ## s fra due lampi dello stesso punto
const INCLINATA: float = 0.35      ## coseno più basso fra la normale utile e il dorso: 70 gradi dallo specchio piatto
const MEZZA: float = 0.08          ## mezzo lato del lampo del proprio aereo, in altezze di schermo
const LONTANO: float = 700.0       ## m: oltre non si disegna
const CENTRO: float = 0.09         ## raggio libero attorno al centro dello schermo, in altezze di schermo
const FUORI: float = 0.47          ## dove sta il punto sull'ala, in aperture: più in fuori di stelle e tondi
const DIEDRO: float = deg_to_rad(5.0)

## un punto che può lampeggiare: la sua memoria fra un fotogramma e l'altro
class Punto:
	var dove: Vector3              ## nel sistema dell'aereo
	var asse: Vector3
	var prima: float = INF
	var armato: bool = true
	var eta: float = INF           ## s dall'ultimo lampo
	var forza: float = 0.0

	## `s` = mezzo vettore · asse. Vero nell'istante in cui passa per l'angolo giusto
	func passa(s: float, delta: float) -> bool:
		eta += delta
		var attraversa: bool = absf(s) < 0.05 or (prima != INF and signf(s) != signf(prima) and absf(s - prima) < 0.6)
		prima = s
		if absf(s) > RIARMO:
			armato = true
		if not (attraversa and armato) or eta < PAUSA:
			return false
		armato = false
		eta = 0.0
		return true

	## acceso in fretta, spento in un attimo
	func luce() -> float:
		if eta >= DURATA:
			return 0.0
		return forza * (eta / 0.05 if eta < 0.05 else exp(-(eta - 0.05) / 0.13) * (1.0 - smoothstep(0.26, DURATA, eta)))


static var _trovati: Dictionary[StringName, PackedVector3Array] = {}
static var _nuvole: Nuvole

var _punti: Array[Punto] = []
var _materiale: ShaderMaterial


## quanto la lamiera con asse `a` e dorso `su` manda il sole nell'occhio, a parte l'istante: 0 se non può (l = verso il sole,
## v = verso la telecamera, tutti versori nello stesso sistema)
static func resa(a: Vector3, su: Vector3, v: Vector3, l: Vector3) -> float:
	var h: Vector3 = (v + l).normalized()
	var faccia: Vector3 = su if v.dot(su) >= 0.0 else -su
	var n: Vector3 = (h - a * h.dot(a)).normalized()
	if v.dot(faccia) < 0.05 or l.dot(faccia) < 0.15 or n.dot(faccia) < INCLINATA:
		return 0.0
	return smoothstep(0.15, 0.45, l.dot(faccia))


## quanto sole c'è: 0 di notte, col temporale o con il sole basso sotto l'orizzonte
static func sole_utile() -> float:
	if Mondo.buio() > 0.05 or Mondo.direzione_sole().y < 0.03:
		return 0.0
	return clampf(1.0 - Mondo.tempesta_qui() * 2.5, 0.0, 1.0) * clampf(1.6 - Mondo.copertura_qui(), 0.0, 1.0)


func _init(scheda: SchedaMezzo, vista: Node3D) -> void:
	name = "LampoSole"
	var q: QuadMesh = QuadMesh.new()
	mesh = q
	_materiale = ShaderMaterial.new()
	_materiale.shader = preload("res://mezzi/lampo/lampo_sole.gdshader")
	material_override = _materiale
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	custom_aabb = AABB(Vector3.ONE * -30.0, Vector3.ONE * 60.0)
	visible = true      # spento (forza 0): così la preparazione ne compila lo shader; il primo passo lo nasconde
	if not _trovati.has(scheda.id):
		_trovati[scheda.id] = _cerca(vista, scheda.misure.x)
	var dove: PackedVector3Array = _trovati[scheda.id]
	var assi: Array[Vector3] = [Vector3(cos(DIEDRO), sin(DIEDRO), 0.0), Vector3(cos(DIEDRO), -sin(DIEDRO), 0.0), Vector3.BACK]
	for i: int in dove.size():
		var p: Punto = Punto.new()
		p.dove = dove[i]
		p.asse = assi[i]
		_punti.append(p)


## ala destra, ala sinistra, dorso della carlinga: il punto più alto del modello in quelle tre fette
static func _cerca(vista: Node3D, apertura: float) -> PackedVector3Array:
	var alti: PackedVector3Array = PackedVector3Array([Vector3(0, -INF, 0), Vector3(0, -INF, 0), Vector3(0, -INF, 0)])
	for n: Node in vista.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if mi.mesh == null:
			continue
		var t: Transform3D = mi.transform
		var su: Node = mi.get_parent()
		while su != vista and su is Node3D:
			t = (su as Node3D).transform * t
			su = su.get_parent()
		for k: int in mi.mesh.get_surface_count():
			for v: Vector3 in mi.mesh.surface_get_arrays(k)[Mesh.ARRAY_VERTEX]:
				var p: Vector3 = t * v
				var quale: int = -1
				if absf(absf(p.x) - apertura * FUORI) < apertura * 0.015:
					quale = 0 if p.x > 0.0 else 1
				elif absf(p.x) < 0.25 and absf(p.z - apertura * 0.12) < 0.5:
					quale = 2
				if quale >= 0 and p.y > alti[quale].y:
					alti[quale] = p
	var buoni: PackedVector3Array = PackedVector3Array()
	for p: Vector3 in alti:
		buoni.append(p if p.y > -INF else Vector3.ZERO)
	return buoni


## un fotogramma: `vel` è la velocità vera dell'aereo (fermo sul ponte o in mostra non lampeggia)
func passo(delta: float, vel: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d() if is_inside_tree() else null
	if camera == null or delta <= 0.0:
		return
	visible = false
	var aereo: Node3D = get_parent() as Node3D
	var base: Basis = aereo.global_basis.orthonormalized()
	var sole: float = sole_utile() if vel > 25.0 else 0.0
	var l: Vector3 = Mondo.direzione_sole()
	var acceso: Punto = null
	for p: Punto in _punti:
		var dove: Vector3 = aereo.global_transform * p.dove
		var v: Vector3 = camera.global_position - dove
		var lontano: float = v.length()
		if sole > 0.0 and lontano < LONTANO:
			v /= lontano
			var a: Vector3 = base * p.asse
			var su: Vector3 = base.y
			if p.passa((v + l).normalized().dot(a), delta):
				p.forza = sole * resa(a, su, v, l)
				if p.forza > 0.0:
					p.forza *= _sereno(dove, l)
		else:
			p.eta += delta
			p.prima = INF
		if p.luce() > (acceso.luce() if acceso != null else 0.01):
			acceso = p
	if acceso == null:
		return
	var qui: Vector3 = aereo.global_transform * acceso.dove
	if camera.is_position_behind(qui):
		return
	var schermo: Vector2 = get_viewport().get_visible_rect().size
	if camera.unproject_position(qui).distance_to(schermo * 0.5) < schermo.y * CENTRO:
		return
	position = acceso.dove
	visible = true
	_materiale.set_shader_parameter(&"forza", acceso.luce())
	_materiale.set_shader_parameter(&"mezza", grandezza(camera.global_position.distance_to(qui)))


## più lontano, più piccolo: gli altri aerei hanno un lampo ridotto
static func grandezza(lontano: float) -> float:
	return MEZZA * clampf(25.0 / maxf(lontano, 1.0), 0.3, 1.0)


## 1 se fra il punto e il sole non c'è nuvola. Si guarda solo quando sta per lampeggiare
func _sereno(dove: Vector3, l: Vector3) -> float:
	if not is_instance_valid(_nuvole):
		var trovate: Array[Node] = get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is Nuvole)
		_nuvole = trovate[0] as Nuvole if not trovate.is_empty() else null
	if _nuvole == null or _nuvole.meteo == null:
		return 1.0
	var da: Vector3 = Mondo.in_simulazione(dove)
	var fitto: float = 0.0
	for d: float in [120.0, 300.0, 600.0, 1000.0, 1600.0, 2500.0, 3600.0]:
		fitto = maxf(fitto, _nuvole.densita(da + l * d))
	return 1.0 - smoothstep(0.02, 0.2, fitto)
