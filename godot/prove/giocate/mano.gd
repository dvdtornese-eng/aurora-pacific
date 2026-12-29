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
const PAZIENZA: float = 30.0         ## s dietro a uno che non si riesce ad avvicinare; poi si torna a fare la missione
const ALLARGA: float = 9.0           ## s: passati sopra un bersaglio a terra si tira dritto, poi si torna (se no gli si gira intorno all'infinito)
const ALBERI: float = 45.0           ## m sull'altimetro: sotto, addosso a una nave si tira su
const RICHIAMA_M: float = 300.0      ## m dalla nave: più vicini di così, e sotto RICHIAMA_QUOTA, si smette di picchiare
const RICHIAMA_QUOTA: float = 150.0
const RICHIAMA: float = 32.0         ## punti di leva con cui si richiama: mezza
const PIENO: float = 64.0            ## punti di leva per il massimo (ComandiGiocatore.RAGGIO_STICK)

var hud: HudVolo
var bravura: float = 0.5             ## 0 mano incerta, 1 mano ferma
var guida: StringName = &""          ## che cosa sta seguendo adesso, per il diario
var segue: int = -1                  ## id di chi sta seguendo
var errore: float = -1.0             ## punti fra mirino e anticipo, -1 se non c'è
var distanza: float = -1.0
var posto_voluto: String = ""        ## sui grandi aerei: la scritta del posto dove stare («BOMB SIGHT», «TOP GUN»); vuoto = non lo tocca
var _posto_da: float = 0.0           ## quando ha toccato il tasto del posto l'ultima volta

var raso: float = 0.0                ## m: con le bombe che rimbalzano, la quota chiesta dal briefing («quasi sull'acqua»); 0 = vola come viene
var sorvola: float = 0.0       ## m sull'altimetro: su una nostra nave non si scende sotto (0 dove ci si deve posare)
var entro: float = INF               ## m: e non molla da più lontano di così («sgancia a quattrocento metri»)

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
var _dietro_a: int = -1              ## chi si insegue senza raggiungerlo, e da quando
var _dietro_da: float = 0.0
var _lascia_id: int = -1             ## chi si è lasciato perdere, e fino a quando
var _lascia_fino: float = 0.0
var _passato_id: int = -1            ## il bersaglio a terra sopra cui si è appena passati, e quando
var _passato_a: float = -100.0
var _errore_prima: Vector2 = Vector2.ZERO
var _segue_prima: int = -1
var _quota_prima: float = 0.0
var _quota_da: float = -1.0
var _salita: float = 0.0             ## m/s, come li legge chi guarda l'altimetro
var _vario: float = 0.0              ## m/s, di chi l'altimetro lo tiene d'occhio di continuo (volo raso)
var _altimetro: float = -1.0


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
	if _altimetro >= 0.0:
		_vario = lerpf(_vario, (visto["quota"] - _altimetro) / delta, minf(1.0, delta * 8.0))
	_altimetro = visto["quota"]
	var leva: Vector2 = _decidi(visto, delta)
	if raso > 0.0 and visto["carico"] and guida not in [&"tira_su", &"brucia", &"traguardo"]:
		leva = _raso(visto, leva)
	_tieni_leva(leva + _tremo if leva != Vector2.ZERO else leva, delta)
	# il tasto del posto si tocca e si lascia: un tocco, poi si guarda che cosa c'è scritto
	if posto_voluto != "" and _tempo - _posto_da > 1.2:
		var tasto: Control = hud.pulsanti[&"posto"]
		# al traguardo a bombe finite non c'è più niente da fare: si torna ai comandi (il tasto lì dice «GUNS»)
		var finite: bool = not hud.pulsanti[&"sgancio"].visible or hud.pulsanti[&"sgancio"].get("spento")
		var vuole: String = "GUNS" if posto_voluto == "BOMB SIGHT" and finite else posto_voluto      # finite le bombe si torna ai comandi
		if tasto.is_visible_in_tree() and tasto.get("testo") != vuole:
			_tasto_voluto = &"posto"
			if _tasto == &"posto":
				_posto_da = _tempo
				_tasto_voluto = &""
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
		elif s.specie == Segni.Specie.FRONTE:             # battaglia aperta: fra le lettere segue quella accesa, come la freccia dell'obiettivo
			if s.alfa > 0.9:
				v["segni"].append({"specie": Segni.Specie.LUOGO if s.scritta else Segni.Specie.OBIETTIVO_FUORI, "id": s.id,
					"p": s.p + Vector2(0.0, Segni.SOPRA_FRONTE), "dist": s.dist, "acceso": false, "angolo": s.angolo, "nave": false})
		elif s.alfa > 0.15:
			v["segni"].append({"specie": s.specie, "id": s.id, "p": s.p, "dist": s.dist, "acceso": s.acceso, "angolo": s.angolo, "nave": s.nave})
	v["traguardo"] = hud.pulsanti[&"posto"].visible and hud.pulsanti[&"posto"].testo == "BOMB SIGHT"
	v["su"] = hud.spia.visible and hud.spia.allarme == "PULL UP"
	v["fuoco"] = hud.spia.visible and hud.spia.allarme == "FIRE"
	v["basso"] = hud.radente
	# la mano ragiona in metri e km/h: dove il cruscotto è in nodi e piedi li riporta
	v["kmh"] = hud.kmh.valore * 3.6 / HudVolo.Strumento.NODI if hud.aperta else float(hud.kmh.valore)
	v["quota"] = hud.quota.valore / HudVolo.Strumento.PIEDI if hud.aperta else float(hud.quota.valore)
	v["carico"] = hud.pulsanti[&"sgancio"].visible
	if hud.caduta.ora != null:                            # il mirino di caduta: il cerchietto della bomba, o la linea del siluro e la porta
		var c: PackedVector2Array = hud.caduta._porta
		v["caduta"] = {"siluro": hud.caduta.ora.siluro, "buono": hud.caduta.ora.buono, "a_segno": hud.caduta.a_segno, "bordo": hud.caduta._bordo,
			"p": hud.caduta._fine if hud.caduta.ora.siluro else hud.caduta._p, "porta": (c[0] + c[1]) / 2.0 if c.size() == 2 else Vector2.INF}
	return v


