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


## La gonna: dal bordo quadrato dell'ultimo anello (mezzo lato `da`) a un cerchio di raggio `a`, per arrivare
## all'orizzonte. Il cerchio non ha angoli che si vedano; gli anelli sono fitti perché il colore dell'aria si calcola
## nei vertici e perché oltre MARE_PIEGA lo shader la alza fino all'orizzonte vero.
const CRESCITA := 1.4

static func gonna(da: float, a: float, spicchi: int) -> ArrayMesh:
	var raggi: PackedFloat32Array = [da]
	var r: float = da
	while r < a:
		r = minf(a, r * CRESCITA)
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
		var tondo: float = smoothstep(da, minf(a, da * 8.0), q)
		for p: Vector2 in giro:
			var v: Vector2 = p.lerp(p.normalized(), tondo) * q
			punti.append(Vector3(v.x, 0.0, v.y))
	var n: int = giro.size()
	var indici := PackedInt32Array()
	for j: int in raggi.size() - 1:
		for i: int in n:
			var a0: int = j * n + i
			var a1: int = j * n + (i + 1) % n
			indici.append_array([a0, a0 + n, a1, a1, a0 + n, a1 + n])
	return _mesh(punti, indici)


## La depressione (radianti) a cui lo shader disegna un punto del mare piatto lontano `distanza`, visto da `quota`
## metri: gemella di `mare_piegato()` in piega.gdshaderinc. Oltre MARE_PIEGA il mare si alza piano, così che il suo bordo
## (MARE_FINE) cada esattamente sull'orizzonte vero della Terra, sqrt(2 · quota / raggio)
const RAGGIO_TERRA := 6360000.0
const MARE_PIEGA := 16000.0
const MARE_FINE := 52000.0

static func depressione_disegnata(quota: float, distanza: float) -> float:
	var vera: float = atan2(quota, distanza)
	var inizio: float = atan2(quota, MARE_PIEGA)
	if vera >= inizio:
		return vera
	var fine: float = atan2(quota, MARE_FINE)
	var meta: float = lerpf(fine, sqrt(2.0 * maxf(quota, 0.0) / RAGGIO_TERRA), smoothstep(100.0, 400.0, quota))
	return inizio - (inizio - vera) * (inizio - meta) / (inizio - fine)


## di quanti metri si alza (o si abbassa, dal basso) il mare lontano `distanza`, e con lui la terra: vedi `terra_alzata()` in
## piega.gdshaderinc
static func alzata(quota: float, distanza: float) -> float:
	if quota < 100.0 or distanza < MARE_PIEGA:
		return 0.0
	return quota - distanza * tan(depressione_disegnata(quota, minf(distanza, MARE_FINE)))


## Il riquadro di una piastrella del terreno (maglia di lato 1 scalata a `lungo` metri), allungato quanto lo shader può
## alzarla vista da `occhio`: senza, guardando in su le terre lontane sparirebbero. Tutto in coordinate vere
static func riquadro_alzato(sotto: float, cima: float, da: Vector2, lungo: float, occhio: Vector3) -> AABB:
	var angolo := Vector2(maxf(absf(da.x - occhio.x), absf(da.x + lungo - occhio.x)), maxf(absf(da.y - occhio.z), absf(da.y + lungo - occhio.z)))
	var su: float = alzata(occhio.y, angolo.length())
	return AABB(Vector3(0.0, sotto + minf(su, 0.0), 0.0), Vector3(1.0, cima - sotto + absf(su) * 1.15, 1.0))


static func _mesh(punti: PackedVector3Array, indici: PackedInt32Array) -> ArrayMesh:
	var dati: Array = []
	dati.resize(Mesh.ARRAY_MAX)
	dati[Mesh.ARRAY_VERTEX] = punti
	dati[Mesh.ARRAY_INDEX] = indici
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dati)
	return mesh
