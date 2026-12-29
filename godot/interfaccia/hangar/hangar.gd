class_name HangarScena
extends Node3D
## L'hangar: la sola scena 3D viva del menu. Due inquadrature dello stesso posto: «larga» (la prima schermata) e «vicina»
## (cambio aereo, vernice, giro libero). La camera tiene l'aereo dentro il riquadro che l'interfaccia lascia libero e non
## esce mai dalla sala. Cambiando aereo, quello di prima esce di lato e il nuovo entra.
## La «larga» ha una ripresa per ogni posto del menu (PRESE): passando da uno all'altro la camera ci va, non salta.

signal aereo_montato(id: StringName)
## l'aereo cambiato è entrato al suo posto
signal arrivato
## nel browser: l'aereo scelto si sta scaricando (parte da 0 a 1), o non è arrivato (-1)
signal in_arrivo(id: StringName, parte: float)

const GIRO_EROE: float = PI - 0.44    ## da dove guarda la camera: dal fondo verso il portone e l'alba
const MUSO: float = 0.30               ## imbardata dell'aereo: muso verso la camera, di tre quarti
const ESCE: float = 0.34
const ENTRA: float = 0.6
const PASSAGGIO: float = 0.9          ## secondi da un'inquadratura all'altra
const PAUSA: float = 4.0              ## dopo un tocco la camera resta ferma
const CALMA: float = 5.0              ## sui telefoni, dopo tanti secondi senza tocchi la scena rallenta a 30 immagini al secondo
const RIPOSO: float = 45.0            ## e dopo tanti si ferma del tutto, per non consumare la batteria
const CARRELLATA: float = 1.05        ## secondi da una ripresa all'altra
## Le riprese della vista larga: giro e altezza della camera (radianti, in più rispetto a GIRO_EROE e a zero), quanto stringe
## (1 = l'aereo intero, 0.4 = un particolare) e su che cosa. L'aereo sta sempre nel posto che l'interfaccia gli lascia
const PRESE: Dictionary[StringName, Dictionary] = {
	&"casa": {"giro": 0.0, "alto": 0.028, "stringe": 1.0, "su": &"tutto"},
	&"apertura": {"giro": -0.62, "alto": -0.03, "stringe": 0.26, "su": &"elica"},
	&"volo": {"giro": 0.30, "alto": 0.05, "stringe": 1.22, "su": &"tutto"},
	&"campagna": {"giro": 0.46, "alto": 0.02, "stringe": 0.55, "su": &"portone"},
	&"pilota": {"giro": -0.55, "alto": 0.17, "stringe": 0.46, "su": &"occhi"},
	&"impostazioni": {"giro": -0.30, "alto": 0.0, "stringe": 0.44, "su": &"elica"},
	&"via": {"giro": -0.42, "alto": -0.02, "stringe": 0.40, "su": &"elica"},
	# le riprese di regia (VitaHangar.REGIA): a coppie, la camera scivola dall'una all'altra
	&"regia1": {"giro": -0.78, "alto": -0.015, "stringe": 0.48, "su": &"elica"},
	&"regia2": {"giro": -0.40, "alto": 0.02, "stringe": 0.60, "su": &"elica"},
	&"regia3": {"giro": 1.00, "alto": 0.05, "stringe": 0.70, "su": &"tutto"},
	&"regia4": {"giro": 0.52, "alto": 0.015, "stringe": 0.84, "su": &"tutto"},
	&"regia5": {"giro": -1.15, "alto": 0.22, "stringe": 0.55, "su": &"occhi"},
	&"regia6": {"giro": -0.80, "alto": 0.13, "stringe": 0.48, "su": &"occhi"},
}
const FRENATA: float = 1.6             ## secondi perché l'elica accesa col tocco si fermi
const DI_FIANCO: float = -0.30        ## in piedi la prima schermata guarda l'aereo più di fianco (radianti)
const BECCHEGGIO_MIN: float = 0.02
const BECCHEGGIO_MAX: float = 0.52
const FINTO: Vector3 = Vector3(12.5, 3.6, 10.0)   ## l'ingombro che si inquadra a sala vuota
const ARIA_ELICA: float = 0.012       ## frazione dello schermo fra la punta di una pala e il bordo, quando l'aereo si guarda intero

## quello che l'attesa ha già costruito per il menu, aereo compreso; chi lo prende lo toglie da qui
static var pronto: HangarScena = null

