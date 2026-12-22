class_name ScossaCamera
extends RefCounted
## La scossa della camera di volo. Non tocca la camera: calcola uno spostamento (`spostamento`) che il gioco applica
## DOPO la posizione della camera: `camera.global_transform = base * scossa.spostamento`. Così la scossa non si
## accumula mai sulla camera.
##
## Quattro cause, sommate e poi limitate: il trauma (scoppi e colpi, con rumore continuo), la spinta secca dei colpi
## subiti, la vibrazione dello sparo e il tremolio dello stallo o della picchiata. Tutto dipende dal tempo del mondo
## (il `tempo` passato a `aggiorna`), non da numeri casuali: stesso tempo e stessi eventi danno la stessa scossa.

## Trauma da 0 (niente scossa) a 1 (scossa piena). Cala in modo lineare. Lo legge anche la prova.
var trauma: float = 0.0
## Spostamento da applicare dopo la camera. Lo scrive solo `aggiorna`.
var spostamento: Transform3D = Transform3D.IDENTITY
## Quanto forte, da 0 a 1: è la preferenza del giocatore.
var intensita: float = 1.0:
	set(valore):
		intensita = clampf(valore, 0.0, 1.0)
## Riduci movimento di iOS: resta solo il 15% della scossa, e niente rollio.
var riduci_movimento: bool = false
## Vista in uso: &"esterna" (la piena) oppure &"cabina". Ogni altro valore conta come esterna.
var vista: StringName = &"esterna"
## Chi mira: un quarto di quello che la vista in uso darebbe.
var mirino: bool = false

## Quanto cala il trauma al secondo.
const CALO_TRAUMA: float = 1.4
## Velocità del suono in aria, in metri al secondo: il suono di uno scoppio arriva dopo distanza / 340 secondi.
const VELOCITA_SUONO: float = 340.0
## Metri per unità di energia: dentro questa distanza lo scoppio dà tutto il trauma.
const RAGGIO_PIENO: float = 15.0
## Metri per unità di energia: oltre questa distanza lo scoppio non si sente affatto.
const RAGGIO_NULLO: float = 400.0
## Posti fissi per gli scoppi che devono ancora arrivare.
const CODA_SCOPPI: int = 8
## Posti fissi per i colpi subiti che si stanno ancora spegnendo.
const CODA_COLPI: int = 4

## Massimi della vista esterna: beccheggio, imbardata e rollio in gradi; spostamento in metri.
const MAX_ANGOLI_GRADI: Vector3 = Vector3(1.6, 1.6, 2.2)
const MAX_SPOSTAMENTO: float = 0.35
## Vista di cabina: metà della rotazione, e uno spostamento fisso di 3 cm.
const CABINA_ROTAZIONE: float = 0.5
const CABINA_SPOSTAMENTO: float = 0.03
## Mirino: un quarto di quello che la vista in uso darebbe.
const MIRINO_FATTORE: float = 0.25
## Riduci movimento: il 15% di tutto.
const RIDUCI_FATTORE: float = 0.15

## Rumore continuo con seme fisso: la stessa scossa a ogni giro.
const SEME: int = 4217
const FREQUENZA_RUMORE: float = 2.5
const FREQUENZA_LENTA: float = 1.1
## Il rumore «value cubic» sta fra -0,4 e 0,4 e cambia dolce: lo portiamo vicino a 1, poi si limita.
const GUADAGNO_RUMORE: float = 2.5
## Quanto in fretta entra il trauma di uno scoppio (al secondo): così la scossa sale e non scatta.
const SALITA_TRAUMA: float = 8.0

## Colpo subito: una molla smorzata in modo critico. Con 36 rad/s rientra in circa 0,18 s.
const PULSAZIONE_COLPO: float = 36.0
## Il colpo non scatta: sale in questo tempo (secondi) fino al pieno.
const ATTACCO_COLPO: float = 0.08
## Quanto pesa un colpo pieno, in unità della scossa (1 = il massimo della vista).
const GUADAGNO_COLPO: float = 1.5
## Dopo questo tempo (secondi) il colpo è spento del tutto e si toglie dalla coda.
const DURATA_COLPO_MAX: float = 0.5

