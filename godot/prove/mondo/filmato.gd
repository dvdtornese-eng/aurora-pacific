extends Node3D
## Il filmato di presentazione: sei riprese da cinema di guerra montate a stacchi netti, tutte rese dal motore, con l'F6F vero
## (VistaAereo: elica, superfici, pilota), le navi di prova e Midway. A passi fissi: ogni giro dà le stesse immagini.
## Si registra con Movie Maker (la misura del video la prende da --res, vedi scatta.sh):
##   SCENA=res://prove/mondo/filmato.tscn strumenti/mondo/scatta.sh --res 1920x1080 --profilo=high --passo 30 --uscita film.avi …
## Sul Mac fa tutto strumenti/mondo/giro-mac.sh.
## Opzioni (dopo `--`):
##   --profilo=…           --modelli=CARTELLA   dove sta fletcher.glb, il caccia di prova (la portaerei è la Yorktown del gioco)
##   --scene=1,3           solo alcune riprese (da 1 a 6)
##   --fotogrammi=N        niente video: N immagini per ripresa in --foto=CARTELLA
##   --solo=cielo,oceano   solo questi pezzi del mondo (per capire di chi è un difetto)
##   --verifica            niente disegno: controlla coi numeri nuvole, quote, distanze e inquadratura (FILM: PASS|FAIL)
## Il volo è una traiettoria disegnata (rollio, virata e comandi coerenti fra loro), non il modello di volo.

const FotoMondo := preload("res://prove/mondo/foto.gd")
const MappaNuvole := preload("res://nuvole/meteo.gd")
const PEZZI: Array[StringName] = [&"cielo", &"isole", &"oceano", &"nuvole"]
const FPS: int = 30
const DT: float = 1.0 / FPS
const PASSO_ROTTA: float = 1.0 / 60.0
const PREVIO: float = 3.0                ## secondi di volo e di camera prima del primo fotogramma: tutto è già avviato
const RISCALDO: int = 12                 ## disegni non registrati a ogni stacco: nuvole e antialias hanno la storia pronta
const ASSETTO_VOLO: float = deg_to_rad(2.0)     ## il muso sta un filo sopra la traiettoria
const MANO: float = deg_to_rad(0.09)     ## tremito della camera
## punti dell'F6F che devono stare nell'inquadratura quando la ripresa lo vuole intero (ali, muso, coda)
const SAGOMA: Array[Vector3] = [Vector3(-6.4, -0.2, 0.0), Vector3(6.4, -0.2, 0.0), Vector3(0.0, 0.0, -2.9), Vector3(0.0, 1.0, 6.9)]

## `intero`: da quale a quale secondo il primo aereo deve stare tutto nell'immagine (vuoto = primo piano)
const RIPRESE: Array[Dictionary] = [
	{"nome": "alba", "durata": 5.0, "ora": 6.3, "livello": 0.35, "foschia": 0.1, "tempo": 100.0, "intero": [0.0, 5.0]},
	{"nome": "atollo", "durata": 5.5, "ora": 6.8, "livello": 0.2, "foschia": 0.05, "tempo": 1120.0, "intero": [1.0, 5.5]},
	{"nome": "radente", "durata": 5.0, "ora": 8.6, "livello": 0.15, "foschia": 0.0, "tempo": 300.0, "intero": [0.0, 5.0]},
	{"nome": "pista", "durata": 4.5, "ora": 9.2, "livello": 0.15, "foschia": 0.0, "tempo": 400.0, "intero": [0.0, 4.5]},
	{"nome": "abitacolo", "durata": 4.5, "ora": 7.6, "livello": 0.35, "foschia": 0.05, "tempo": 500.0, "intero": []},
	{"nome": "tramonto", "durata": 6.0, "ora": 17.98, "livello": 0.45, "foschia": 0.08, "tempo": 4516.0, "intero": [1.5, 6.0]},
]


