class_name Oceano
extends Node3D
## Il mare: maglia ad anelli che segue la camera, onde cotte (dati_onde.gd), scie e galleggiamento delle navi.
## API per gli altri: `altezza(x, z)` in coordinate vere, `aggiungi_scafo(…)`, `imposta_camera`, `imposta_profilo`, `imposta_scena`.
## Le navi della partita le trova da solo (imposta_scena) e disegna loro attorno scia e schiuma: non le sposta mai.

const GONNA_FINO_A := 52000.0
const ALTEZZA_BOX := 24.0
const SHADER := preload("res://oceano/mare.gdshader")

## quante navi hanno la scia insieme (come SCAFI_MAX in scie.gdshaderinc)
const SCAFI := 8

var _camera: Camera3D
var _scena: ScenaVolo
var _dati: DatiOnde
var _mat: ShaderMaterial
var _mat_gonna: ShaderMaterial
var _anelli: Array[MeshInstance3D] = []
var _forme: Array[ArrayMesh] = []       # i quattro anelli forati
var _gonna: MeshInstance3D
var _passo: float = 1.0
var _m: int = 32
var _n_anelli: int = 7
var _scafi_max: int = 8
var _scafi: Array[Dictionary] = []
var _fondale_vecchio: Texture = null
var _fondale: Image = null
# il rettangolo e le quote della mappa sono quelli del patto (project.godot); rileggerli dal motore a gioco acceso costa troppo
var _fondale_rett: Vector4 = ProjectSettings.get_setting("shader_globals/fondale_rettangolo")["value"]
var _fondale_quote: Vector2 = ProjectSettings.get_setting("shader_globals/fondale_quote")["value"]


func _ready() -> void:
	# il profilo arriva subito dopo: se non arriva, si parte col profilo pieno
	_predefinito.call_deferred()


func _predefinito() -> void:
	if _dati == null:
		_prepara(3, 1.0, 7)


func imposta_camera(c: Camera3D) -> void:
	_camera = c


func imposta_scena(s: ScenaVolo) -> void:
	_scena = s


func imposta_profilo(p: ProfiloGrafico) -> void:
	_prepara(p.mare_cascate, p.mare_passo, p.mare_anelli)
	_scafi_max = 4 if p.mare_scie_px <= 512 else SCAFI
	for m: ShaderMaterial in [_mat, _mat_gonna]:
		m.set_shader_parameter(&"tre_cascate", p.mare_cascate >= 3)
		m.set_shader_parameter(&"caustiche_accese", p.mare_caustiche)
		m.set_shader_parameter(&"schiuma_accesa", p.mare_schiuma)


func _prepara(cascate: int, passo: float, anelli: int) -> void:
	if _dati == null or _dati.cascate_caricate != cascate:
		_dati = DatiOnde.new()
		_dati.carica(cascate)
	_passo = passo
	_n_anelli = anelli
	_m = 24 if passo >= 2.0 else 32
	for n: MeshInstance3D in _anelli:
		n.queue_free()
	_anelli.clear()
	if _gonna != null:
		_gonna.queue_free()
	_mat = _materiale(true)
	_mat_gonna = _materiale(false)
	_forme.clear()
	for k: int in 4:
		_forme.append(MagliaMare.anello(_m, true, Vector2i(k % 2, k >> 1)))
	for i: int in _n_anelli:
		var n := _istanza(MagliaMare.anello(_m, false, Vector2i.ZERO) if i == 0 else _forme[0], _mat)
		var s: float = _passo * pow(2.0, i)
		n.scale = Vector3(s, 1.0, s)
		n.custom_aabb = AABB(Vector3(-_m - 8, -ALTEZZA_BOX, -_m - 8), Vector3(2 * _m + 16, 2.0 * ALTEZZA_BOX, 2 * _m + 16))
		_anelli.append(n)
	var mezzo: float = _m * _passo * pow(2.0, _n_anelli - 1)
	_gonna = _istanza(MagliaMare.gonna(mezzo, GONNA_FINO_A, 2 * _m), _mat_gonna)
	_gonna.custom_aabb = AABB(Vector3(-GONNA_FINO_A, -1, -GONNA_FINO_A), Vector3(2 * GONNA_FINO_A, 2, 2 * GONNA_FINO_A))


