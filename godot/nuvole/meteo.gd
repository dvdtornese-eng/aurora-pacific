extends RefCounted
## La disposizione delle nuvole, una sola per tutte le versioni (volumetriche, sagome, ombre, densità per il gioco).
## Un quadrato di 32 km che si ripete e si sposta col vento. Ogni nuvola è una delle 16 forme intere cotte da cuoci.py
## (risorse/forme.bin), messa in un punto con il suo raggio e la sua altezza. Il campo dell'aliseo: gruppi in file lungo il
## vento con larghi vuoti di mare in mezzo; in ogni gruppo poche grandi che dominano, con le piccole, sfilacciate e
## semitrasparenti, attaccate attorno. Coordinate «meteo» = mondo - vento * tempo.
## densita_meteo() è la stessa funzione di densita_nuvola() in cuoci.py e di volume/marcia.comp: se cambi l'una, cambiano tutte.

const RISORSE := "res://nuvole/risorse/"
const SEME := 1942
const PERIODO := 32000.0
const LATO := 256
const TEXEL := PERIODO / LATO
const BASE := 650.0            # base piatta dei cumuli, metri
## Richiesta di Davide (23/12): le nuvole solo sullo sfondo, al largo; nessuna dove si gioca. Raggio (in piano) sgombro attorno a
## chi guarda, m: fra SGOMBRO_DA e SGOMBRO_A le nuvole compaiono per gradi. Vale per disegno, ombre e abbagliamento del sole
const SGOMBRO := 18000.0
const SGOMBRO_DA := SGOMBRO * 0.85
const SGOMBRO_A := SGOMBRO * 1.15
const FONDO := 600.0           # fondo e cielo dello strato in cui si marcia
const CIELO := 6000.0
const DISTANZA_MAX := 4000.0   # quanto vale 1 nella mappa delle distanze

# forme (le stesse costanti in cuoci.py e marcia.comp)
const NX := 80
const NY := 56
const NZ := 80
const COLONNE := 4
const RIGHE := 4
const SDF_PIENO := 0.4
const SCALA_GOBBE := 920.0
const GOBBE_MAX := 170.0
const GOBBE_R := 0.23
const MORBIDO_BASSO := 70.0
const MORBIDO_ALTO := 28.0

# disposizione
const CANDIDATI := 16000            # posti provati a ogni passata
const COPERTURA_SERENO := 0.135    # parte del cielo coperta a livello 0, vista dall'alto (era 0,27: Davide ne ha chieste la metà)
const AREA_GRUPPI := 0.55          # parte del mare dove possono nascere i gruppi: il resto sono vuoti di sicuro
## dove stanno i gruppi: onde intere sul quadrato (giri in x, giri in z, peso). La prima fa le file lungo il vento, a 6,4 km
const ONDE: Array[Vector3] = [Vector3(4, 3, 1.0), Vector3(3, -4, 0.8), Vector3(2, -1, 0.75), Vector3(1, 3, 0.6),
	Vector3(5, 1, 0.35), Vector3(-1, 7, 0.2)]
const HUMILIS := Vector2i(0, 4)    # prima forma e quante
const MEDIOCRIS := Vector2i(4, 6)
const CONGESTO := Vector2i(10, 4)
const CUMULONEMBO := Vector2i(14, 2)
const GRANDI := 18                 # i gruppi: ognuno ha nel cuore una nuvola che domina
const GRANDI_LONTANE := 3700.0     # almeno tanto fra una e l'altra
const TORREGGIANTI := 0.30         # quante delle grandi salgono a torre: circa una ogni 9 km
const PIEGATO := 10                # il congesto piegato dal vento in quota (e quello con la cima piatta, 12) non si specchia
const SPARSO := Vector2(950.0, 560.0)   # quanto si sparge un gruppo: lungo il vento e di traverso (scarto tipico)