## la traiettoria del capo: posizione e angoli (prua, pendenza, bancata) campionati, la virata viene dalla bancata
class Rotta extends RefCounted:
	var vel: float
	var _pos := PackedVector3Array()
	var _ang := PackedVector3Array()

	## `bancata` (t) in gradi, positiva a destra; `quota` (t) in metri. `da` è il punto al secondo zero, prua in gradi da nord
	func _init(da: Vector3, prua: float, velocita: float, bancata: Callable, quota: Callable, durata: float) -> void:
		vel = velocita
		var h: float = deg_to_rad(prua)
		var p: Vector3 = da - Vector3(sin(h), 0.0, -cos(h)) * velocita * PREVIO
		for i: int in int((durata + PREVIO + 1.0) / PASSO_ROTTA) + 1:
			var t: float = i * PASSO_ROTTA - PREVIO
			var b: float = deg_to_rad(bancata.call(t))
			var pend: float = atan((float(quota.call(t + 0.05)) - float(quota.call(t - 0.05))) / 0.1 / velocita)
			p.y = quota.call(t)
			_pos.append(p)
			_ang.append(Vector3(h, pend, b))
			h += Numeri.G * tan(b) / velocita * PASSO_ROTTA
			p += Vector3(sin(h), 0.0, -cos(h)) * velocita * cos(pend) * PASSO_ROTTA

	func pos(t: float) -> Vector3:
		return _leggi(_pos, t)

	func angoli(t: float) -> Vector3:
		return _leggi(_ang, t)

	func _leggi(v: PackedVector3Array, t: float) -> Vector3:
		var x: float = clampf((t + PREVIO) / PASSO_ROTTA, 0.0, v.size() - 1.001)
		return v[int(x)].lerp(v[int(x) + 1], x - floorf(x))


## un aereo della pattuglia: il suo posto rispetto al capo, le sue piccole correzioni, i comandi che ne seguono
class Attore extends RefCounted:
	var aereo: Aereo = Aereo.new()
	var vista: VistaAereo
	var rotta: Rotta
	var posto: Vector3                ## destra, su, indietro (m)
	var ritardo: float                ## quanto dopo il capo comincia la manovra (s)
	var seme: float

	func angoli(t: float) -> Vector3:
		var a: Vector3 = rotta.angoli(t - ritardo)
		a.x += deg_to_rad(0.35 * sin(0.9 * t + seme))
		a.y += deg_to_rad(0.55 * sin(1.4 * t + 2.0 * seme) + 0.2 * sin(3.3 * t + seme))
		a.z += deg_to_rad(1.6 * sin(1.3 * t + seme) + 0.7 * sin(2.9 * t + 3.0 * seme))
		return a

	func pos(t: float) -> Vector3:
		var a: Vector3 = rotta.angoli(t - ritardo)
		var telaio: Basis = Basis(Vector3.UP, -a.x) * Basis(Vector3.BACK, -a.z * 0.5)
		var molle := Vector3(0.45 * sin(0.7 * t + seme), 0.35 * sin(1.1 * t + 2.0 * seme), 0.6 * sin(0.5 * t + 3.0 * seme))
		return rotta.pos(t) + telaio * (posto + molle)

	static func assetto(a: Vector3) -> Basis:
		return Basis(Vector3.UP, -a.x) * Basis(Vector3.RIGHT, a.y + ASSETTO_VOLO) * Basis(Vector3.BACK, -a.z)

	func posa(t: float, delta: float) -> void:
		var a: Vector3 = angoli(t)
		var prima: Vector3 = angoli(t - 0.1)
		var b: Basis = assetto(a)
		var rollio: float = rad_to_deg(a.z - prima.z) / 0.1
		var beccheggio: float = rad_to_deg(a.y - prima.y) / 0.1
		var g: float = 1.0 / maxf(cos(a.z), 0.3) + rotta.vel * deg_to_rad(beccheggio) / Numeri.G
		aereo.pos = pos(t)
		aereo.assetto = b.get_rotation_quaternion()
		aereo.vel = -b.z * rotta.vel
		aereo.tas = rotta.vel
		aereo.bancata = a.z
		aereo.carico = g
		# le superfici fanno quello che l'aereo sta facendo, più i ritocchi continui di chi pilota
		aereo.comandi.rollio = clampf(rollio / 30.0 + 0.11 * sin(4.3 * t + seme) * sin(1.1 * t + seme), -1.0, 1.0)
		aereo.comandi.beccheggio = clampf((g - 1.0) * 0.3 + beccheggio / 20.0 + 0.07 * sin(3.7 * t + 2.0 * seme), -1.0, 1.0)
		aereo.comandi.imbardata = aereo.comandi.rollio * 0.35
		vista.passo_fatto()
		vista.disegna(1.0, delta)