func _materiale(morfa: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var d: DatiOnde = _dati
	var valori: Dictionary = {
		&"spost0": d.tex_spost[0], &"spost1": d.tex_spost[1],
		&"pend0": d.tex_pend[0], &"pend1": d.tex_pend[1], &"pend2": d.tex_pend[2], &"dettagli": d.dettagli,
		&"onde_lato": d.lato, &"onde_periodo": d.periodo,
		&"raggio_calmo": d.raggio[0], &"raggio_agitato": d.raggio[1],
		&"smax_calmo": d.smax[0], &"smax_agitato": d.smax[1], &"m2_calmo": d.m2[0], &"m2_agitato": d.m2[1],
		&"altezza_significativa": d.hs, &"morfa": morfa,
		&"maglia_passo": _passo, &"maglia_m": float(_m), &"maglia_raggio": _raggio(),
	}
	for k: StringName in valori:
		m.set_shader_parameter(k, valori[k])
	return m


func _raggio() -> float:
	return (_m - 2) * _passo * pow(2.0, _n_anelli - 1)


func _istanza(mesh: ArrayMesh, mat: ShaderMaterial) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


## una nave fuori dalla partita (foto, hangar, menu). Con `galleggia` il mare la fa anche salire e scendere: mai per le navi
## della partita, la loro posa la decide la simulazione
func aggiungi_scafo(nodo: Node3D, lungo: float, largo: float, nodi: float, galleggia: bool = false) -> void:
	_scafi.append({"nodo": nodo, "lungo": lungo, "largo": largo, "ms": nodi * 0.5144, "quota": nodo.position.y, "galleggia": galleggia})
	_aggiorna_scafi()


func _process(_delta: float) -> void:
	if _dati == null:
		return
	if _camera == null:
		_camera = get_viewport().get_camera_3d()
		if _camera == null:
			return
	_segui(_camera.global_position)
	_aggiorna_scafi()


## ogni anello scatta di due delle sue celle; il buco cade dove sta l'anello dentro
func _segui(c: Vector3) -> void:
	var prima := Vector2.ZERO
	for i: int in _anelli.size():
		var s: float = _passo * pow(2.0, i)
		var qui := Vector2(floorf(c.x / (2.0 * s)), floorf(c.z / (2.0 * s))) * 2.0 * s
		_anelli[i].position = Vector3(qui.x, 0.0, qui.y)
		if i > 0:
			var scarto := Vector2i(roundi((prima.x - qui.x) / s), roundi((prima.y - qui.y) / s))
			_anelli[i].mesh = _forme[clampi(scarto.x, 0, 1) + 2 * clampi(scarto.y, 0, 1)]
		prima = qui
	_gonna.position = Vector3(prima.x, 0.0, prima.y)


func _aggiorna_scafi() -> void:
	_scafi = _scafi.filter(func(s: Dictionary) -> bool: return is_instance_valid(s["nodo"]) and not (s["nodo"] as Node).is_queued_for_deletion())
	# x, z veri, direzione della prua; lunghezza, larghezza, velocità; quanto dista dalla camera
	var tutti: Array[Array] = []
	for s: Dictionary in _scafi:
		var nodo: Node3D = s["nodo"]
		var dir: Vector2 = _prua(nodo)
		var p: Vector3 = Mondo.in_simulazione(nodo.global_position)
		if s["galleggia"]:
			_galleggia(s, Vector2(p.x, p.z), dir)
		_segna(tutti, p, dir, Vector4(s["lungo"], s["largo"], s["ms"], 0.0))
	if _scena != null:
		for v: VistaMezzo in _scena.viste.values():
			var nave := v.mezzo as Nave
			if nave != null and nave.allagamento < 0.9:
				var m: Vector3 = v.misure()
				_segna(tutti, Mondo.in_simulazione(v.global_position), _prua(v), Vector4(m.z, m.x, Vector2(nave.vel.x, nave.vel.z).length(), 0.0))
	tutti.sort_custom(func(a: Array, b: Array) -> bool: return a[2] < b[2])
	var posti := PackedVector4Array()
	var misure := PackedVector4Array()
	posti.resize(SCAFI)
	misure.resize(SCAFI)
	var n: int = mini(tutti.size(), _scafi_max)
	for i: int in n:
		posti[i] = tutti[i][0]
		misure[i] = tutti[i][1]
	for m: ShaderMaterial in [_mat, _mat_gonna]:
		m.set_shader_parameter(&"n_scafi", n)
		m.set_shader_parameter(&"scafo_posto", posti)
		m.set_shader_parameter(&"scafo_misure", misure)


func _prua(n: Node3D) -> Vector2:
	var a: Vector3 = -n.global_transform.basis.z
	return Vector2(a.x, a.z).normalized()


func _segna(tutti: Array[Array], p: Vector3, dir: Vector2, misure: Vector4) -> void:
	var occhio: Vector3 = _occhio_vero(p)
	tutti.append([Vector4(p.x, p.z, dir.x, dir.y), misure, Vector2(p.x - occhio.x, p.z - occhio.z).length()])


## dove sta la camera, in coordinate vere (`altrimenti` se la camera non c'è ancora)
func _occhio_vero(altrimenti: Vector3) -> Vector3:
	return Mondo.in_simulazione(_camera.global_position) if _camera != null and _camera.is_inside_tree() else altrimenti


## quota, beccheggio e rollio da più punti dello scafo; le navi lunghe seguono meno le onde
func _galleggia(s: Dictionary, centro: Vector2, dir: Vector2) -> void:
	var nodo: Node3D = s["nodo"]
	var lungo: float = s["lungo"]
	var largo: float = s["largo"]
	var fianco := Vector2(-dir.y, dir.x)
	var somma: float = 0.0
	var prua: float = 0.0
	var poppa: float = 0.0
	var dritta: float = 0.0
	var sinistra: float = 0.0
	# tre sezioni (prua, mezzo, poppa) per due fianchi; due giri di correzione bastano per galleggiare
	for i: int in [-1, 0, 1]:
		var q: Vector2 = centro + dir * (lungo * 0.34 * i)
		var a: float = altezza(q.x + fianco.x * largo, q.y + fianco.y * largo, 2)
		var b: float = altezza(q.x - fianco.x * largo, q.y - fianco.y * largo, 2)
		var h: float = (a + b) * 0.5
		somma += h / 3.0
		if i == 1:
			prua = h
		elif i == -1:
			poppa = h
		dritta += a / 3.0
		sinistra += b / 3.0
	var segue: float = clampf(90.0 / lungo, 0.3, 0.85)
	var oscilla: float = sin(Mondo.tempo * 0.71 + centro.x * 0.013) * (0.6 + 4.5 * Mondo.tempesta()) * segue
	nodo.position.y = float(s["quota"]) + somma * segue
	nodo.rotation.x = atan2(prua - poppa, lungo * 0.68) * segue
	nodo.rotation.z = atan2(dritta - sinistra, largo * 2.0) * segue * 0.7 + deg_to_rad(oscilla)


## quota del mare nel punto vero (x, z), uguale a quella disegnata (vicino alla camera quanto sta la camera: stessa mipmap)
func altezza(x: float, z: float, giri: int = 4) -> float:
	var occhio: Vector3 = _occhio_vero(Vector3(x, 0.0, z))
	var cam := Vector2(occhio.x, occhio.z)
	var tempesta: float = Mondo.tempesta()
	var p := Vector2(x, z)
	var s := Vector3.ZERO
	# la superficie è anche spostata di lato: si cerca il punto di partenza che finisce in (x, z)
	for i: int in giri:
		s = _onda(p, p.distance_to(cam), tempesta)
		p = Vector2(x - s.x, z - s.z)
	return _onda(p, p.distance_to(cam), tempesta).y


## come `onda_totale` dello shader
func _onda(p: Vector2, dist: float, tempesta: float) -> Vector3:
	var prof: float = maxf(-_quota_fondo(p), 0.0)
	var r: float = _raggio()
	var lunghe: float = smoothstep(0.5, 14.0, prof) * (1.0 - smoothstep(r * 0.5, r * 0.92, dist))
	var medie: float = lerpf(0.12, 1.0, smoothstep(0.3, 9.0, prof)) * (1.0 - smoothstep(120.0, 360.0, dist))
	var passo: float = maxf(_passo, dist / (_m * 0.75))
	var s := Vector3.ZERO
	if lunghe > 0.0:
		s += _dati.spostamento(0, p.x, p.y, Mondo.tempo, tempesta, log(maxf(1.0, passo / (_dati.lato.x / 64.0))) / log(2.0)) * lunghe
	if medie > 0.0:
		s += _dati.spostamento(1, p.x, p.y, Mondo.tempo, tempesta, log(maxf(1.0, passo / (_dati.lato.y / 64.0))) / log(2.0)) * medie
	return s


## quota del suolo dalla mappa delle isole (bilineare come nello shader)
func _quota_fondo(p: Vector2) -> float:
	var mappa: Texture = Mondo._mappe.get(&"fondale_mappa")
	if mappa != _fondale_vecchio:
		_fondale_vecchio = mappa
		_fondale = null
		if mappa is Texture2D:
			_fondale = (mappa as Texture2D).get_image()
			if _fondale.is_compressed():
				_fondale.decompress()
			# serve solo la quota: si tiene un canale solo (un quarto della memoria)
			_fondale.convert(Image.FORMAT_RH)
	if _fondale == null:
		return -1000.0
	var u: float = (p.x - _fondale_rett.x) / _fondale_rett.z
	var v: float = (p.y - _fondale_rett.y) / _fondale_rett.w
	if u <= 0.0 or v <= 0.0 or u >= 1.0 or v >= 1.0:
		return -1000.0
	var n: int = _fondale.get_width()
	var x: float = u * n - 0.5
	var y: float = v * _fondale.get_height() - 0.5
	var x0: int = clampi(floori(x), 0, n - 1)
	var y0: int = clampi(floori(y), 0, _fondale.get_height() - 1)
	var x1: int = mini(x0 + 1, n - 1)
	var y1: int = mini(y0 + 1, _fondale.get_height() - 1)
	var fx: float = x - floorf(x)
	var a: float = lerpf(_fondale.get_pixel(x0, y0).r, _fondale.get_pixel(x1, y0).r, fx)
	var b: float = lerpf(_fondale.get_pixel(x0, y1).r, _fondale.get_pixel(x1, y1).r, fx)
	return lerpf(_fondale_quote.x, _fondale_quote.y, lerpf(a, b, y - floorf(y)))