## nuvole messe a mano nella vecchia isola di prova (posizioni del mondo al secondo 30): x, z, raggio, cima, da che livello.
## Solo con `scenografia`.
const FISSE: Array = [
	[-2240.0, 560.0, 800.0, 2450.0, 0.0],
	[-600.0, -1500.0, 900.0, 2150.0, 0.0],
	[-1320.0, 1230.0, 750.0, 2350.0, 0.0],
	[3500.0, -2100.0, 930.0, 1650.0, 0.0],
	[3100.0, -4100.0, 720.0, 1350.0, 0.0],
]
## cumulonembi (posizioni del mondo al secondo 30): il primo da «nuvoloso», gli altri col temporale
const TORRI: Array[Vector2] = [Vector2(6500, -9500), Vector2(-9500, -9000), Vector2(8000, 6000), Vector2(-11000, 8000), Vector2(13500, -500)]

var scenografia: bool = false
## una nuvola: {centro: Vector2, raggio, alta, cima, forma, specchio, seme, tipo (0 cumulo, 1 cumulonembo),
## densa (1 = compatta; le piccole sono velate, fino a 0,45)}
var nuvole: Array[Dictionary] = []
var forme: Array = []
var _sdf := PackedByteArray()         # la distanza dalle superfici a metà risoluzione, forma dopo forma (per densita)
var indici := PackedInt32Array()      # per ogni punto della mappa, fino a due nuvole (numero + 1, 0 = nessuna)
var texture: ImageTexture             # RGBA8, LATO x LATO: indici (due byte l'uno)
var distanze: ImageTexture            # L8: distanza dalla nuvola più vicina
var dati := PackedFloat32Array()      # per la scheda video: 8 numeri a nuvola
var strato: float = 0.0               # 0..1, coperto basso col maltempo
var copertura: float = 0.0            # parte del cielo davvero coperta dai cumuli (0..1)
var cima_massima: float = BASE
var _base := PackedByteArray()        # rumore base 64^3 (il primo livello ridotto di quello della scheda video)
var _coperti := PackedByteArray()
var _quanti_coperti: int = 0
var _chiave: int = -1
## gli ultimi cieli calcolati: disporre duemila nuvole ferma un telefono per mezzo secondo, e lo stesso cielo lo chiedono la
## preparazione della missione, il volo e chi si nasconde nelle nuvole (nucleo/mondo_sim.gd), a battaglia cominciata
static var _fatti: Array[Dictionary] = []
const RICORDATI := 3


## vero nelle sole missioni in cui ci si nasconde fra le nuvole (lo scrive MotoreMissione.prepara): lì restano com'erano
static var nascondiglio: bool = false


## il raggio sgombro di adesso: 0 = le nuvole arrivano fino a chi guarda (solo dove servono per nascondersi)
static func sgombro() -> float:
	return 0.0 if nascondiglio else SGOMBRO


func _init() -> void:
	_base = FileAccess.get_file_as_bytes(RISORSE + "rumore_piccolo.bin").slice(128 * 128)
	var testo: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(RISORSE + "forme.json"))
	forme = testo["forme"]
	_sdf = FileAccess.get_file_as_bytes(RISORSE + "forme_densita.bin").decompress(COLONNE * RIGHE * NX * NY * NZ / 8, FileAccess.COMPRESSION_GZIP)


## le forme intere (RG8: (NX*COLONNE) x NY x (NZ*RIGHE)), per la sola texture delle volumetriche: non si tengono in memoria
static func forme_intere() -> PackedByteArray:
	return FileAccess.get_file_as_bytes(RISORSE + "forme.bin").decompress(NX * COLONNE * NY * NZ * RIGHE * 2, FileAccess.COMPRESSION_GZIP)