## disegni in più, dopo che tutti hanno fatto il loro fotogramma e prima di quello vero: solo al primo di una ripresa
class Riscaldo extends Node:
	var quanti: int = 0
	var radice: Node
	var cielo: Node
	var nuvole: Node

	func _ready() -> void:
		process_priority = 1000

	func _process(_delta: float) -> void:
		if quanti <= 0:
			return
		while cielo != null and cielo.call(&"toni_in_corso"):
			cielo.call(&"_avanza_toni")
		for n: Node in radice.find_children("*", "Node3D", true, false):
			(n as Node3D).force_update_transform()
		for i: int in quanti:
			RenderingServer.force_draw(false, DT)
			# al primissimo disegno le nuvole volumetriche creano le loro immagini e le collegano con una chiamata rinviata:
			# la si fa subito, altrimenti il primo fotogramma del filmato esce senza nuvole
			var effetto: Object = nuvole.get(&"_effetto") if nuvole != null and i == 0 else null
			if effetto != null and (effetto.get(&"al_cambio") as Callable).is_valid():
				(effetto.get(&"al_cambio") as Callable).call()
		quanti = 0


var _opzioni: Dictionary[String, String] = {}
var _pezzi: Dictionary[StringName, Node] = {}
var _profilo: ProfiloGrafico
var _attori: Array[Attore] = []
var _navi: Array[Dictionary] = []
var _voluta: Callable                  ## (t) -> [dove sta, cosa guarda, campo visivo], in coordinate vere
var _ancora: Callable                  ## (t) -> il punto a cui la camera è legata (l'aereo, o zero)
var _molla: float = 4.0                ## quanto è svelta la camera a seguire (1/s)
var _cam_da := PackedVector3Array()
var _cam_verso := PackedVector3Array()
var _pilota_guarda: Callable           ## (t) -> punto vero da guardare, o INF
var _riscaldo := Riscaldo.new()
var _velo := ColorRect.new()
var _ripresa: Dictionary = {}

@onready var _camera: Camera3D = $Camera
@onready var _palco: Node3D = $Palcoscenico


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv: PackedStringArray = a.trim_prefix("--").split("=", true, 1)
		_opzioni[kv[0]] = kv[1] if kv.size() > 1 else "1"
	_profilo = load("res://profili/%s.tres" % _opzioni.get("profilo", "high")) as ProfiloGrafico
	Mondo.scorre = false
	Mondo.origine_spostata.connect(func(_s: Vector3) -> void: _palco.position = -Mondo.origine)
	_palco.position = -Mondo.origine
	ScenaVolo.applica_profilo(get_viewport(), _profilo)
	var verifica: bool = _opzioni.has("verifica")
	var solo: PackedStringArray = _opzioni.get("solo", "isole" if verifica else "").split(",", false)
	for nome: StringName in PEZZI:
		if not solo.is_empty() and not solo.has(String(nome)):
			continue
		var n: Node = (load("res://%s/%s.tscn" % [nome, nome]) as PackedScene).instantiate()
		add_child(n)
		_pezzi[nome] = n
		if not verifica:
			if n.has_method(&"imposta_profilo"):
				n.call(&"imposta_profilo", _profilo)
			if n.has_method(&"imposta_camera"):
				n.call(&"imposta_camera", _camera)
	var strato := CanvasLayer.new()
	add_child(strato)
	strato.add_child(_velo)
	_velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_velo.color = Color(0.0, 0.0, 0.0, 0.0)
	_riscaldo.radice = self
	_riscaldo.cielo = _pezzi.get(&"cielo")
	_riscaldo.nuvole = _pezzi.get(&"nuvole")
	add_child(_riscaldo)

	var scelte: PackedInt32Array = []
	for s: String in _opzioni.get("scene", "1,2,3,4,5,6").split(",", false):
		scelte.append(clampi(int(s), 1, RIPRESE.size()))
	if verifica:
		_verifica(scelte)
	elif _opzioni.has("fotogrammi"):
		await _fotografa(scelte, int(_opzioni["fotogrammi"]))
		get_tree().quit()
	else:
		for k: int in scelte:
			for i: int in roundi(float(RIPRESE[k - 1]["durata"]) * FPS):
				# tutto ciò che tocca la scena viene DOPO l'attesa: montare la ripresa nuova nello stesso fotogramma
				# dell'ultimo della vecchia lo rovinerebbe (si vedeva mare vuoto allo stacco)
				await get_tree().process_frame
				if i == 0:
					_prepara(k)
					_riscaldo.quanti = RISCALDO
				_posa(i * DT, DT)
		get_tree().quit()


func _fotografa(scelte: PackedInt32Array, quante: int) -> void:
	var cartella: String = _opzioni.get("foto", "user://")
	for k: int in scelte:
		for i: int in quante:
			await get_tree().process_frame
			_prepara(k)
			var t: float = float(_ripresa["durata"]) * (i + 0.5) / quante
			# pilota e superfici arrivano dove sarebbero in quel momento: si ripercorre il secondo prima
			for j: int in range(FPS, -1, -1):
				_posa(t - j * DT, DT)
			_riscaldo.quanti = RISCALDO
			# anche i disegni del riscaldo fanno scattare frame_post_draw: si aspetta il giro dopo, o la foto è del primo
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var via: String = cartella.path_join("s%d-%d-%s.png" % [k, i, _profilo.nome])
			get_viewport().get_texture().get_image().save_png(via)
			print("FOTO ", via, "  t=%.2f" % t)


