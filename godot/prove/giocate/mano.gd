extends RefCounted
## La mano di una persona davanti al telefono: due pollici e due occhi, niente di più. Non legge la simulazione: guarda i segni che
## l'HUD ha disegnato (con un quarto di secondo di ritardo) e tocca lo schermo con eventi veri, che passano da interfaccia e comandi.
##   pollice sinistro  tiene la leva virtuale; si sposta a velocità finita e trema un poco
##   pollice destro    un tasto alla volta: passare da un tasto all'altro costa tempo
## Quello che non è sullo schermo, questa mano non lo sa. Se vola dritto perché niente le dice che cosa fare, è un difetto del gioco.

const Segni := preload("res://interfaccia/hud/segni.gd")

const RITARDO: float = 0.25          ## s fra ciò che si vede e ciò che fa la mano
const SVELTO: float = 420.0          ## punti al secondo del pollice sinistro
const CAMBIA_TASTO: float = 0.22     ## s per spostare il pollice destro
const PIENO: float = 64.0            ## punti di leva per il massimo (ComandiGiocatore.RAGGIO_STICK)

var hud: HudVolo
var bravura: float = 0.5             ## 0 mano incerta, 1 mano ferma
var guida: StringName = &""          ## che cosa sta seguendo adesso, per il diario
var segue: int = -1                  ## id di chi sta seguendo
var errore: float = -1.0             ## punti fra mirino e anticipo, -1 se non c'è
var distanza: float = -1.0

var _memoria: Array[Dictionary] = []
var _pollice: Vector2 = Vector2.ZERO
var _centro: Vector2 = Vector2.ZERO
var _leva_giu: bool = false
var _tasto: StringName = &""
var _tasto_da: float = -1.0
var _tasto_voluto: StringName = &""
var _tempo: float = 0.0
var _caso: RandomNumberGenerator = RandomNumberGenerator.new()
var _tremo: Vector2 = Vector2.ZERO
var _sganciato: float = -100.0
var _errore_prima: Vector2 = Vector2.ZERO
var _segue_prima: int = -1


func _init(seme: int = 1) -> void:
	_caso.seed = seme * 7919


## una volta a fotogramma, dopo che l'HUD ha disegnato
func muovi(delta: float) -> void:
	_tempo += delta
	_memoria.append(_guarda())
	while _memoria.size() > 1 and _memoria[1]["t"] <= _tempo - RITARDO:
		_memoria.pop_front()
	var visto: Dictionary = _memoria[0]
	if visto["cieco"]:                                   # filmato o ripresa: le mani si staccano
		_lascia_leva()
		_premi(&"")
		guida = &"filmato"
		segue = -1
		errore = -1.0
		return
	if fmod(_tempo, 0.4) < delta:
		_tremo = Vector2(_caso.randf_range(-1.0, 1.0), _caso.randf_range(-1.0, 1.0)) * lerpf(9.0, 2.0, bravura)
	var leva: Vector2 = _decidi(visto, delta)
	_tieni_leva(leva + _tremo if leva != Vector2.ZERO else leva, delta)
	_premi(_tasto_voluto)


func lascia() -> void:
	_lascia_leva()
	_tasto_voluto = &""
	_tasto_da = -1.0
	_premi(&"")


# ---------------------------------------------------------------- gli occhi

func _guarda() -> Dictionary:
	var v: Dictionary = {"t": _tempo, "cieco": hud == null or hud.filmato or not hud.visible, "segni": [], "mira": Vector2.INF, "su": false}
	if v["cieco"]:
		return v
	for i: int in hud.segni.quanti:
		var s: Segni.Segno = hud.segni.segni[i]
		if s.specie == Segni.Specie.MIRA:
			v["mira"] = s.p
		elif s.alfa > 0.15:
			v["segni"].append({"specie": s.specie, "id": s.id, "p": s.p, "dist": s.dist, "acceso": s.acceso, "angolo": s.angolo, "nave": s.nave})
	v["su"] = hud.spia.visible and hud.spia.allarme == "PULL UP"
	v["basso"] = hud.radente
	v["kmh"] = hud.kmh.valore
	v["carico"] = hud.pulsanti[&"sgancio"].visible
	return v


func _cerca(visto: Dictionary, specie: int, id: int = -1) -> Dictionary:
	var meglio: Dictionary = {}
	for s: Dictionary in visto["segni"]:
		if s["specie"] == specie and (id < 0 or s["id"] == id) and (meglio.is_empty() or s["dist"] < meglio["dist"]):
			meglio = s
	return meglio


# ---------------------------------------------------------------- la testa