var sala: SalaHangar
var camera: Camera3D
var aereo: AereoHangar = null
var elenco: Array[StringName] = []
var indice: int = -1
var voluto: int = -1
var _chiesti: Dictionary[StringName, bool] = {}   ## in arrivo
var fase: int = 0                      ## 0 fermo, 1 esce, 2 entra
var giro: float = 0.0                  ## spostamento scelto dal giocatore rispetto all'inquadratura di partenza
var beccheggio: float = 0.13
var vicino: bool = false
var vicinanza: float = 0.0             ## 0 = larga, 1 = vicina
var riquadro_largo: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)    ## frazioni dello schermo lasciate all'aereo
var riquadro_vicino: Rect2 = Rect2(0.0, 0.0, 1.0, 1.0)
var leggera: bool = false
var comandi_attivi: bool = true        ## falso quando sopra c'è un pannello
var livree: Dictionary[StringName, StringName] = {}   ## la scelta di ogni aereo
var ripresa: StringName = &"casa"      ## quella in corso o verso cui si va
var avviamento: float = -1.0           ## secondi da quando il motore è partito; negativo = spento
var motore_fino: float = -1.0          ## acceso col tocco: dopo quanti secondi si spegne; negativo = resta acceso
var vita: VitaHangar                   ## riprese di regia e aerei che passano

var _t: float = 0.0
var _verso: int = 1
var _scarto: float = 0.0
var _fuori: float = 40.0
var _pausa: float = 1.5
var _fermo: float = 0.0               # secondi senza tocchi
var _tempo: float = 0.0
var _riq_largo: Rect2
var _riq_vicino: Rect2
var _richiesti: Dictionary[String, bool] = {}
var _da: Vector3 = Vector3(0.0, 0.028, 1.0)   # giro, altezza, quanto stringe: da dove parte la carrellata
var _ora: Vector3 = Vector3(0.0, 0.028, 1.0)  # dov'è adesso
var _mira_da: Vector3 = Vector3.ZERO          # il punto guardato, rispetto al centro dell'aereo
var _mira: Vector3 = Vector3.ZERO
var _carrello: float = 1.0                    # 0..1 lungo la carrellata
var _carrello_in: float = CARRELLATA
var _dito: float = 0.0                        # la prima schermata girata col dito: poi torna al suo posto
var _sguardo: Vector2 = Vector2.ZERO          # dove sta il puntatore, da -1 a 1: la camera lo segue appena
var _sguardo_voluto: Vector2 = Vector2.ZERO
var _ritmo_di_prima: int = 0


## l'hangar già pronto se c'è, altrimenti uno nuovo
static func prendi() -> HangarScena:
	var h: HangarScena = pronto if is_instance_valid(pronto) else null
	pronto = null
	return h if h != null else (load(MenuPrincipale.SCENA_HANGAR) as PackedScene).instantiate() as HangarScena


func _enter_tree() -> void:
	_ritmo_di_prima = Engine.max_fps
	get_viewport().size_changed.connect(_sveglia)


func _ready() -> void:
	sala = SalaHangar.new()
	sala.name = "Sala"
	add_child(sala)
	camera = Camera3D.new()
	camera.name = "Camera"
	camera.near = 0.4
	camera.far = 1500.0
	add_child(camera)
	camera.current = true
	elenco = CatalogoHangar.tutti()
	_riq_largo = riquadro_largo
	_riq_vicino = riquadro_vicino
	sala.posa_aereo(null)
	_scegli_scala()
	vita = VitaHangar.new(self)
	add_child(vita)


func imposta_profilo(p: ProfiloGrafico) -> void:
	sala.imposta_profilo(p)
	leggera = sala.leggera
	sala.posa_aereo(aereo)
	_sveglia()


## la camera va alla ripresa di un posto del menu (PRESE); `secondi` = 0 ci salta
func riprendi(quale: StringName, secondi: float = CARRELLATA) -> void:
	carrella(quale, secondi)
	_sveglia()
	inquadra()


## come `riprendi`, ma senza contare come un tocco (la regia si muove proprio perché nessuno tocca)
func carrella(quale: StringName, secondi: float) -> void:
	ripresa = quale
	_da = _ora
	_mira_da = _mira
	_carrello = 0.0 if secondi > 0.0 and MosseUI.vive() else 1.0
	_carrello_in = maxf(secondi, 0.01)
	_lungo_la_carrellata()


## l'apertura: dal particolare dell'elica fino all'aereo intero, mentre la sala si accende
func apertura() -> void:
	if not MosseUI.vive():
		return
	riprendi(&"apertura", 0.0)
	riprendi(&"casa", 2.6)
	sala.accendi(0.0)