## monta la ripresa k (da 1): luce, tempo, origine, aerei, navi e camera cambiano tutti insieme
func _prepara(k: int) -> void:
	for a: Attore in _attori:
		if a.vista != null:
			a.vista.free()
	for n: Dictionary in _navi:
		(n["nodo"] as Node3D).free()
	_attori.clear()
	_navi.clear()
	_pilota_guarda = Callable()
	_ripresa = RIPRESE[k - 1]
	Mondo.tempo = _ripresa["tempo"]
	Mondo.imposta(_ripresa["ora"], _ripresa["livello"], _ripresa["foschia"])
	call("_ripresa_" + String(_ripresa["nome"]))
	Mondo.metti_origine(_attori[0].pos(0.0))
	_prepara_camera(float(_ripresa["durata"]))
	# un secondo di volo prima del primo fotogramma: allo stacco superfici, elica e pilota sono già dove devono
	for j: int in range(FPS, 0, -1):
		_posa(-j * DT, DT)
	print("RIPRESA %d «%s» %.1f s" % [k, _ripresa["nome"], _ripresa["durata"]])


func _posa(t: float, delta: float) -> void:
	Mondo.tempo = float(_ripresa["tempo"]) + t
	Mondo.segui(_attori[0].pos(t))
	for a: Attore in _attori:
		var p: PilotaInCabina = a.vista.pilota() if a.vista != null else null
		if p != null and a == _attori[0]:
			p.bersaglio = _pilota_guarda.call(t) if _pilota_guarda.is_valid() else Vector3.INF
		if a.vista != null:
			a.posa(t, delta)
	for n: Dictionary in _navi:
		var nodo: Node3D = n["nodo"]
		var qui: Vector3 = _nave_in(n, t)
		nodo.position = Vector3(qui.x, nodo.position.y, qui.z)
		nodo.rotation.y = -(float(n["prua"]) + float(n["virata"]) * t)
	_inquadra(t)
	var durata: float = _ripresa["durata"]
	var nero: float = 0.0
	if _ripresa["nome"] == "alba":
		nero = 1.0 - smoothstep(0.0, 0.8, t)
	elif _ripresa["nome"] == "tramonto":
		nero = smoothstep(durata - 1.5, durata - 0.15, t)
	_velo.color.a = nero


# --- la camera: insegue la posizione voluta con una molla (ha peso e ritardo) e trema come tenuta in mano -----------------

func _prepara_camera(durata: float) -> void:
	_cam_da.clear()
	_cam_verso.clear()
	var x: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var v: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var meta: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	for i: int in int((durata + PREVIO) / PASSO_ROTTA) + 2:
		var t: float = i * PASSO_ROTTA - PREVIO
		var voluta: Array = _voluta.call(t)
		var a: Vector3 = _ancora.call(t)
		for c: int in 2:
			var nuova: Vector3 = (voluta[c] as Vector3) - a
			if i == 0:
				x[c] = nuova
			else:
				v[c] = (nuova - meta[c]) / PASSO_ROTTA if i == 1 else v[c]
				var d: Vector3 = x[c] - nuova
				var s: Vector3 = (v[c] + d * _molla) * PASSO_ROTTA
				var e: float = exp(-_molla * PASSO_ROTTA)
				v[c] = (v[c] - s * _molla) * e
				x[c] = nuova + (d + s) * e
			meta[c] = nuova
		_cam_da.append(x[0])
		_cam_verso.append(x[1])


## dove sta la camera, cosa guarda e con che campo al secondo t (coordinate vere)
func _vista_camera(t: float) -> Array:
	var i: float = clampf((t + PREVIO) / PASSO_ROTTA, 0.0, _cam_da.size() - 1.001)
	var a: Vector3 = _ancora.call(t)
	var f: float = i - floorf(i)
	return [a + _cam_da[int(i)].lerp(_cam_da[int(i) + 1], f), a + _cam_verso[int(i)].lerp(_cam_verso[int(i) + 1], f), _voluta.call(t)[2]]


