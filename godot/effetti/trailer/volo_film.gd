class_name VoloFilm
extends RefCounted
## La strada di un aereo in una ripresa, disegnata da pochi numeri e non dal modello di volo: quanto vira, quanto sale, quanto corre.
## Tutto il resto ne esce da sé, come nel volo vero: la bancata è quella che serve a reggere la virata, il muso sta sopra la
## traiettoria di quanto chiede il carico, e il rollio comincia un attimo prima della virata (regola 2 di Davide, GDD capitolo 9).
##   { "prua": gradi da nord all'inizio, "vel": m/s, "piega": gradi di bancata nel tempo (+ = a destra; la virata è quella che ne viene),
##     "salita": gradi nel tempo; oppure "carico": g nel tempo, come tirando la barra, e la salita scritta è solo quella all'inizio,
##     "giro": gradi di rollio in più nel tempo (un tonneau),
##     "passa": [x, y, z], "passa_a": s }        la strada si sposta tutta perché a quel secondo l'aereo sia in quel punto
## «nel tempo» = un numero, oppure punti [[s, valore], …] uniti con curve morbide. Tempi in secondi dall'inizio della ripresa.

const PRIMA: float = 6.0                  ## s di volo prima della ripresa: scie, elica e pilota sono già avviati
const DOPO: float = 1.5
const PASSO: float = 1.0 / 120.0
const ANTICIPO: float = 0.12              ## s: di tanto il rollio precede la virata
const MORBIDO: float = 0.16               ## s: quanto è lisciata la bancata
const MUSO_FERMO: float = 0.010           ## rad: incidenza a carico zero, e quanta se ne aggiunge per ogni g
const MUSO_PER_G: float = 0.022

var durata: float
var _pos := PackedVector3Array()
var _vel := PackedVector3Array()
var _bancata := PackedFloat32Array()      ## rad, destra positiva, contata senza salti
var _carico := PackedFloat32Array()       ## g


func _init(d: Dictionary, quanto: float) -> void:
	durata = quanto
	var n: int = int((PRIMA + durata + DOPO) / PASSO) + 2
	var zero: int = int(PRIMA / PASSO)
	_vel.resize(n)
	# prua e salita date sono quelle all'inizio della ripresa: da lì si va avanti, e indietro per il volo fatto prima
	var prua: float = deg_to_rad(float(d.get("prua", 0.0)))
	var sale: float = deg_to_rad(nel_tempo(d.get("salita", 0.0), 0.0))
	for senso: int in [1, -1]:
		var h: float = prua
		var g: float = sale
		for i: int in range(zero, n if senso > 0 else -1, senso):
			var t: float = i * PASSO - PRIMA
			_vel[i] = Vector3(sin(h) * cos(g), sin(g), -cos(h) * cos(g)) * nel_tempo(d.get("vel", 110.0), t)
			var gira: Vector2 = _gira(d, t, g)
			h += gira.x * PASSO * senso
			g = g + gira.y * PASSO * senso if d.has("carico") else deg_to_rad(nel_tempo(d.get("salita", 0.0), t + PASSO * senso))
	var p: Vector3 = Vector3.ZERO
	for i: int in n:
		_pos.append(p)
		p += _vel[i] * PASSO
	var qui: Vector3 = _leggi(_pos, float(d.get("passa_a", 0.0)))
	var meta: Vector3 = punto(d.get("passa", [0.0, 1000.0, 0.0]))
	for i: int in n:
		_pos[i] += meta - qui
	_inclina(d, n)


## (prua, salita) in rad/s con quella bancata. Se c'è il carico comanda lui, come tirando la barra; se no la salita è quella scritta
func _gira(d: Dictionary, t: float, sale: float) -> Vector2:
	var piega: float = deg_to_rad(nel_tempo(d.get("piega", 0.0), t))
	var v: float = nel_tempo(d.get("vel", 110.0), t)
	if d.has("carico"):
		var tira: float = nel_tempo(d["carico"], t) * Numeri.G
		return Vector2(tira * sin(piega) / (v * cos(sale)), (tira * cos(piega) - Numeri.G * cos(sale)) / v)
	var richiama: float = deg_to_rad(nel_tempo(d.get("salita", 0.0), t + PASSO) - nel_tempo(d.get("salita", 0.0), t - PASSO)) / (2.0 * PASSO)
	return Vector2((Numeri.G * cos(sale) + v * richiama) * tan(piega) / (v * cos(sale)), richiama)


## la portanza regge il peso e fa curvare: l'aereo si inclina da quella parte
func _inclina(d: Dictionary, n: int) -> void:
	var grezza := PackedFloat32Array()
	var prima: float = 0.0
	for i: int in n:
		var t: float = i * PASSO - PRIMA
		var a: Vector3 = (_vel[mini(i + 1, n - 1)] - _vel[maxi(i - 1, 0)]) / (PASSO * float(mini(i + 1, n - 1) - maxi(i - 1, 0)))
		var avanti: Vector3 = _vel[i].normalized()
		var su: Vector3 = a + Vector3.UP * Numeri.G
		su -= avanti * su.dot(avanti)
		_carico.append(su.length() / Numeri.G)
		var destra: Vector3 = avanti.cross(Vector3.UP).normalized()
		var b: float = atan2(su.dot(destra), su.dot(destra.cross(avanti))) if su.length() > 0.5 else prima
		b = prima + wrapf(b - prima, -PI, PI) if not d.has("carico") else deg_to_rad(nel_tempo(d.get("piega", 0.0), t))
		grezza.append(b)
		prima = b
	var largo: int = int(MORBIDO * 2.5 / PASSO)
	for i: int in n:
		var somma: float = 0.0
		var peso: float = 0.0
		for k: int in range(-largo, largo + 1, 4):
			var w: float = exp(-0.5 * pow(k * PASSO / MORBIDO, 2.0))
			somma += grezza[clampi(i + k + int(ANTICIPO / PASSO), 0, n - 1)] * w
			peso += w
		_bancata.append(somma / peso + deg_to_rad(nel_tempo(d.get("giro", 0.0), i * PASSO - PRIMA)))


