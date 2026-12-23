class_name LuciNavi
extends RefCounted
## Le navi che accendono le luci per farsi trovare da chi torna di notte (azione «illumina»). Si distinguono come si distinguevano
## davvero: una portaerei ha due file di luci lungo il ponte, tutte le altre una lampada in testa d'albero e poche ai fianchi. Ognuna
## punta un proiettore verso il cielo. Tutto passa da LuciNotte, quindi in una chiamata sola con incendi e scarichi.

const BORDO := Color(1.0, 0.80, 0.50)        ## le lampade lungo il ponte
const POPPA := Color(1.0, 0.16, 0.08)        ## rosse: dove comincia il ponte
const ALBERO := Color(0.85, 0.92, 1.0)
const FIANCO := Color(1.0, 0.70, 0.36)
const VICINA: float = 2600.0                 ## m: entro questa distanza le file sono fitte
const FILE_FITTE: int = 9                    ## lampade per lato
const FILE_RADE: int = 5
const POSTI_A_NAVE: int = 12                 ## con una flotta intera accesa si vedono le più vicine: il resto dei posti serve agli incendi
const SI_ACCENDE: float = 0.9                ## s
const CIELO: float = 620.0                   ## m: quanto sale il proiettore
const SALE: Vector3 = Vector3(0.045, 1.0, 0.03)

var _da: Dictionary[int, float] = {}         ## id della nave → quando si è accesa


func svuota() -> void:
	_da.clear()


func fotogramma(viste: Dictionary[int, VistaMezzo], occhio: Vector3, luci: LuciNotte) -> void:
	var accese: Array[Nave] = []
	for chi: int in viste:
		var n: Nave = viste[chi].mezzo as Nave
		if n == null or not n.illuminata or not n.vivo or n.affonda:
			_da.erase(chi)
			continue
		if not _da.has(chi):
			_da[chi] = Mondo.tempo
		accese.append(n)
	# le più vicine per prime: se i posti finiscono, mancano le luci in fondo
	accese.sort_custom(func(a: Nave, b: Nave) -> bool: return a.pos.distance_squared_to(occhio) < b.pos.distance_squared_to(occhio))
	for n: Nave in accese.slice(0, luci.posti / POSTI_A_NAVE):
		var forza: float = smoothstep(0.0, SI_ACCENDE, Mondo.tempo - _da[n.id])
		if n.classe == &"portaerei":
			_ponte(n, occhio, forza, luci)
		else:
			_nave(n, forza, luci)
		var lampada: Vector3 = _punto(n, 0.0, n.alta() * 0.62, -0.06)
		luci.fascio(lampada, SALE.rotated(Vector3.UP, float(n.id) * 2.4) * CIELO, 1.0, 0.55 * forza)
		luci.riflesso(Vector3(n.pos.x, 0.0, n.pos.z), 5.0 if n.classe == &"portaerei" else 2.5, 0.55 * forza, BORDO)


func _ponte(n: Nave, occhio: Vector3, forza: float, luci: LuciNotte) -> void:
	var quante: int = FILE_FITTE if n.pos.distance_to(occhio) < VICINA else FILE_RADE
	var alto: float = n.ponte() + 0.6
	for i: int in quante:
		var lungo: float = lerpf(-0.44, 0.47, float(i) / (quante - 1))
		var poppa: bool = i == quante - 1
		for lato: float in [-1.0, 1.0]:
			luci.alone(_punto(n, lato * _mezzo(n), alto, lungo), 2.6 if poppa else 2.1, (1.5 if poppa else 1.15) * forza, POPPA if poppa else BORDO)


func _nave(n: Nave, forza: float, luci: LuciNotte) -> void:
	luci.alone(_punto(n, 0.0, n.alta() * 0.9, -0.1), 2.6, 1.3 * forza, ALBERO)
	for lato: float in [-1.0, 1.0]:
		luci.alone(_punto(n, lato * n.larga() * 0.4, n.ponte() + 2.0, 0.1), 1.6, 0.9 * forza, FIANCO)


## metà della larghezza del ponte di volo: lo scafo di una portaerei è più stretto
static func _mezzo(n: Nave) -> float:
	return clampf(n.lunga() * 0.058, 10.0, 15.5)


## x di lato e y in su in metri, lungo in parti della nave: negativo verso prua
static func _punto(n: Nave, x: float, y: float, lungo: float) -> Vector3:
	return n.pos + n.assetto * Vector3(x, y, lungo * n.lunga())