func _inquadra(t: float) -> void:
	var v: Array = _vista_camera(t)
	_camera.fov = v[2]
	_camera.look_at_from_position(Mondo.in_scena(v[0]), Mondo.in_scena(v[1]), Vector3.UP)
	_camera.rotate_object_local(Vector3.UP, MANO * (0.6 * sin(2.3 * t + 1.0) + 0.4 * sin(5.3 * t + 2.0)))
	_camera.rotate_object_local(Vector3.RIGHT, MANO * (0.6 * sin(2.9 * t + 4.0) + 0.4 * sin(6.7 * t)))
	_camera.rotate_object_local(Vector3.BACK, MANO * 1.6 * sin(1.7 * t + 0.5))


# --- le sei riprese -------------------------------------------------------------------------------------------------------

func _attore(rotta: Rotta, posto: Vector3, ritardo: float, seme: float) -> Attore:
	var a := Attore.new()
	a.rotta = rotta
	a.posto = posto
	a.ritardo = ritardo
	a.seme = seme
	a.aereo.id = _attori.size() + 1
	a.aereo.tipo = &"f6f"
	a.aereo.giri = 0.85
	a.aereo.pos = a.pos(-PREVIO)
	_attori.append(a)
	if not _opzioni.has("verifica"):
		a.vista = VistaAereo.new()
		_palco.add_child(a.vista)
		a.vista.prepara(a.aereo, _profilo)
		if a.vista.pilota() != null:
			a.vista.pilota().mani_ferme = true      # come vuole Davide: gira la testa, non alza le mani
	return a


## punto spostato rispetto a chi ha quella prua (gradi): destra, su, indietro
static func _fianco(prua: float, v: Vector3) -> Vector3:
	return Basis(Vector3.UP, -deg_to_rad(prua)) * v


## 1. Alba a 2.500 m: pattuglia di tre sopra i cumuli, sole basso di lato; il capo vira via e i gregari lo seguono
func _ripresa_alba() -> void:
	var r := Rotta.new(Vector3(-9000, 2500, 5000), 40.0, 110.0,
			func(t: float) -> float: return -17.0 * smoothstep(2.6, 4.0, t),
			func(t: float) -> float: return 2500.0 + 1.5 * sin(0.8 * t), 5.0)
	_attore(r, Vector3.ZERO, 0.0, 0.7)
	_attore(r, Vector3(-15.0, -1.5, 13.0), 0.3, 2.9)
	_attore(r, Vector3(-29.0, 2.0, 28.0), 0.6, 5.1)
	_molla = 3.5
	_ancora = func(t: float) -> Vector3: return r.pos(t)
	_voluta = func(t: float) -> Array:
		var k: float = smoothstep(-1.0, 5.5, t)
		var prua: float = rad_to_deg(r.angoli(t - 0.5).x)
		var da: Vector3 = r.pos(t) + _fianco(prua, Vector3(22.0, 9.0, 18.0).lerp(Vector3(19.0, 5.0, -5.0), k))
		return [da, r.pos(t) + _fianco(prua, Vector3(-9.0, -1.6, 7.0).lerp(Vector3(-7.5, -0.5, 4.5), k)), lerpf(46.0, 44.0, k)]


## 2. A filo di un cumulo, poi si scopre Midway: l'aereo passa davanti, la camera lo segue e apre sulle isole.
## Il punto di partenza e il tempo di mondo sono scelti coi numeri: sotto c'è una nuvola, dopo cinque secondi le isole si vedono.
func _ripresa_atollo() -> void:
	const PRUA := 208.0
	var parte := Vector3(1200, 1150, -4200)
	var camera_in := func(t: float) -> Vector3: return parte + _fianco(PRUA, Vector3(0.0, 0.0, -75.0 * t))
	var r := Rotta.new(parte + _fianco(PRUA, Vector3(19.0, -5.0, -15.0)), PRUA - 7.5, 84.0,
			func(t: float) -> float: return -26.0 * smoothstep(1.2, 2.2, t) * (1.0 - 0.75 * smoothstep(3.0, 4.6, t)),
			func(t: float) -> float: return 1145.0 - 5.0 * t - 0.8 * maxf(t, 0.0) * maxf(t, 0.0), 5.5)
	_attore(r, Vector3.ZERO, 0.0, 1.3)
	_molla = 4.0
	_ancora = func(t: float) -> Vector3: return camera_in.call(t)
	_voluta = func(t: float) -> Array:
		var da: Vector3 = camera_in.call(t)
		var isole := Vector3(-800, 0, -900)
		var apre: float = smoothstep(2.0, 4.8, t)
		var verso: Vector3 = da + (r.pos(t) - da).normalized().slerp((isole - da).normalized(), 0.15 + 0.5 * apre) * 100.0
		return [da, verso, lerpf(48.0, 56.0, apre)]