func pos(t: float) -> Vector3:
	return _leggi(_pos, t)


func vel(t: float) -> Vector3:
	return _leggi(_vel, t)


func bancata(t: float) -> float:
	return _numero(_bancata, t)


func carico(t: float) -> float:
	return _numero(_carico, t)


## l'assetto: muso sulla rotta più l'incidenza, inclinato della bancata. `in_piu` = (rollio, beccheggio) in rad, i ritocchi di chi pilota
func assetto(t: float, in_piu: Vector2 = Vector2.ZERO) -> Basis:
	var avanti: Vector3 = vel(t).normalized()
	var b: Basis = Basis.looking_at(avanti, Vector3.UP) * Basis(Vector3.BACK, -(bancata(t) + in_piu.x))
	return b * Basis(Vector3.RIGHT, MUSO_FERMO + MUSO_PER_G * clampf(carico(t), 0.0, 6.0) + in_piu.y)


## il riferimento che segue la rotta e tiene l'orizzonte dritto: ci stanno attaccati i gregari e le camere
func rotta(t: float) -> Basis:
	var avanti: Vector3 = vel(t)
	return Basis.looking_at(avanti.normalized(), Vector3.UP)


func _indice(t: float, quanti: int) -> float:
	return clampf((t + PRIMA) / PASSO, 0.0, quanti - 1.001)


func _leggi(v: PackedVector3Array, t: float) -> Vector3:
	var x: float = _indice(t, v.size())
	return v[int(x)].lerp(v[int(x) + 1], x - floorf(x))


func _numero(v: PackedFloat32Array, t: float) -> float:
	var x: float = _indice(t, v.size())
	return lerpf(v[int(x)], v[int(x) + 1], x - floorf(x))


## un numero fisso, o punti [secondo, valore] uniti con curve che non superano mai i punti e arrivano ferme agli estremi
static func nel_tempo(v: Variant, t: float) -> float:
	if not v is Array:
		return float(v)
	var i: int = _tratto(v, t)
	if i < 0:
		return float(v[0][1])
	if i >= (v as Array).size() - 1:
		return float(v[-1][1])
	return _curva(float(v[maxi(i - 1, 0)][1]), float(v[i][1]), float(v[i + 1][1]), float(v[mini(i + 2, v.size() - 1)][1]), i, v, t)


## lo stesso con punti [secondo, [x, y, z]]; [x, y, z] da solo = fermo
static func punto_nel_tempo(v: Array, t: float) -> Vector3:
	if not v[0] is Array:
		return punto(v)
	var i: int = _tratto(v, t)
	if i < 0:
		return punto(v[0][1])
	if i >= v.size() - 1:
		return punto(v[-1][1])
	var r: Vector3 = Vector3.ZERO
	for asse: int in 3:
		r[asse] = _curva(float(v[maxi(i - 1, 0)][1][asse]), float(v[i][1][asse]), float(v[i + 1][1][asse]), float(v[mini(i + 2, v.size() - 1)][1][asse]), i, v, t)
	return r


static func punto(a: Array) -> Vector3:
	return Vector3(float(a[0]), float(a[1]), float(a[2]))


static func _tratto(v: Array, t: float) -> int:
	var i: int = -1
	while i + 1 < v.size() and float(v[i + 1][0]) <= t:
		i += 1
	return i


# pendenze monotone (Fritsch e Carlson, semplificate): niente rimbalzi oltre i punti dati
static func _curva(p0: float, p1: float, p2: float, p3: float, i: int, v: Array, t: float) -> float:
	var ta: float = float(v[i][0])
	var tb: float = float(v[i + 1][0])
	var l: float = maxf(tb - ta, 1e-4)
	var m: float = (p2 - p1) / l
	var prima: float = (p1 - p0) / maxf(ta - float(v[maxi(i - 1, 0)][0]), 1e-4) if i > 0 else 0.0
	var dopo: float = (p3 - p2) / maxf(float(v[mini(i + 2, v.size() - 1)][0]) - tb, 1e-4) if i + 2 < v.size() else 0.0
	var da: float = 0.0 if prima * m <= 0.0 else signf(m) * minf(absf(prima + m) * 0.5, 3.0 * minf(absf(prima), absf(m)))
	var a: float = 0.0 if dopo * m <= 0.0 else signf(m) * minf(absf(dopo + m) * 0.5, 3.0 * minf(absf(dopo), absf(m)))
	var x: float = (t - ta) / l
	var x2: float = x * x
	var x3: float = x2 * x
	return (2.0 * x3 - 3.0 * x2 + 1.0) * p1 + (x3 - 2.0 * x2 + x) * l * da + (3.0 * x2 - 2.0 * x3) * p2 + (x3 - x2) * l * a
