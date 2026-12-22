class_name MappaBarriera
extends RefCounted
## Dove si rompono le onde sulla barriera: per ogni punto della mappa, quanto dista dal ciglio e da che parte sta il
## largo. Il mare aperto è l'acqua più fonda di FONDO_APERTO collegata al bordo della mappa (le lagune restano fuori), più
## la scarpata che sale fino a FONDO_CIGLIO: così lo zero cade dove le onde si rompono, quanto è larga la scarpata non
## conta. Si calcola una volta quando cambia il fondale; lo shader la legge con una lettura sola.
##   R = metri dal ciglio verso terra / PORTATA_LETTA (1 = lontano)   G, B = direzione verso il largo (0,5 = nessuna)

const FONDO_APERTO := -15.0
const FONDO_CIGLIO := -4.0
## la scarpata si segue al più per questi metri dal mare fondo: non si entra in laguna dai passi
const SCARPATA := 220.0
## oltre non servono frangenti: non si calcola
const PORTATA := 360.0
const PORTATA_LETTA := 510.0
const LATO_MAX := 768
const METRI_PER_PUNTO := 22.0


## `quote_img`: il canale R è la quota fra `quote.x` e `quote.y`; `largo_m` il lato della mappa in metri
static func calcola(quote_img: Image, quote: Vector2, largo_m: float) -> Image:
	var n: int = clampi(int(largo_m / METRI_PER_PUNTO), 64, mini(LATO_MAX, quote_img.get_width()))
	var piccola: Image = quote_img.duplicate()
	piccola.convert(Image.FORMAT_RF)
	piccola.resize(n, n, Image.INTERPOLATE_BILINEAR)
	var h: PackedFloat32Array = piccola.get_data().to_float32_array()
	var soglia: float = (FONDO_APERTO - quote.x) / (quote.y - quote.x)
	var passo: float = largo_m / n
	var ciglio: float = (FONDO_CIGLIO - quote.x) / (quote.y - quote.x)
	var aperto: PackedInt32Array = _scarpata(h, n, _mare_aperto(h, n, soglia), ciglio, int(SCARPATA / passo))
	var dist := PackedFloat32Array()
	dist.resize(n * n)
	dist.fill(PORTATA_LETTA)
	var da := PackedInt32Array()      # il punto di mare aperto più vicino
	da.resize(n * n)
	da.fill(-1)
	for t: int in aperto:
		dist[t] = 0.0
		da[t] = t
	# l'onda parte dal mare aperto e si allarga solo entro PORTATA
	var coda: PackedInt32Array = aperto
	var i: int = 0
	while i < coda.size():
		var t: int = coda[i]
		i += 1
		var origine: int = da[t]
		var x: int = t % n
		var y: int = t / n
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				var ux: int = x + dx
				var uy: int = y + dy
				if ux < 0 or uy < 0 or ux >= n or uy >= n:
					continue
				var u: int = uy * n + ux
				if dist[u] <= 0.0:
					continue
				var d: float = Vector2(ux - origine % n, uy - origine / n).length() * passo
				if d < dist[u] - 0.01 and d <= PORTATA:
					dist[u] = d
					da[u] = origine
					coda.append(u)

	var fuori := PackedByteArray()
	fuori.resize(n * n * 3)
	for t: int in n * n:
		var verso := Vector2.ZERO
		if da[t] >= 0 and da[t] != t:
			verso = Vector2(da[t] % n - t % n, da[t] / n - t / n).normalized()
		fuori[t * 3] = roundi(minf(dist[t] / PORTATA_LETTA, 1.0) * 255.0)
		fuori[t * 3 + 1] = roundi((verso.x * 0.5 + 0.5) * 255.0)
		fuori[t * 3 + 2] = roundi((verso.y * 0.5 + 0.5) * 255.0)
	return Image.create_from_data(n, n, false, Image.FORMAT_RGB8, fuori)


## i punti fondi raggiungibili dal bordo della mappa
static func _mare_aperto(h: PackedFloat32Array, n: int, soglia: float) -> PackedInt32Array:
	var visto := PackedByteArray()
	visto.resize(n * n)
	var coda := PackedInt32Array()
	for k: int in n:
		for t: int in [k, (n - 1) * n + k, k * n, k * n + n - 1]:
			if visto[t] == 0 and h[t] < soglia:
				visto[t] = 1
				coda.append(t)
	var i: int = 0
	while i < coda.size():
		var t: int = coda[i]
		i += 1
		var x: int = t % n
		if x > 0 and visto[t - 1] == 0 and h[t - 1] < soglia:
			visto[t - 1] = 1
			coda.append(t - 1)
		if x < n - 1 and visto[t + 1] == 0 and h[t + 1] < soglia:
			visto[t + 1] = 1
			coda.append(t + 1)
		if t >= n and visto[t - n] == 0 and h[t - n] < soglia:
			visto[t - n] = 1
			coda.append(t - n)
		if t < n * (n - 1) and visto[t + n] == 0 and h[t + n] < soglia:
			visto[t + n] = 1
			coda.append(t + n)
	return coda


## al mare aperto si aggiunge ciò che gli sta accanto ed è ancora più fondo del ciglio, per al più `passi` punti
static func _scarpata(h: PackedFloat32Array, n: int, aperto: PackedInt32Array, ciglio: float, passi: int) -> PackedInt32Array:
	var visto := PackedByteArray()
	visto.resize(n * n)
	for t: int in aperto:
		visto[t] = 1
	var tutti: PackedInt32Array = aperto
	var fronte: PackedInt32Array = aperto
	for giro: int in passi:
		var dopo := PackedInt32Array()
		for t: int in fronte:
			var x: int = t % n
			for u: int in [t - 1 if x > 0 else -1, t + 1 if x < n - 1 else -1, t - n, t + n]:
				if u >= 0 and u < n * n and visto[u] == 0 and h[u] < ciglio:
					visto[u] = 1
					dopo.append(u)
		if dopo.is_empty():
			break
		tutti.append_array(dopo)
		fronte = dopo
	return tutti
