class_name CopioneSfondo
extends RefCounted
## La battaglia attorno a chi gioca: dove stanno flotte, duelli, bombardieri, cannoni e mezzi da sbarco, e come si muovono. Solo
## conti, niente nodi: ogni posizione è una funzione del tempo del mondo, così pausa, rallentatore e replay danno la stessa scena.
## Non tocca la simulazione: nessuna missione si vince o si perde per quello che succede qui. La disegna `sfondo.gd`.

const USA: int = 0
const GIAPPONE: int = 1
const R_FLOTTA: float = 850.0            ## raggio del giro di una flotta (stretto fra le isole: poco più della metà)
const SCARTO: float = 0.27               ## di quanto lo schermo di scorta gira più largo o più stretto della fila
const VELOCITA_NAVE: float = 12.0        ## m/s
const FRA_FLOTTE: float = 2600.0         ## metri fra le due flotte, almeno
const DA_NAVI_VERE: float = 1700.0       ## metri fra una flotta di sfondo e le navi della missione
const QUOTA_MINIMA: float = 550.0        ## i duelli si fanno alla quota di chi gioca, mai più in basso di così
const PASSO_VIA: float = 20.0            ## metri fra un punto e l'altro della strada di una colonna
const FRA_MEZZI: float = 24.0            ## metri fra un mezzo e l'altro di una colonna
const VELOCITA_CARRO: float = 5.0        ## m/s
const COLONNA_USA: Array = ["sherman", "jeep", "sherman", "sherman", "jeep", "sherman"]
const COLONNA_GIAPPONE: Array = ["chi_ha", "ha_go", "chi_ha", "ha_go", "chi_ha", "ha_go"]

## Che cosa NON mettere, per operazione (prefisso) o per missione. In ricognizione si deve trovare una flotta: nessuna nemica finta.
## Pearl Harbor (op1) e il raid su Tokyo (op2) non hanno flotte giapponesi in vista; gli sbarchi solo dove ci furono.
const SENZA: Dictionary = {
	"op1": ["navi_nemiche", "sbarco"], "op2": ["sbarco"], "op3": ["sbarco"], "op10": ["sbarco"],
	"op1-s1": ["navi_nemiche", "sbarco"], "op2-s1": ["navi_nemiche", "sbarco"], "op3-s1": ["navi_nemiche", "sbarco"],
	"op4-s2": ["navi_nemiche"], "op5-s2": ["navi_nemiche"], "op7-s1": ["navi_nemiche"], "op8-m3": ["navi_nemiche"],
	"scuola": ["navi_nemiche", "duelli", "sbarco", "bolla"],
}

## [USA, Giappone]; prima e dopo la metà del 1943
const CACCIA: Array = [[["f4f", "f4f", "p40", "sbd", "p38"], ["a6m", "a6m", "b5n", "a6m"]], [["f6f", "f6f", "f4u", "p47", "tbf"], ["a6m", "a6m", "d4y", "b6n"]]]
const BOMBARDIERI: Array = [["b25", "g4m"], ["b25", "g4m"]]
const FLOTTE: Array = [
	[["minneapolis", "fletcher", "fletcher", "trasporto", "fletcher", "minneapolis", "fletcher"], ["mogami", "fubuki", "fubuki", "haruna", "nagara", "fubuki", "mogami"]],
	[["essex", "fletcher", "minneapolis", "fletcher", "casablanca", "fletcher", "trasporto"], ["haruna", "fubuki", "mogami", "fubuki", "nagara", "fubuki", "trasporto"]],
]


