class_name Risoluzione
extends Node
## A quanti pixel si disegna il 3D, e chi lo riporta alla misura dello schermo. L'interfaccia resta sempre a piena risoluzione.
## In volo la scala segue la scheda grafica: se i fotogrammi non arrivano in tempo si scende. Non si risale mentre si combatte, perché la
## nitidezza che va e viene si nota: ciò che si è imparato vale per il volo dopo, che parte già dalla scala giusta, o da un gradino più su
## se quello di prima è andato via liscio.

## 0 = il più nitido, 2 = il meno. A 0,2, com'è in Godot, la grana del mare lontano trema (misura del tremolio, 22/12)
const NITIDEZZA_FSR: float = 0.8
const GRADINI: Array[float] = [1.0, 0.85, 0.75, 0.67, 0.58, 0.5]

static var viva: bool = true          ## falso nelle misure dei collaudi: la scala resta quella messa a mano

var profilo: ProfiloGrafico
var regola: Regolatore

var _prima: int = Time.get_ticks_usec()
var _finestra: Vector2i               ## quella per cui vale `regola`


## la scala più alta concessa: quella del profilo, e mai più pixel di `pixel_3d_max` (un Mac Retina a schermo intero ne ha più di 5 milioni)
static func tetto(p: ProfiloGrafico, finestra: Vector2i) -> float:
	var pixel: float = maxf(float(finestra.x) * finestra.y, 1.0)
	return p.scala_3d if p.pixel_3d_max <= 0 else clampf(sqrt(p.pixel_3d_max / pixel), p.scala_minima, p.scala_3d)


## chi ingrandisce l'immagine: MetalFX semplice sui dispositivi Apple, FSR 1 altrove, tutti e due sopra l'antialias nel tempo del motore.
## Misurati sul Mac il 22/12: MetalFX e FSR 2 «nel tempo» costano 3-4 ms in più, e MetalFX nel tempo ferma il gioco 115 ms a ogni cambio.
## Senza antialias nel tempo (telefoni) l'ingrandimento semplice, che non costa niente
static func metti(vp: Viewport, p: ProfiloGrafico, scala: float) -> void:
	var nel_tempo: bool = p.antialias >= 3 and RenderingServer.get_current_rendering_method() == "forward_plus"
	var modo: Viewport.Scaling3DMode = Viewport.SCALING_3D_MODE_BILINEAR
	if nel_tempo and scala < 0.99:
		modo = Viewport.SCALING_3D_MODE_METALFX_SPATIAL if _ha_metalfx() else Viewport.SCALING_3D_MODE_FSR
	vp.use_taa = nel_tempo
	vp.fsr_sharpness = NITIDEZZA_FSR
	vp.scaling_3d_mode = modo
	vp.scaling_3d_scale = scala
	# la schermata «Misure» del telefono dice a quanto si sta disegnando (strumenti/web/pagina.js)
	if OS.has_feature("web"):
		var pagina: JavaScriptObject = JavaScriptBridge.get_interface("auroraPagina")
		if pagina != null:
			pagina.call(&"scala", scala)


static func _ha_metalfx() -> bool:
	if not ClassDB.class_exists(&"RenderingDevice"):   # nel browser: scrivere il suo nome come tipo impedirebbe allo script di compilarsi
		return false
	var rd: Object = RenderingServer.call(&"get_rendering_device")
	return rd != null and rd.call(&"has_feature", ClassDB.class_get_integer_constant(&"RenderingDevice", &"SUPPORTS_METALFX_SPATIAL"))


func _init(p: ProfiloGrafico = null) -> void:
	profilo = p


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_viewport().size_changed.connect(_misura)
	_misura()


func _exit_tree() -> void:
	_ricorda()
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)


func _misura() -> void:
	_ricorda()
	_finestra = get_window().size
	regola = Regolatore.new(tetto(profilo, _finestra), profilo.scala_minima, 1000.0 / profilo.fps_obiettivo)
	var trovati: Dictionary = Impostazioni.leggi("grafica/pixel_3d_trovati")
	if trovati.has(profilo.nome):
		regola.parti_da(sqrt(float(trovati[profilo.nome]) / maxf(float(_finestra.x) * _finestra.y, 1.0)))
	if viva:
		metti(get_viewport(), profilo, regola.scala)


## si ricordano i pixel, non la scala: valgono anche con la finestra di un'altra misura
func _ricorda() -> void:
	if regola == null or not viva or not regola.ha_imparato():
		return
	var trovati: Dictionary = (Impostazioni.leggi("grafica/pixel_3d_trovati") as Dictionary).duplicate()
	var s: float = regola.prossima()
	trovati[profilo.nome] = roundf(s * s * _finestra.x * _finestra.y)
	Impostazioni.scrivi("grafica/pixel_3d_trovati", trovati)


func _process(_delta: float) -> void:
	if not viva or get_tree().paused:
		return
	# il tempo vero, non `delta`: quello Godot lo liscia e lo taglia
	var ora: int = Time.get_ticks_usec()
	var ms: float = (ora - _prima) / 1000.0
	_prima = ora
	# nel browser il tempo della scheda non c'è (WebGL): si va sul tempo del fotogramma, mai su un numero a caso che
	# farebbe credere la scheda scarica
	var scheda: float = 0.0 if OS.has_feature("web") else RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	regola.obiettivo = 1000.0 / (Ritmo.fps if Ritmo.fps > 0 else profilo.fps_obiettivo)    # a ritmo fisso 33 ms non sono lentezza
	if regola.senti(ms, scheda):
		metti(get_viewport(), profilo, regola.scala)