## Sparo: vibrazione piccola e fitta.
const FREQUENZA_SPARO: float = 14.0
const SALITA_SPARO: float = 10.0
const DISCESA_SPARO: float = 4.0
## Tremolio dello stallo o della picchiata: sale e scende piano.
const VARIAZIONE_BUFFET: float = 3.0

var _rumore: FastNoiseLite
var _rumore_lento: FastNoiseLite
var _ultimo_tempo: float = 0.0
## Trauma dei suoni già arrivati, che deve ancora entrare (sale con `SALITA_TRAUMA`).
var _in_arrivo: float = 0.0

var _scoppi_quando: PackedFloat64Array = PackedFloat64Array()
var _scoppi_trauma: PackedFloat64Array = PackedFloat64Array()
var _scoppi_attivo: PackedByteArray = PackedByteArray()

var _colpi_t0: PackedFloat64Array = PackedFloat64Array()
var _colpi_forza: PackedFloat64Array = PackedFloat64Array()
var _colpi_dir: PackedVector3Array = PackedVector3Array()
var _colpi_attivo: PackedByteArray = PackedByteArray()

## Richiesta di questo passo (la azzera `aggiorna`) e livello che sale o scende verso di essa.
var _sparo_richiesta: float = 0.0
var _sparo_livello: float = 0.0
var _buffet_richiesta: float = 0.0
var _buffet_livello: float = 0.0


func _init() -> void:
	_rumore = _nuovo_rumore(SEME)
	_rumore_lento = _nuovo_rumore(SEME + 1)
	_scoppi_quando.resize(CODA_SCOPPI)
	_scoppi_quando.fill(0.0)
	_scoppi_trauma.resize(CODA_SCOPPI)
	_scoppi_trauma.fill(0.0)
	_scoppi_attivo.resize(CODA_SCOPPI)
	_scoppi_attivo.fill(0)
	_colpi_t0.resize(CODA_COLPI)
	_colpi_t0.fill(0.0)
	_colpi_forza.resize(CODA_COLPI)
	_colpi_forza.fill(0.0)
	_colpi_dir.resize(CODA_COLPI)
	_colpi_dir.fill(Vector3.ZERO)
	_colpi_attivo.resize(CODA_COLPI)
	_colpi_attivo.fill(0)


func _nuovo_rumore(seme: int) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = seme
	n.frequency = 1.0
	n.noise_type = FastNoiseLite.TYPE_VALUE_CUBIC
	return n


## Uno scoppio a `distanza` metri, di `energia` (1 = uno scoppio normale). Il trauma cala con la distanza e il suono
## arriva dopo distanza / 340 secondi: il trauma entra solo quando arriva il suono. Lo scoppio parte dall'ultimo tempo
## ricevuto da `aggiorna`.
func scoppio(distanza: float, energia: float) -> void:
	var d: float = maxf(distanza, 0.0)
	var e: float = maxf(energia, 0.001)
	var pieno: float = 1.0 - smoothstep(RAGGIO_PIENO * e, RAGGIO_NULLO * e, d)
	if pieno <= 0.0:
		return
	var quando: float = _ultimo_tempo + d / VELOCITA_SUONO
	# un posto libero; se la coda è piena cede lo scoppio più debole, ma solo se quello nuovo è più forte
	var posto: int = -1
	var debole: int = 0
	for i: int in CODA_SCOPPI:
		if _scoppi_attivo[i] == 0:
			posto = i
			break
		if _scoppi_trauma[i] < _scoppi_trauma[debole]:
			debole = i
	if posto < 0:
		if _scoppi_trauma[debole] >= pieno:
			return
		posto = debole
	_scoppi_attivo[posto] = 1
	_scoppi_quando[posto] = quando
	_scoppi_trauma[posto] = pieno


