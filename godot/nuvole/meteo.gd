extends RefCounted
## La disposizione delle nuvole, una sola per tutte le versioni (volumetriche, sagome, ombre, densità per il gioco).
## Un quadrato di 32 km che si ripete e si sposta col vento: elenco delle nuvole (dal seme e dal livello del tempo) e,
## da quello, la mappa 2D: R copertura, G quota della cima, B incudine, A distanza dalla nuvola più vicina.
## Coordinate «meteo» = mondo - vento * tempo.

const SEME := 1942
const PERIODO := 32000.0
const LATO := 512
const BASE := 700.0            # base piatta dei cumuli, metri
const FONDO := 600.0           # fondo e cielo dello strato in cui si marcia
const CIELO := 6000.0
const DISTANZA_MAX := 4000.0   # quanto vale A = 1
const CELLA := 4000.0          # una possibile nuvola di bel tempo ogni 4 km

## nuvole messe a mano nel mondo di prova (posizioni del mondo al secondo 30): x, z, raggio, cima, da che livello
const FISSE: Array = [
	[-2240.0, 560.0, 520.0, 2450.0, 0.0],      # accanto alla rotta, tra i cumuli
	[-600.0, -1500.0, 600.0, 2150.0, 0.0],
	[-1320.0, 1230.0, 500.0, 2350.0, 0.0],     # sulla destra della rotta
	[3500.0, -2100.0, 620.0, 1650.0, 0.0],     # addossate al vulcano
	[3100.0, -4100.0, 480.0, 1350.0, 0.0],
]
## in quota il vento è diverso da quello al suolo: è lui che tira l'incudine
const VENTO_IN_QUOTA := Vector2(0.82, 0.57)
const CUMULONEMBO := Vector2(2400.0, -5200.0)  # con il nuvoloso e oltre

## una nuvola: {centro: Vector2, raggio, cima, tipo (0 cumulo, 1 cumulonembo), lobi: Array[Vector4(x, z, raggio, cima)]}
var nuvole: Array[Dictionary] = []
var dati := PackedByteArray()      # RGBA8, LATO x LATO
var texture: ImageTexture
var strato: float = 0.0            # 0..1, coperto basso col maltempo
var _chiave: int = -1


func genera(livello: float, vento: Vector2) -> bool:
	var chiave: int = int(roundf(livello * 20.0))
	if chiave == _chiave:
		return false
	_chiave = chiave
	var l: float = float(chiave) / 20.0
	strato = clampf((l - 1.7) / 1.1, 0.0, 1.0)
	_elenco(l, vento)
	_disegna()
	return true


func _elenco(l: float, vento: Vector2) -> void:
	nuvole.clear()
	var r := RandomNumberGenerator.new()
	r.seed = SEME
	var presenza: float = clampf(0.30 + 0.20 * l, 0.0, 0.85)
	var n: int = int(PERIODO / CELLA)
	for j: int in n:
		for i: int in n:
			# i numeri si tirano sempre tutti: cambiando il tempo le nuvole restano dove sono
			var dado: float = r.randf()
			var p := Vector2((i + r.randf_range(0.15, 0.85)) * CELLA, (j + r.randf_range(0.15, 0.85)) * CELLA)
			var taglia: float = r.randf()
			var alto: float = r.randf()
			var seme: int = r.randi()
			if dado > presenza:
				continue
			var raggio: float = lerpf(330.0, 850.0, taglia * taglia)
			var cima: float = BASE + lerpf(380.0, 950.0, alto) * (0.6 + 0.8 * taglia)
			if r.seed != 0 and alto > 0.90 - 0.08 * l:      # ogni tanto un cumulo congesto
				raggio *= 1.35
				cima = BASE + lerpf(1900.0, 2800.0, taglia)
			# vicino alle nuvole fisse niente nuvole a caso
			if not _libero(p, raggio, vento):
				continue
			_aggiungi(p, raggio, cima, 0, seme)
	var k: int = 0
	for f: Array in FISSE:
		if l >= f[4]:
			_aggiungi(Vector2(f[0], f[1]) - vento * 30.0, f[2], f[3], 0, SEME + 71 * k)
		k += 1
	if l >= 0.9:
		var cresciuto: float = smoothstep(0.9, 1.6, l)
		_aggiungi(CUMULONEMBO - vento * 30.0, 2100.0, lerpf(3800.0, 5900.0, cresciuto), 1, SEME + 5)
		if l >= 2.2:
			for c: Vector2 in [Vector2(-7000, -7000), Vector2(6500, 4000), Vector2(-9000, 6000), Vector2(12000, -11000)]:
				_aggiungi(c, 1900.0, 5700.0, 1, SEME + int(c.x))


