class_name Risoluzione
extends Node
## A quanti pixel si disegna il 3D, e chi lo riporta alla misura dello schermo. L'interfaccia resta sempre a piena risoluzione.
## In volo la scala segue la scheda grafica: se i fotogrammi non arrivano in tempo si scende di un gradino, quando avanza tempo si risale.
## I gradini sono pochi e lontani nel tempo, perché ogni cambio rifà i buffer dell'immagine.

const GRADINI: Array[float] = [1.0, 0.85, 0.75, 0.67, 0.58, 0.5]

static var viva: bool = true          ## falso nelle misure dei collaudi: la scala resta quella messa a mano

var profilo: ProfiloGrafico
var regola: Regolatore

var _prima: int = Time.get_ticks_usec()


## la scala più alta concessa: quella del profilo, e mai più pixel di `pixel_3d_max` (un Mac Retina a schermo intero ne ha più di 5 milioni)
static func tetto(p: ProfiloGrafico, finestra: Vector2i) -> float:
	var pixel: float = maxf(float(finestra.x) * finestra.y, 1.0)
	return p.scala_3d if p.pixel_3d_max <= 0 else clampf(sqrt(p.pixel_3d_max / pixel), p.scala_minima, p.scala_3d)


## chi ingrandisce l'immagine. Con l'antialias nel tempo: MetalFX sui Mac che ce l'hanno, altrove FSR2 sotto la piena risoluzione e TAA alla
## piena. Negli altri casi l'ingrandimento semplice, che non costa niente
static func metti(vp: Viewport, p: ProfiloGrafico, scala: float) -> void:
	var nel_tempo: bool = p.antialias >= 3 and RenderingServer.get_current_rendering_method() == "forward_plus"
	var modo: Viewport.Scaling3DMode = Viewport.SCALING_3D_MODE_BILINEAR
	if nel_tempo and _ha_metalfx():
		modo = Viewport.SCALING_3D_MODE_METALFX_TEMPORAL
	elif nel_tempo and (scala < 0.99 or p.antialias == 4):
		modo = Viewport.SCALING_3D_MODE_FSR2
	vp.use_taa = nel_tempo and modo == Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_mode = modo
	vp.scaling_3d_scale = scala


static func _ha_metalfx() -> bool:
	var rd: RenderingDevice = RenderingServer.get_rendering_device()
	return rd != null and rd.has_feature(RenderingDevice.SUPPORTS_METALFX_TEMPORAL)


func _init(p: ProfiloGrafico = null) -> void:
	profilo = p


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	get_viewport().size_changed.connect(_misura)
	_misura()


func _exit_tree() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), false)


func _misura() -> void:
	regola = Regolatore.new(tetto(profilo, get_window().size), profilo.scala_minima, 1000.0 / profilo.fps_obiettivo)
	if viva:
		metti(get_viewport(), profilo, regola.scala)


func _process(_delta: float) -> void:
	if not viva or get_tree().paused:
		return
	# il tempo vero, non `delta`: quello Godot lo liscia e lo taglia
	var ora: int = Time.get_ticks_usec()
	var ms: float = (ora - _prima) / 1000.0
	_prima = ora
	if regola.senti(ms, RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())):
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
	const COMODI: int = 10                ## giudizi buoni prima di risalire, quando si sa quanto lavora la scheda
	const COMODI_AL_BUIO: int = 20        ## e quando non lo si sa: si prova, e se va male la volta dopo si aspetta il doppio
	const PAZIENZA: int = 160
	const INUTILE: float = 0.96           ## scendendo il tempo doveva calare almeno così: se no non era la scheda

	var scala: float
	var massima: float
	var minima: float
	var obiettivo: float                  ## ms per fotogramma

	var _tempo: float = 0.0
	var _scheda: float = 0.0
	var _quanti: int = 0
	var _lenti: int = 0
	var _comodi: int = 0
	var _riposo: int = RIPOSO
	var _attesa: int = COMODI_AL_BUIO
	var _prima_di_scendere: float = 0.0   ## ms prima dell'ultima discesa, 0 = già giudicata
	var _venivo_da: float = 0.0
	var _in_prova: bool = false           ## appena risaliti al buio


	func _init(p_massima: float = 1.0, p_minima: float = 0.5, p_obiettivo: float = 1000.0 / 60.0) -> void:
		massima = p_massima
		minima = minf(p_minima, p_massima)
		obiettivo = p_obiettivo
		scala = massima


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
		var si_sa: bool = scheda > 0.0
		if _prima_di_scendere > 0.0:
			var servito: bool = si_sa or medio < _prima_di_scendere * INUTILE
			_prima_di_scendere = 0.0
			if not servito:                # non era la scheda: si torna su e per un bel po' non si riprova
				_riposo = PAZIENZA
				return _vai(_venivo_da)
		if medio > obiettivo * LENTO and (not si_sa or scheda > obiettivo * LAVORA):
			_comodi = 0
			_lenti += 1
			if _lenti < LENTI_DI_FILA or scala <= minima:
				return false
			if _in_prova:
				_attesa = mini(_attesa * 2, PAZIENZA)
			_in_prova = false
			_prima_di_scendere = medio
			_venivo_da = scala
			return _vai(_gradino_sotto(scala * sqrt(obiettivo * MIRA / (scheda if si_sa else medio))))
		_lenti = 0
		var su: float = _gradino_sopra()
		if medio > obiettivo * LENTO or scala >= massima or (si_sa and scheda * (su * su) / (scala * scala) > obiettivo * LAVORA):
			_comodi = 0
			return false
		_comodi += 1
		if _comodi < (COMODI if si_sa else _attesa):
			_in_prova = _in_prova and _comodi < LENTI_DI_FILA + RIPOSO
			return false
		_in_prova = not si_sa
		return _vai(su)


	func _vai(a: float) -> bool:
		_lenti = 0
		_comodi = 0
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