## il motore parte: l'elica prende giri e la camera le va incontro
func metti_in_moto() -> void:
	motore_fino = -1.0
	if avviamento < 0.0:
		avviamento = 0.0
		if aereo != null:
			aereo.prepara_elica()
	riprendi(&"via", 1.0)


func spegni_motore() -> void:
	avviamento = -1.0
	motore_fino = -1.0
	if aereo != null:
		aereo.ferma_elica()


## toccando l'aereo (e all'apertura): il motore parte, tiene `secondi` e si spegne da solo. Falso se non si può adesso
func prova_motore(secondi: float = 3.4) -> bool:
	if aereo == null or avviamento >= 0.0 or fase != 0 or not MosseUI.vive():
		return false
	aereo.prepara_elica()
	avviamento = 0.0
	motore_fino = secondi
	_sveglia()
	return true


## si ferma subito (la copre un'altra schermata): il primo tocco la risveglia
func dormi() -> void:
	avanza(0.0)
	set_process(false)


## la prima schermata girata col dito
func trascina(d_giro: float) -> void:
	_dito = clampf(_dito + d_giro, -0.75, 0.75)
	_pausa = 0.8
	_sveglia()


## il puntatore sulla scena, da -1 a 1 per lato
func guarda_verso(dove: Vector2) -> void:
	_sguardo_voluto = dove.clampf(-1.0, 1.0)
	_sveglia()


## un tocco qualunque: la scena torna a muoversi a pieno ritmo
func sveglia() -> void:
	_sveglia()


func _punto_guardato(quale: StringName) -> Vector3:
	if aereo == null or quale == &"tutto":
		return Vector3.ZERO
	if quale == &"portone":
		return Vector3(_centro().x * -0.5, 1.0, minf(sala.porta_z() * 0.45, 12.0))
	return aereo.posto(quale) - _centro()


## Giro, altezza e quanto stringe di una ripresa. Col telefono in piedi la prima schermata guarda più di fianco: di tre quarti
## comanderebbe l'apertura alare, e l'aereo resterebbe piccolo in mezzo a tanto pavimento
func _presa(quale: StringName) -> Vector3:
	var q: Dictionary = PRESE[quale]
	var di_fianco: float = DI_FIANCO if quale == &"casa" and _aspetto() < 0.7 else 0.0
	return Vector3(q["giro"] + di_fianco, q["alto"], q["stringe"])


func _lungo_la_carrellata() -> void:
	var q: Dictionary = PRESE[ripresa]
	var k: float = _carrello
	k = k * k * k * (k * (k * 6.0 - 15.0) + 10.0)
	_ora = _da.lerp(_presa(ripresa), k)
	_mira = _mira_da.lerp(_punto_guardato(q["su"]), k)


## mostra l'aereo chiesto (o il primo dell'elenco) senza animazione
func mostra(id: StringName) -> void:
	if elenco.is_empty():
		inquadra()
		return
	var i: int = maxi(0, elenco.find(id))
	if not _pronto(i):                       # il primo si mostra subito: gli altri arrivano quando li si sceglie
		i = range(elenco.size()).find_custom(_pronto)
		if i < 0:
			inquadra()
			return
	voluto = i
	fase = 0
	_scarto = 0.0
	_monta(i)
	inquadra()
	_sveglia()


func vuoto() -> bool:
	return elenco.is_empty()


func id_aereo() -> StringName:
	return aereo.id if aereo != null else &""


## chiede l'aereo accanto. Vince sempre l'ultima richiesta: il modello si monta quando quello di prima è uscito
func cambia(dove: int) -> void:
	if elenco.size() < 2:
		return
	_verso = 1 if dove > 0 else -1
	voluto = posmod(voluto + dove, elenco.size())
	if fase != 1:
		fase = 1
		_t = 0.0
	_pausa = PAUSA
	_sveglia()


func vai_vicino(si: bool, subito: bool = false) -> void:
	vicino = si
	if si:
		giro = 0.0
		beccheggio = 0.13
	_pausa = PAUSA
	if subito:
		vicinanza = 1.0 if si else 0.0
		_riq_largo = riquadro_largo
		_riq_vicino = riquadro_vicino
	_sveglia()
	inquadra()