## Un colpo subito: `direzione_locale` è da dove viene il colpo, nel sistema della camera (x destra, y su, z indietro);
## la camera viene spinta da quella parte e torna indietro in circa 0,18 s. `forza` da 0 a 1.
func colpito(direzione_locale: Vector3, forza: float) -> void:
	if direzione_locale.length_squared() < 0.000001:
		return
	var posto: int = 0
	for i: int in CODA_COLPI:
		if _colpi_attivo[i] == 0:
			posto = i
			break
		if _colpi_t0[i] < _colpi_t0[posto]:
			posto = i
	_colpi_attivo[posto] = 1
	_colpi_t0[posto] = _ultimo_tempo
	_colpi_forza[posto] = clampf(forza, 0.0, 1.0)
	_colpi_dir[posto] = direzione_locale.normalized()


## Mentre si spara, con `forza` da 0 a 1: chiamala a ogni fotogramma. Il livello sale piano e scende piano quando si
## smette; non cresce oltre 1, quindi non si somma all'infinito.
func sparo(forza: float) -> void:
	_sparo_richiesta = maxf(_sparo_richiesta, clampf(forza, 0.0, 1.0))


## Tremolio dello stallo o della picchiata, con `forza` da 0 a 1: va chiamata a ogni passo. Se non arriva, il tremolio
## si spegne da solo.
func buffet(forza: float) -> void:
	_buffet_richiesta = clampf(forza, 0.0, 1.0)


## Avanza la scossa al tempo del mondo `tempo` (in secondi) e ricalcola `spostamento`. Va chiamata una volta a
## fotogramma, dopo aver posato la camera. `dt` è il tempo passato dall'ultima chiamata.
func aggiorna(tempo: float, dt: float) -> void:
	var passo: float = maxf(dt, 0.0)
	_ultimo_tempo = tempo

	# 1. gli scoppi il cui suono arriva adesso mettono il loro trauma in arrivo
	for i: int in CODA_SCOPPI:
		if _scoppi_attivo[i] == 1 and tempo >= _scoppi_quando[i]:
			_in_arrivo = minf(1.0, _in_arrivo + _scoppi_trauma[i])
			_scoppi_attivo[i] = 0

	# 2. il trauma in arrivo entra a poco a poco (niente scalino: la scossa non scatta), poi cala in modo lineare;
	# l'ampiezza è il quadrato del trauma
	var entra: float = minf(_in_arrivo, SALITA_TRAUMA * passo)
	_in_arrivo -= entra
	trauma = minf(1.0, trauma + entra)
	trauma = maxf(0.0, trauma - CALO_TRAUMA * passo)
	var ampiezza: float = trauma * trauma

	# 3. sparo e tremolio: il livello si avvicina alla richiesta di questo passo
	_sparo_livello = move_toward(_sparo_livello, _sparo_richiesta,
			(SALITA_SPARO if _sparo_richiesta > _sparo_livello else DISCESA_SPARO) * passo)
	_buffet_livello = move_toward(_buffet_livello, _buffet_richiesta, VARIAZIONE_BUFFET * passo)
	_sparo_richiesta = 0.0
	_buffet_richiesta = 0.0

	# 4. somma le cause. `ang` sta in unità di angolo (x beccheggio, y imbardata, z rollio), `pos` in unità di spostamento
	var ang := Vector3(
			_canale(0, tempo) * ampiezza,
			_canale(1, tempo) * ampiezza,
			_canale(2, tempo) * ampiezza)
	var pos := Vector3(
			_canale(3, tempo) * ampiezza,
			_canale(4, tempo) * ampiezza,
			_canale(5, tempo) * ampiezza)

	var colpo: Vector3 = _spinte(tempo)
	pos += colpo
	ang.x += colpo.y
	ang.y += colpo.x
	ang.z += 0.5 * colpo.x

	var vibra: float = _sparo_livello
	if vibra > 0.0:
		var fase: float = TAU * FREQUENZA_SPARO * tempo
		ang.x += 0.12 * vibra * sin(fase)
		ang.y += 0.10 * vibra * cos(fase)
		pos.x += 0.02 * vibra * cos(fase)
		pos.y += 0.02 * vibra * sin(fase)

	var tremola: float = _buffet_livello
	if tremola > 0.0:
		ang.x += 0.35 * tremola * _lento(0, tempo)
		ang.z += 0.35 * tremola * _lento(2, tempo)
		pos.y += 0.2 * tremola * _lento(4, tempo)

	# 5. si limita: ogni angolo resta nel suo massimo, lo spostamento nel suo
	ang.x = clampf(ang.x, -1.0, 1.0)
	ang.y = clampf(ang.y, -1.0, 1.0)
	ang.z = clampf(ang.z, -1.0, 1.0)
	pos = pos.limit_length(1.0)

	# 6. si applicano vista, mirino, intensità e riduci movimento; poi si compone lo spostamento
	var fr: float = _fattore_rotazione()
	var beccheggio: float = deg_to_rad(MAX_ANGOLI_GRADI.x) * ang.x * fr
	var imbardata: float = deg_to_rad(MAX_ANGOLI_GRADI.y) * ang.y * fr
	var rollio: float = 0.0 if riduci_movimento else deg_to_rad(MAX_ANGOLI_GRADI.z) * ang.z * fr
	var base := Basis.from_euler(Vector3(beccheggio, imbardata, rollio), EULER_ORDER_YXZ)
	spostamento = Transform3D(base, pos * _metri_massimi())


