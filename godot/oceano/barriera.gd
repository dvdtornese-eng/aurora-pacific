class_name MappaBarriera
extends RefCounted
## Dove si rompono le onde sulla barriera: per ogni punto della mappa, quanto dista dal ciglio e da che parte sta il
## largo. Il mare aperto è l'acqua più fonda di FONDO_APERTO collegata al bordo della mappa (le lagune restano fuori), più
## la scarpata che sale fino a FONDO_CIGLIO: così lo zero cade dove le onde si rompono, quanto è larga la scarpata non
## conta. Si calcola una volta quando cambia il fondale, con chi gioca che aspetta: perciò il mare si percorre a tratti di riga
## (mezzo milione di punti, ma poche migliaia di tratti) e punto per punto si guarda solo la costa. Lo shader la legge con
## una lettura sola.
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


const NIENTE := Color(1.0, 128.0 / 255.0, 128.0 / 255.0)
const LARGO := Color(0.0, 128.0 / 255.0, 128.0 / 255.0)


static var _ultima: Image             # la stessa mappa la chiedono la preparazione e, un attimo dopo, il volo
static var _ultima_chiave: Array = []


## `quote_img`: il canale R è la quota fra `quote.x` e `quote.y`; `largo_m` il lato della mappa in metri
static func calcola(quote_img: Image, quote: Vector2, largo_m: float) -> Image:
	var chiave: Array = [hash(quote_img.get_data()), quote_img.get_size(), quote, largo_m]
	if chiave != _ultima_chiave:
		_ultima = _calcola(quote_img, quote, largo_m)
		_ultima_chiave = chiave
	return _ultima


static func _calcola(quote_img: Image, quote: Vector2, largo_m: float) -> Image:
	var n: int = clampi(int(largo_m / METRI_PER_PUNTO), 64, mini(LATO_MAX, quote_img.get_width()))
	var piccola: Image = quote_img.duplicate()
	piccola.convert(Image.FORMAT_RF)
	piccola.resize(n, n, Image.INTERPOLATE_BILINEAR)
	var h: PackedFloat32Array = piccola.get_data().to_float32_array()
	var ciglio: float = (FONDO_CIGLIO - quote.x) / (quote.y - quote.x)
	var passo: float = largo_m / n
	var tratti: Array[PackedInt32Array] = _mare_aperto(_dove_non_e_fondo(piccola, (FONDO_APERTO - quote.x) / (quote.y - quote.x)), n)
	var fuori: Image = Image.create_empty(n, n, false, Image.FORMAT_RGB8)
	fuori.fill(NIENTE)
	var mare_img: Image = Image.create_empty(n, n, false, Image.FORMAT_L8)
	for y: int in n:
		var riga: PackedInt32Array = tratti[y]
		for k: int in range(0, riga.size(), 2):
			var r := Rect2i(riga[k], y, riga[k + 1] - riga[k], 1)
			fuori.fill_rect(r, LARGO)
			mare_img.fill_rect(r, Color.WHITE)
	var mare: PackedByteArray = mare_img.get_data()      # diverso da 0: mare aperto o scarpata
	var coda: PackedInt32Array = _orlo(tratti, mare, n)
	var scarpata: PackedInt32Array = _scarpata(h, n, mare, coda, ciglio, int(SCARPATA / passo))
	coda.append_array(scarpata)
	var dist := PackedFloat32Array()
	dist.resize(n * n)
	dist.fill(PORTATA_LETTA)
	var da := PackedInt32Array()      # il punto di mare aperto più vicino
	da.resize(n * n)
	da.fill(-1)
	for t: int in coda:
		da[t] = t
	# l'onda parte dal bordo del mare aperto e si allarga solo entro PORTATA
	var toccati := PackedInt32Array()
	var i: int = 0
	while i < coda.size():
		var t: int = coda[i]
		i += 1
		var origine: int = da[t]
		var ox: int = origine % n
		var oy: int = origine / n
		var x: int = t % n
		var y: int = t / n
		for uy: int in range(maxi(y - 1, 0), mini(y + 2, n)):
			for ux: int in range(maxi(x - 1, 0), mini(x + 2, n)):
				var u: int = uy * n + ux
				if mare[u] != 0:
					continue
				var d: float = Vector2(ux - ox, uy - oy).length() * passo
				if d < dist[u] - 0.01 and d <= PORTATA:
					if da[u] < 0:
						toccati.append(u)
					dist[u] = d
					da[u] = origine
					coda.append(u)

	var byte: PackedByteArray = fuori.get_data()
	for t: int in scarpata:
		byte[t * 3] = 0
	for t: int in toccati:
		var verso: Vector2 = Vector2(da[t] % n - t % n, da[t] / n - t / n).normalized()
		byte[t * 3] = roundi(minf(dist[t] / PORTATA_LETTA, 1.0) * 255.0)
		byte[t * 3 + 1] = roundi((verso.x * 0.5 + 0.5) * 255.0)
		byte[t * 3 + 2] = roundi((verso.y * 0.5 + 0.5) * 255.0)
	return Image.create_from_data(n, n, false, Image.FORMAT_RGB8, byte)