func imposta_riquadri(largo: Rect2, stretto: Rect2, subito: bool = false) -> void:
	riquadro_largo = largo
	riquadro_vicino = stretto
	if subito:
		_riq_largo = largo
		_riq_vicino = stretto
	if _carrello >= 1.0:       # lo schermo può essersi girato: la ripresa si ricalcola
		_lungo_la_carrellata()
	_scegli_scala()
	_sveglia()
	inquadra()


func orbita(d_giro: float, d_beccheggio: float) -> void:
	giro = wrapf(giro + d_giro, -PI, PI)
	beccheggio = clampf(beccheggio + d_beccheggio, BECCHEGGIO_MIN, BECCHEGGIO_MAX)
	_pausa = PAUSA
	_sveglia()


func vesti(id_livrea: StringName) -> void:
	if aereo == null:
		return
	livree[aereo.id] = id_livrea
	_pausa = PAUSA
	_indossa()


## la livrea scelta per l'aereo che c'è. Nel browser i suoi colori possono dover arrivare: intanto restano quelli di prima
func _indossa() -> void:
	var chi: AereoHangar = aereo
	var quale: StringName = livree[chi.id]
	var suoi: Array[StringName] = Taglio.con_immagini(Taglio.livrea(chi.id, quale))
	if not Pacchetti.mancano(suoi).is_empty() and (not await Pacchetti.prendi(suoi) or not is_instance_valid(chi) or chi != aereo or livree[chi.id] != quale):
		return
	aereo.vesti(quale)
	_sveglia()


## falso quando non si muove più niente (e il nodo smette di lavorare)
func in_moto() -> bool:
	return is_processing()


func _sveglia() -> void:
	_fermo = 0.0
	set_process(true)


func _pronto(i: int) -> bool:
	return Pacchetti.mancano(CatalogoHangar.pacchetto(CatalogoHangar.scheda(elenco[i]))).is_empty()


## fa arrivare l'aereo scelto. Intanto la sala resta vuota; se la linea cade rientra quello di prima
func _fai_arrivare(i: int) -> void:
	var id: StringName = elenco[i]
	if _chiesti.has(id):
		return
	_chiesti[id] = true
	in_arrivo.emit(id, 0.0)
	var bene: bool = await Pacchetti.prendi(CatalogoHangar.pacchetto(CatalogoHangar.scheda(id)), func(x: float) -> void:
		if is_inside_tree() and elenco[voluto] == id:
			in_arrivo.emit(id, x))
	_chiesti.erase(id)
	if not is_inside_tree() or bene or elenco[voluto] != id:
		return
	voluto = indice
	in_arrivo.emit(id, -1.0)
	_sveglia()


func _scena_di(s: SchedaMezzo) -> PackedScene:
	if _richiesti.erase(s.scena):
		return ResourceLoader.load_threaded_get(s.scena) as PackedScene
	return load(s.scena) as PackedScene


func _monta(i: int) -> void:
	if aereo != null and aereo.id == elenco[i]:
		indice = i
		return
	if aereo != null:
		aereo.visible = false
		remove_child(aereo)
		aereo.queue_free()
		aereo = null
		avviamento = -1.0
		motore_fino = -1.0
	indice = i
	var s: SchedaMezzo = CatalogoHangar.scheda(elenco[i])
	aereo = AereoHangar.new()
	add_child(aereo)
	aereo.prepara(s, _scena_di(s), MUSO)
	SpecchioHangar.segna(aereo)
	if livree.has(aereo.id):
		_indossa()
	sala.posa_aereo(aereo)
	_scegli_scala()
	# i vicini si caricano dietro le quinte, così il cambio non si ferma
	for d: int in [-1, 1]:
		var j: int = posmod(i + d, elenco.size())
		var v: SchedaMezzo = CatalogoHangar.scheda(elenco[j])
		if v != null and _pronto(j) and ResourceLoader.exists(v.scena) and not _richiesti.has(v.scena) and not ResourceLoader.has_cached(v.scena):
			if ResourceLoader.load_threaded_request(v.scena) == OK:
				_richiesti[v.scena] = true
	aereo_montato.emit(aereo.id)


func _exit_tree() -> void:
	Engine.max_fps = _ritmo_di_prima
	get_viewport().size_changed.disconnect(_sveglia)
	for via: String in _richiesti:   # ciò che è stato chiesto va ritirato, altrimenti resta in memoria
		ResourceLoader.load_threaded_get(via)
	_richiesti.clear()


# ---------------------------------------------------------------- camera

func _centro() -> Vector3:
	return aereo.ingombro.get_center() if aereo != null else Vector3(0.0, FINTO.y * 0.5, 0.0)