func _cerca(visto: Dictionary, specie: int, id: int = -1) -> Dictionary:
	var meglio: Dictionary = {}
	for s: Dictionary in visto["segni"]:
		if id < 0 and s["id"] == _lascia_id and _tempo < _lascia_fino and specie not in [Segni.Specie.OBIETTIVO, Segni.Specie.OBIETTIVO_FUORI]:
			continue                                      # l'ha lasciato perdere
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
	if visto["fuoco"]:                                  # le frecce in giù: picchiare finché la fiamma non si spegne
		guida = &"brucia"
		return Vector2(0.0, PIENO)
	if visto["traguardo"]:                              # dal traguardo il mirino dei cannoni non c'è: si guarda dove cadrebbe la bomba
		return _al_traguardo(visto)
	if not mira.is_finite():
		guida = &"niente_mirino"
		return Vector2.ZERO
	var attacco: Vector2 = _attacca(visto, mira)
	if attacco.is_finite():
		return attacco
	# 1. il pallino dell'anticipo: è un bersaglio vero, a tiro
	var a: Dictionary = _cerca(visto, Segni.Specie.ANTICIPO)
	# con un bombardiere non si va a caccia: se il segno ambra porta altrove si va là (op2-m1, 22/12: un B-25 dietro a un caccia per sei minuti)
	var va_altrove: bool = Sessione.partita != null and Sessione.partita.giocatore.ruolo != &"caccia" \
		and not (_cerca(visto, Segni.Specie.LUOGO).is_empty() and _cerca(visto, Segni.Specie.OBIETTIVO_FUORI).is_empty())
	if not a.is_empty() and (not va_altrove or not _cerca(visto, Segni.Specie.OBIETTIVO, a["id"]).is_empty()):
		var r: Dictionary = _cerca(visto, Segni.Specie.RIQUADRO, a["id"])
		distanza = r.get("dist", -1.0)
		if a["id"] != _dietro_a or distanza < 500.0:
			_dietro_a = a["id"]
			_dietro_da = _tempo
		elif _tempo - _dietro_da > PAZIENZA:
			_lascia_id = _dietro_a
			_lascia_fino = _tempo + PAZIENZA
		guida = &"anticipo"
		segue = a["id"]
		errore = mira.distance_to(a["p"])
		if errore * _stretti() < 26.0 and distanza > 0.0 and distanza < 550.0:
			_tasto_voluto = &"fuoco"
		elif distanza > 450.0:
			_tasto_voluto = &"turbo"
		return _verso(a["p"] - mira)
	# 2. l'obiettivo sullo schermo (ambra), poi un riquadro qualsiasi
	for specie: int in [Segni.Specie.OBIETTIVO, Segni.Specie.RIQUADRO, Segni.Specie.LUOGO, Segni.Specie.PUNTO]:
		var o: Dictionary = _cerca(visto, specie)
		if o.is_empty() or (va_altrove and specie == Segni.Specie.RIQUADRO) or (specie == Segni.Specie.PUNTO and not _cerca(visto, Segni.Specie.OBIETTIVO_FUORI).is_empty()):
			continue                                      # un puntino lontano non vale una freccia ambra
		var r: Dictionary = _cerca(visto, Segni.Specie.RIQUADRO, o["id"])
		distanza = maxf(r.get("dist", -1.0), o["dist"])
		guida = {Segni.Specie.OBIETTIVO: &"obiettivo", Segni.Specie.RIQUADRO: &"riquadro", Segni.Specie.LUOGO: &"luogo", Segni.Specie.PUNTO: &"punto"}[specie]
		segue = o["id"]
		errore = mira.distance_to(o["p"])
		if distanza > 0.0 and distanza < 700.0 and (specie == Segni.Specie.LUOGO or not r.is_empty()):
			_passato_id = segue
			_passato_a = _tempo
		# un compagno da coprire: ci si mette accanto, non dentro
		if specie == Segni.Specie.OBIETTIVO and r.is_empty() and distanza < 350.0 and not o["nave"]:
			return _verso(o["p"] + Vector2(120.0 if o["p"].x < mira.x else -120.0, -60.0) - mira)
		if visto["carico"] and r.get("nave", false) and distanza > 0.0 and distanza < 750.0 and errore * _stretti() < 40.0:
			_tasto_voluto = &"sgancio"
		elif distanza > 900.0:
			_tasto_voluto = &"turbo"
		elif distanza > 0.0 and distanza < 500.0 and errore * _stretti() < 26.0 and not r.is_empty():
			_tasto_voluto = &"fuoco"
		# un puntino è la stessa nave vista senza riquadro
		var meta: Vector2 = _verso(o["p"] - mira)
		# una nostra nave si sorvola: chi ci porta un rapporto non punta il ponte fin contro l'isola (op2-s1, 29/12)
		if o["nave"] and r.is_empty() and visto["quota"] < sorvola:
			meta.y = -RICHIAMA
		return _sopra_il_mare(visto, o if specie == Segni.Specie.PUNTO else r, distanza, meta)
	# 3. una freccia al bordo: prima quella ambra
	for specie: int in [Segni.Specie.OBIETTIVO_FUORI, Segni.Specie.FRECCIA]:
		var f: Dictionary = _cerca(visto, specie)
		if f.is_empty():
			continue
		guida = &"freccia_obiettivo" if specie == Segni.Specie.OBIETTIVO_FUORI else &"freccia_nemico"
		segue = f["id"]
		if segue == _passato_id and _tempo - _passato_a < ALLARGA:
			guida = &"si_allarga"
			return Vector2.ZERO
		var d: Vector2 = Vector2.from_angle(f["angolo"])
		d.y = clampf(d.y, -0.6, 0.0 if visto["basso"] else 0.35)  # si gira di lato: nessuno infila il muso nel mare per seguire una freccia
		if absf(d.x) < 0.35:
			d.x = 0.8 * (signf(d.x) if d.x != 0.0 else 1.0)
		return d.normalized() * PIENO
	guida = &"niente"
	segue = -1
	return Vector2.ZERO