class NaveSfondo extends RefCounted:
	var modello: String
	var squadra: int
	var centro: Vector3
	var raggio: float
	var angolo: float                 ## a t = 0
	var giro: float                   ## rad/s, col segno
	var colpita_a: float = INF        ## ora del mondo in cui l'ha presa una bomba: brucia e poi affonda

	func posa(t: float) -> Transform3D:
		var a: float = angolo + giro * t
		var p := centro + Vector3(cos(a), 0.0, sin(a)) * raggio
		var avanti := Vector3(-sin(a), 0.0, cos(a)) * signf(giro)
		var base := Basis.looking_at(avanti, Vector3.UP)
		var giu: float = maxf(t - colpita_a - 14.0, 0.0)
		if giu > 0.0:
			p.y -= minf(giu * 0.35, 30.0)
			base = base * Basis(Vector3.FORWARD, minf(giu * 0.008, 0.45)) * Basis(Vector3.RIGHT, -minf(giu * 0.002, 0.08))
		return Transform3D(base, p)

	func affondata(t: float) -> bool:
		return t - colpita_a > 100.0


## un caccia che ne insegue un altro (centro.y è la quota attorno a cui girano): l'inseguito segue una pista che si annoda su se stessa, chi insegue la ripercorre poco dopo.
## A metà di ogni giro di `periodo` secondi l'inseguito è colpito e precipita; al giro dopo ne arriva un altro dall'alto
class Duello extends RefCounted:
	var preda: String
	var cacciatore: String
	var squadra_preda: int
	var centro: Vector3
	var ampio: Vector2
	var quota: float
	var onda: float
	var w: float
	var fase: float
	var periodo: float
	var sfasato: float

	const RITARDO: float = 1.7        ## secondi fra inseguito e inseguitore: 150 m

	func pista(t: float) -> Vector3:
		return centro + Vector3(ampio.x * sin(w * t + fase), quota + onda * sin(2.0 * w * t + fase * 1.7), ampio.y * cos(0.73 * w * t + fase * 0.5))

	func giro(t: float) -> int:
		return floori((t + sfasato) / periodo)

	func inizio_giro(t: float) -> float:
		return giro(t) * periodo - sfasato

	func colpito_a(t: float) -> float:
		return inizio_giro(t) + periodo * 0.62

	## dove sta l'inseguito. y sotto il suolo = non c'è più (si è schiantato)
	func posto_preda(t: float) -> Vector3:
		var k: float = colpito_a(t)
		if t < k:
			var p: Vector3 = pista(t)
			p.y += 700.0 * (1.0 - smoothstep(0.0, 6.0, t - inizio_giro(t)))
			return p
		var dt: float = t - k
		var p0: Vector3 = pista(k)
		var v: Vector3 = (p0 - pista(k - 0.1)) * 10.0
		var avanti: float = (1.0 - exp(-0.18 * dt)) / 0.18
		return Vector3(p0.x + v.x * avanti, p0.y + minf(v.y, 0.0) * avanti - 14.0 * dt - 4.5 * dt * dt, p0.z + v.z * avanti)

	func posto_cacciatore(t: float) -> Vector3:
		return pista(t - RITARDO) + Vector3(0.0, 9.0, 0.0)


## bombardieri in formazione che attraversano il campo, e ripartono da capo quando sono lontani
class Stormo extends RefCounted:
	var modello: String
	var squadra: int
	var da: Vector3
	var verso: Vector3
	var lungo: float
	var velocita: float
	var scarto: float
	var quanti: int

	func posto(i: int, t: float) -> Vector3:
		var s: float = fposmod(velocita * t + scarto, lungo)
		var lato := Vector3(-verso.z, 0.0, verso.x)
		var riga: int = (i + 1) / 2
		var fianco: float = (1.0 if i % 2 == 1 else -1.0) * riga
		return da + verso * (s - riga * 55.0) + lato * fianco * 48.0 + Vector3.UP * (riga * 7.0)


class Barca extends RefCounted:
	var da: Vector3
	var a: Vector3
	var durata: float
	var scarto: float

	func posa(t: float) -> Transform3D:
		var u: float = fposmod(t / durata + scarto, 1.0)
		var p: Vector3 = da.lerp(a, minf(u * 1.22, 1.0))
		return Transform3D(Basis.looking_at((a - da).normalized(), Vector3.UP), p)

	func in_corsa(t: float) -> bool:
		return fposmod(t / durata + scarto, 1.0) * 1.22 < 1.0