func _ingombro() -> AABB:
	return aereo.ingombro if aereo != null else AABB(-Vector3(FINTO.x * 0.5, 0.0, FINTO.z * 0.5), FINTO)


func _punti_larghi() -> PackedVector3Array:
	if aereo != null:
		return aereo.punti
	var b: AABB = _ingombro()
	var p: PackedVector3Array = PackedVector3Array()
	for i: int in 8:
		p.append(b.get_endpoint(i))
	return p


## per il giro libero la distanza non deve cambiare girando: si inquadra il cilindro che contiene l'aereo
func _punti_tondi() -> PackedVector3Array:
	var c: Vector3 = _centro()
	var r: float = 1.0
	for q: Vector3 in _punti_larghi():
		r = maxf(r, Vector2(q.x - c.x, q.z - c.z).length())
	r *= 0.84 if _aspetto() < 1.0 else 0.74   # l'aereo resta grande: girandolo, le punte delle ali possono uscire un filo
	var b: AABB = _ingombro()
	var p: PackedVector3Array = PackedVector3Array()
	for i: int in 24:
		var a: float = TAU * i / 24.0
		p.append(Vector3(c.x + cos(a) * r, b.position.y, c.z + sin(a) * r))
		p.append(Vector3(c.x + cos(a) * r * 0.82, b.end.y, c.z + sin(a) * r * 0.82))
	return p


static func assi(a: float, p: float) -> Basis:
	var indietro: Vector3 = Vector3(sin(a) * cos(p), sin(p), cos(a) * cos(p))
	var destra: Vector3 = Vector3.UP.cross(indietro).normalized()
	return Basis(destra, indietro.cross(destra), indietro)


## Distanza e spostamento per cui tutti i punti stanno nel riquadro (frazioni dello schermo). Torna (x, y, distanza).
## `altri` sono punti con un riquadro loro (le punte delle eliche, che possono uscire dal riquadro ma non dallo schermo).
static func adatta(punti: PackedVector3Array, centro: Vector3, b: Basis, r: Rect2, tv: float, aspetto: float, fissa: float = 0.0, almeno: float = 0.0,
		altri: PackedVector3Array = PackedVector3Array(), r_altri: Rect2 = Rect2()) -> Vector3:
	var th: float = tv * aspetto
	var gruppi: Array = _gruppi(punti, r, altri, r_altri)
	var minima: float = 1.0
	for g: Array in gruppi:
		for p: Vector3 in g[0]:
			minima = maxf(minima, (p - centro).dot(b.z) + 1.0)
	var da: float = minima
	var a: float = minima + 300.0
	var esito: Vector3 = Vector3.ZERO
	for giro_n: int in 22:
		var d: float = fissa if fissa > 0.0 else (da + a) * 0.5
		var x0: float = -INF
		var x1: float = INF
		var y0: float = -INF
		var y1: float = INF
		var suo: Vector2 = Vector2.ZERO    # dove starebbe la camera coi soli `punti`
		for i: int in gruppi.size():
			var bordi: Vector4 = gruppi[i][1]
			for p: Vector3 in gruppi[i][0]:
				var q: Vector3 = p - centro
				var w: float = maxf(0.5, d - q.dot(b.z))
				var qx: float = q.dot(b.x)
				var qy: float = q.dot(b.y)
				x0 = maxf(x0, qx - bordi.y * th * w)
				x1 = minf(x1, qx - bordi.x * th * w)
				y0 = maxf(y0, qy - bordi.z * tv * w)
				y1 = minf(y1, qy - bordi.w * tv * w)
			if i == 0:
				suo = Vector2((x0 + x1) * 0.5, (y0 + y1) * 0.5)
		# gli altri la spostano solo di quanto serve
		esito = Vector3(clampf(suo.x, x0, x1) if x0 <= x1 else (x0 + x1) * 0.5, clampf(suo.y, y0, y1) if y0 <= y1 else (y0 + y1) * 0.5, d)
		if fissa > 0.0:
			break
		if x0 <= x1 and y0 <= y1:
			a = d
		else:
			da = d
	if fissa <= 0.0:
		esito = adatta(punti, centro, b, r, tv, aspetto, maxf(a, almeno), 0.0, altri, r_altri)
	return esito