## Il valore di un canale del rumore continuo, tra -1 e 1. Canali diversi leggono zone diverse dello stesso rumore.
func _canale(canale: int, tempo: float) -> float:
	return clampf(_rumore.get_noise_2d(tempo * FREQUENZA_RUMORE, float(canale) * 31.7) * GUADAGNO_RUMORE, -1.0, 1.0)


## Tremolio lento: stesso rumore, ma più lento.
func _lento(canale: int, tempo: float) -> float:
	return clampf(_rumore_lento.get_noise_2d(tempo * FREQUENZA_LENTA, float(canale) * 31.7) * GUADAGNO_RUMORE, -1.0, 1.0)


## La somma dei colpi ancora attivi, in unità di spostamento. Ogni colpo: sale in `ATTACCO_COLPO`, poi rientra come
## una molla smorzata in modo critico (una formula, niente stato da aggiornare).
func _spinte(tempo: float) -> Vector3:
	var somma := Vector3.ZERO
	for i: int in CODA_COLPI:
		if _colpi_attivo[i] == 0:
			continue
		var tau: float = tempo - _colpi_t0[i]
		if tau > DURATA_COLPO_MAX:
			_colpi_attivo[i] = 0
			continue
		if tau < 0.0:
			continue
		var molla: float = (1.0 + PULSAZIONE_COLPO * tau) * exp(-PULSAZIONE_COLPO * tau)
		var salita: float = smoothstep(0.0, ATTACCO_COLPO, tau)
		somma += _colpi_dir[i] * (_colpi_forza[i] * GUADAGNO_COLPO * salita * molla)
	return somma


## Quanto della rotazione massima resta: vista, mirino, intensità e riduci movimento.
func _fattore_rotazione() -> float:
	var f: float = intensita
	if _in_cabina():
		f *= CABINA_ROTAZIONE
	if mirino:
		f *= MIRINO_FATTORE
	if riduci_movimento:
		f *= RIDUCI_FATTORE
	return f


## Lo spostamento massimo in metri, con vista, mirino, intensità e riduci movimento.
func _metri_massimi() -> float:
	var m: float = CABINA_SPOSTAMENTO if _in_cabina() else MAX_SPOSTAMENTO
	if mirino:
		m *= MIRINO_FATTORE
	if riduci_movimento:
		m *= RIDUCI_FATTORE
	return m * intensita


func _in_cabina() -> bool:
	return vista == &"cabina"