## carri e jeep in fila lungo una strada tutta di terra, verso il nemico: chi arriva in fondo salta in aria e ne riparte un altro
class Colonna extends RefCounted:
	var via: PackedVector3Array          ## punti a terra ogni PASSO_VIA metri, dalla partenza al fronte
	var squadra: int
	var mezzi: Array = []
	var scarto: float

	func lunga() -> float:
		return (via.size() - 1) * PASSO_VIA

	## metri fatti dal mezzo i al tempo t
	func strada(i: int, t: float) -> float:
		return fposmod(VELOCITA_CARRO * t + scarto - i * FRA_MEZZI, lunga())

	func posa(s: float) -> Transform3D:
		var k: int = clampi(floori(s / PASSO_VIA), 0, via.size() - 2)
		var avanti: Vector3 = via[k + 1] - via[k]
		return Transform3D(Basis.looking_at(avanti.normalized(), Vector3.UP), via[k].lerp(via[k + 1], clampf(s / PASSO_VIA - k, 0.0, 1.0)))


var navi: Array[NaveSfondo] = []
var duelli: Array[Duello] = []
var stormi: Array[Stormo] = []
var barche: Array[Barca] = []
var cannoni: Array[Vector3] = []          ## contraerea sulle isole
var cannoni_di: PackedInt32Array = []     ## di chi è ognuno
var fronte: Array[Vector3] = []           ## dove a terra si combatte: scoppi
var fumi: Array[Vector3] = []             ## incendi a terra che non si spengono
var colonne: Array[Colonna] = []          ## carri e jeep
var relitti: Array[Vector3] = []          ## carri colpiti, fermi, che fumano
var flotte: Array[Vector3] = []           ## centro della flotta di ogni squadra (Vector3.INF se manca)


static func senza(missione: String) -> Array:
	var via: Array = []
	for chiave: String in SENZA:
		if missione == chiave or missione.begins_with(chiave + "-"):
			via.append_array(SENZA[chiave])
	return via


## 0 = 1941-metà 1943, 1 = dopo. Dal numero dell'operazione; nei voli liberi dall'aereo di chi gioca
static func epoca(missione: String, aereo: String) -> int:
	if missione.begins_with("op"):
		return 1 if missione.substr(2).to_int() >= 6 else 0
	return 1 if aereo in ["f6f", "f4u", "p47", "p51", "j2m"] else 0


## d: seme, centro, partenza (Vector3), quota (Callable(x, z) -> metri, 0 il mare), evita (PackedVector3Array: navi vere),
## epoca, telefono (bool), senza (Array)
static func componi(d: Dictionary) -> CopioneSfondo:
	var c := CopioneSfondo.new()
	var caso := RandomNumberGenerator.new()
	caso.seed = int(d["seme"])
	var quota: Callable = d["quota"]
	var centro: Vector3 = d["centro"]
	var partenza: Vector3 = d["partenza"]
	var telefono: bool = d.get("telefono", false)
	var via: Array = d.get("senza", [])
	var e: int = d.get("epoca", 0)
	centro.y = 0.0
	var verso_casa := Vector3(partenza.x - centro.x, 0.0, partenza.z - centro.z)
	verso_casa = verso_casa.normalized() if verso_casa.length() > 100.0 else Vector3.BACK
	c._flotte(caso, quota, centro, verso_casa, d.get("evita", PackedVector3Array()), e, 5 if telefono else 7, via)
	c._convoglio(caso, quota, partenza, -verso_casa, d.get("evita", PackedVector3Array()), e, 3 if telefono else 4)
	var mezzo: Vector3 = centro.lerp(Vector3(partenza.x, 0.0, partenza.z), 0.5)
	if not "duelli" in via:
		for i: int in (6 if telefono else 9):
			c.duelli.append(_duello(caso, partenza, -verso_casa, i, e))
			c.duelli[i].centro.y = maxf(partenza.y, QUOTA_MINIMA)
	for s: int in 2:
		c.stormi.append(_stormo(caso, centro, verso_casa, s, e, 5 if telefono else 7))
		c.stormi[s].da.y += maxf(partenza.y - 1200.0, 0.0)
	c._terra(caso, quota, centro, mezzo, telefono, via)
	return c