func genera(livello: float, vento: Vector2) -> bool:
	var chiave: int = int(roundf(livello * 20.0)) * 2 + int(scenografia)
	if chiave == _chiave:
		return false
	_chiave = chiave
	var l: float = float(int(roundf(livello * 20.0))) / 20.0
	strato = clampf((l - 1.7) / 1.1, 0.0, 1.0)
	for i: int in _fatti.size():
		var c: Dictionary = _fatti[i]
		if c["chiave"] == chiave and c["vento"] == vento:
			nuvole = c["nuvole"]
			indici = c["indici"]
			copertura = c["copertura"]
			cima_massima = c["cima"]
			_fatti.push_front(_fatti.pop_at(i))
			return true
	_elenco(l, vento)
	_fatti.push_front({"chiave": chiave, "vento": vento, "nuvole": nuvole, "indici": indici, "copertura": copertura, "cima": cima_massima})
	if _fatti.size() > RICORDATI:
		_fatti.pop_back()
	return true


func _elenco(l: float, vento: Vector2) -> void:
	nuvole = []                        # mai svuotare quelli di prima: possono stare in _fatti
	indici = PackedInt32Array()
	indici.resize(LATO * LATO * 2)
	_coperti.resize(LATO * LATO)
	_coperti.fill(0)
	_quanti_coperti = 0
	var spinta: Vector2 = vento * 30.0
	# prima le nuvole grandi, messe in posti decisi
	if l >= 0.9:
		var cresciuto: float = smoothstep(0.9, 1.6, l)
		for k: int in (TORRI.size() if l >= 2.2 else 1):
			_prova(TORRI[k] - spinta, lerpf(3000.0, 3800.0, cresciuto), lerpf(3400.0, 5200.0, cresciuto),
				CUMULONEMBO.x + k % CUMULONEMBO.y, 1.0, 0, 1, 1.0)
	if scenografia:
		var k: int = 0
		for f: Array in FISSE:
			if l >= f[4]:
				var alta: float = float(f[3]) - BASE
				var forma: int = CONGESTO.x + k % CONGESTO.y if alta > 1200.0 else MEDIOCRIS.x + k % MEDIOCRIS.y
				_prova(Vector2(f[0], f[1]) - spinta, f[2], alta / float(forme[forma]["cima"]), forma, 1.0, k + 1, 0, 1.0)
			k += 1
	# poi i cumuli, sempre nello stesso ordine: col tempo che peggiora se ne aggiungono, quelli che c'erano restano
	var obiettivo: float = clampf(COPERTURA_SERENO + 0.075 * minf(l, 1.0) + 0.035 * maxf(l - 1.0, 0.0), 0.0, 0.28)
	var r := RandomNumberGenerator.new()
	r.seed = SEME
	var fasi := PackedFloat32Array()
	for o: Vector3 in ONDE:
		fasi.append(r.randf() * TAU)
	var valori := PackedFloat32Array()
	for y: int in 64:
		for x: int in 64:
			valori.append(_gruppo(Vector2(x, y) * PERIODO / 64.0, fasi))
	valori.sort()
	var soglia: float = valori[int((1.0 - AREA_GRUPPI) * (valori.size() - 1))]
	var cuori: Array[Vector2] = _le_grandi(r, fasi, soglia, obiettivo, vento)
	var lungo: Vector2 = vento.normalized()
	for i: int in CANDIDATI:
		if _quanti_coperti >= obiettivo * LATO * LATO or cuori.is_empty():
			break
		var cuore: Vector2 = cuori[r.randi() % cuori.size()]
		var avanti: float = r.randfn() * SPARSO.x
		var fianco: float = r.randfn() * SPARSO.y
		var taglia: float = r.randf()
		var seme: int = r.randi()
		# quando i gruppi sono pieni (tempo brutto) si allargano fino a riempire i vuoti
		var largo: float = 1.0 + 2.5 * smoothstep(0.4, 1.0, float(i) / CANDIDATI)
		var p: Vector2 = cuore + (lungo * avanti + lungo.orthogonal() * fianco) * largo
		if _pieno(p):
			continue
		var caso := RandomNumberGenerator.new()
		caso.seed = seme
		# le medie non sono tutte uguali: quasi tutte piccine, qualcuna quasi quanto una grande
		var raggio: float = lerpf(520.0, 1200.0, taglia * taglia * taglia)
		if _cumulo(p, raggio, MEDIOCRIS, caso):
			_attorno(p, raggio, 2 + caso.randi() % 5, vento, caso)
	copertura = float(_quanti_coperti) / (LATO * LATO)
	cima_massima = BASE + 100.0
	for n: Dictionary in nuvole:
		cima_massima = maxf(cima_massima, BASE + float(n["alta"]))