## 3. Picchiata dolce e passaggio radente sulla laguna, lungo la spiaggia di Sand Island
func _ripresa_radente() -> void:
	var r := Rotta.new(Vector3(-1560, 70, -1068), 270.0, 100.0,
			func(t: float) -> float: return -9.0 * smoothstep(3.0, 4.2, t),
			func(t: float) -> float: return 16.0 + 66.0 * (1.0 - smoothstep(-0.6, 3.0, t)), 5.0)
	_attore(r, Vector3.ZERO, 0.0, 4.2)
	_molla = 3.0
	_ancora = func(t: float) -> Vector3: return r.pos(t)
	_voluta = func(t: float) -> Array:
		var k: float = smoothstep(0.0, 5.0, t)
		var da: Vector3 = r.pos(t) + _fianco(270.0, Vector3(11.0, 5.0, 20.0).lerp(Vector3(19.0, 1.5, 6.0), k))
		return [da, r.pos(t) + _fianco(270.0, Vector3(-6.0, -1.0, -10.0).lerp(Vector3(-3.0, 0.2, 0.5), k)), 52.0]


## 4. Basso sulla pista di Eastern Island, con l'ombra sul suolo
func _ripresa_pista() -> void:
	var r := Rotta.new(Vector3(1380, 14, 104), 93.4, 82.0,
			func(t: float) -> float: return 6.0 * smoothstep(1.6, 2.4, t) * (1.0 - smoothstep(2.8, 3.8, t)),
			func(t: float) -> float: return 10.8 + 0.4 * sin(1.7 * t), 4.5)
	_attore(r, Vector3.ZERO, 0.0, 3.4)
	_molla = 3.0
	_ancora = func(t: float) -> Vector3: return r.pos(t)
	_voluta = func(t: float) -> Array:
		var k: float = smoothstep(-0.5, 4.8, t)
		var da: Vector3 = r.pos(t) + _fianco(93.4, Vector3(18.0, 5.0, -9.0).lerp(Vector3(14.0, 6.0, 22.0), k))
		return [da, r.pos(t) + _fianco(93.4, Vector3(-3.0, -3.2, -3.0).lerp(Vector3(-2.0, -3.2, -0.5), k)), 54.0]


## 5. Vicino all'abitacolo: il pilota gira la testa, le nuvole scorrono dietro
func _ripresa_abitacolo() -> void:
	var r := Rotta.new(Vector3(-3200, 1500, -5600), 45.0, 120.0,
			func(t: float) -> float: return 11.0 * smoothstep(2.4, 3.4, t),
			func(t: float) -> float: return 1500.0 + 1.0 * sin(0.9 * t), 4.5)
	var capo: Attore = _attore(r, Vector3.ZERO, 0.0, 2.2)
	_molla = 9.0
	_ancora = func(t: float) -> Vector3: return capo.pos(t)
	_voluta = func(t: float) -> Array:
		var k: float = smoothstep(-0.5, 5.0, t)
		var telaio: Basis = Attore.assetto(capo.angoli(t))
		var da: Vector3 = capo.pos(t) + telaio * Vector3(2.9, 2.5, -1.7).lerp(Vector3(2.2, 2.15, -0.5), k)
		return [da, capo.pos(t) + telaio * Vector3(0.0, 0.98, 0.95), 37.0]
	_pilota_guarda = func(t: float) -> Vector3:
		if t < 1.3 or t > 3.4:
			return Vector3.INF
		return capo.pos(t) + Attore.assetto(capo.angoli(t)) * Vector3(12.0, 2.5, -6.0)


