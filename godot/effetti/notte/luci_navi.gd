class_name LuciNavi
extends RefCounted
## Le navi che accendono le luci per farsi trovare da chi torna di notte (azione «illumina»). Si distinguono come si distinguevano
## davvero: una portaerei ha due file di luci lungo il ponte, tutte le altre una lampada in testa d'albero e poche ai fianchi. Ognuna
## punta un proiettore verso il cielo. Tutto passa da LuciNotte, quindi in una chiamata sola con incendi e scarichi.
## Con `ambiente.addobbi` {colori[], filo} la flotta è illuminata a festa: le lampade prendono quei colori a turno e un filo di luci va
## da prua alla testa d'albero e giù a poppa, come il gran pavese. Ferme: non lampeggiano.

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
const CHIARO_CIELO: float = 0.22             ## tenue, e uno solo per squadra navale (Davide, 24/12: troppe luci abbaglianti)
const PER_LE_NAVI: float = 0.75              ## con gli addobbi i posti sono di più: questa parte alle navi, il resto a piste e incendi
const SALE: Vector3 = Vector3(0.045, 1.0, 0.03)

var colori: Array[Color] = []                ## gli addobbi: vuoto = le luci di sempre
var filo: int = 0                            ## lampade fra la prua e l'albero, e altrettante fra l'albero e la poppa
var _da: Dictionary[int, float] = {}         ## id della nave → quando si è accesa


func prepara(p: Partita) -> void:
	var a: Dictionary = p.ambiente.get("addobbi", {})
	colori = LuciNotte.addobbi(a)
	filo = int(a.get("filo", 0)) if not colori.is_empty() else 0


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
	var con_fascio: Array[Nave] = _una_per_squadra(accese)
	for n: Nave in accese.slice(0, luci.posti / POSTI_A_NAVE):
		if filo > 0 and luci.quante() > luci.posti * PER_LE_NAVI:
			break
		var forza: float = smoothstep(0.0, SI_ACCENDE, Mondo.tempo - _da[n.id])
		if n.classe == &"portaerei":
			_ponte(n, occhio, forza, luci)
		else:
			_nave(n, forza, luci)
		if filo > 0:
			_filo(n, occhio, forza, luci)
		if n in con_fascio:
			var lampada: Vector3 = _punto(n, 0.0, n.alta() * 0.62, -0.06)
			luci.fascio(lampada, SALE.rotated(Vector3.UP, float(n.id) * 2.4) * CIELO, 1.0, CHIARO_CIELO * forza)
		luci.riflesso(Vector3(n.pos.x, 0.0, n.pos.z), 5.0 if n.classe == &"portaerei" else 2.5, 0.3 * forza, BORDO)


## il proiettore verso il cielo: uno per gruppo, di preferenza una portaerei
static func _una_per_squadra(accese: Array[Nave]) -> Array[Nave]:
	var scelte: Array[Nave] = []
	var ordine: Array[Nave] = accese.duplicate()
	ordine.sort_custom(func(a: Nave, b: Nave) -> bool:
		var pa: int = Proiettori._peso(a)
		var pb: int = Proiettori._peso(b)
		return a.id < b.id if pa == pb else pa < pb)
	for n: Nave in ordine:
		if not scelte.any(func(s: Nave) -> bool: return Proiettori._insieme(s, n)):
			scelte.append(n)
	return scelte


## il filo di lampadine: una nave lontana ne ha la metà, a quella distanza si toccano lo stesso
func _filo(n: Nave, occhio: Vector3, forza: float, luci: LuciNotte) -> void:
	var quante: int = filo if n.pos.distance_to(occhio) < VICINA else ceili(filo * 0.5)
	var portaerei: bool = n.classe == &"portaerei"
	var cima: Vector3 = Vector3(_mezzo(n) if portaerei else 0.0, n.alta() * 0.92, -0.06)       # l'isola di una portaerei sta a dritta
	for i: int in quante * 2 + 1:
		var k: float = float(i - quante) / quante                                            # -1 prua, 0 albero, 1 poppa
		var giu: float = absf(k)
		var y: float = lerpf(cima.y, n.ponte() + 1.5, giu) - 0.12 * n.alta() * sin(PI * giu)    # un filo appeso fa la pancia
		luci.alone(_punto(n, cima.x * (1.0 - giu * 0.4), y, lerpf(cima.z, 0.47 * signf(k), giu)), 2.6, 1.1 * forza, _colore(i, BORDO))


func _colore(i: int, suo: Color) -> Color:
	return colori[i % colori.size()] if not colori.is_empty() else suo


func _ponte(n: Nave, occhio: Vector3, forza: float, luci: LuciNotte) -> void:
	var quante: int = FILE_FITTE if n.pos.distance_to(occhio) < VICINA else FILE_RADE
	var alto: float = n.ponte() + 0.6
	for i: int in quante:
		var lungo: float = lerpf(-0.44, 0.47, float(i) / (quante - 1))
		var poppa: bool = i == quante - 1
		for lato: float in [-1.0, 1.0]:
			luci.alone(_punto(n, lato * _mezzo(n), alto, lungo), 2.2 if poppa else 1.8, (1.1 if poppa else 0.8) * forza, POPPA if poppa else _colore(i, BORDO))


func _nave(n: Nave, forza: float, luci: LuciNotte) -> void:
	luci.alone(_punto(n, 0.0, n.alta() * 0.9, -0.1), 2.2, 0.8 * forza, ALBERO)
	for lato: float in [-1.0, 1.0]:
		luci.alone(_punto(n, lato * n.larga() * 0.4, n.ponte() + 2.0, 0.1), 1.4, 0.55 * forza, FIANCO)


## metà della larghezza del ponte di volo: lo scafo di una portaerei è più stretto
static func _mezzo(n: Nave) -> float:
	return clampf(n.lunga() * 0.058, 10.0, 15.5)


## x di lato e y in su in metri, lungo in parti della nave: negativo verso prua
static func _punto(n: Nave, x: float, y: float, lungo: float) -> Vector3:
	return n.pos + n.assetto * Vector3(x, y, lungo * n.lunga())
