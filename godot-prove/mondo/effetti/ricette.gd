class_name RicetteEffetti
extends RefCounted
## Le ricette: per ogni tipo, gli strati (maglia + materiale), quanto dura e che luce fa. A scala 1 le misure sono in
## metri veri. Qui si tara l'aspetto; il disegno sta negli shader.

const SU := Vector3.UP
## colori propri (sRGB): fuliggine, sbuffo di flak, polvere, terra lanciata, acqua, nebbia d'acqua
const FULIGGINE := Color(0.35, 0.33, 0.315)
const FLAK := Color(0.34, 0.33, 0.32)
const POLVERE := Color(0.56, 0.49, 0.38)
const TERRA := Color(0.36, 0.28, 0.19)
const ACQUA := Color(0.93, 0.955, 0.965)
const NEBBIA := Color(0.86, 0.89, 0.91)

var densita: float = 1.0
var moto: bool = true
var _rng := RandomNumberGenerator.new()
var _tex: Dictionary[String, Texture2D] = {}


func _init(p_densita: float, p_moto: bool) -> void:
	densita = p_densita
	moto = p_moto


func crea(tipo: StringName) -> Dictionary:
	_rng.seed = hash(String(tipo))
	match tipo:
		&"esplosione_aria": return _aria()
		&"flak": return _flak()
		&"colonna_acqua": return _colonna()
		&"spruzzo": return _spruzzo()
		&"esplosione_terra": return _terra()
		&"esplosione_nave": return _nave()
		&"incendio": return _incendio()
		&"tracciante": return _tracciante()
		&"vampa": return _vampa()
	push_error("Effetto sconosciuto: %s" % tipo)
	return {}


# ---------------------------------------------------------------- aiuti

func _n(quante: int) -> int:
	return maxi(1, int(round(quante * densita)))


func _r(a: float, b: float) -> float:
	return _rng.randf_range(a, b)


func _dir() -> Vector3:
	var y: float = _r(-1.0, 1.0)
	var a: float = _r(0.0, TAU)
	var h: float = sqrt(1.0 - y * y)
	return Vector3(cos(a) * h, y, sin(a) * h)


func _piana() -> Vector3:
	var a: float = _r(0.0, TAU)
	return Vector3(cos(a), 0.0, sin(a))


func _t(nome: String) -> Texture2D:
	if not _tex.has(nome):
		_tex[nome] = load("res://effetti/tex/%s.png" % nome) as Texture2D
	return _tex[nome]