## 6. Al largo, al tramonto: portaerei e caccia con le scie, l'aereo passa e va verso il sole.
## Il tempo di mondo è scelto coi numeri perché dietro al sole e all'aereo ci sia uno squarcio (le nuvole volumetriche
## oggi cancellano le cose sottili e lontane che hanno davanti).
func _ripresa_tramonto() -> void:
	const SOLE := 288.0          # gradi da nord: dove tramonta nella tavola di Mondo
	var occhio := Vector3(-13500, 55, 12000)
	_nave("yorktown", occhio + _fianco(SOLE, Vector3(-120.0, -55.0, -720.0)), SOLE + 6.0, 24.0, 246.7, 33.0)
	_nave("fletcher", occhio + _fianco(SOLE, Vector3(125.0, -55.0, -500.0)), SOLE - 4.0, 27.0, 114.7, 12.0)
	var r := Rotta.new(occhio + _fianco(SOLE, Vector3(24.0, 9.0, 2.0)), SOLE - 5.0, 72.0,
			func(t: float) -> float: return -20.0 * smoothstep(0.8, 1.8, t) + 34.0 * smoothstep(3.0, 4.6, t),
			func(t: float) -> float: return 64.0 + 3.0 * maxf(t, 0.0) + 0.45 * maxf(t, 0.0) * maxf(t, 0.0), 6.0)
	_attore(r, Vector3.ZERO, 0.0, 0.4)
	_molla = 2.6
	var camera_in := func(t: float) -> Vector3: return occhio + _fianco(SOLE, Vector3(2.0 * t, 1.2 * t, -48.0 * t))
	_ancora = func(t: float) -> Vector3: return camera_in.call(t)
	_voluta = func(t: float) -> Array:
		var da: Vector3 = camera_in.call(t)
		var avanti: Vector3 = _fianco(SOLE, Vector3(0.0, 0.02, -1.0)).normalized()
		var segue: float = 0.3
		var verso: Vector3 = da + avanti.slerp((r.pos(t) - da).normalized(), segue) * 100.0
		return [da, verso, lerpf(56.0, 50.0, smoothstep(0.0, 6.0, t))]


# --- le navi --------------------------------------------------------------------------------------------------------------

## una nave di prova in coordinate vere, con la sua scia: avanza dritta a `nodi`
func _nave(modello: String, da: Vector3, prua: float, nodi: float, lungo: float, largo: float) -> void:
	var via: String = _opzioni.get("modelli", "").path_join(modello + ".glb")
	var perno := Node3D.new()
	_palco.add_child(perno)
	var n := {"nodo": perno, "da": Vector3(da.x, 0.0, da.z), "prua": deg_to_rad(prua), "virata": 0.0, "ms": nodi * 0.5144}
	_navi.append(n)
	perno.position = n["da"]
	perno.rotation.y = -deg_to_rad(prua)
	if _opzioni.has("verifica"):
		return
	if SchedaMezzo.di(StringName(modello), &"nave") != null:      # una nave del gioco, con la sua vista
		var nave := Nave.new()
		nave.tipo = StringName(modello)
		var vista := VistaNave.new()
		perno.add_child(vista)
		vista.prepara(nave, _profilo)
		if _pezzi.has(&"oceano"):
			(_pezzi[&"oceano"] as Oceano).aggiungi_scafo(perno, lungo, largo, nodi, true)
		return
	var letto := GLTFDocument.new()
	var stato := GLTFState.new()
	if not _opzioni.has("modelli") or not FileAccess.file_exists(via) or letto.append_from_file(via, stato) != OK:
		push_warning("manca la nave di prova «%s»: --modelli=CARTELLA" % modello)
		return
	var m: Dictionary = FotoMondo.MODELLI[modello]
	var scafo := letto.generate_scene(stato) as Node3D
	perno.add_child(scafo)
	scafo.rotation_degrees.y = -90.0
	var s: AABB = _scatola(scafo)
	var k: float = float(m["misura"]) / maxf(s.size.x, s.size.z)
	scafo.scale = Vector3.ONE * k
	scafo.position.y = -s.position.y * k - float(m["pescaggio"])
	if _pezzi.has(&"oceano"):
		(_pezzi[&"oceano"] as Oceano).aggiungi_scafo(perno, lungo, largo, nodi, true)


func _nave_in(n: Dictionary, t: float) -> Vector3:
	var h: float = n["prua"]
	return (n["da"] as Vector3) + Vector3(sin(h), 0.0, -cos(h)) * float(n["ms"]) * t


func _scatola(base: Node3D) -> AABB:
	var tutto := AABB()
	var primo: bool = true
	for f: Node in base.find_children("*", "MeshInstance3D", true, false):
		var m := f as MeshInstance3D
		var t: Transform3D = Transform3D.IDENTITY
		var p: Node3D = m
		while p != base:
			t = p.transform * t
			p = p.get_parent() as Node3D
		var a: AABB = t * m.get_aabb()
		tutto = a if primo else tutto.merge(a)
		primo = false
	return tutto


# --- la prova coi numeri --------------------------------------------------------------------------------------------------