## con una bomba o un siluro appesi: si porta il segno di caduta sul bersaglio e si molla quando si accende. INF = niente da attaccare
func _attacca(visto: Dictionary, mira: Vector2) -> Vector2:
	var salita: float = (visto["quota"] - _quota_prima) / 0.5 if _quota_da >= 0.0 else 0.0
	if _tempo - _quota_da >= 0.5:
		_salita = salita
		_quota_prima = visto["quota"]
		_quota_da = _tempo
	var c: Dictionary = visto.get("caduta", {})
	if c.is_empty():
		return Vector2.INF
	var o: Dictionary = {}
	for specie: int in [Segni.Specie.OBIETTIVO, Segni.Specie.RIQUADRO]:
		var s: Dictionary = _cerca(visto, specie)
		if o.is_empty() and not s.is_empty() and (specie == Segni.Specie.OBIETTIVO or s["nave"]):
			o = s
	if o.is_empty() and not c["porta"].is_finite():
		return Vector2.INF
	segue = o.get("id", -1)
	distanza = o.get("dist", -1.0)
	guida = &"mirino_siluro" if c["siluro"] else &"mirino_bombe"
	if c["a_segno"]:
		_tasto_voluto = &"sgancio"
	if c["siluro"]:
		# bassi sull'acqua, e la linea dentro la porta
		var vuole: float = clampf((45.0 - visto["quota"]) * 0.25, -28.0, 12.0)
		var x: float = c["porta"].x - c["p"].x if c["porta"].is_finite() else o["p"].x - mira.x
		# smorzato e misurato in gradi come gli altri mirini: se no in piedi e su tablet la mano insegue la porta dondolando, e sgancia storto
		return Vector2(_verso(Vector2(x, 0.0)).x, clampf((_salita - vuole) * 3.0, -40.0, 40.0))
	var r: Dictionary = _cerca(visto, Segni.Specie.RIQUADRO, segue)      # c'è solo sui nemici: una nostra portaerei non è un bersaglio
	if not r.is_empty() and distanza > 0.0 and distanza < 700.0:      # passati sopra si tira dritto e si torna, come senza bombe
		_passato_id = segue
		_passato_a = _tempo
	if c["bordo"] or distanza > 2500.0:
		return _sopra_il_mare(visto, r, distanza, _verso(o["p"] - mira))
	return _sopra_il_mare(visto, r, distanza, _verso(o["p"] - c["p"]))