## quanto un punto sta dentro un gruppo (più alto, più al centro)
func _gruppo(p: Vector2, fasi: PackedFloat32Array) -> float:
	var v: float = 0.0
	for i: int in ONDE.size():
		var o: Vector3 = ONDE[i]
		v += o.z * cos(TAU * (o.x * p.x + o.y * p.y) / PERIODO + fasi[i])
	return v


## le nuvole che dominano: nel cuore dei gruppi, lontane fra loro, ognuna con le sue piccole attorno
func _le_grandi(r: RandomNumberGenerator, fasi: PackedFloat32Array, soglia: float, obiettivo: float, vento: Vector2) -> Array[Vector2]:
	var messe: Array[Vector2] = []
	for i: int in CANDIDATI:
		if messe.size() >= GRANDI or _quanti_coperti >= obiettivo * LATO * LATO * 0.6:
			break
		var p := Vector2(r.randf() * PERIODO, r.randf() * PERIODO)
		var taglia: float = r.randf()
		var seme: int = r.randi()
		if _gruppo(p, fasi) < soglia or messe.any(func(q: Vector2) -> bool: return giro(q - p).length() < GRANDI_LONTANE):
			continue
		var caso := RandomNumberGenerator.new()
		caso.seed = seme
		var raggio: float = lerpf(1100.0, 1550.0, taglia)
		if _cumulo(p, raggio, CONGESTO if caso.randf() < TORREGGIANTI else MEDIOCRIS, caso):
			messe.append(p)
			_attorno(p, raggio, 6 + caso.randi() % 7, vento, caso)
	return messe


## le piccole attaccate a una grande, allungate lungo il vento
func _attorno(p: Vector2, raggio: float, quante: int, vento: Vector2, caso: RandomNumberGenerator) -> void:
	var lungo: Vector2 = vento.normalized()
	for k: int in quante:
		var avanti: float = raggio * caso.randf_range(0.7, 2.4) * (1.0 if caso.randf() < 0.5 else -1.0)
		var fianco: float = raggio * caso.randf_range(-1.0, 1.0)
		_cumulo(p + lungo * avanti + lungo.orthogonal() * fianco, lerpf(230.0, 500.0, caso.randf() * caso.randf()), HUMILIS, caso)


func _cumulo(p: Vector2, raggio: float, quali: Vector2i, caso: RandomNumberGenerator) -> bool:
	var forma: int = quali.x + caso.randi() % quali.y
	# anche la più piccola ha un corpo: sotto i 250 m la base sfrangiata se la mangerebbe tutta
	var torre: bool = quali == CONGESTO
	var alta: float = maxf(raggio * float(forme[forma]["aspetto"]) * caso.randf_range(0.65 if torre else 0.82, 1.3 if torre else 1.2), 250.0)
	var specchio: float = 1.0 if caso.randf() < 0.5 else -1.0
	if forma == PIEGATO or forma == PIEGATO + 2:
		specchio = 1.0
	var seme: int = 1 + caso.randi() % 60
	# le piccole sono sbuffi che nascono o si disfano: velate
	var densa: float = 1.0 if raggio >= 520.0 else (lerpf(0.4, 0.65, caso.randf()) if raggio < 340.0 else lerpf(0.65, 0.9, caso.randf()))
	return _prova(p, raggio, alta, forma, specchio, seme, 0, densa)


