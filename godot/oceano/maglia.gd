class_name MagliaMare
extends RefCounted
## La maglia del mare: anelli quadrati concentrici (geometry clipmap, Losasso e Hoppe 2004) in unità di cella. Il
## centro è un quadrato pieno di 2M × 2M celle; ogni anello ha il passo doppio del precedente e un buco al centro, che
## può cadere in quattro posti (lo scatto dell'anello dentro è la metà del suo). Le fessure le chiude lo shader
## (i vertici dispari scivolano sui pari verso il bordo: CDLOD, Strugar 2010).

## anello pieno (buco = false) o forato: il buco è il quadrato [-M/2 + scarto, M/2 + scarto) in celle
static func anello(m: int, buco: bool, scarto: Vector2i) -> ArrayMesh:
	var w: int = 2 * m + 1
	var punti := PackedVector3Array()
	punti.resize(w * w)
	for j: int in w:
		for i: int in w:
			punti[j * w + i] = Vector3(i - m, 0.0, j - m)
	var indici := PackedInt32Array()
	@warning_ignore("integer_division")
	var h: int = m / 2
	for j: int in range(-m, m):
		for i: int in range(-m, m):
			if buco and i >= -h + scarto.x and i < h + scarto.x and j >= -h + scarto.y and j < h + scarto.y:
				continue
			var a: int = (j + m) * w + (i + m)
			# senso orario visto dall'alto = faccia davanti in Godot
			indici.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	return _mesh(punti, indici)


## la gonna piatta: dal bordo dell'ultimo anello (mezzo lato `da`) fino a `a` metri, per arrivare all'orizzonte
static func gonna(da: float, a: float, spicchi: int) -> ArrayMesh:
	var raggi: PackedFloat32Array = [da]
	var r: float = da
	while r < a:
		r = minf(a, r * 2.1)
		raggi.append(r)
	var giro: PackedVector2Array = []
	for lato: int in 4:
		for i: int in spicchi:
			var t: float = -1.0 + 2.0 * float(i) / float(spicchi)
			var p: Vector2 = Vector2(t, -1.0)
			for g: int in lato:
				p = Vector2(-p.y, p.x)
			giro.append(p)
	var punti := PackedVector3Array()
	for q: float in raggi:
		for p: Vector2 in giro:
			punti.append(Vector3(p.x * q, 0.0, p.y * q))
	var n: int = giro.size()
	var indici := PackedInt32Array()
	for j: int in raggi.size() - 1:
		for i: int in n:
			var a0: int = j * n + i
			var a1: int = j * n + (i + 1) % n
			indici.append_array([a0, a0 + n, a1, a1, a0 + n, a1 + n])
	return _mesh(punti, indici)


static func _mesh(punti: PackedVector3Array, indici: PackedInt32Array) -> ArrayMesh:
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_INDEX] = indici
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return mesh
