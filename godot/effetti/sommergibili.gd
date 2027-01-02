class_name EffettiSommergibili
extends RefCounted
## Un sommergibile visto dal mare: mentre scende o risale esce aria dalle casse e l'acqua ribolle lungo lo scafo; con il periscopio
## (o la torretta) fuori taglia l'acqua; a fondo non si vede niente. La scia dello scafo emerso la disegna il mare (`oceano.gd`).
## Legge soltanto la simulazione (`quota_m`, `quota_voluta`).

const OGNI_S: float = 1.8                 ## s fra un ribollire e il successivo mentre cambia quota
const QUANTO: float = 0.45                ## grandezza del ribollire (1 = quello di una nave che affonda)
const FUORI_M: float = 0.5                ## m sotto la quota periscopio: il tubo è ancora fuori
const TORRETTA_LARGA: Vector2 = Vector2(2.0, 8.0)     ## m di scia quando è la torretta a tagliare l'acqua
const PERISCOPIO_LARGA: Vector2 = Vector2(1.0, 3.5)   ## larga il doppio di quella di un siluro lontano: si deve trovare dall'aria
## m a proravia del centro di ciò che taglia l'acqua, misurati sui modelli: la punta che resta fuori a quota periscopio e la torretta
const CIMA_AVANTI_M: Dictionary[StringName, float] = {&"gato": 22.5, &"i15": 36.4}
const TORRE_AVANTI_M: Dictionary[StringName, float] = {&"gato": 20.0, &"i15": 14.0}

var _prossimo: Dictionary[int, float] = {}


## `dove`: il centro del sommergibile in coordinate vere
func fotogramma(chi: int, n: Nave, dove: Vector3, lancia: Callable, chiazze: Chiazze, scie: ScieMare) -> void:
	var periscopio: float = Nave.PERISCOPIO_M[n.tipo]
	if n.immersa() and n.quota_m <= periscopio + FUORI_M:
		var torretta: bool = n.quota_m < n.alta()
		var prua := Vector3(n.vel.x, 0.0, n.vel.z).normalized()
		var fuori: Vector3 = dove + prua * float((TORRE_AVANTI_M if torretta else CIMA_AVANTI_M).get(n.tipo, 0.0))
		if scie.quante() == 0:
			chiazze.prendi_onde(scie.materiale)
		scie.periscopio(chi, fuori, n.vel, ScieMare.TAGLIO * 2.0, TORRETTA_LARGA if torretta else PERISCOPIO_LARGA)
	if absf(n.quota_voluta - n.quota_m) < 0.3 or n.quota_m > periscopio + 3.0:
		return
	var prossimo: float = _prossimo.get(chi, 0.0)
	if Mondo.tempo < prossimo and Mondo.tempo > prossimo - OGNI_S:       # nel replay il tempo torna indietro
		return
	_prossimo[chi] = Mondo.tempo + OGNI_S
	var avanti := Vector3(n.vel.x, 0.0, n.vel.z).normalized()
	var lungo: float = fposmod(float(roundi(Mondo.tempo / OGNI_S) * 7 + chi) * 0.37, 1.0) - 0.5      # un punto sempre diverso lungo lo scafo
	var p := Vector3(dove.x, 0.0, dove.z) + avanti * lungo * n.lunga() * 0.8
	lancia.call(&"ribolle", p, Vector3.UP, QUANTO)
	chiazze.sul_mare(p, 9.0, 18.0)