## quasi tutti i posti provati hanno già due nuvole proprio in mezzo: lì _prova direbbe di no con qualunque forma (tutte coprono il
## loro centro: prova_nuvole), quindi non serve nemmeno sceglierla
func _pieno(p: Vector2) -> bool:
	return indici[(posmod(floori(p.y / TEXEL), LATO) * LATO + posmod(floori(p.x / TEXEL), LATO)) * 2 + 1] != 0


## aggiunge la nuvola se in nessun punto ce ne sarebbero più di due
func _prova(p: Vector2, raggio: float, alta: float, forma: int, specchio: float, seme: int, tipo: int, densa: float) -> bool:
	p = Vector2(fposmod(p.x, PERIODO), fposmod(p.y, PERIODO))
	var larga: Array = forme[forma]["larga"]
	var vera: Array = forme[forma]["impronta"]
	var posti := PackedInt32Array()
	var sopra := PackedInt32Array()
	# le colonne della forma toccate da ogni colonna della mappa, con un po' di margine, e quella esatta: le stesse per ogni riga
	var x0: int = floori((p.x - raggio) / TEXEL)
	var tocca := PackedInt32Array()
	var esatta := PackedInt32Array()
	for x: int in range(x0, floori((p.x + raggio) / TEXEL) + 1):
		var cx: float = ((x + 0.5) * TEXEL - p.x) * specchio
		var i0: int = clampi(floori(((cx - TEXEL * 0.7) / raggio * 0.5 + 0.5) * 20.0), 0, 19)
		var i1: int = clampi(floori(((cx + TEXEL * 0.7) / raggio * 0.5 + 0.5) * 20.0), 0, 19)
		tocca.append(((1 << (i1 - i0 + 1)) - 1) << i0)
		var ic: int = floori((cx / raggio * 0.5 + 0.5) * 20.0)
		esatta.append(1 << ic if ic >= 0 and ic < 20 else 0)
	for y: int in range(floori((p.y - raggio) / TEXEL), floori((p.y + raggio) / TEXEL) + 1):
		var cz: float = (y + 0.5) * TEXEL - p.y
		# righe della forma (20 x 20) toccate da questo punto della mappa, con un po' di margine
		var j0: int = clampi(floori(((cz - TEXEL * 0.7) / raggio * 0.5 + 0.5) * 20.0), 0, 19)
		var j1: int = clampi(floori(((cz + TEXEL * 0.7) / raggio * 0.5 + 0.5) * 20.0), 0, 19)
		var jc: int = floori((cz / raggio * 0.5 + 0.5) * 20.0)
		var riga: int = 0
		for j: int in range(j0, j1 + 1):
			riga |= int(larga[j])
		if riga == 0:
			continue
		var vera_qui: int = int(vera[jc]) if jc >= 0 and jc < 20 else 0
		var inizio: int = posmod(y, LATO) * LATO
		for x: int in tocca.size():
			if riga & tocca[x] == 0:
				continue
			var k: int = inizio + posmod(x0 + x, LATO)
			if indici[k * 2 + 1] != 0:
				return false
			posti.append(k)
			if vera_qui & esatta[x] != 0:
				sopra.append(k)
	nuvole.append({"centro": p, "raggio": raggio, "alta": alta, "cima": BASE + alta * float(forme[forma]["cima"]),
		"forma": forma, "specchio": specchio, "seme": seme, "tipo": tipo, "densa": densa})
	var numero: int = nuvole.size()
	for k: int in posti:
		indici[k * 2 + (0 if indici[k * 2] == 0 else 1)] = numero
	for k: int in sopra:
		if _coperti[k] == 0:
			_coperti[k] = 1
			_quanti_coperti += 1
	return true