func _libero(p: Vector2, raggio: float, vento: Vector2) -> bool:
	for f: Array in FISSE:
		if _giro(p - (Vector2(f[0], f[1]) - vento * 30.0)).length() < raggio + float(f[2]) + 900.0:
			return false
	return true


## differenza tra due punti sul quadrato che si ripete
static func _giro(d: Vector2) -> Vector2:
	return Vector2(wrapf(d.x, -PERIODO / 2.0, PERIODO / 2.0), wrapf(d.y, -PERIODO / 2.0, PERIODO / 2.0))


func _aggiungi(p: Vector2, raggio: float, cima: float, tipo: int, seme: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var lobi: Array[Vector4] = []
	var alta: float = cima - BASE
	lobi.append(Vector4(p.x, p.y, raggio * (0.8 if tipo == 1 else 0.66), BASE + alta * (1.0 if tipo == 1 else 0.82)))
	var quanti: int = 7 if tipo == 1 else 4 + int(raggio / 220.0)
	for i: int in quanti:
		var a: float = TAU * (i + r.randf_range(-0.3, 0.3)) / quanti
		var d: float = raggio * r.randf_range(0.35, 0.85)
		var rr: float = raggio * r.randf_range(0.28, 0.52)
		lobi.append(Vector4(p.x + cos(a) * d, p.y + sin(a) * d, rr, BASE + alta * r.randf_range(0.35, 0.75)))
	# il cumulonembo sale a gradoni: spalle larghe e basse, poi torrioni sempre più stretti verso il centro
	if tipo == 1:
		for i: int in 14:
			var a: float = TAU * i / 14.0 + r.randf_range(-0.25, 0.25)
			var t: float = r.randf()
			var d: float = raggio * lerpf(1.25, 0.25, t)
			lobi.append(Vector4(p.x + cos(a) * d, p.y + sin(a) * d, raggio * lerpf(0.34, 0.52, t),
				BASE + alta * clampf(lerpf(0.25, 0.92, t) + r.randf_range(-0.08, 0.08), 0.2, 1.0)))
	# una o due torri che svettano
	for i: int in (3 if tipo == 1 else 2):
		var q := p + Vector2(r.randf_range(-0.35, 0.35), r.randf_range(-0.35, 0.35)) * raggio
		lobi.append(Vector4(q.x, q.y, raggio * r.randf_range(0.3, 0.45), BASE + alta * r.randf_range(0.92, 1.08)))
	nuvole.append({"centro": p, "raggio": raggio, "cima": cima, "tipo": tipo, "lobi": lobi})


func _disegna() -> void:
	var texel: float = PERIODO / LATO
	var cop := PackedFloat32Array()
	var cim := PackedFloat32Array()
	var inc := PackedFloat32Array()
	cop.resize(LATO * LATO)
	cim.resize(LATO * LATO)
	cim.fill(BASE)
	inc.resize(LATO * LATO)
	for n: Dictionary in nuvole:
		for b: Vector4 in n["lobi"]:
			var r: float = b.z
			for y: int in range(floori((b.y - r) / texel), ceili((b.y + r) / texel) + 1):
				var dz: float = (y + 0.5) * texel - b.y
				for x: int in range(floori((b.x - r) / texel), ceili((b.x + r) / texel) + 1):
					var dx: float = (x + 0.5) * texel - b.x
					var q: float = sqrt(dx * dx + dz * dz) / r
					if q >= 1.0:
						continue
					var i: int = posmod(y, LATO) * LATO + posmod(x, LATO)
					cop[i] = maxf(cop[i], smoothstep(0.0, 0.45, 1.0 - q))
					# le torri del cumulonembo hanno la testa più piena
					var pancia: float = 0.62 if n["tipo"] == 1 else 0.35
					cim[i] = maxf(cim[i], BASE + (b.w - BASE) * lerpf(sqrt(1.0 - q * q), 1.0, pancia))
		if n["tipo"] == 1 and n["cima"] > 4600.0:
			# l'incudine: un disco schiacciato in cima, allungato sottovento
			var vv: Vector2 = VENTO_IN_QUOTA.normalized()
			var c: Vector2 = n["centro"] + vv * n["raggio"] * 1.05
			var R: float = n["raggio"] * 2.2
			for y: int in range(floori((c.y - R) / texel), ceili((c.y + R) / texel) + 1):
				for x: int in range(floori((c.x - R) / texel), ceili((c.x + R) / texel) + 1):
					var d := Vector2((x + 0.5) * texel, (y + 0.5) * texel) - c
					var lungo: float = d.dot(vv) * 0.62
					var traverso: float = d.dot(Vector2(-vv.y, vv.x)) * 1.2
					var q: float = Vector2(lungo, traverso).length() / R
					if q < 1.0:
						var i: int = posmod(y, LATO) * LATO + posmod(x, LATO)
						inc[i] = maxf(inc[i], smoothstep(0.0, 0.9, 1.0 - q))
	var dist: PackedFloat32Array = _distanze(cop, inc, texel)
	dati.resize(LATO * LATO * 4)
	for i: int in LATO * LATO:
		dati[i * 4] = int(cop[i] * 255.0 + 0.5)
		dati[i * 4 + 1] = int(clampf((cim[i] - FONDO) / (CIELO - FONDO), 0.0, 1.0) * 255.0 + 0.5)
		dati[i * 4 + 2] = int(inc[i] * 255.0 + 0.5)
		dati[i * 4 + 3] = int(clampf(dist[i] / DISTANZA_MAX, 0.0, 1.0) * 255.0)
	var img := Image.create_from_data(LATO, LATO, false, Image.FORMAT_RGBA8, dati)
	if texture == null:
		texture = ImageTexture.create_from_image(img)
	else:
		texture.update(img)


## distanza (metri) da ogni texel alla nuvola più vicina: due passate su due giri, così vale anche a cavallo del bordo
func _distanze(cop: PackedFloat32Array, inc: PackedFloat32Array, texel: float) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	d.resize(LATO * LATO)
	for i: int in d.size():
		d[i] = 0.0 if cop[i] > 0.0 or inc[i] > 0.0 else 1e9
	var diag: float = texel * 1.414
	var M: int = LATO - 1
	for giro: int in 2:
		for y: int in LATO:
			var su: int = ((y - 1) & M) * LATO
			var riga: int = y * LATO
			for x: int in LATO:
				var i: int = riga + x
				if d[i] > 0.0:
					d[i] = minf(d[i], minf(minf(d[riga + ((x - 1) & M)] + texel, d[su + x] + texel), minf(d[su + ((x - 1) & M)] + diag, d[su + ((x + 1) & M)] + diag)))
		for y: int in range(M, -1, -1):
			var giu: int = ((y + 1) & M) * LATO
			var riga: int = y * LATO
			for x: int in range(M, -1, -1):
				var i: int = riga + x
				if d[i] > 0.0:
					d[i] = minf(d[i], minf(minf(d[riga + ((x + 1) & M)] + texel, d[giu + x] + texel), minf(d[giu + ((x + 1) & M)] + diag, d[giu + ((x - 1) & M)] + diag)))
	# meno un texel di margine per il filtro lineare
	for i: int in d.size():
		d[i] = maxf(d[i] - texel * 1.5, 0.0)
	return d


## lettura bilineare della mappa in coordinate meteo: Vector3(copertura, cima in metri, incudine)
func leggi(x: float, z: float) -> Vector3:
	var u: float = x / PERIODO * LATO - 0.5
	var v: float = z / PERIODO * LATO - 0.5
	var x0: int = floori(u)
	var y0: int = floori(v)
	var fx: float = u - x0
	var fy: float = v - y0
	var tot := Vector3.ZERO
	for j: int in 2:
		for i: int in 2:
			var k: int = (posmod(y0 + j, LATO) * LATO + posmod(x0 + i, LATO)) * 4
			var peso: float = (fx if i == 1 else 1.0 - fx) * (fy if j == 1 else 1.0 - fy)
			tot += Vector3(dati[k], dati[k + 1], dati[k + 2]) * (peso / 255.0)
	tot.y = FONDO + tot.y * (CIELO - FONDO)
	return tot