func _mat(shader: String, par: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://effetti/shader/%s.gdshader" % shader) as Shader
	for k: String in par:
		m.set_shader_parameter(k, par[k])
	return m


## sbuffi col flipbook `atlante` (scoppio, fumo, acqua)
func _sbuffo(atlante: String, lista: Array[PackedFloat32Array], par: Dictionary, ordine: float = 0.0, raggio: float = 120.0) -> Dictionary:
	var tutti: Dictionary = {
		"atlante_a": _t(atlante + "_a"), "atlante_b": _t(atlante + "_b"), "atlante_m": _t(atlante + "_m"),
		"usa_moto": 1.0 if moto and atlante != "acqua" else 0.0,
		"rottame_attrito": MaglieEffetti.ROTTAME_ATTRITO, "rottame_limite": MaglieEffetti.ROTTAME_LIMITE,
	}
	if atlante == "acqua":
		tutti.merge({"celle": Vector2(8, 4), "foto_a": 31.0, "alto_q": 2.0, "base": 1.0, "giro": 0.0, "grana": 0.9, "rumore": _t("rumore")})
	tutti.merge(par, true)
	return {"maglia": MaglieEffetti.quadrati(lista, raggio), "mat": _mat("sbuffo", tutti), "ordine": ordine, "n": lista.size()}


func _scintille(quante: int, vel0: float, vel1: float, largo: float, vita0: float, vita1: float, par: Dictionary,
		su: float = -1.0, raggio: float = 150.0) -> Dictionary:
	var l: Array[PackedFloat32Array] = []
	for i: int in _n(quante):
		var d: Vector3 = _dir()
		if su >= 0.0:
			d = Vector3(d.x * su, absf(d.y) * 0.6 + 0.5, d.z * su)
		l.append(MaglieEffetti.p(d * _r(0.0, 1.5), _r(0.0, 0.05), d * _r(vel0, vel1), _r(vita0, vita1), largo * _r(0.6, 1.5), 0.0, _rng.randf()))
	return {"maglia": MaglieEffetti.quadrati(l, raggio), "mat": _mat("scintille", par), "ordine": 3.0, "n": l.size()}


## rottami e le prime `con_scia` con il loro filo di fumo
func _rottami(quanti: int, vel0: float, vel1: float, m0: float, m1: float, colore: Color, brace: float,
		emisfero: bool, con_scia: int, raggio: float = 200.0) -> Array[Dictionary]:
	var l: Array[PackedFloat32Array] = []
	var assi: Array[Vector4] = []
	var misure := PackedFloat32Array()
	var scie: Array[PackedFloat32Array] = []
	con_scia = _n(con_scia) if con_scia > 0 else 0
	for i: int in _n(quanti):
		var d: Vector3 = _dir()
		if emisfero:
			d.y = absf(d.y) * 1.3 + 0.25
			d = d.normalized()
		var scia: bool = i < con_scia
		var v: Vector3 = d * (_r(lerpf(vel0, vel1, 0.5), vel1) if scia else _r(vel0, vel1))
		var vita: float = _r(3.5, 6.0)
		l.append(MaglieEffetti.p(Vector3.ZERO, 0.0, v, vita, 0.0, 0.0, 0.0))
		var a: Vector3 = _dir()
		assi.append(Vector4(a.x, a.y, a.z, _r(3.0, 14.0)))
		misure.append(m1 * 1.1 if scia else lerpf(m0, m1, pow(_rng.randf(), 2.5)))
		if scia:
			for k: int in 26:
				var tk: float = 0.02 + 1.5 * pow(k / 25.0, 1.25)
				scie.append(MaglieEffetti.p(Vector3.ZERO, tk, v, _r(2.6, 3.6) * (1.0 - 0.3 * k / 25.0), m1 * 1.8, m1 * _r(5.0, 7.5), _rng.randf()))
	var out: Array[Dictionary] = [{
		"maglia": MaglieEffetti.schegge(l, assi, misure, _rng, raggio),
		"mat": _mat("schegge", {"colore": colore, "brace": brace, "attrito": MaglieEffetti.ROTTAME_ATTRITO, "limite": MaglieEffetti.ROTTAME_LIMITE}),
		"ordine": 0.0, "n": l.size(),
	}]
	if not scie.is_empty():
		out.append(_sbuffo("fumo", scie, {"scia_rottame": 1.0, "colore": FULIGGINE, "foto_da": 6.0, "foto_a": 44.0,
			"cresce": 2.0, "esce": 0.3, "opacita": 0.7, "vento_peso": 0.3, "attrito": 1.5}, -1.0, raggio))
	return out


func _lampo(raggio: float, forza: float, durata: float, bagliore: float, onda: float) -> Dictionary:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	q.custom_aabb = AABB(Vector3.ONE * -80.0, Vector3.ONE * 160.0)
	return {"maglia": q, "mat": _mat("lampo", {"raggio": raggio, "forza": forza, "durata": durata, "bagliore": bagliore, "onda": onda}), "ordine": 5.0, "n": 1}


func _anello(r0: float, r1: float, cresce: float, durata: float, pieno: float, opacita: float, colore: Color, alza: float) -> Dictionary:
	var q := PlaneMesh.new()
	q.size = Vector2(2, 2)
	q.orientation = PlaneMesh.FACE_Z
	q.custom_aabb = AABB(Vector3(-80, -5, -80), Vector3(160, 10, 160))
	return {"maglia": q, "mat": _mat("anello", {"rumore": _t("rumore"), "r0": r0, "r1": r1, "cresce": cresce, "durata": durata,
		"pieno": pieno, "opacita": opacita, "colore": colore}), "ordine": -3.0, "n": 1, "alza": alza}


func _luce(energia: float, portata: float, durata: float, colore: Color = Color(1.0, 0.55, 0.22), alta: float = 4.0, fissa: bool = false) -> Dictionary:
	return {"energia": energia, "portata": portata, "durata": durata, "colore": colore, "alta": alta, "fissa": fissa}


## sbuffi di una palla di fuoco: nascono fitti al centro e spingono in fuori
func _palla(quanti: int, centro: Vector3, spargi: float, vel: float, t0: float, t1: float, vita0: float, vita1: float, su: float) -> Array[PackedFloat32Array]:
	var l: Array[PackedFloat32Array] = []
	var tot: int = _n(quanti)
	for i: int in tot:
		var d: Vector3 = _dir()
		var k: float = 0.25 if i == 0 else 1.0
		l.append(MaglieEffetti.p(centro + d * spargi * k, _r(0.0, 0.09) * k, d * vel * _r(0.6, 1.3) * k + SU * su, _r(vita0, vita1),
			t0 * _r(0.8, 1.2), t1 * _r(0.75, 1.15) * (1.25 if i == 0 else 1.0), _rng.randf(), _r(-0.25, 0.25)))
	return l


# ---------------------------------------------------------------- ricette

## aereo che scoppia: lampo, palla di fuoco che si erode, fumo nero che resta, scintille e rottami con la scia
func _aria() -> Dictionary:
	var fumo: Array[PackedFloat32Array] = []
	for i: int in _n(10):
		var d: Vector3 = _dir()
		fumo.append(MaglieEffetti.p(d * _r(2.0, 6.0), _r(0.12, 0.45), d * _r(5.0, 14.0), _r(8.0, 11.0), _r(12.0, 17.0), _r(29.0, 40.0), _rng.randf(), _r(-0.12, 0.12)))
	var strati: Array[Dictionary] = []
	strati.append(_sbuffo("scoppio", fumo, {"colore": FULIGGINE, "foto_da": 26.0, "foto_a": 58.0, "fuoco": 1.6, "attrito": 2.2,
		"limite": Vector3(0, 0.8, 0), "vento_peso": 0.45, "taglia_lenta": 0.9, "cresce": 2.5, "esce": 0.45, "erosione": 0.35, "entra": 0.15}, -1.0))
	strati.append(_sbuffo("scoppio", _palla(10, Vector3.ZERO, 7.0, 19.0, 13.0, 34.0, 1.8, 2.8, 0.0), {"colore": FULIGGINE, "foto_da": 1.0, "foto_a": 40.0,
		"foto_esp": 0.85, "fuoco": 5.0, "attrito": 3.0, "cresce": 6.0, "taglia_lenta": 1.5, "esce": 0.5, "erosione": 0.4, "entra": 0.02}, 1.0))
	strati.append(_scintille(110, 35.0, 120.0, 0.16, 0.45, 1.6, {"attrito": 2.0, "limite": Vector3(0, -9, 0), "scatto": 0.035, "brilla": 9.0}))
	strati.append_array(_rottami(44, 14.0, 52.0, 0.3, 1.7, Color(0.19, 0.20, 0.22), 1.6, false, 6))
	strati.append(_lampo(17.0, 14.0, 0.14, 0.7, 0.07))
	return {"strati": strati, "vita": 12.0, "luce": _luce(60.0, 260.0, 0.9, Color(1.0, 0.6, 0.25), 0.0), "suolo": 0.0, "spinta": 28.0}


## contraerea: nucleo di 2-3 fotogrammi, sbuffo nero-grigio che scoppia in fuori, resta e si allarga
func _flak() -> Dictionary:
	var fumo: Array[PackedFloat32Array] = []
	for i: int in _n(7):
		var d: Vector3 = _dir()
		var k: float = 0.2 if i == 0 else 1.0
		fumo.append(MaglieEffetti.p(d * 2.6 * k, _r(0.0, 0.05), d * _r(9.0, 17.0) * k, _r(11.0, 14.0), _r(5.0, 6.5),
			_r(9.0, 13.0) * (1.4 if i == 0 else 1.0), _rng.randf(), _r(-0.1, 0.1)))
	var strati: Array[Dictionary] = []
	strati.append(_sbuffo("fumo", fumo, {"colore": FLAK, "foto_da": 3.0, "foto_a": 40.0, "foto_esp": 0.55, "attrito": 4.5, "cresce": 7.0,
		"taglia_lenta": 0.45, "vento_peso": 0.6, "esce": 0.35, "erosione": 0.3, "entra": 0.04, "opacita": 1.0}))
	strati.append(_sbuffo("scoppio", _palla(3, Vector3.ZERO, 0.8, 8.0, 3.0, 9.0, 0.14, 0.24, 0.0), {"colore": FULIGGINE, "foto_da": 2.0,
		"foto_a": 24.0, "fuoco": 12.0, "attrito": 5.0, "cresce": 14.0, "esce": 0.4, "entra": 0.005}, 1.0))
	strati.append(_scintille(22, 30.0, 70.0, 0.09, 0.12, 0.4, {"attrito": 3.0, "scatto": 0.03, "brilla": 6.0}))
	strati.append(_lampo(3.5, 9.0, 0.09, 0.14, 0.0))
	return {"strati": strati, "vita": 14.0, "luce": _luce(16.0, 90.0, 0.15, Color(1.0, 0.65, 0.3), 0.0)}


## bomba o cannone in mare: getto che sale veloce, si sfrangia, ricade a velo; nebbia e schiuma alla base
func _colonna() -> Dictionary:
	var getti: Array[PackedFloat32Array] = [
		MaglieEffetti.p(Vector3(-3.0, 0, -1.0), 0.10, Vector3.ZERO, 3.3, 34.0, 36.0, 0.71),
		MaglieEffetti.p(Vector3(0, 0, 0), 0.0, Vector3.ZERO, 3.8, 31.0, 34.0, 0.13),
		MaglieEffetti.p(Vector3(3.5, 0, 1.0), 0.04, Vector3.ZERO, 3.0, 22.0, 25.0, 0.37),
		MaglieEffetti.p(Vector3(0.5, 0, 2.0), 0.02, Vector3.ZERO, 2.4, 14.0, 15.0, 0.92),
	]
	var nebbia: Array[PackedFloat32Array] = []
	for i: int in _n(8):
		var d: Vector3 = _piana()
		nebbia.append(MaglieEffetti.p(d * _r(2.0, 5.0) + SU * _r(1.5, 4.0), _r(0.05, 0.5) if i < 5 else _r(1.2, 2.0), d * _r(6.0, 13.0) + SU * _r(0.0, 3.0),
			_r(4.5, 6.5), 6.0, _r(12.0, 19.0), _rng.randf(), _r(-0.1, 0.1)))
	var strati: Array[Dictionary] = []
	strati.append(_anello(4.0, 27.0, 1.1, 10.0, 0.45, 0.7, ACQUA, 0.45))
	strati.append(_anello(3.0, 11.0, 2.5, 14.0, 1.0, 0.7, ACQUA, 0.5))
	strati.append(_sbuffo("acqua", getti, {"colore": ACQUA, "attrito": 1.0, "cresce": 0.6, "esce": 0.72, "erosione": 0.25, "entra": 0.05, "foto_esp": 0.95}))
	strati.append(_sbuffo("fumo", nebbia, {"colore": NEBBIA, "foto_da": 6.0, "foto_a": 46.0, "attrito": 1.6, "vento_peso": 0.7,
		"limite": Vector3(0, -0.4, 0), "cresce": 1.2, "esce": 0.3, "opacita": 0.55, "entra": 0.25}, 1.0))
	strati.append(_scintille(260, 14.0, 34.0, 0.55, 1.6, 3.4, {"brilla": 0.0, "copre": 0.85, "caldo": ACQUA, "attrito": 0.55,
		"limite": Vector3(0, -17, 0), "scatto": 0.045}, 0.3))
	return {"strati": strati, "vita": 14.0, "suolo": 0.0}


## raffica di mitragliatrice in mare: fila di getti da 3-4 m lungo -Z del nodo
func _spruzzo() -> Dictionary:
	var getti: Array[PackedFloat32Array] = []
	var gocce: Array[PackedFloat32Array] = []
	var strati: Array[Dictionary] = []
	for k: int in 5:
		var posto := Vector3(_r(-0.6, 0.6), 0.0, -k * 4.2 + _r(-0.8, 0.8))
		var via: float = k * 0.07
		var alto: float = _r(1.9, 2.7)
		getti.append(MaglieEffetti.p(posto, via, Vector3.ZERO, _r(0.9, 1.15), alto, alto * 1.15, _rng.randf()))
		getti.append(MaglieEffetti.p(posto + Vector3(0.2, 0, 0.3), via + 0.03, Vector3.ZERO, _r(0.6, 0.8), alto * 0.75, alto * 0.9, _rng.randf()))
		for i: int in _n(12):
			var d: Vector3 = _piana() * _r(0.3, 2.2) + SU * _r(4.0, 9.0)
			gocce.append(MaglieEffetti.p(posto, via, d, _r(0.7, 1.3), _r(0.03, 0.07), 0.0, _rng.randf()))
	strati.append(_sbuffo("acqua", getti, {"colore": ACQUA, "cresce": 3.0, "esce": 0.65, "erosione": 0.3, "entra": 0.03, "foto_da": 1.0, "foto_esp": 0.9, "attrito": 1.0}, 0.0, 40.0))
	strati.append({"maglia": MaglieEffetti.quadrati(gocce, 40.0), "mat": _mat("scintille", {"brilla": 0.0, "copre": 0.85, "caldo": ACQUA,
		"attrito": 0.8, "limite": Vector3(0, -12, 0), "scatto": 0.035}), "ordine": 2.0, "n": gocce.size()})
	for k: int in 5:
		var a: Dictionary = _anello(0.5, 2.6, 2.2, 3.0, 0.5, 0.6, ACQUA, 0.35)
		if k % 2 == 0:
			a["posto"] = Vector3(0, 0, -k * 4.2)
			strati.append(a)
	return {"strati": strati, "vita": 4.0, "suolo": 0.0}


## bomba a terra: fuoco, terra lanciata, anello di polvere, colonna di fumo, zolle
func _terra() -> Dictionary:
	var zolle: Array[PackedFloat32Array] = [
		MaglieEffetti.p(Vector3.ZERO, 0.0, Vector3.ZERO, 3.4, 34.0, 40.0, 0.13),
		MaglieEffetti.p(Vector3(-4, 0, 1), 0.04, Vector3.ZERO, 2.8, 27.0, 31.0, 0.71),
		MaglieEffetti.p(Vector3(4.5, 0, -1), 0.02, Vector3.ZERO, 2.4, 23.0, 27.0, 0.37),
	]
	var polvere: Array[PackedFloat32Array] = []
	for i: int in _n(14):
		var a: float = TAU * i / maxf(_n(14), 1.0) + _r(-0.2, 0.2)
		var d := Vector3(cos(a), 0.0, sin(a))
		polvere.append(MaglieEffetti.p(d * 3.0 + SU * _r(1.5, 3.0), _r(0.0, 0.08), d * _r(20.0, 34.0) + SU * _r(0.0, 4.0),
			_r(6.0, 10.0), _r(4.0, 7.0), _r(9.0, 24.0), _rng.randf(), _r(-0.08, 0.08)))
	var colonna: Array[PackedFloat32Array] = []
	for i: int in _n(22):
		var u: float = i / maxf(_n(22) - 1.0, 1.0)
		colonna.append(MaglieEffetti.p(Vector3(_r(-4, 4), _r(2, 6), _r(-4, 4)), 0.1 + u * 1.8, Vector3(_r(-4, 4), lerpf(34.0, 1.0, u) * _r(0.85, 1.15), _r(-4, 4)),
			_r(11.0, 15.0), _r(10.0, 13.0), _r(21.0, 30.0), _rng.randf(), _r(-0.1, 0.1)))
	var strati: Array[Dictionary] = []
	strati.append(_anello(4.0, 45.0, 3.5, 2.0, 0.15, 0.6, POLVERE, 0.6))
	strati.append(_sbuffo("fumo", colonna, {"colore": Color(0.30, 0.26, 0.23), "foto_da": 4.0, "foto_a": 40.0, "foto_esp": 0.8, "attrito": 0.9,
		"limite": Vector3(0, 2.2, 0), "vento_peso": 0.7, "cresce": 0.8, "taglia_lenta": 0.9, "esce": 0.5, "entra": 0.2}, -1.0, 160.0))
	strati.append(_sbuffo("acqua", zolle, {"colore": TERRA, "cresce": 1.0, "esce": 0.6, "erosione": 0.3, "entra": 0.03, "foto_da": 2.0, "attrito": 1.0}, 0.0))
	strati.append(_sbuffo("scoppio", _palla(10, SU * 8.0, 7.0, 15.0, 12.0, 27.0, 1.5, 2.5, 9.0), {"colore": FULIGGINE, "foto_da": 1.0, "foto_a": 40.0,
		"fuoco": 4.5, "attrito": 2.6, "cresce": 6.0, "taglia_lenta": 1.5, "esce": 0.5, "erosione": 0.4, "entra": 0.02, "limite": Vector3(0, 4, 0)}, 1.0))
	strati.append(_sbuffo("fumo", polvere, {"colore": POLVERE, "foto_da": 4.0, "foto_a": 46.0, "attrito": 1.9, "vento_peso": 0.6, "cresce": 1.5,
		"taglia_lenta": 1.2, "esce": 0.25, "opacita": 0.7, "erosione": 0.4, "entra": 0.15}, 2.0))
	strati.append(_scintille(70, 20.0, 70.0, 0.15, 0.6, 2.0, {"attrito": 1.2, "limite": Vector3(0, -14, 0), "scatto": 0.04, "brilla": 7.0}, 1.0))
	strati.append_array(_rottami(90, 12.0, 46.0, 0.2, 1.3, TERRA * 0.7, 0.3, true, 5))
	strati.append(_lampo(15.0, 12.0, 0.13, 0.6, 0.03))
	return {"strati": strati, "vita": 16.0, "luce": _luce(50.0, 200.0, 1.2, Color(1.0, 0.55, 0.2), 8.0), "suolo": 0.0}


## colpo grosso su una nave: fuoco più largo e più lungo, fumo nerissimo, molte lamiere
func _nave() -> Dictionary:
	var fumo: Array[PackedFloat32Array] = []
	for i: int in _n(20):
		var u: float = i / maxf(_n(20) - 1.0, 1.0)
		fumo.append(MaglieEffetti.p(Vector3(_r(-7, 7), _r(3, 9), _r(-7, 7)), 0.2 + u * 1.4, Vector3(_r(-5, 5), lerpf(26.0, 1.0, u), _r(-5, 5)),
			_r(10.0, 14.0), _r(9.0, 12.0), _r(18.0, 26.0), _rng.randf(), _r(-0.1, 0.1)))
	var fuochi: Array[PackedFloat32Array] = _palla(11, SU * 7.0, 8.0, 15.0, 10.0, 24.0, 1.8, 3.2, 8.0)
	for i: int in _n(4):
		fuochi.append(MaglieEffetti.p(Vector3(_r(-9, 9), 6, _r(-9, 9)), _r(0.35, 0.9), SU * _r(8.0, 16.0), _r(1.4, 2.0), 7.0, _r(14.0, 19.0), _rng.randf(), _r(-0.2, 0.2)))
	var strati: Array[Dictionary] = []
	strati.append(_sbuffo("fumo", fumo, {"colore": Color(0.30, 0.27, 0.25), "riflesso": 0.35, "foto_da": 4.0, "foto_a": 40.0, "foto_esp": 0.8, "attrito": 0.9,
		"limite": Vector3(0, 3.0, 0), "vento_peso": 0.7, "cresce": 0.8, "taglia_lenta": 1.0, "esce": 0.5, "entra": 0.25}, -1.0, 180.0))
	strati.append(_sbuffo("scoppio", fuochi, {"colore": FULIGGINE, "foto_da": 1.0, "foto_a": 40.0, "fuoco": 4.5, "attrito": 2.4, "cresce": 5.0,
		"taglia_lenta": 1.8, "esce": 0.5, "erosione": 0.4, "entra": 0.02, "limite": Vector3(0, 5, 0)}, 1.0))
	strati.append(_scintille(150, 30.0, 95.0, 0.18, 0.7, 2.6, {"attrito": 1.3, "limite": Vector3(0, -14, 0), "scatto": 0.04, "brilla": 8.0}, 1.0))
	strati.append_array(_rottami(70, 14.0, 50.0, 0.4, 2.2, Color(0.20, 0.21, 0.23), 1.8, true, 7))
	strati.append(_lampo(18.0, 13.0, 0.14, 0.8, 0.06))
	return {"strati": strati, "vita": 16.0, "luce": _luce(70.0, 280.0, 1.6, Color(1.0, 0.55, 0.2), 10.0), "suolo": 0.0}


## incendio che dura: fiamme, braci e colonna di fumo alta centinaia di metri, piegata dal vento
func _incendio() -> Dictionary:
	var colonna: Array[PackedFloat32Array] = []
	var vita: float = 34.0
	var tot: int = _n(72)
	for i: int in tot:
		colonna.append(MaglieEffetti.p(Vector3(_r(-3, 3), _r(6, 10), _r(-3, 3)), vita * i / tot, Vector3(_r(-1.2, 1.2), _r(9.0, 11.0), _r(-1.2, 1.2)),
			vita, _r(11.0, 14.0), _r(20.0, 27.0), _rng.randf(), _r(-0.12, 0.12)))
	var fiamme: Array[PackedFloat32Array] = []
	tot = _n(18)
	for i: int in tot:
		var d: Vector3 = _piana() * sqrt(_rng.randf()) * 8.0
		fiamme.append(MaglieEffetti.p(d + SU * _r(0.0, 2.0), 1.5 * i / tot, SU * _r(3.0, 8.0) - d * 0.5, 1.5, _r(9.0, 12.0), _r(13.0, 19.0), _rng.randf(), _r(-0.3, 0.3)))
	var braci: Array[PackedFloat32Array] = []
	for i: int in _n(30):
		var vb: float = _r(1.6, 3.5)
		braci.append(MaglieEffetti.p(_piana() * _r(0.0, 4.0) + SU * 3.0, _r(0.0, 3.0), _piana() * _r(0.0, 4.0) + SU * _r(8.0, 20.0), vb, 0.09, 0.0, _rng.randf()))
	var strati: Array[Dictionary] = []
	strati.append(_sbuffo("fumo", colonna, {"colore": Color(0.33, 0.30, 0.28), "riflesso": 0.55, "foto_da": 5.0, "foto_a": 40.0, "foto_esp": 0.7, "attrito": 0.25,
		"limite": Vector3(0, 7.0, 0), "vento_peso": 0.75, "cresce": 0.5, "taglia_lenta": 1.3, "esce": 0.5, "erosione": 0.3, "entra": 0.6, "ciclo": 1.0}, -1.0, 700.0))
	strati.append(_sbuffo("scoppio", fiamme, {"colore": FULIGGINE, "foto_da": 3.0, "foto_a": 30.0, "fuoco": 3.6, "attrito": 0.6,
		"limite": Vector3(0, 9, 0), "vento_peso": 0.5, "cresce": 2.0, "esce": 0.45, "erosione": 0.45, "entra": 0.2, "ciclo": 1.0}, 1.0, 120.0))
	strati.append({"maglia": MaglieEffetti.quadrati(braci, 150.0), "mat": _mat("scintille", {"attrito": 0.8, "limite": Vector3(0, -2, 0),
		"scatto": 0.05, "brilla": 6.0, "ciclo": 1.0}), "ordine": 3.0, "n": braci.size()})
	return {"strati": strati, "vita": INF, "luce": _luce(14.0, 110.0, 0.0, Color(1.0, 0.45, 0.14), 6.0, true), "preavviso": 40.0, "suolo": -100000.0}


## raffica dalle ali di un caccia: traccianti che convergono a 250 m e vampe alle bocche
func _tracciante() -> Dictionary:
	var l: Array[PackedFloat32Array] = []
	for i: int in 30:
		var lato: float = -1.0 if i % 2 == 0 else 1.0
		var da := Vector3(lato * (2.6 + 0.35 * float(i % 3)), -0.3, -1.0)
		var dir: Vector3 = Vector3(-da.x + _r(-0.8, 0.8), _r(-0.8, 0.8), -250.0).normalized()
		l.append(MaglieEffetti.p(da, i * 0.042, dir, 1.1, 0.0, 0.0, _rng.randf()))
	var strati: Array[Dictionary] = [{"maglia": MaglieEffetti.quadrati(l, 1100.0), "mat": _mat("tracciante", {"raffica": 1.25}), "ordine": 2.0, "n": l.size()}]
	for lato: float in [-1.0, 1.0]:
		var v: Dictionary = _lampo(0.8, 9.0, 0.045, 0.03, 0.0)
		(v["mat"] as ShaderMaterial).set_shader_parameter("scarto", Vector3(lato * 2.8, -0.3, -1.3))
		(v["mat"] as ShaderMaterial).set_shader_parameter("tremolio", 13.0)
		(v["mat"] as ShaderMaterial).set_shader_parameter("raffica", 1.25)
		strati.append(v)
	return {"strati": strati, "vita": 2.5}


## la sola vampa di un'arma (torretta, contraerea)
func _vampa() -> Dictionary:
	var strati: Array[Dictionary] = [_lampo(1.2, 10.0, 0.06, 0.09, 0.0)]
	return {"strati": strati, "vita": 0.15, "luce": _luce(6.0, 25.0, 0.1, Color(1.0, 0.7, 0.35), 0.0)}