## le texture e i numeri che servono alla marcia: li chiede solo chi disegna le volumetriche
func prepara_scheda() -> void:
	dati.resize(maxi(nuvole.size(), 1) * 8)
	for i: int in nuvole.size():
		var n: Dictionary = nuvole[i]
		var c: Vector2 = n["centro"]
		var k: int = i * 8
		dati[k] = c.x
		dati[k + 1] = c.y
		dati[k + 2] = n["raggio"]
		dati[k + 3] = n["alta"]
		dati[k + 4] = n["forma"]
		dati[k + 5] = n["specchio"]
		dati[k + 6] = n["seme"]
		dati[k + 7] = n["densa"]
	var byte := PackedByteArray()
	byte.resize(LATO * LATO * 4)
	for i: int in LATO * LATO:
		byte[i * 4] = indici[i * 2] & 255
		byte[i * 4 + 1] = indici[i * 2] >> 8
		byte[i * 4 + 2] = indici[i * 2 + 1] & 255
		byte[i * 4 + 3] = indici[i * 2 + 1] >> 8
	var img := Image.create_from_data(LATO, LATO, false, Image.FORMAT_RGBA8, byte)
	if texture == null:
		texture = ImageTexture.create_from_image(img)
	else:
		texture.update(img)
	var lontano := _distanze()
	var d := Image.create_from_data(LATO, LATO, false, Image.FORMAT_L8, lontano)
	if distanze == null:
		distanze = ImageTexture.create_from_image(d)
	else:
		distanze.update(d)


## distanza da ogni punto alla nuvola più vicina: due passate su due giri, così vale anche a cavallo del bordo
func _distanze() -> PackedByteArray:
	var d := PackedFloat32Array()
	d.resize(LATO * LATO)
	for i: int in d.size():
		d[i] = 0.0 if indici[i * 2] != 0 else 1e9
	var diag: float = TEXEL * 1.414
	var M: int = LATO - 1
	for giro: int in 2:
		for y: int in LATO:
			var su: int = ((y - 1) & M) * LATO
			var riga: int = y * LATO
			for x: int in LATO:
				var i: int = riga + x
				if d[i] > 0.0:
					d[i] = minf(d[i], minf(minf(d[riga + ((x - 1) & M)] + TEXEL, d[su + x] + TEXEL), minf(d[su + ((x - 1) & M)] + diag, d[su + ((x + 1) & M)] + diag)))
		for y: int in range(M, -1, -1):
			var giu: int = ((y + 1) & M) * LATO
			var riga: int = y * LATO
			for x: int in range(M, -1, -1):
				var i: int = riga + x
				if d[i] > 0.0:
					d[i] = minf(d[i], minf(minf(d[riga + ((x + 1) & M)] + TEXEL, d[giu + x] + TEXEL), minf(d[giu + ((x + 1) & M)] + diag, d[giu + ((x - 1) & M)] + diag)))
	var out := PackedByteArray()
	out.resize(LATO * LATO)
	for i: int in d.size():
		# meno un punto e mezzo di margine per il filtro lineare
		out[i] = int(clampf((d[i] - TEXEL * 1.5) / DISTANZA_MAX, 0.0, 1.0) * 255.0)
	return out


## differenza tra due punti sul quadrato che si ripete
static func giro(d: Vector2) -> Vector2:
	return Vector2(wrapf(d.x, -PERIODO / 2.0, PERIODO / 2.0), wrapf(d.y, -PERIODO / 2.0, PERIODO / 2.0))


## densità in un punto in coordinate meteo (0 fuori, 1 nel cuore): la più fitta fra le nuvole che passano di lì
func densita_meteo(x: float, y: float, z: float) -> float:
	if y < BASE - 30.0 or y > cima_massima:
		return 0.0
	var k: int = (floori(fposmod(z, PERIODO) / TEXEL) % LATO * LATO + floori(fposmod(x, PERIODO) / TEXEL) % LATO) * 2
	var d: float = 0.0
	for o: int in 2:
		var i: int = indici[k + o]
		if i != 0:
			d = maxf(d, densita_nuvola(i - 1, x, y, z))
	return d


