extends Prova
## I montanti di tettucci, cupole e musi a vetri di Suisei, G3M e Ki-21 non restano a mezz'aria: dove l'originale li interrompeva, il
## modello cotto ha il tubo fino al montante vicino (voce «giunte» delle ricette: capo dell'originale, dove arriva, un punto del tubo
## dietro il capo). Nel tratto che prima era vuoto si tirano raggi di traverso: dentro un tubo lo colpiscono, nel vuoto no.

const BRACCIO: float = 0.035        # m: quanto si cerca attorno al tratto


func prova_montanti_continui() -> void:
	for id: String in ["d4y", "g3m", "ki21"]:
		var ricetta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://strumenti/modelli/ricette/%s.json" % id))
		var capi: Array = ricetta.get("giunte", [])
		verifica(not capi.is_empty(), id + ": la ricetta non ha le giunte dei montanti")
		var m: Node3D = (load("res://mezzi/aerei/%s/%s.glb" % [id, id]) as PackedScene).instantiate() as Node3D
		var facce: PackedVector3Array = _facce(m)
		m.free()
		for capo: Array in capi:
			var da: Vector3 = _v(capo[0])
			var a: Vector3 = _v(capo[1])
			var dietro: Vector3 = _v(capo[2])
			for s: float in ([1.0, -1.0] if da.x != 0.0 else [1.0]):
				var specchio: Vector3 = Vector3(s, 1.0, 1.0)
				var vuoti: int = _vuoti(facce, dietro * specchio, a * specchio, dietro.distance_to(da) / dietro.distance_to(a))
				verifica(vuoti == 0, "%s: montante interrotto da %s a %s (%d punti su 4 nel vuoto)" % [id, da * specchio, a * specchio, vuoti])


static func _v(q: Array) -> Vector3:
	return Vector3(q[0], q[1], q[2])


## i triangoli di tutto il modello, vetri esclusi, negli assi dell'aereo
static func _facce(radice_m: Node3D) -> PackedVector3Array:
	var tutte: PackedVector3Array = PackedVector3Array()
	for n: Node in radice_m.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = n as MeshInstance3D
		if String(mi.name).begins_with("Vetro"):
			continue
		var t: Transform3D = mi.transform
		var padre: Node = mi.get_parent()
		while padre != radice_m:
			t = (padre as Node3D).transform * t
			padre = padre.get_parent()
		tutte.append_array(t * mi.mesh.get_faces())
	return tutte


## quanti dei quattro punti del tratto da «dietro» ad «a», presi oltre il vecchio capo (a `capo` del tratto), non hanno niente attorno
static func _vuoti(facce: PackedVector3Array, da: Vector3, a: Vector3, capo: float) -> int:
	var lungo: Vector3 = (a - da).normalized()
	var su: Vector3 = lungo.cross(Vector3.RIGHT if absf(lungo.x) < 0.8 else Vector3.UP).normalized()
	var fianco: Vector3 = lungo.cross(su)
	var zona: AABB = AABB(da, Vector3.ZERO).expand(a).grow(BRACCIO)
	var vicine: Array[PackedVector3Array] = []
	for i: int in range(0, facce.size(), 3):
		var scatola: AABB = AABB(facce[i], Vector3.ZERO).expand(facce[i + 1]).expand(facce[i + 2])
		if zona.intersects(scatola.grow(0.001)):
			vicine.append(facce.slice(i, i + 3))
	var vuoti: int = 0
	for quanto: float in [0.3, 0.45, 0.6, 0.75]:
		var p: Vector3 = da.lerp(a, lerpf(capo, 1.0, quanto))
		var colpiti: int = 0
		for verso: Vector3 in [su, -su, fianco, -fianco]:
			for f: PackedVector3Array in vicine:
				var q: Variant = Geometry3D.ray_intersects_triangle(p, verso, f[0], f[1], f[2])
				if q != null and p.distance_to(q) <= BRACCIO:
					colpiti += 1
					break
		if colpiti < 2:
			vuoti += 1
	return vuoti