## ogni decimo di secondo: camera e aerei fuori da nuvole, terra e mare; la camera non tocca un aereo; quando la ripresa
## vuole l'aereo intero, ci sta tutto
func _verifica(scelte: PackedInt32Array) -> void:
	var isole := _pezzi[&"isole"] as Isole
	var meteo := MappaNuvole.new()
	var male: int = 0
	for k: int in scelte:
		_prepara(k)
		meteo.genera(Mondo.livello, Mondo.vento)
		var errori: Dictionary[String, String] = {}
		var minimo: Dictionary[String, float] = {"camera-aereo": 1e9, "camera-suolo": 1e9, "aereo-suolo": 1e9}
		var intero: Array = _ripresa["intero"]
		var i: int = 0
		while i * 0.1 < float(_ripresa["durata"]):
			var t: float = i * 0.1
			i += 1
			Mondo.tempo = float(_ripresa["tempo"]) + t
			Mondo.segui(_attori[0].pos(t))
			_inquadra(t)
			var cam: Vector3 = _vista_camera(t)[0]
			var spinta: Vector2 = Mondo.vento * Mondo.tempo
			var punti: Dictionary[String, Vector3] = {"camera": cam}
			for j: int in _attori.size():
				punti["aereo %d" % (j + 1)] = _attori[j].pos(t)
			for chi: String in punti:
				var p: Vector3 = punti[chi]
				var sopra: float = p.y - maxf(isole.quota(p.x, p.z), 0.0)
				var voce: String = "camera-suolo" if chi == "camera" else "aereo-suolo"
				minimo[voce] = minf(minimo[voce], sopra)
				if sopra < 7.0:
					errori["%s a %.1f m dal suolo" % [chi, sopra]] = "t=%.1f" % t
				for d: Vector3 in [Vector3.ZERO, Vector3(35, 0, 0), Vector3(-35, 0, 0), Vector3(0, 25, 0), Vector3(0, -25, 0), Vector3(0, 0, 35), Vector3(0, 0, -35)]:
					if meteo.densita_meteo(p.x + d.x - spinta.x, p.y + d.y, p.z + d.z - spinta.y) > 0.02:
						errori["%s dentro o contro una nuvola" % chi] = "t=%.1f in %s" % [t, p.round()]
			for a: Attore in _attori:
				var dentro: Vector3 = Attore.assetto(a.angoli(t)).inverse() * (cam - a.pos(t))
				minimo["camera-aereo"] = minf(minimo["camera-aereo"], cam.distance_to(a.pos(t)))
				if absf(dentro.x) < 7.0 and dentro.y > -1.4 and dentro.y < 1.7 and dentro.z > -3.4 and dentro.z < 7.5:
					errori["camera dentro un aereo"] = "t=%.1f" % t
			if not intero.is_empty() and t >= float(intero[0]) and t <= float(intero[1]):
				var capo: Attore = _attori[0]
				for q: Vector3 in SAGOMA:
					var dove: Vector2 = _sul_quadro(capo.pos(t) + Attore.assetto(capo.angoli(t)) * q)
					if maxf(absf(dove.x), absf(dove.y)) > 0.98:
						errori["aereo tagliato"] = "t=%.1f punto %s, nel quadro in %s" % [t, q, dove.snappedf(0.01)]
			elif intero.is_empty():
				var testa: Vector2 = _sul_quadro(_attori[0].pos(t) + Attore.assetto(_attori[0].angoli(t)) * Vector3(0, 1.2, 0.92))
				if maxf(absf(testa.x), absf(testa.y)) > 0.7:
					errori["pilota fuori dal centro"] = "t=%.1f, nel quadro in %s" % [t, testa.snappedf(0.01)]
		# le dissolvenze: il nero copre tutto il quadro, pieno al primo istante del film
		if not _velo.size.is_equal_approx(get_viewport().get_visible_rect().size):
			errori["il nero delle dissolvenze non copre il quadro"] = "%s" % _velo.size
		male += errori.size()
		print("%s  ripresa %d «%s»: camera-aereo almeno %.1f m, camera-suolo %.0f m, aereo-suolo %.0f m" % ["ok  " if errori.is_empty() else "NO  ",
				k, _ripresa["nome"], minimo["camera-aereo"], minimo["camera-suolo"], minimo["aereo-suolo"]])
		for e: String in errori:
			print("      %s (%s)" % [e, errori[e]])
	print("FILM: %s" % ("FAIL" if male > 0 else "PASS"))
	get_tree().quit(1 if male > 0 else 0)


## dove cade un punto vero nel quadro del filmato (16:9): il centro è (0, 0), i bordi ±1. Senza finestra il viewport ha un
## altro formato, quindi il conto si fa qui
func _sul_quadro(p: Vector3) -> Vector2:
	var q: Vector3 = _camera.transform.affine_inverse() * Mondo.in_scena(p)
	var mezzo: float = tan(deg_to_rad(_camera.fov) * 0.5) * -q.z
	return Vector2(INF, INF) if mezzo <= 0.0 else Vector2(q.x / (mezzo * 16.0 / 9.0), q.y / mezzo)
