extends SceneTree
## Cuoce effetti/danni/rumore.png: 32 fette da 32x32 in fila (8 per riga), rumore che si ripete in ogni verso, seme fisso, quattro
## finezze in quattro canali (R liscio … A grana). Godot lo importa come texture 3D. Lo usano strappi, bruciature e fori.
##   godot --headless --path godot -s res://strumenti/effetti/rumore_3d.gd

const N: int = 32
const PER_RIGA: int = 8
const USCITA: String = "res://effetti/danni/rumore.png"


func _init() -> void:
	var caso: RandomNumberGenerator = RandomNumberGenerator.new()
	caso.seed = 1942
	var valori: PackedFloat32Array = []
	valori.resize(N * N * N * 4)
	for canale: int in 4:
		var lato: int = 4 << canale
		var reticolo: PackedFloat32Array = []
		for i: int in lato * lato * lato:
			reticolo.append(caso.randf())
		for i: int in N * N * N:
			valori[i * 4 + canale] = _leggi(reticolo, lato, Vector3(i % N, i / N % N, i / (N * N)) * float(lato) / N)
	var im: Image = Image.create_empty(N * PER_RIGA, N * N / PER_RIGA, false, Image.FORMAT_RGBA8)
	for i: int in N * N * N:
		var z: int = i / (N * N)
		im.set_pixel(z % PER_RIGA * N + i % N, z / PER_RIGA * N + i / N % N, Color(valori[i * 4], valori[i * 4 + 1], valori[i * 4 + 2], valori[i * 4 + 3]))
	print(USCITA, " ", im.save_png(USCITA))
	quit()


## il reticolo letto fra un nodo e l'altro con una curva morbida
static func _leggi(r: PackedFloat32Array, lato: int, p: Vector3) -> float:
	var a: Vector3i = Vector3i(p.floor())
	var f: Vector3 = p - Vector3(a)
	f = f * f * (Vector3.ONE * 3.0 - 2.0 * f)
	var somma: float = 0.0
	for k: int in 8:
		var o: Vector3i = Vector3i(k & 1, k >> 1 & 1, k >> 2)
		var peso: float = (f.x if o.x == 1 else 1.0 - f.x) * (f.y if o.y == 1 else 1.0 - f.y) * (f.z if o.z == 1 else 1.0 - f.z)
		var n: Vector3i = (a + o) % lato
		somma += r[(n.z * lato + n.y) * lato + n.x] * peso
	return somma
