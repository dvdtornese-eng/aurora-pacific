class_name Sagome
extends RefCounted
## I volumi di collisione per tipo di aereo (parte «sagoma» di dati/aerei/<id>.json): capsule e scatole orientate in assi dell'aereo. Non sono
## modelli da disegnare. Qui anche la geometria: tratto contro capsula o scatola, normale, distanza di un punto.

enum Parte {
	MOTORE, ABITACOLO, SERBATOIO, ALA_RADICE, ALA_ESTERNA, ALETTONE, FUSOLIERA, CODA, EQUILIBRATORE, TIMONE, RADIATORE, MUNIZIONI
}
const NOMI_PARTI: Array[String] = [
	"motore", "abitacolo", "serbatoio", "ala_radice", "ala_esterna", "alettone", "fusoliera", "coda", "equilibratore", "timone",
	"radiatore", "munizioni"
]


class Sagoma:
	extends RefCounted
	var tipo: StringName = &""
	var quante: int = 0
	var parte: PackedInt32Array = PackedInt32Array()
	var lato: PackedInt32Array = PackedInt32Array()
	var scatola: PackedByteArray = PackedByteArray()
	var a: PackedVector3Array = PackedVector3Array()   ## capsula: primo estremo; scatola: centro
	var b: PackedVector3Array = PackedVector3Array()   ## capsula: secondo estremo; scatola: mezze misure
	var r: PackedFloat32Array = PackedFloat32Array()
	var basi: Array[Basis] = []                        ## scatola: assi (scatola -> aereo)
	var raggio: float = 0.0                            ## sfera che contiene tutto, attorno all'origine
	var apertura: float = 0.0
	var lunghezza: float = 0.0
	var altezza: float = 0.0
	# struttura (differenze storiche)
	var robustezza: float = 1.0
	var autosigillanti: bool = true
	var corazza_pilota: float = 0.0    ## mm, ferma i colpi che arrivano da dietro
	var parabrezza: float = 0.0        ## mm, ferma i colpi che arrivano da davanti
	var corazza_motore: float = 0.0
	var liquido: bool = false          ## motore raffreddato a liquido (ha i radiatori)
	var g_rottura: float = 12.0        ## fattore di carico che rompe un'ala intatta
	var piloti: int = 1
	var estintore: bool = false

	## t in [0,1] in cui il tratto q0->q1 (assi dell'aereo) entra nella parte i; -1 se non la tocca; 0 se parte da dentro
	func taglia(i: int, q0: Vector3, q1: Vector3) -> float:
		if scatola[i] == 1:
			return _taglia_scatola(i, q0, q1)
		return _taglia_capsula(q0, q1 - q0, a[i], b[i], r[i])

	## da dove a dove arriva lungo la fusoliera (x = muso, y = coda), in metri dal baricentro
	func limiti_z() -> Vector2:
		var da: float = INF
		var fino: float = -INF
		for i: int in quante:
			var m: float = r[i]
			if scatola[i] == 1:
				m = absf(basi[i].x.z) * b[i].x + absf(basi[i].y.z) * b[i].y + absf(basi[i].z.z) * b[i].z
			da = minf(da, (a[i].z if scatola[i] == 1 else minf(a[i].z, b[i].z)) - m)
			fino = maxf(fino, (a[i].z if scatola[i] == 1 else maxf(a[i].z, b[i].z)) + m)
		return Vector2(da, fino)

	## la prima parte toccata: ritorna t*1 e scrive l'indice in ultima; -1 se nessuna
	var ultima: int = -1
	func primo(q0: Vector3, q1: Vector3, mancanti: int = 0) -> float:
		var meglio: float = 2.0
		ultima = -1
		for i: int in quante:
			if (mancanti & (1 << i)) != 0:
				continue              # dove la parte non c'è più, il colpo passa
			var t: float = taglia(i, q0, q1)
			if t >= 0.0 and t < meglio:
				meglio = t
				ultima = i
		return meglio if ultima >= 0 else -1.0

	func _taglia_scatola(i: int, q0: Vector3, q1: Vector3) -> float:
		var inv: Basis = basi[i].transposed()
		var o: Vector3 = inv * (q0 - a[i])
		var d: Vector3 = inv * (q1 - q0)
		var h: Vector3 = b[i]
		var t0: float = 0.0
		var t1: float = 1.0
		for k: int in 3:
			if absf(d[k]) < 1e-9:
				if absf(o[k]) > h[k]:
					return -1.0
				continue
			var u: float = (-h[k] - o[k]) / d[k]
			var v: float = (h[k] - o[k]) / d[k]
			if u > v:
				var s: float = u
				u = v
				v = s
			t0 = maxf(t0, u)
			t1 = minf(t1, v)
			if t0 > t1:
				return -1.0
		return t0

	static func _taglia_capsula(q0: Vector3, d: Vector3, pa: Vector3, pb: Vector3, raggio_c: float) -> float:
		var ba: Vector3 = pb - pa
		var oa: Vector3 = q0 - pa
		var baba: float = ba.dot(ba)
		# parte da dentro
		var s: float = clampf(oa.dot(ba) / baba, 0.0, 1.0)
		if (oa - ba * s).length_squared() <= raggio_c * raggio_c:
			return 0.0
		var lun: float = d.length()
		if lun < 1e-6:
			return -1.0
		var rd: Vector3 = d / lun
		# si parte vicino alla capsula: con tratti lunghi la precisione a 32 bit dei vettori non basterebbe
		var salto: float = maxf(((pa + pb) * 0.5 - q0).dot(rd) - sqrt(baba) * 0.5 - raggio_c - 0.5, 0.0)
		if salto > 0.0:
			oa += rd * salto
		var bard: float = ba.dot(rd)
		var baoa: float = ba.dot(oa)
		var rdoa: float = rd.dot(oa)
		var qa: float = baba - bard * bard
		var qb: float = baba * rdoa - baoa * bard
		var qc: float = baba * oa.dot(oa) - baoa * baoa - raggio_c * raggio_c * baba
		var h: float = qb * qb - qa * qc
		var t: float = -1.0
		if h >= 0.0 and qa > 1e-9:
			t = (-qb - sqrt(h)) / qa
			var y: float = baoa + t * bard
			if y > 0.0 and y < baba:
				t += salto
				return t / lun if t >= 0.0 and t <= lun else -1.0
		elif qa > 1e-9:
			return -1.0
		# le due calotte
		t = -1.0
		for k: int in 2:
			var oc: Vector3 = oa if k == 0 else oa - ba
			var bb: float = rd.dot(oc)
			var cc: float = oc.dot(oc) - raggio_c * raggio_c
			var hh: float = bb * bb - cc
			if hh >= 0.0:
				var tc: float = -bb - sqrt(hh)
				if tc >= 0.0 and (t < 0.0 or tc < t):
					t = tc
		if t < 0.0:
			return -1.0
		t += salto
		return t / lun if t <= lun else -1.0

	var distanza_accanto: float = 0.0     ## dopo `accanto`: a che distanza dalla sagoma è passato il colpo
	var entrata: Vector3 = Vector3.ZERO   ## dopo `accanto`: il punto della lamiera da segnare colpito

	## Il tratto q0->q1 non tocca l'aereo ma gli passa entro `margine` metri (Davide, 24/12: «sul nemico o appena accanto»). Vale una volta sola
	## per passaggio, nel passo in cui il colpo è all'altezza del centro, e mai se la sua strada prende la sagoma piena più avanti o più
	## indietro: quei colpi li decide `primo`, sulla parte giusta. Se vale, la parte più vicina è in `ultima` e il punto in `entrata`
	func accanto(q0: Vector3, q1: Vector3, margine: float, mancanti: int = 0) -> bool:
		var d: Vector3 = q1 - q0
		var ll: float = d.length_squared()
		if ll < 1.0e-6:
			return false
		var u: float = -q0.dot(d) / ll
		if u < 0.0 or u >= 1.0:
			return false
		var lun: float = sqrt(ll)
		var dir: Vector3 = d / lun
		var da: Vector3 = q0 - dir * (raggio * 2.0)
		var fino: Vector3 = q1 + dir * (raggio * 2.0)
		var meglio: float = INF
		var quale: int = -1
		var scarto: Vector3 = Vector3.ZERO    # di quanto spostare la strada perché passi per il cuore di quella parte
		for i: int in quante:
			if (mancanti & (1 << i)) != 0:
				continue
			if taglia(i, da, fino) >= 0.0:
				return false                  # centro pieno: non è un colpo «accanto»
			var c: Vector3 = a[i]
			if scatola[i] == 0:
				c = _punto_vicino(q0, dir, a[i], b[i])
			var p: Vector3 = q0 + dir * (c - q0).dot(dir)
			var q: float = distanza(i, p)
			if q <= margine and q < meglio:
				meglio = q
				quale = i
				scarto = c - p
		if quale < 0:
			return false
		var t: float = taglia(quale, da + scarto, fino + scarto)
		if t < 0.0:
			return false
		distanza_accanto = meglio
		ultima = quale
		entrata = (da + scarto).lerp(fino + scarto, t)
		return true

	## il punto dell'asse pa->pb più vicino alla retta che passa da `o` con direzione `dir`
	static func _punto_vicino(o: Vector3, dir: Vector3, pa: Vector3, pb: Vector3) -> Vector3:
		var ba: Vector3 = pb - pa
		var w: Vector3 = pa - o
		var obliquo: float = dir.dot(ba)
		var sotto: float = ba.dot(ba) - obliquo * obliquo
		if sotto < 1.0e-6:
			return (pa + pb) * 0.5
		return pa + ba * clampf(-(ba.dot(w) - obliquo * dir.dot(w)) / sotto, 0.0, 1.0)

	## normale uscente della parte i nel punto p (assi dell'aereo)
	func normale(i: int, p: Vector3) -> Vector3:
		if scatola[i] == 1:
			var o: Vector3 = basi[i].transposed() * (p - a[i])
			var h: Vector3 = b[i]
			var sx: float = absf(o.x) - h.x
			var sy: float = absf(o.y) - h.y
			var sz: float = absf(o.z) - h.z
			if sx >= sy and sx >= sz:
				return basi[i].x * (1.0 if o.x >= 0.0 else -1.0)
			if sy >= sz:
				return basi[i].y * (1.0 if o.y >= 0.0 else -1.0)
			return basi[i].z * (1.0 if o.z >= 0.0 else -1.0)
		var ba: Vector3 = b[i] - a[i]
		var s: float = clampf((p - a[i]).dot(ba) / ba.dot(ba), 0.0, 1.0)
		return (p - a[i] - ba * s).normalized()

	## distanza del punto p dalla parte i (0 se è dentro)
	func distanza(i: int, p: Vector3) -> float:
		if scatola[i] == 1:
			var o: Vector3 = basi[i].transposed() * (p - a[i])
			var h: Vector3 = b[i]
			return Vector3(maxf(absf(o.x) - h.x, 0.0), maxf(absf(o.y) - h.y, 0.0), maxf(absf(o.z) - h.z, 0.0)).length()
		var ba: Vector3 = b[i] - a[i]
		var s: float = clampf((p - a[i]).dot(ba) / ba.dot(ba), 0.0, 1.0)
		return maxf((p - a[i] - ba * s).length() - r[i], 0.0)

	func centro(i: int) -> Vector3:
		return a[i] if scatola[i] == 1 else (a[i] + b[i]) * 0.5

	## indice della prima parte di quel tipo e lato, -1 se non c'è
	func trova(p: Parte, l: int = 0) -> int:
		for i: int in quante:
			if parte[i] == p and lato[i] == l:
				return i
		return -1