## la densità di una sola nuvola, senza le increspature fini
func densita_nuvola(i: int, x: float, y: float, z: float) -> float:
	var n: Dictionary = nuvole[i]
	var c: Vector2 = n["centro"]
	var raggio: float = n["raggio"]
	var rel: Vector2 = giro(Vector2(x - c.x, z - c.y))
	var lx: float = rel.x / raggio * float(n["specchio"])
	var ly: float = (y - BASE) / float(n["alta"])
	var lz: float = rel.y / raggio
	if absf(lx) >= 1.0 or absf(lz) >= 1.0 or ly < 0.0 or ly >= 1.0:
		return 0.0
	var s: float = _forma(int(n["forma"]), lx, ly, lz)
	if s <= 0.0:
		return 0.0
	var sdf: float = (0.5 - s) * SDF_PIENO * raggio
	var q: Vector3 = Vector3(rel.x, y, rel.y) + Vector3(37.0, 11.0, 53.0) * float(n["seme"])
	var n1: float = rumore(q / SCALA_GOBBE)
	sdf += (0.52 - n1) * minf(GOBBE_MAX, GOBBE_R * raggio)
	var morbido: float = lerpf(MORBIDO_BASSO, MORBIDO_ALTO, clampf(ly * 2.5, 0.0, 1.0))
	return clampf(-sdf / morbido, 0.0, 1.0) * smoothstep(0.0, 1.0, clampf((y - BASE - n1 * 110.0 + 75.0) / 80.0, 0.0, 1.0)) * float(n["densa"])


## la forma cotta, letta come la legge la scheda video (trilineare dentro la sua casella), a metà risoluzione
func _forma(forma: int, lx: float, ly: float, lz: float) -> float:
	const X := NX / 2
	const Y := NY / 2
	const Z := NZ / 2
	var u: float = clampf((lx * 0.5 + 0.5) * X - 0.5, 0.0, X - 1.0)
	var v: float = clampf(ly * Y - 0.5, 0.0, Y - 1.0)
	var w: float = clampf((lz * 0.5 + 0.5) * Z - 0.5, 0.0, Z - 1.0)
	var i: int = mini(int(u), X - 2)
	var j: int = mini(int(v), Y - 2)
	var k: int = mini(int(w), Z - 2)
	var fx: float = u - i
	var fy: float = v - j
	var fz: float = w - k
	var o: int = ((forma * Z + k) * Y + j) * X + i
	var a: float = lerpf(lerpf(_sdf[o], _sdf[o + 1], fx), lerpf(_sdf[o + X], _sdf[o + X + 1], fx), fy)
	o += X * Y
	var b: float = lerpf(lerpf(_sdf[o], _sdf[o + 1], fx), lerpf(_sdf[o + X], _sdf[o + X + 1], fx), fy)
	return lerpf(a, b, fz) / 255.0


## il rumore base letto dal processore (trilineare, ripetuto), dal primo livello ridotto
func rumore(p: Vector3) -> float:
	var q: Vector3 = p * 64.0 - Vector3(0.5, 0.5, 0.5)
	var i := Vector3i(q.floor())
	var f: Vector3 = q - q.floor()
	var tot: float = 0.0
	for k: int in 8:
		var o := Vector3i(k & 1, (k >> 1) & 1, k >> 2)
		var c := Vector3i((i.x + o.x) & 63, (i.y + o.y) & 63, (i.z + o.z) & 63)
		var peso: float = (f.x if o.x == 1 else 1.0 - f.x) * (f.y if o.y == 1 else 1.0 - f.y) * (f.z if o.z == 1 else 1.0 - f.z)
		tot += _base[c.z * 4096 + c.y * 64 + c.x] * peso
	return tot / 255.0