func _decidi(visto: Dictionary, _delta: float) -> Vector2:
	_tasto_voluto = &""
	errore = -1.0
	distanza = -1.0
	var mira: Vector2 = visto["mira"]
	if visto["su"]:
		guida = &"tira_su"
		return Vector2(0.0, -PIENO)                       # pollice in alto = muso su
	if not mira.is_finite():
		guida = &"niente_mirino"
		return Vector2.ZERO
	# 1. il pallino dell'anticipo: è un bersaglio vero, a tiro
	var a: Dictionary = _cerca(visto, Segni.Specie.ANTICIPO)
	if not a.is_empty():
		var r: Dictionary = _cerca(visto, Segni.Specie.RIQUADRO, a["id"])
		distanza = r.get("dist", -1.0)
		guida = &"anticipo"
		segue = a["id"]
		errore = mira.distance_to(a["p"])
		if errore < 26.0 and distanza > 0.0 and distanza < 550.0:
			_tasto_voluto = &"fuoco"
		elif distanza > 700.0:
			_tasto_voluto = &"turbo"
		return _verso(a["p"] - mira)
	# 2. l'obiettivo sullo schermo (ambra), poi un riquadro qualsiasi
	for specie: int in [Segni.Specie.OBIETTIVO, Segni.Specie.RIQUADRO, Segni.Specie.LUOGO, Segni.Specie.PUNTO]:
		var o: Dictionary = _cerca(visto, specie)
		if o.is_empty():
			continue
		var r: Dictionary = _cerca(visto, Segni.Specie.RIQUADRO, o["id"])
		distanza = maxf(r.get("dist", -1.0), o["dist"])
		guida = {Segni.Specie.OBIETTIVO: &"obiettivo", Segni.Specie.RIQUADRO: &"riquadro", Segni.Specie.LUOGO: &"luogo", Segni.Specie.PUNTO: &"punto"}[specie]
		segue = o["id"]
		errore = mira.distance_to(o["p"])
		# un compagno da coprire: ci si mette accanto, non dentro
		if specie == Segni.Specie.OBIETTIVO and r.is_empty() and distanza < 350.0 and not o["nave"]:
			return _verso(o["p"] + Vector2(120.0 if o["p"].x < mira.x else -120.0, -60.0) - mira)
		if visto["carico"] and r.get("nave", false) and distanza > 0.0 and distanza < 750.0 and errore < 40.0:
			_tasto_voluto = &"sgancio"
		elif distanza > 900.0:
			_tasto_voluto = &"turbo"
		elif distanza > 0.0 and distanza < 500.0 and errore < 26.0 and not r.is_empty():
			_tasto_voluto = &"fuoco"
		return _verso(o["p"] - mira)
	# 3. una freccia al bordo: prima quella ambra
	for specie: int in [Segni.Specie.OBIETTIVO_FUORI, Segni.Specie.FRECCIA]:
		var f: Dictionary = _cerca(visto, specie)
		if f.is_empty():
			continue
		guida = &"freccia_obiettivo" if specie == Segni.Specie.OBIETTIVO_FUORI else &"freccia_nemico"
		segue = f["id"]
		var d: Vector2 = Vector2.from_angle(f["angolo"])
		d.y = clampf(d.y, -0.6, 0.0 if visto["basso"] else 0.35)  # si gira di lato: nessuno infila il muso nel mare per seguire una freccia
		if absf(d.x) < 0.35:
			d.x = 0.8 * (signf(d.x) if d.x != 0.0 else 1.0)
		return d.normalized() * PIENO
	guida = &"niente"
	segue = -1
	return Vector2.ZERO


## la leva per portare il mirino da qui a lì (il mirino va dove va il pollice): più lontano, più leva; e si smorza quando si arriva
func _verso(scarto: Vector2) -> Vector2:
	var prima: Vector2 = _errore_prima if segue == _segue_prima else scarto
	_errore_prima = scarto
	_segue_prima = segue
	var svelta: Vector2 = (scarto - prima) * 30.0
	return (scarto * 0.75 + svelta * 0.16).limit_length(PIENO)


# ---------------------------------------------------------------- le mani

func _tieni_leva(vuole: Vector2, delta: float) -> void:
	var dim: Vector2 = hud.size / hud.k
	if not _leva_giu:
		if vuole.length() < 2.0:
			return
		_centro = Vector2(hud.area.position.x + 110.0, dim.y - 110.0)
		if dim.y > dim.x:
			_centro = Vector2(hud.area.position.x + 90.0, dim.y - 200.0)
		_pollice = _centro
		_leva_giu = true
		_tocca(0, _centro, true)
	var meta: Vector2 = _centro + vuole
	_pollice = _pollice.move_toward(meta, SVELTO * delta)
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = 0
	e.position = _pixel(_pollice)
	Input.parse_input_event(e)


func _lascia_leva() -> void:
	if _leva_giu:
		_leva_giu = false
		_tocca(0, _pollice, false)


func _premi(nome: StringName) -> void:
	if nome == _tasto:
		return
	if _tasto != &"":
		_tocca(1, _tasto_punto(_tasto), false)
		_tasto = &""
		_tasto_da = _tempo
	if nome == &"" or _tempo - _tasto_da < CAMBIA_TASTO:
		return
	if nome == &"sgancio" and _tempo - _sganciato < 2.0:
		return
	if not hud.pulsanti[nome].is_visible_in_tree():
		return
	if nome == &"sgancio":
		_sganciato = _tempo
	_tasto = nome
	_tocca(1, _tasto_punto(nome), true)


func _tasto_punto(nome: StringName) -> Vector2:
	return hud.pulsanti[nome].get_global_rect().get_center() / hud.k


func _tocca(dito: int, p: Vector2, giu: bool) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = dito
	e.position = _pixel(p)
	e.pressed = giu
	Input.parse_input_event(e)


## da punti dello schermo a pixel della finestra, come arrivano dal telefono
func _pixel(p: Vector2) -> Vector2:
	return hud.get_viewport().get_final_transform() * (p * hud.k)