## i duelli nascono davanti a chi gioca, a ventaglio
static func _duello(caso: RandomNumberGenerator, partenza: Vector3, avanti: Vector3, i: int, e: int) -> Duello:
	var d := Duello.new()
	d.squadra_preda = GIAPPONE if i % 3 != 2 else USA     # due su tre li vinciamo noi
	var usa: Array = CACCIA[e][USA]
	var jap: Array = CACCIA[e][GIAPPONE]
	var nostro: String = usa[caso.randi() % usa.size()]
	var loro: String = jap[caso.randi() % jap.size()]
	d.preda = loro if d.squadra_preda == GIAPPONE else nostro
	d.cacciatore = nostro if d.squadra_preda == GIAPPONE else loro
	var ang: float = [-0.35, 0.3, -0.9, 0.85, 0.0, -1.9, 1.8, 2.7, -2.6][i % 9] + caso.randf_range(-0.15, 0.15)
	var dove: Vector3 = avanti.rotated(Vector3.UP, ang) * caso.randf_range(380.0, 850.0)
	d.centro = Vector3(partenza.x + dove.x, 0.0, partenza.z + dove.z)
	d.ampio = Vector2(caso.randf_range(180.0, 380.0), caso.randf_range(180.0, 380.0))
	d.quota = caso.randf_range(-220.0, 260.0)     ## sopra o sotto chi gioca: il duello sta in centro.y, che lo segue
	d.onda = caso.randf_range(60.0, 160.0)
	d.w = caso.randf_range(0.19, 0.27)
	d.fase = caso.randf() * TAU
	d.periodo = caso.randf_range(30.0, 48.0)
	d.sfasato = caso.randf() * d.periodo
	return d


static func _stormo(caso: RandomNumberGenerator, centro: Vector3, verso_casa: Vector3, squadra: int, e: int, quanti: int) -> Stormo:
	var s := Stormo.new()
	s.squadra = squadra
	s.modello = BOMBARDIERI[e][squadra]
	s.quanti = quanti
	s.verso = (-verso_casa if squadra == USA else verso_casa).rotated(Vector3.UP, caso.randf_range(-0.5, 0.5))
	s.lungo = 13000.0
	s.da = centro - s.verso * s.lungo * 0.5 + Vector3(-s.verso.z, 0.0, s.verso.x) * caso.randf_range(-1800.0, 1800.0)
	s.da.y = caso.randf_range(1500.0, 2100.0) + 350.0 * squadra
	s.velocita = 85.0
	s.scarto = caso.randf_range(0.2, 0.7) * s.lungo
	return s