## addosso a una nave nemica si richiama in tempo e non si passa fra gli alberi: chi guarda l'altimetro non la punta fin dentro il mare
func _sopra_il_mare(visto: Dictionary, riquadro: Dictionary, lontano: float, leva: Vector2) -> Vector2:
	if riquadro.get("nave", false) and (visto["quota"] < ALBERI or (lontano < RICHIAMA_M and visto["quota"] < RICHIAMA_QUOTA)):
		leva.y = -RICHIAMA
	return leva


## con la bomba che rimbalza: la quota la tiene il pollice guardando l'altimetro (sopra la nave, gli alberi), il mirino sposta solo di lato
func _raso(visto: Dictionary, leva: Vector2) -> Vector2:
	var sotto: bool = distanza > 0.0 and distanza < 260.0
	var vuole: float = clampf(((raso + 35.0 if sotto else raso) - visto["quota"]) * 0.5, -12.0, 12.0)
	if _tasto_voluto == &"sgancio" and distanza > entro:
		_tasto_voluto = &""
	return Vector2(leva.x, clampf((_vario - vuole) * 2.0, -30.0, 30.0))


## al traguardo il pollice sinistro sposta solo la rotta (l'aereo lo porta il copilota) e il destro molla quando il segno si accende
func _al_traguardo(visto: Dictionary) -> Vector2:
	var c: Dictionary = visto.get("caduta", {})
	var o: Dictionary = {}
	for specie: int in [Segni.Specie.OBIETTIVO, Segni.Specie.RIQUADRO, Segni.Specie.LUOGO, Segni.Specie.OBIETTIVO_FUORI]:
		o = _cerca(visto, specie)
		if not o.is_empty():
			break
	guida = &"traguardo"
	segue = o.get("id", -1)
	distanza = o.get("dist", -1.0)
	if not c.is_empty() and c["a_segno"] and _tempo - _sganciato > 0.5:      # un tocco via l'altro, finché il segno è acceso
		_tasto_voluto = &"sgancio"
	if o.is_empty():
		return Vector2.ZERO
	var scarto: float = 0.0
	if o["specie"] == Segni.Specie.OBIETTIVO_FUORI:
		scarto = signf(cos(o["angolo"])) * 200.0
	else:
		var p: Vector2 = c["porta"] if not c.is_empty() and c["siluro"] and c["porta"].is_finite() else o["p"]
		scarto = p.x - (c["p"].x if not c.is_empty() else hud.size.x / hud.k / 2.0)
	return Vector2(_verso(Vector2(scarto, 0.0)).x, 0.0)


## la leva per portare il mirino da qui a lì (il mirino va dove va il pollice): più lontano, più leva; e si smorza quando si arriva
func _verso(scarto: Vector2) -> Vector2:
	var prima: Vector2 = _errore_prima if segue == _segue_prima else scarto
	_errore_prima = scarto
	_segue_prima = segue
	var svelta: Vector2 = (scarto - prima) * 30.0
	# la visuale è alta sempre gli stessi gradi: su un tablet, o col telefono in verticale, lo stesso angolo è il doppio dei punti o più. Chi
	# gioca lo sa e muove il pollice uguale; senza questo la mano finta ondeggia e la partita sembra più difficile di quella vera
	var schermo: float = minf(1.0, 390.0 / (hud.size.y / hud.k))
	return ((scarto * 0.75 + svelta * 0.16) * schermo * _stretti()).limit_length(PIENO)


## quanti punti «di quando il campo era di 60 gradi» vale un punto di adesso: col grandangolo lo stesso angolo occupa meno schermo, e chi
## gioca il pollice lo muove secondo l'angolo, non secondo i punti (24/12: a 76 gradi la mano finta virava un quarto di meno)
func _stretti() -> float:
	var camera: Camera3D = hud.get_viewport().get_camera_3d()
	return 1.0 if camera == null else tan(deg_to_rad(camera.fov) * 0.5) / tan(deg_to_rad(60.0) * 0.5)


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
	if nome == &"sgancio" and _tempo - _sganciato < (0.5 if guida == &"traguardo" else 2.0):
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