## un byte per punto, 0 dove la quota è sotto la soglia. Lo fa il motore: contrasto altissimo attorno alla soglia
static func _dove_non_e_fondo(quote_img: Image, soglia: float) -> PackedByteArray:
	var im: Image = quote_img.duplicate()
	if soglia > 0.0:
		im.adjust_bcs(0.5 / soglia, 1e6, 1.0)
	else:
		im.fill(Color.WHITE)
	im.convert(Image.FORMAT_L8)
	return im.get_data()


## i punti fondi raggiungibili dal bordo della mappa: per ogni riga i suoi tratti, uno dopo l'altro (da, a escluso)
static func _mare_aperto(muro: PackedByteArray, n: int) -> Array[PackedInt32Array]:
	var righe: Array[PackedInt32Array] = []
	var presi: Array[PackedByteArray] = []           # un segno per tratto: è mare aperto
	var fondo: int = -1                              # il prossimo punto fondo e il prossimo che non lo è: si cercano una volta sola
	var alto: int = -1
	for y: int in n:
		var riga := PackedInt32Array()
		var t: int = y * n
		var b: int = t + n
		while t < b:
			if fondo < t:
				fondo = muro.find(0, t)
				if fondo < 0:
					fondo = n * n
			if fondo >= b:
				break
			t = fondo
			if alto < t:
				alto = muro.find(255, t)
				if alto < 0:
					alto = n * n
			riga.append(t - y * n)
			t = mini(alto, b)
			riga.append(t - y * n)
		righe.append(riga)
		var p := PackedByteArray()
		p.resize(riga.size() >> 1)
		presi.append(p)
	var coda: Array[Vector2i] = []                   # (riga, tratto)
	for y: int in n:
		for k: int in presi[y].size():
			if y == 0 or y == n - 1 or righe[y][k * 2] == 0 or righe[y][k * 2 + 1] == n:
				presi[y][k] = 1
				coda.append(Vector2i(y, k))
	var i: int = 0
	while i < coda.size():
		var q: Vector2i = coda[i]
		i += 1
		var a: int = righe[q.x][q.y * 2]
		var b: int = righe[q.x][q.y * 2 + 1]
		for y: int in [q.x - 1, q.x + 1]:
			if y < 0 or y >= n:
				continue
			for k: int in presi[y].size():
				if righe[y][k * 2] >= b:
					break
				if presi[y][k] == 0 and righe[y][k * 2 + 1] > a:
					presi[y][k] = 1
					coda.append(Vector2i(y, k))
	var fuori: Array[PackedInt32Array] = []
	for y: int in n:
		var riga := PackedInt32Array()
		for k: int in presi[y].size():
			if presi[y][k] != 0:
				riga.append(righe[y][k * 2])
				riga.append(righe[y][k * 2 + 1])
		fuori.append(riga)
	return fuori


## i punti di mare aperto che toccano qualcosa che non lo è, anche solo di spigolo: solo da lì parte la costa
static func _orlo(tratti: Array[PackedInt32Array], mare: PackedByteArray, n: int) -> PackedInt32Array:
	var fuori := PackedInt32Array()
	for y: int in n:
		for k: int in range(0, tratti[y].size(), 2):
			var a: int = tratti[y][k]
			var b: int = tratti[y][k + 1]
			var ultimo: int = a - 1                  # l'ultimo punto già messo
			# i vuoti di mare delle tre righe che questo tratto tocca, da sinistra a destra
			var vuoti: Array[Vector2i] = []
			for v: int in range(maxi(y - 1, 0), mini(y + 2, n)):
				var t: int = maxi(a - 1, 0)
				for j: int in range(0, tratti[v].size(), 2):
					if tratti[v][j + 1] <= t:
						continue
					if tratti[v][j] > b:
						break
					if tratti[v][j] > t:
						vuoti.append(Vector2i(t, tratti[v][j]))
					t = tratti[v][j + 1]
				if t < mini(b + 1, n):
					vuoti.append(Vector2i(t, mini(b + 1, n)))
			vuoti.sort()
			for v: Vector2i in vuoti:
				for x: int in range(maxi(ultimo + 1, v.x - 1), mini(b, v.y + 1)):
					fuori.append(y * n + x)
					ultimo = x
	return fuori


## al mare aperto si aggiunge ciò che gli sta accanto ed è ancora più fondo del ciglio, per al più `passi` punti
static func _scarpata(h: PackedFloat32Array, n: int, mare: PackedByteArray, orlo: PackedInt32Array, ciglio: float, passi: int) -> PackedInt32Array:
	var tutti := PackedInt32Array()
	var fronte: PackedInt32Array = orlo
	for giro: int in passi:
		var dopo := PackedInt32Array()
		for t: int in fronte:
			var x: int = t % n
			for u: int in [t - 1 if x > 0 else -1, t + 1 if x < n - 1 else -1, t - n, t + n]:
				if u >= 0 and u < n * n and mare[u] == 0 and h[u] < ciglio:
					mare[u] = 1
					dopo.append(u)
		if dopo.is_empty():
			break
		tutti.append_array(dopo)
		fronte = dopo
	return tutti