func _flotte(caso: RandomNumberGenerator, quota: Callable, centro: Vector3, verso_casa: Vector3, evita: PackedVector3Array, e: int, quante: int, via: Array) -> void:
	flotte = [Vector3.INF, Vector3.INF]
	for squadra: int in 2:
		if squadra == GIAPPONE and "navi_nemiche" in via:
			continue
		var voluto: Vector3 = verso_casa if squadra == USA else -verso_casa
		var meglio := Vector3.INF
		var voto: float = INF
		var r: float = R_FLOTTA
		# prima un giro largo vicino; fra le isole un giro stretto o più al largo
		for largo: float in [R_FLOTTA, R_FLOTTA * 0.55]:
			for dist: float in [2900.0, 3600.0, 4400.0, 5300.0, 2300.0, 6500.0, 8000.0, 10000.0, 12500.0]:
				for i: int in 16:
					var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0)
					var p: Vector3 = centro + dir * dist
					var v: float = dir.angle_to(voluto) * 1600.0 + absf(dist - 3400.0) * 0.6
					if v >= voto:
						continue
					if flotte[USA] != Vector3.INF and p.distance_to(flotte[USA]) < FRA_FLOTTE:
						continue
					var libero: bool = true
					for n: Vector3 in evita:
						libero = libero and Vector2(n.x - p.x, n.z - p.z).length() > DA_NAVI_VERE + largo
					if libero and _mare(quota, p, largo):
						meglio = p
						voto = v
						r = largo
			if meglio != Vector3.INF:
				break
		if meglio == Vector3.INF:
			continue
		flotte[squadra] = meglio
		var tipi: Array = FLOTTE[e][squadra]
		var w: float = VELOCITA_NAVE / r * (1.0 if caso.randf() < 0.5 else -1.0)
		var a0: float = caso.randf() * TAU
		for i: int in quante:
			var n := NaveSfondo.new()
			n.modello = tipi[i % tipi.size()]
			n.squadra = squadra
			n.centro = meglio
			# due colonne: la fila grossa sul raggio, lo schermo di scorta poco fuori o dentro
			n.raggio = r * (1.0 + (0.0 if i % 2 == 0 else (SCARTO if i % 4 == 1 else -SCARTO))) + caso.randf_range(-20.0, 20.0)
			n.giro = w * r / n.raggio
			n.angolo = a0 - signf(w) * i * 300.0 / r
			navi.append(n)


## un piccolo convoglio nostro proprio davanti a chi parte: così dal primo momento sotto c'è qualcosa che naviga
func _convoglio(caso: RandomNumberGenerator, quota: Callable, partenza: Vector3, avanti: Vector3, evita: PackedVector3Array, e: int, quante: int) -> void:
	var r: float = R_FLOTTA * 0.55
	var base: float = clampf(partenza.y * 3.0, 2400.0, 9000.0)      # più in alto si parte, più in là: se no sta sotto le ali
	for dist: float in [base, base * 1.3, base * 1.7, base * 0.7]:
		for giro: float in [0.15, -0.15, 0.5, -0.5, 0.9, -0.9]:
			var p: Vector3 = Vector3(partenza.x, 0.0, partenza.z) + avanti.rotated(Vector3.UP, giro) * dist
			var libero: bool = true
			for f: Vector3 in flotte:
				libero = libero and (f == Vector3.INF or p.distance_to(f) > FRA_FLOTTE * 0.7)
			for n: Vector3 in evita:
				libero = libero and Vector2(n.x - p.x, n.z - p.z).length() > DA_NAVI_VERE + r
			if not libero or not _mare(quota, p, r):
				continue
			var w: float = VELOCITA_NAVE / r
			var a0: float = caso.randf() * TAU
			for i: int in quante:
				var n := NaveSfondo.new()
				n.modello = "trasporto" if i % 2 == 0 else String(FLOTTE[e][USA][0])
				n.squadra = USA
				n.centro = p
				n.raggio = r
				n.giro = w
				n.angolo = a0 - i * 260.0 / r
				navi.append(n)
			return


## mare lungo tutti i giri che faranno le navi (e un po' più in là): prima un colpo d'occhio, poi fitto
static func _mare(quota: Callable, p: Vector3, raggio: float) -> bool:
	if float(quota.call(p.x, p.z)) > 0.05:
		return false
	for passo: int in [6, 1]:
		for k: float in [1.0 + SCARTO, 1.0, 1.0 - SCARTO]:
			var r: float = raggio * k
			var quanti: int = ceili(TAU * r / 12.0)      # fitto: i denti di scogliera di pochi metri ci passavano in mezzo
			for i: int in range(0, quanti, passo):
				var a: float = TAU * i / quanti
				if float(quota.call(p.x + cos(a) * r, p.z + sin(a) * r)) > 0.05:
					return false
	return true


