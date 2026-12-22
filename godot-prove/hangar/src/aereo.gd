class_name Aereo
extends Node3D
## Un aereo parcheggiato: il .glb Meshy del giocatore più il suo carrello (pezzi Meshy), nell'assetto a tre punti.

const DIREZIONE: float = PI + 0.35   # il muso verso il portone, un po' girato (come nel gioco, scena.js)

var dati: Dictionary
var corpo: Node3D
var carrello: Node3D
var punti: PackedVector3Array = PackedVector3Array()   # i vertici estremi, per inquadrare l'aereo intero
var posa_base: Vector3 = Vector3.ZERO
var livrea_indice: int = 0
var _materiali: Array[Dictionary] = []   # {mesh, superficie, originale, copie}

func prepara(d: Dictionary) -> void:
	dati = d
	name = "Aereo_%s" % d["id"]
	add_to_group("aereo")
	corpo = (load("res://modelli/giocatore-%s.glb" % d["id"]) as PackedScene).instantiate() as Node3D
	carrello = (load("res://modelli/carrello-%s.glb" % d["id"]) as PackedScene).instantiate() as Node3D
	add_child(corpo)
	add_child(carrello)
	_posa()
	for m: MeshInstance3D in mesh_di(self):
		for s: int in m.mesh.get_surface_count():
			var mat: BaseMaterial3D = m.mesh.surface_get_material(s) as BaseMaterial3D
			if mat == null or mat.albedo_texture == null or mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			_materiali.append({"mesh": m, "superficie": s, "originale": mat, "copie": {}})
	_cerca_estremi()

# stesse formule di hangar3d.js (posaParcheggiato): l'aereo ruota attorno all'asse delle ruote, che restano a terra
func _posa() -> void:
	var h: float = dati["ruote"]
	var asse: float = dati["asse"]
	var qa: Quaternion = Quaternion(Vector3.UP, DIREZIONE)
	var qb: Quaternion = qa * Quaternion(Vector3.RIGHT, dati["riposo"] as float)
	var va: Vector3 = qa * Vector3(0.0, -h, asse)
	var vb: Vector3 = qb * Vector3(0.0, -h, asse)
	posa_base = Vector3(va.x - vb.x, h + va.y - vb.y, va.z - vb.z)
	quaternion = qb
	position = posa_base

static func mesh_di(n: Node) -> Array[MeshInstance3D]:
	var r: Array[MeshInstance3D] = []
	for f: Node in n.find_children("*", "MeshInstance3D", true, false):
		r.append(f as MeshInstance3D)
	return r

# trasformazione di un nodo rispetto a un antenato (vale anche fuori dall'albero)
static func rispetto_a(n: Node3D, antenato: Node3D) -> Transform3D:
	var t: Transform3D = Transform3D.IDENTITY
	var x: Node = n
	while x != antenato and x is Node3D:
		t = (x as Node3D).transform * t
		x = x.get_parent()
	return t

func _cerca_estremi() -> void:
	var direzioni: Array[Vector3] = []
	for i: int in 96:   # spirale di Fibonacci: direzioni ben sparse sulla sfera
		var y: float = 1.0 - 2.0 * (float(i) + 0.5) / 96.0
		var r: float = sqrt(1.0 - y * y)
		var a: float = float(i) * 2.399963
		direzioni.append(Vector3(cos(a) * r, y, sin(a) * r))
	for asse: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		direzioni.append(asse)
	var migliori: PackedFloat32Array = PackedFloat32Array()
	migliori.resize(direzioni.size())
	migliori.fill(-INF)
	punti.resize(direzioni.size())
	for m: MeshInstance3D in mesh_di(self):
		var t: Transform3D = rispetto_a(m, self)
		for s: int in m.mesh.get_surface_count():
			var vertici: PackedVector3Array = m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for v: Vector3 in vertici:
				var p: Vector3 = t * v
				for i: int in direzioni.size():
					var k: float = p.dot(direzioni[i])
					if k > migliori[i]:
						migliori[i] = k
						punti[i] = p

## Misure nel riferimento dell'aereo (senza assetto): x = apertura, z = lunghezza
func misure() -> Vector3:
	var b: AABB = AABB(punti[0], Vector3.ZERO)
	for p: Vector3 in punti:
		b = b.expand(p)
	return b.size

## I punti estremi nel mondo, con l'aereo al suo posto (senza lo spostamento del cambio)
func punti_parcheggio() -> PackedVector3Array:
	var t: Transform3D = Transform3D(Basis(quaternion), posa_base)
	var r: PackedVector3Array = PackedVector3Array()
	for p: Vector3 in punti:
		r.append(t * p)
	return r

## La vernice: la tinta moltiplica il colore delle parti dipinte (come scena.js, vestiLivrea); "std" rimette l'originale
func vesti(indice: int) -> void:
	livrea_indice = indice
	var l: Dictionary = Dati.livrea(indice, dati["giapponese"] as bool)
	var tinta: String = l["tinta"]
	for x: Dictionary in _materiali:
		var mat: BaseMaterial3D = x["originale"]
		if tinta != "":
			var copie: Dictionary = x["copie"]
			if not copie.has(tinta):
				var c: BaseMaterial3D = mat.duplicate() as BaseMaterial3D
				c.albedo_color = mat.albedo_color * Color(tinta)
				copie[tinta] = c
			mat = copie[tinta]
		(x["mesh"] as MeshInstance3D).set_surface_override_material(x["superficie"] as int, mat)