## ogni insieme di punti col suo riquadro, già in coordinate di schermo da -1 a 1: (sinistra, destra, alto, basso)
static func _gruppi(punti: PackedVector3Array, r: Rect2, altri: PackedVector3Array, r_altri: Rect2) -> Array:
	var esito: Array = [[punti, _bordi(r)]]
	if not altri.is_empty():
		esito.append([altri, _bordi(r_altri)])
	return esito


static func _bordi(r: Rect2) -> Vector4:
	return Vector4(r.position.x * 2.0 - 1.0, r.end.x * 2.0 - 1.0, 1.0 - r.position.y * 2.0, 1.0 - r.end.y * 2.0)


## il campo visivo verticale (in gradi) con cui, a distanza fissa, i punti stanno nel riquadro
static func _campo_per(punti: PackedVector3Array, centro: Vector3, b: Basis, r: Rect2, aspetto: float, d: float,
		altri: PackedVector3Array = PackedVector3Array(), r_altri: Rect2 = Rect2()) -> float:
	var gruppi: Array = _gruppi(punti, r, altri, r_altri)
	var da: float = 0.05
	var a: float = 1.6
	for i: int in 16:
		var tv: float = (da + a) * 0.5
		var th: float = tv * aspetto
		var x0: float = -INF
		var x1: float = INF
		var y0: float = -INF
		var y1: float = INF
		for g: Array in gruppi:
			var bordi: Vector4 = g[1]
			for p: Vector3 in g[0]:
				var q: Vector3 = p - centro
				var w: float = maxf(0.5, d - q.dot(b.z))
				x0 = maxf(x0, q.dot(b.x) - bordi.y * th * w)
				x1 = minf(x1, q.dot(b.x) - bordi.x * th * w)
				y0 = maxf(y0, q.dot(b.y) - bordi.z * tv * w)
				y1 = minf(y1, q.dot(b.y) - bordi.w * tv * w)
		if x0 <= x1 and y0 <= y1:
			a = tv
		else:
			da = tv
	return rad_to_deg(atan(a)) * 2.0


func _aspetto() -> float:
	var d: Vector2 = get_viewport().get_visible_rect().size
	return d.x / maxf(1.0, d.y)


func _campo(largo: bool) -> float:
	if _aspetto() >= 1.0:
		return 44.0 if largo else 40.0
	return 58.0 if largo else 54.0


func _dentro(p: Vector3) -> bool:
	var l: Vector4 = sala.limiti()
	return absf(p.x) <= l.x and absf(p.z - l.z) <= l.y and p.y >= 0.6 and p.y <= l.w


## l'aereo intero, o la parte su cui stringe la ripresa: gli stessi punti, avvicinati a quello che si guarda
func _punti_ripresi() -> PackedVector3Array:
	return _avvicinati(_punti_larghi())


func _avvicinati(punti: PackedVector3Array) -> PackedVector3Array:
	if punti.is_empty() or (is_equal_approx(_ora.z, 1.0) and _mira.is_zero_approx()):
		return punti
	var c: Vector3 = _centro()
	return Transform3D(Basis.from_scale(Vector3.ONE * _ora.z), c + _mira - c * _ora.z) * punti


## le punte delle eliche, riprese come l'aereo
func _pale_riprese() -> PackedVector3Array:
	return _avvicinati(aereo.pale) if aereo != null else PackedVector3Array()


## dove devono stare le pale: tutto lo schermo, meno un filo. Stringendo su un particolare il limite si allontana e non conta più
func _riquadro_pale() -> Rect2:
	var intero: float = smoothstep(0.7, 1.0, _ora.z)
	return Rect2(Vector2.ZERO, Vector2.ONE).grow(-ARIA_ELICA).grow((1.0 - intero) * 4.0)


func _larga(c: Vector3, b: Basis, r: Rect2) -> Vector3:
	var lungo: float = maxf(_ingombro().size.x, _ingombro().size.z)
	return adatta(_punti_ripresi(), c, b, r, tan(deg_to_rad(_campo(true)) * 0.5), _aspetto(), 0.0, lungo * 0.9 * _ora.z, _pale_riprese(), _riquadro_pale())


func _stretta(c: Vector3, b: Basis, r: Rect2) -> Vector3:
	var lungo: float = maxf(_ingombro().size.x, _ingombro().size.z)
	return adatta(_punti_stretti(c, b), c, b, r, tan(deg_to_rad(_campo(false)) * 0.5), _aspetto(), 0.0, lungo * 1.05)