func _terra(caso: RandomNumberGenerator, quota: Callable, centro: Vector3, mezzo: Vector3, telefono: bool, via: Array) -> void:
	var punti: Array[Vector3] = []
	for giro: Vector3 in [centro, mezzo]:
		for i: int in 160:
			var a: float = caso.randf() * TAU
			var r: float = sqrt(caso.randf()) * 4200.0
			var x: float = giro.x + cos(a) * r
			var z: float = giro.z + sin(a) * r
			var h: float = quota.call(x, z)
			if h < 1.5 or h > 650.0:
				continue
			if absf(float(quota.call(x + 40.0, z)) - h) > 14.0 or absf(float(quota.call(x, z + 40.0)) - h) > 14.0:
				continue
			punti.append(Vector3(x, h, z))
	if punti.is_empty():
		return
	var quanti_cannoni: int = 10 if telefono else 14
	for p: Vector3 in punti:
		if cannoni.size() >= quanti_cannoni:
			break
		var libero: bool = true
		for q: Vector3 in cannoni:
			libero = libero and p.distance_to(q) > 260.0
		if libero:
			# chi è verso casa è nostro, chi è dall'altra parte è loro
			cannoni.append(p)
			cannoni_di.append(USA if p.distance_to(mezzo) < p.distance_to(centro + (centro - mezzo)) else GIAPPONE)
	var posti: int = 4 if telefono else 6
	var scontri: Array[Vector3] = _scontri(caso, quota, punti, mezzo, posti, 5 if telefono else 6)
	for p: Vector3 in scontri:          # prima dove si sparano i carri: lì si concentrano gli scoppi
		for i: int in 3:
			fronte.append(p + Vector3(caso.randf_range(-45.0, 45.0), 0.0, caso.randf_range(-45.0, 45.0)))
	for p: Vector3 in punti:
		if fronte.size() >= 24:
			break
		fronte.append(p + Vector3(caso.randf_range(-60.0, 60.0), 0.0, caso.randf_range(-60.0, 60.0)))
	for p: Vector3 in punti:
		if fumi.size() >= (2 if telefono else 3):
			break
		var libero: bool = true
		for q: Vector3 in fumi:
			libero = libero and p.distance_to(q) > 900.0
		if libero:
			fumi.append(p)
	if "sbarco" in via:
		return
	var spiagge: Array[Vector3] = []
	for p: Vector3 in punti:
		if spiagge.size() >= (2 if telefono else 3):
			break
		if p.y > 25.0:
			continue
		for i: int in 8:
			var dir := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
			# si cammina verso il mare finché c'è terra, poi dal largo in qua deve essere tutta acqua
			var riva := Vector3.INF
			for passo: int in 30:
				var q: Vector3 = p + dir * (passo * 30.0)
				if float(quota.call(q.x, q.z)) <= 0.05:
					riva = Vector3(q.x, 0.0, q.z)
					break
			if riva == Vector3.INF:
				continue
			var mare: bool = true
			var fianco := Vector3(-dir.z, 0.0, dir.x)
			for k: int in range(-1, 2):        # tutte e tre le corsie dei mezzi, dalla riva al largo
				for passo: int in range(1, 31):
					var q: Vector3 = riva + dir * (passo * 30.0) + fianco * (k * 38.0 * (1.0 + passo / 30.0))
					mare = mare and float(quota.call(q.x, q.z)) <= 0.05
			var lontana: bool = true
			for s: Vector3 in spiagge:
				lontana = lontana and riva.distance_to(s) > 350.0
			if mare and lontana:
				spiagge.append(riva)
				for k: int in 3:
					var b := Barca.new()
					var lato := Vector3(-dir.z, 0.0, dir.x) * (k - 1) * 38.0
					b.a = riva + lato
					b.da = riva + dir * 900.0 + lato * 2.0
					b.durata = 110.0
					b.scarto = caso.randf() * 0.25 + k * 0.33
					barche.append(b)
				# e i primi carri sbarcati risalgono la spiaggia
				var asciutto: Vector3 = _asciutto(quota, riva, -dir)
				if asciutto != Vector3.INF:
					var su: PackedVector3Array = _via_di_riva(quota, asciutto, fianco, 14)
					if su.size() >= 7:
						_colonna(caso, su, USA, COLONNA_USA.slice(0, 5 if telefono else 6))
				break