var _tipi: Dictionary = {}


func _init() -> void:
	for nome: StringName in DatiAerei.tipi():
		var s: Dictionary = DatiAerei.parte(nome, "sagoma")
		if not s.is_empty():
			_tipi[nome] = _leggi(nome, s)


func _leggi(nome: StringName, d: Dictionary) -> Sagoma:
	var g: Sagoma = Sagoma.new()
	g.tipo = nome
	var mis: Dictionary = d["misure"]
	g.apertura = mis["apertura"]
	g.lunghezza = mis["lunghezza"]
	g.altezza = mis["altezza"]
	var st: Dictionary = d["struttura"]
	g.robustezza = st["robustezza"]
	g.autosigillanti = st["autosigillanti"]
	g.corazza_pilota = st["corazza_pilota"]
	g.parabrezza = st["parabrezza"]
	g.corazza_motore = st["corazza_motore"]
	g.liquido = st["liquido"]
	g.g_rottura = st["g_rottura"]
	g.piloti = int(st["piloti"])
	g.estintore = st["estintore"]
	var parti: Array = d["parti"]
	for p: Dictionary in parti:
		var nome_parte: String = p["parte"]
		g.parte.append(NOMI_PARTI.find(nome_parte))
		g.lato.append(int(p["lato"]))
		var scat: bool = p["forma"] == "scatola"
		g.scatola.append(1 if scat else 0)
		var lontano: float = 0.0
		if scat:
			var c: Vector3 = _v(p["c"])
			var h: Vector3 = _v(p["meta"])
			var base: Basis = Basis.IDENTITY
			if p.has("x"):
				var ex: Vector3 = _v(p["x"]).normalized()
				var ey: Vector3 = _v(p["y"]).normalized()
				base = Basis(ex, ey, ex.cross(ey))
			g.a.append(c)
			g.b.append(h)
			g.r.append(0.0)
			g.basi.append(base)
			lontano = c.length() + h.length()
		else:
			var p0: Vector3 = _v(p["p0"])
			var p1: Vector3 = _v(p["p1"])
			var raggio_c: float = p["r"]
			g.a.append(p0)
			g.b.append(p1)
			g.r.append(raggio_c)
			g.basi.append(Basis.IDENTITY)
			lontano = maxf(p0.length(), p1.length()) + raggio_c
		g.raggio = maxf(g.raggio, lontano + 0.05)
	g.quante = g.parte.size()
	return g


static func _v(lista: Array) -> Vector3:
	var x: float = lista[0]
	var y: float = lista[1]
	var z: float = lista[2]
	return Vector3(x, y, z)


func ha(tipo: StringName) -> bool:
	return _tipi.has(tipo)


func di(tipo: StringName) -> Sagoma:
	assert(_tipi.has(tipo), "sagoma sconosciuta: %s" % tipo)
	return _tipi[tipo]


func tipi() -> Array:
	return _tipi.keys()