## ciò che nella vista vicina deve stare nel riquadro. Il cilindro è un po' più stretto dell'aereo, perché resti
## grande: in più ci sono i suoi punti come si vedono dall'angolo di partenza, da lì sta tutto intero
func _punti_stretti(c: Vector3, b: Basis) -> PackedVector3Array:
	var punti: PackedVector3Array = _punti_tondi()
	# girati quanto la camera: così la distanza non cambia mentre si gira
	var insieme: Basis = Basis(Vector3.UP, atan2(b.z.x, b.z.z) - GIRO_EROE)
	for q: Vector3 in _punti_larghi():
		punti.append(c + insieme * (q - c))
	return punti


## la sala si sceglie sull'aereo: un po' più grande se lo schermo chiede distanza, mai oltre 1,6 volte
func _scegli_scala() -> void:
	var b: AABB = _ingombro()
	var base: float = maxf(SalaHangar.SCALA_MIN, maxf(b.size.x, b.size.z) * 0.085)
	sala.imposta_scala(base)
	var c: Vector3 = _centro()
	var larga: Basis = assi(GIRO_EROE, PRESE[&"casa"]["alto"])
	var v: Vector3 = _larga(c, larga, riquadro_largo)
	var u: Vector3 = _stretta(c, assi(GIRO_EROE, 0.13), riquadro_vicino)
	var k: float = base
	while k < base * 1.6:
		sala.imposta_scala(k)
		var l: Vector4 = sala.limiti()
		if _dentro(c + larga * v) and u.z < minf(l.x, l.y - absf(l.z)) * 1.08:
			break
		k += base * 0.06
	sala.imposta_scala(minf(k, base * 1.6))


func inquadra() -> void:
	if sala == null:
		return
	var c: Vector3 = _centro()
	var asp: float = _aspetto()
	var s: float = smoothstep(0.0, 1.0, vicinanza)
	var dondola: float = 0.0
	var respira: float = 0.0
	if not is_zero_approx(Impostazioni.leggi("accesso/scossa_camera")):
		var quanto: float = clampf((RIPOSO - _fermo) / 3.0, 0.0, 1.0) if leggera else 1.0
		dondola = sin(_tempo * 0.21) * 0.055 * quanto - _sguardo.x * 0.05
		respira = sin(_tempo * 0.13 + 1.0) * 0.010 * quanto + _sguardo.y * 0.02
	var a_larga: float = GIRO_EROE + _ora.x + _dito + dondola * (1.0 - s)
	var alta: float = _ora.y + respira * (1.0 - s)
	var a_vicina: float = GIRO_EROE + giro
	var a: float = lerp_angle(a_larga, a_vicina, s)
	var p: float = lerpf(alta, beccheggio, s)
	var campo: float = lerpf(_campo(true), _campo(false), s)
	var v: Vector3 = Vector3.ZERO
	if s < 1.0:
		v = _larga(c, assi(a_larga, alta), _riq_largo)
	if s > 0.0:
		var u: Vector3 = _stretta(c, assi(a_vicina, beccheggio), _riq_vicino)
		v = v.lerp(u, s) if s < 1.0 else u
	var b: Basis = assi(a, p)
	var dove: Vector3 = c + b * v
	var scossa: Vector3 = _scossa(b)
	if not _dentro(dove):
		# la parete (o il pavimento) è più vicina: ci si ferma lì e si allarga il campo
		var d: float = v.z
		var sposta: Vector2 = Vector2(v.x, v.y)
		while not _dentro(dove) and d > 6.0:
			d *= 0.95
			sposta *= 0.97
			dove = c + b * Vector3(sposta.x, sposta.y, d)
			var l: Vector4 = sala.limiti()
			dove.y = clampf(dove.y, 0.6, l.w)
		var punti: PackedVector3Array = _punti_stretti(c, b) if s > 0.5 else _punti_ripresi()
		var r: Rect2 = _riq_vicino if s > 0.5 else _riq_largo
		var pale: PackedVector3Array = PackedVector3Array() if s > 0.5 else _pale_riprese()
		campo = clampf(_campo_per(punti, c, b, r, asp, d, pale, _riquadro_pale()), campo, 100.0)
		# con il campo nuovo lo spostamento che centra l'aereo nel riquadro cambia
		var centrato: Vector3 = adatta(punti, c, b, r, tan(deg_to_rad(campo) * 0.5), asp, d, 0.0, pale, _riquadro_pale())
		var prova: Vector3 = c + b * centrato
		if _dentro(prova):
			dove = prova
	camera.transform = Transform3D(b, dove + scossa)
	camera.fov = campo
	sala.rifletti(camera)
	_fuori = 1.25 * (v.z * tan(deg_to_rad(campo) * 0.5) * asp + maxf(_ingombro().size.x, _ingombro().size.z) * 0.5)