## le strade dei carri: punti a terra ogni PASSO_VIA metri da `da` verso `dir`, finché c'è terra e non è troppo ripida
func _via_di_terra(quota: Callable, da: Vector3, dir: Vector3, passi: int) -> PackedVector3Array:
	var via := PackedVector3Array()
	var prima: float = 0.0
	for k: int in passi + 1:
		var q: Vector3 = da + dir * (k * PASSO_VIA)
		var h: float = quota.call(q.x, q.z)
		if h < 1.0 or (k > 0 and absf(h - prima) > 6.0):
			break
		prima = h
		via.append(Vector3(q.x, h, q.z))
	return via


func _colonna(caso: RandomNumberGenerator, via: PackedVector3Array, squadra: int, mezzi: Array) -> void:
	var c := Colonna.new()
	c.via = via
	c.squadra = squadra
	c.mezzi = mezzi
	c.scarto = caso.randf() * c.lunga()
	colonne.append(c)


## il primo punto di spiaggia asciutta andando da `da` (in mare o sul filo dell'acqua) verso `dir`, o INF
func _asciutto(quota: Callable, da: Vector3, dir: Vector3) -> Vector3:
	for k: int in 16:
		var q: Vector3 = da + dir * (k * 4.0)
		var h: float = quota.call(q.x, q.z)
		if h >= 1.0:
			return Vector3(q.x, h, q.z) if h <= 4.0 else Vector3.INF
	return Vector3.INF


## da che parte è il mare, stando a terra: la media delle direzioni bagnate entro 60 m (zero se non ce n'è)
func _verso_il_mare(quota: Callable, p: Vector3) -> Vector3:
	for r: float in [20.0, 40.0, 60.0]:
		var somma := Vector3.ZERO
		for i: int in 12:
			var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
			if float(quota.call(p.x + d.x * r, p.z + d.z * r)) <= 0.05:
				somma += d
		if somma.length() > 0.3:
			return somma.normalized()
	return Vector3.ZERO


## lungo la riva, sulla sabbia: di traverso al mare, tenendosi a una quindicina di metri dall'acqua, dove non ci sono alberi
## (sugli atolli la quota non basta: è tutto a un metro, palmeti compresi)
func _via_di_riva(quota: Callable, da: Vector3, verso: Vector3, passi: int) -> PackedVector3Array:
	var via := PackedVector3Array()
	var p: Vector3 = da
	var dir: Vector3 = verso
	for k: int in passi + 1:
		var q: Vector3 = p + dir * PASSO_VIA if k > 0 else p
		var mare: Vector3 = _verso_il_mare(quota, q)
		if mare == Vector3.ZERO:
			break
		var bagnato := Vector3.INF
		for i: int in 34:        # dall'entroterra verso l'acqua
			var r: Vector3 = q + mare * (i * 3.0 - 30.0)
			if float(quota.call(r.x, r.z)) <= 0.05:
				bagnato = r
				break
		if bagnato == Vector3.INF:
			break
		q = bagnato - mare * 14.0
		q.y = quota.call(q.x, q.z)
		if q.y < 0.6 or q.y > 9.0:
			break
		if not via.is_empty():
			var mezzo: Vector3 = p.lerp(q, 0.5)
			var fatto := Vector3(q.x - p.x, 0.0, q.z - p.z)
			if float(quota.call(mezzo.x, mezzo.z)) < 0.6 or fatto.length() > PASSO_VIA * 2.0 or fatto.dot(dir) < PASSO_VIA * 0.3:
				break
			dir = fatto.normalized()
		else:
			var traverso := Vector3(-mare.z, 0.0, mare.x)
			dir = traverso if traverso.dot(verso) >= 0.0 else -traverso
		p = q
		via.append(q)
	return via


