class_name MaglieEffetti
extends RefCounted
## Costruisce le maglie delle particelle: ogni particella è un quadrato (o un frammento) che porta nei canali CUSTOM
## tutto quello che serve allo shader per calcolarne il moto. Si fanno una volta sola, con seme fisso.

const FORMATO: int = (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) \
	| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT) \
	| (Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM2_SHIFT)

## rottami: attrito e velocità limite, uguali nello shader delle schegge e nelle loro scie di fumo
const ROTTAME_ATTRITO: float = 0.5
const ROTTAME_LIMITE := Vector3(0.0, -19.6, 0.0)


## una particella: posto di partenza, ritardo, velocità, vita, taglia all'inizio e alla fine, seme, giro (rad/s)
static func p(posto: Vector3, ritardo: float, vel: Vector3, vita: float, t0: float, t1: float, seme: float, giro: float = 0.0) -> PackedFloat32Array:
	return PackedFloat32Array([posto.x, posto.y, posto.z, ritardo, vel.x, vel.y, vel.z, vita, t0, t1, seme, giro])


static func quadrati(lista: Array[PackedFloat32Array], raggio: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var c2 := PackedFloat32Array()
	var idx := PackedInt32Array()
	for d: PackedFloat32Array in lista:
		var b: int = v.size()
		for a: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			v.append(Vector3(a.x, a.y, 0.0))
			c0.append_array(d.slice(0, 4))
			c1.append_array(d.slice(4, 8))
			c2.append_array(d.slice(8, 12))
		idx.append_array(PackedInt32Array([b, b + 1, b + 2, b, b + 2, b + 3]))
	return _maglia(v, PackedVector3Array(), c0, c1, c2, idx, raggio)


## frammenti irregolari (quattro facce storte): lamiere e zolle, mai cubi
static func schegge(lista: Array[PackedFloat32Array], assi: Array[Vector4], misure: PackedFloat32Array, rng: RandomNumberGenerator, raggio: float) -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c0 := PackedFloat32Array()
	var c1 := PackedFloat32Array()
	var c2 := PackedFloat32Array()
	var idx := PackedInt32Array()
	for i: int in lista.size():
		var s: float = misure[i]
		var punte: Array[Vector3] = [
			Vector3(1.0, rng.randf_range(-0.2, 0.2), rng.randf_range(-0.3, 0.3)) * s,
			Vector3(-0.6, rng.randf_range(-0.2, 0.2), rng.randf_range(0.4, 0.9)) * s,
			Vector3(-0.4, rng.randf_range(-0.2, 0.2), rng.randf_range(-0.8, -0.3)) * s,
			Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(0.12, 0.35), rng.randf_range(-0.2, 0.2)) * s,
		]
		for f: Array in [[0, 1, 2], [0, 3, 1], [1, 3, 2], [2, 3, 0]]:
			var nn: Vector3 = (punte[f[1]] - punte[f[0]]).cross(punte[f[2]] - punte[f[0]]).normalized()
			for k: int in 3:
				idx.append(v.size())
				v.append(punte[f[k]])
				n.append(nn)
				c0.append_array(lista[i].slice(0, 4))
				c1.append_array(lista[i].slice(4, 8))
				c2.append_array(PackedFloat32Array([assi[i].x, assi[i].y, assi[i].z, assi[i].w]))
	return _maglia(v, n, c0, c1, c2, idx, raggio)


static func _maglia(v: PackedVector3Array, n: PackedVector3Array, c0: PackedFloat32Array, c1: PackedFloat32Array, c2: PackedFloat32Array, idx: PackedInt32Array, raggio: float) -> ArrayMesh:
	var a: Array = []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	if not n.is_empty():
		a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_CUSTOM0] = c0
	a[Mesh.ARRAY_CUSTOM1] = c1
	a[Mesh.ARRAY_CUSTOM2] = c2
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, FORMATO)
	m.custom_aabb = AABB(Vector3.ONE * -raggio, Vector3.ONE * raggio * 2.0)
	return m