## il motore che parte fa tremare appena la camera: più forte nello strappo dell'avvio
func _scossa(b: Basis) -> Vector3:
	if avviamento < 0.0 or not MosseUI.vive():
		return Vector3.ZERO
	var forza: float = 0.05 * smoothstep(0.1, 0.5, avviamento) * (1.0 - 0.75 * smoothstep(0.9, 1.8, avviamento))
	if motore_fino > 0.0:
		forza *= 1.0 - smoothstep(motore_fino, motore_fino + FRENATA, avviamento)
	return (b.x * sin(avviamento * 53.0) + b.y * sin(avviamento * 67.0) * 0.7) * forza


# ---------------------------------------------------------------- tempo

func _process(dt: float) -> void:
	var levetta: Vector2 = Vector2.ZERO
	if vicino and comandi_attivi:
		for pad: int in Input.get_connected_joypads():
			levetta += Vector2(Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X), Input.get_joy_axis(pad, JOY_AXIS_RIGHT_Y))
	if levetta.length() > 0.22:
		orbita(-levetta.x * 1.9 * dt, levetta.y * 0.9 * dt)
	avanza(dt)


## un passo di animazione (le prove lo chiamano con il dt che vogliono)
func avanza(dt: float) -> void:
	_tempo += dt
	_fermo += dt
	var meta: float = 1.0 if vicino else 0.0
	vicinanza = move_toward(vicinanza, meta, dt / PASSAGGIO)
	if _carrello < 1.0:
		_carrello = minf(1.0, _carrello + dt / _carrello_in)
		_lungo_la_carrellata()
	_sguardo = _sguardo.lerp(_sguardo_voluto, 1.0 - exp(-dt * 3.0))
	if _pausa <= 0.0:
		_dito = lerpf(_dito, 0.0, 1.0 - exp(-dt * 2.2))
	sala.avanza(dt)
	vita.avanza(dt, _fermo)
	var f: float = 1.0 - exp(-dt * 7.0 * smoothstep(0.0, 0.5, _carrello))   # durante una carrellata il riquadro parte piano con lei
	_riq_largo = Rect2(_riq_largo.position.lerp(riquadro_largo.position, f), _riq_largo.size.lerp(riquadro_largo.size, f))
	_riq_vicino = Rect2(_riq_vicino.position.lerp(riquadro_vicino.position, f), _riq_vicino.size.lerp(riquadro_vicino.size, f))
	if _pausa > 0.0:
		_pausa -= dt
	elif vicino and not leggera and fase == 0:
		giro = wrapf(giro + 0.085 * dt, -PI, PI)
	if fase == 1:
		_t += dt
		var u: float = minf(1.0, _t / ESCE)
		_scarto = -_verso * _fuori * u * u * u
		if u >= 1.0:
			if voluto != indice and not _pronto(voluto):
				_fai_arrivare(voluto)
			else:
				if voluto != indice:
					_monta(voluto)
				fase = 2
				_t = 0.0
	elif fase == 2:
		_t += dt
		var u: float = minf(1.0, _t / ENTRA)
		_scarto = _verso * _fuori * pow(1.0 - u, 3.0)
		if u >= 1.0:
			_scarto = 0.0
			fase = 0
			arrivato.emit()
	inquadra()
	var lato: Vector3 = camera.transform.basis.x
	lato.y = 0.0
	lato = lato.normalized()
	if aereo != null:
		aereo.position = lato * _scarto
		sala.sposta_ombra(lato, _scarto)
		if avviamento >= 0.0:
			avviamento += dt
			var frena: float = 0.0 if motore_fino < 0.0 else (avviamento - motore_fino) / FRENATA
			if frena >= 1.0:
				spegni_motore()
			elif frena > 0.0:
				aereo.rallenta_elica(1.0 - frena, dt)
			else:
				aereo.gira_elica(avviamento, dt)
	var ferma: bool = fase == 0 and vicinanza == meta and _carrello >= 1.0 and _riq_largo.position.distance_to(riquadro_largo.position) < 0.002
	if leggera and is_inside_tree():
		Engine.max_fps = 30 if ferma and _fermo > CALMA and avviamento < 0.0 else _ritmo_di_prima
	if leggera and _fermo > RIPOSO and ferma:
		set_process(false)