## i posti dove due colonne si vengono incontro (le più vicine a chi arriva per prime), e dove fuma un carro colpito
func _scontri(caso: RandomNumberGenerator, quota: Callable, punti: Array[Vector3], mezzo: Vector3, quanti: int, lunghe: int) -> Array[Vector3]:
	var vicini: Array[Vector3] = punti.duplicate()
	vicini.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.distance_squared_to(mezzo) < b.distance_squared_to(mezzo))
	var scelti: Array[Vector3] = []
	_scontri_in_spiaggia(caso, quota, vicini, quanti, lunghe, scelti)
	if not scelti.is_empty():
		return scelti
	for passi: int in [14, 9]:           # niente costa (le pianure): si combatte nell'interno
		for p: Vector3 in vicini:
			if scelti.size() >= quanti:
				return scelti
			var libero: bool = p.y < 260.0
			for q: Vector3 in scelti:
				libero = libero and p.distance_to(q) > 450.0
			if not libero:
				continue
			var verso := Vector3(mezzo.x - p.x, 0.0, mezzo.z - p.z).normalized()
			for giro: float in [0.0, 0.8, -0.8, 1.6, -1.6, 2.4, -2.4, PI]:
				var dir: Vector3 = (verso if verso != Vector3.ZERO else Vector3.BACK).rotated(Vector3.UP, giro)
				var lungo: float = passi * PASSO_VIA
				var nostri: PackedVector3Array = _via_di_terra(quota, p + dir * (lungo + 35.0), -dir, passi)
				if nostri.size() < passi + 1:
					continue
				var loro: PackedVector3Array = _via_di_terra(quota, p - dir * (lungo + 35.0), dir, passi)
				if loro.size() < passi + 1:
					continue
				scelti.append(p)
				_colonna(caso, nostri, USA, COLONNA_USA.slice(0, lunghe))
				_colonna(caso, loro, GIAPPONE, COLONNA_GIAPPONE.slice(0, lunghe))
				var fianco := Vector3(-dir.z, 0.0, dir.x) * (38.0 if caso.randf() < 0.5 else -38.0)
				var h: float = quota.call(p.x + fianco.x, p.z + fianco.z)
				if h > 1.0:
					relitti.append(Vector3(p.x + fianco.x, h, p.z + fianco.z))
				break
	return scelti


## gli scontri sulla spiaggia: le due colonne si vengono incontro lungo la riva, allo scoperto, dove dall'aereo si vedono
func _scontri_in_spiaggia(caso: RandomNumberGenerator, quota: Callable, vicini: Array[Vector3], quanti: int, lunghe: int, scelti: Array[Vector3]) -> void:
	for p: Vector3 in vicini:
		if scelti.size() >= quanti:
			return
		if p.y > 60.0:
			continue
		for i: int in 8:
			var fuori := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 8.0)
			var riva := Vector3.INF
			for passo: int in 24:
				var q: Vector3 = p + fuori * (passo * 30.0)
				if float(quota.call(q.x, q.z)) <= 0.05:
					riva = _asciutto(quota, q, -fuori)
					break
			if riva == Vector3.INF:
				continue
			var libero: bool = true
			for s: Vector3 in scelti:
				libero = libero and riva.distance_to(s) > 400.0
			if not libero:
				continue
			var traverso := Vector3(-fuori.z, 0.0, fuori.x)
			var nostri: PackedVector3Array = _via_di_riva(quota, riva, traverso, 14)
			var loro: PackedVector3Array = _via_di_riva(quota, riva, -traverso, 14)
			if nostri.size() < 9 or loro.size() < 9:
				continue
			nostri = nostri.slice(2)        # si fermano a una quarantina di metri gli uni dagli altri
			loro = loro.slice(2)
			nostri.reverse()
			loro.reverse()
			scelti.append(riva)
			_colonna(caso, nostri, USA, COLONNA_USA.slice(0, lunghe))
			_colonna(caso, loro, GIAPPONE, COLONNA_GIAPPONE.slice(0, lunghe))
			relitti.append(riva)
			break