## La decisione, senza motore: riceve i tempi di ogni fotogramma e dice quando cambiare gradino.
class Regolatore extends RefCounted:
	const FINESTRA: float = 1000.0        ## ms di fotogrammi per ogni giudizio
	const INTOPPO: float = 250.0          ## ms: un caricamento o una finestra spostata, non la scheda grafica
	const LENTO: float = 1.08             ## oltre l'obiettivo di tanto (55 fotogrammi su 60) è lento
	const LAVORA: float = 0.8             ## la scheda è occupata almeno per questa parte del fotogramma: se no il freno è altrove
	const MIRA: float = 0.85              ## scendendo si punta qui, per non tornare subito al limite
	const LENTI_DI_FILA: int = 2
	const RIPOSO: int = 3                 ## giudizi saltati dopo un cambio
	const PAZIENZA: int = 160             ## e dopo una discesa che non è servita a niente
	const AGIO: float = 0.95              ## il volo dopo parte più su solo se lì il momento peggiore starebbe entro questa parte dell'obiettivo
	const VOLO_VERO: int = 45             ## giudizi prima di dire che un volo è andato liscio
	const INUTILE: float = 0.96           ## scendendo il tempo doveva calare almeno così: se no non era la scheda

	var scala: float
	var massima: float
	var minima: float
	var obiettivo: float                  ## ms per fotogramma

	var _tempo: float = 0.0
	var _scheda: float = 0.0
	var _quanti: int = 0
	var _lenti: int = 0
	var _riposo: int = RIPOSO
	var _giudizi: int = 0                 ## a questa scala
	var _peggio: float = 0.0              ## ms del giudizio peggiore a questa scala
	var _si_sa: bool = false              ## il tempo della scheda si conosce
	var _sceso: bool = false
	var _prima_di_scendere: float = 0.0   ## ms prima dell'ultima discesa, 0 = già giudicata
	var _venivo_da: float = 0.0


	func _init(p_massima: float = 1.0, p_minima: float = 0.5, p_obiettivo: float = 1000.0 / 60.0) -> void:
		massima = p_massima
		minima = minf(p_minima, p_massima)
		obiettivo = p_obiettivo
		scala = massima


	## la scala trovata nei voli di prima, riportata al gradino più vicino
	func parti_da(voluta: float) -> void:
		var scelta: float = massima
		for g: float in GRADINI:
			if absf(g - voluta) < absf(scelta - voluta):
				scelta = g
		scala = clampf(scelta, minima, massima)


	## un fotogramma: quanto è durato e quanto ha lavorato la scheda (0 = non si sa). Vero se la scala è cambiata
	func senti(ms: float, scheda_ms: float) -> bool:
		if ms > INTOPPO or ms <= 0.0:
			return false
		_tempo += ms
		_scheda += scheda_ms
		_quanti += 1
		if _tempo < FINESTRA:
			return false
		var medio: float = _tempo / _quanti
		var scheda: float = _scheda / _quanti
		_tempo = 0.0
		_scheda = 0.0
		_quanti = 0
		if _riposo > 0:
			_riposo -= 1
			return false
		return _giudica(medio, scheda)


	func _giudica(medio: float, scheda: float) -> bool:
		_si_sa = scheda > 0.0
		if _prima_di_scendere > 0.0:
			var servito: bool = _si_sa or medio < _prima_di_scendere * INUTILE
			_prima_di_scendere = 0.0
			if not servito:                # non era la scheda: si torna su e per un bel po' non si riprova
				_riposo = PAZIENZA
				_sceso = false
				return _vai(_venivo_da)
		_giudizi += 1
		_peggio = maxf(_peggio, scheda if _si_sa else medio)
		if medio <= obiettivo * LENTO or (_si_sa and scheda <= obiettivo * LAVORA):
			_lenti = 0
			return false
		_lenti += 1
		if _lenti < LENTI_DI_FILA or scala <= minima:
			return false
		_prima_di_scendere = medio
		_venivo_da = scala
		_sceso = true
		return _vai(_gradino_sotto(scala * sqrt(obiettivo * MIRA / (scheda if _si_sa else medio))))


	func ha_imparato() -> bool:
		return _sceso or _giudizi >= VOLO_VERO


	## da dove comincia il volo dopo. Se il tempo della scheda non si conosce si riprova più su solo dopo un volo senza discese
	func prossima() -> float:
		var su: float = _gradino_sopra()
		if _giudizi < VOLO_VERO or scala >= massima:
			return scala
		if _si_sa:
			return su if _peggio * (su * su) / (scala * scala) <= obiettivo * AGIO else scala
		return su if not _sceso and _peggio <= obiettivo * LENTO else scala


	func _vai(a: float) -> bool:
		_lenti = 0
		_giudizi = 0
		_peggio = 0.0
		_riposo = maxi(_riposo, RIPOSO)
		var cambia: bool = not is_equal_approx(a, scala)
		scala = a
		return cambia


	## il gradino più alto che non supera `voluta`, e comunque più basso di quello di adesso
	func _gradino_sotto(voluta: float) -> float:
		for g: float in GRADINI:
			if g < scala - 0.01 and g <= voluta + 0.001:
				return maxf(g, minima)
		return minima


	func _gradino_sopra() -> float:
		for i: int in range(GRADINI.size() - 1, -1, -1):
			if GRADINI[i] > scala + 0.01:
				return minf(GRADINI[i], massima)
		return massima
