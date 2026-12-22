class_name SulModello
extends RefCounted
## Dalla sagoma che riceve i colpi al modello che si vede. La simulazione parla in metri dalla sagoma, il disegno in metri dal modello:
## se i due zeri non coincidono, scintille e fiamme restano staccate dall'aereo. Qui si riportano sul modello, misurando la differenza
## fra le due scatole: quando gli zeri coincidono non sposta niente. [DA VERIFICARE con l'area volo: oggi lo scarto è 2,6-2,8 m]

const ATTRAE: float = 1.6                ## m: una bocca o un serbatoio del modello così vicino vince sul punto dei conti

static var _sagome: Sagome
static var _scarti: Dictionary[StringName, Vector3] = {}


## quanto va spostato un punto della sagoma lungo la fusoliera per cadere sul modello di `v`
static func scarto(v: VistaMezzo) -> Vector3:
	if not v is VistaAereo or v.scheda == null:
		return Vector3.ZERO
	var chiave: StringName = StringName("%s/%s" % [v.mezzo.tipo, v.scheda.id])
	if not _scarti.has(chiave):
		if _sagome == null:
			_sagome = Sagome.new()
		var s: Sagome.Sagoma = _sagome.di(v.mezzo.tipo)
		_scarti[chiave] = Vector3(0.0, 0.0, v.scheda.centro.z - _mezzo(s)) if s != null else Vector3.ZERO
	return _scarti[chiave]


## il punto dell'evento sul modello. `cosa` = il nome di un gruppo di punti della scheda da preferire, se ce n'è uno vicino
static func punto(v: VistaMezzo, locale: Vector3, cosa: StringName = &"") -> Vector3:
	var p: Vector3 = locale + scarto(v)
	var meglio: float = ATTRAE
	var scelto: Vector3 = p
	if cosa != &"" and v.scheda != null and v.scheda.punti.has(cosa):
		for i: int in v.scheda.punti[cosa].size():
			var q: Vector3 = v.scheda.punto(cosa, i)
			# un punto dell'altra ala non vale mai
			if q.distance_to(p) < meglio and (absf(p.x) < 0.1 or q.x * p.x >= 0.0):
				meglio = q.distance_to(p)
				scelto = q
	return scelto


## da dove esce il fumo del motore: appena dietro l'elica. Se le eliche sono più d'una, quella dalla parte di `qui` (metri nell'aereo)
static func motore(v: VistaMezzo, qui: Vector3 = Vector3.ZERO) -> Vector3:
	if v.scheda == null:
		return Vector3.ZERO
	if v.scheda.punti.has(&"scarichi"):
		var s: Vector3 = v.scheda.punto(&"scarichi")
		if v.scheda.punti.get(&"eliche", []).size() < 2:
			return Vector3(0.0, s.y, s.z)
		for i: int in range(1, v.scheda.punti[&"scarichi"].size()):
			var altro: Vector3 = v.scheda.punto(&"scarichi", i)
			if absf(altro.x - qui.x) < absf(s.x - qui.x):
				s = altro
		return s
	return Vector3(0.0, v.scheda.centro.y * 0.5, v.scheda.centro.z - v.scheda.misure.z * 0.5 + 1.8)


static func _mezzo(s: Sagome.Sagoma) -> float:
	var da: float = INF
	var a: float = -INF
	for i: int in s.quante:
		if s.scatola[i] == 1:
			var m: float = absf(s.basi[i].x.z) * s.b[i].x + absf(s.basi[i].y.z) * s.b[i].y + absf(s.basi[i].z.z) * s.b[i].z
			da = minf(da, s.a[i].z - m)
			a = maxf(a, s.a[i].z + m)
		else:
			da = minf(da, minf(s.a[i].z, s.b[i].z) - s.r[i])
			a = maxf(a, maxf(s.a[i].z, s.b[i].z) + s.r[i])
	return (da + a) * 0.5
