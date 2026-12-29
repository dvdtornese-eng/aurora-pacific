extends RefCounted
## «Guarda il bersaglio» (Davide, 23/12, come in Ace Combat): finché si tiene il tasto la camera si gira verso il nemico agganciato,
## con l'aereo sempre in vista; un tocco breve è un'occhiata. Il bersaglio è l'ultimo agganciato dal mirino: resta lui anche quando
## esce dal cerchio, finché è vivo. Se non c'è mai stato, il nemico più vicino.
## Ripremuto mentre l'occhiata è ancora aperta (due tocchi) si passa al nemico successivo: da lì il bersaglio lo ha scelto chi
## gioca, e il mirino non lo cambia più finché non cade o non se ne va. Solo occhio: non tocca la simulazione.

const BREVE_S: float = 0.3            ## tenuto meno di così è un'occhiata
const OCCHIATA_S: float = 1.8
const ENTRA_S: float = 0.22
const ESCE_S: float = 0.18
const PORTATA_ARIA: float = 8000.0    ## più lontano non è «il nemico di adesso»
const PORTATA_ALTRI: float = 12000.0
const ALTRI_NEL_GIRO: int = 6         ## fra navi e cose a terra si passa solo per le più vicine: un campo ha decine di baracche
const DIETRO: float = 2.4             ## aperture alari
const DIETRO_MINIMO: float = 24.0
const SOPRA: float = 0.3
const FOV: float = 60.0

var chi: int = -1                     ## id del bersaglio tenuto d'occhio, -1 = nessuno
var quanto: float = 0.0               ## 0..1: quanto la vista ha preso il posto di quella di sempre
var aperta: bool = false
var scelto: bool = false              ## lo ha scelto chi gioca, coi due tocchi

var _giro: PackedInt32Array = []      ## l'ordine in cui si passano, fissato al primo cambio: il più vicino non salta mentre si sfoglia
var _premuto: bool = false
var _da: float = 0.0                  ## da quanto è premuto
var _resta: float = 0.0               ## s che restano all'occhiata


func chiudi() -> void:
	aperta = false
	_premuto = false
	_resta = 0.0
	quanto = 0.0


func azzera() -> void:
	chiudi()
	_lascia()


func _lascia() -> void:
	chi = -1
	scelto = false
	_giro.clear()


static func _nemico(m: Mezzo, io: Aereo) -> bool:
	# gli ordigni in volo non sono bersagli
	return m != io and m.vivo and m.squadra != io.squadra and m.pare_nemico(io) and not m.has_method(&"siluro")


static func trova(p: Partita, id: int) -> Mezzo:
	for lista: Array in [p.aerei, p.navi, p.altri]:
		for m: Mezzo in lista:
			if m.id == id:
				return m
	return null


## chi si guarderebbe premendo adesso, -1 se non c'è nessuno. `tenuto` = il bersaglio di prima, se ne aveva uno
static func scegli(p: Partita, tenuto: int = -1) -> int:
	var io: Aereo = p.giocatore
	if io == null:
		return -1
	if tenuto >= 0:
		var m: Mezzo = trova(p, tenuto)
		if m != null and _nemico(m, io):
			return tenuto
	var meglio: int = -1
	var d2: float = PORTATA_ARIA * PORTATA_ARIA
	for a: Aereo in p.aerei:
		if _nemico(a, io) and not a.a_terra and io.pos.distance_squared_to(a.pos) < d2:
			d2 = io.pos.distance_squared_to(a.pos)
			meglio = a.id
	if meglio >= 0:
		return meglio
	d2 = PORTATA_ALTRI * PORTATA_ALTRI
	for lista: Array in [p.navi, p.altri]:
		for m: Mezzo in lista:
			if _nemico(m, io) and io.pos.distance_squared_to(m.pos) < d2:
				d2 = io.pos.distance_squared_to(m.pos)
				meglio = m.id
	return meglio


## chi si può scegliere, nell'ordine in cui si passa: prima gli aerei in volo, dal più vicino, poi le navi e le cose a terra
static func in_giro(p: Partita) -> PackedInt32Array:
	var io: Aereo = p.giocatore
	var trovati: PackedInt32Array = []
	if io == null:
		return trovati
	for gruppo: Array in [[[p.aerei], PORTATA_ARIA, 1000], [[p.navi, p.altri], PORTATA_ALTRI, ALTRI_NEL_GIRO]]:
		var vicini: Array = []
		for lista: Array in gruppo[0]:
			for m: Mezzo in lista:
				var d: float = io.pos.distance_to(m.pos)
				if _nemico(m, io) and d < float(gruppo[1]) and not (m is Aereo and (m as Aereo).a_terra):
					vicini.append([d, m.id])
		vicini.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		for i: int in mini(vicini.size(), int(gruppo[2])):
			trovati.append(vicini[i][1])
	return trovati


## il nemico dopo quello di adesso, saltando chi nel frattempo è caduto; -1 se non c'è nessuno
func _successivo(p: Partita) -> int:
	if _giro.is_empty() or not _giro.has(chi):
		_giro = in_giro(p)
	var da: int = _giro.find(chi)
	for i: int in _giro.size():
		var id: int = _giro[(da + 1 + i) % _giro.size()]
		var m: Mezzo = trova(p, id)
		if m != null and _nemico(m, p.giocatore):
			return id
	return -1


## il tasto va giù o torna su
func premi(si: bool, p: Partita) -> void:
	if si == _premuto:
		return
	_premuto = si
	if si:
		# il secondo tocco, con l'occhiata del primo ancora aperta, passa al successivo
		var cambia: bool = aperta and _resta > 0.0
		if not cambia:
			_giro.clear()
		var trovato: int = _successivo(p) if cambia else scegli(p, chi)
		if trovato < 0:
			return
		scelto = scelto or (cambia and trovato != chi)
		chi = trovato
		aperta = true
		_da = 0.0
		_resta = 0.0
	elif aperta and _da < BREVE_S:
		_resta = OCCHIATA_S - _da
	else:
		aperta = false


func avanza(p: Partita, delta: float) -> void:
	var io: Aereo = p.giocatore
	if io == null or not io.vivo or p.finita:
		azzera()
		return
	# il mirino sceglie; mentre si guarda non si cambia: lo sguardo non salta da uno all'altro
	var presa: Object = p.get(&"presa")
	if not aperta and not scelto and presa != null and int(presa.get(&"chi")) >= 0:
		chi = int(presa.get(&"chi"))
	if chi >= 0:
		var m: Mezzo = trova(p, chi)
		if m == null or not m.vivo or (scelto and io.pos.distance_to(m.pos) > PORTATA_ALTRI):
			_lascia()
	if aperta:
		_da += delta
		if _resta > 0.0:
			_resta -= delta
			if _resta <= 0.0:
				aperta = false
		if chi < 0:
			aperta = false
	quanto = minf(1.0, quanto + delta / ENTRA_S) if aperta else maxf(0.0, quanto - delta / ESCE_S)


## dietro l'aereo dalla parte opposta al bersaglio, in coordinate di scena: [Transform3D, campo]
func inquadratura(aereo: Vector3, apertura: float, lui: Vector3) -> Array:
	var d: Vector3 = lui - aereo
	var yaw: float = atan2(-d.x, -d.z)
	var lontana: float = maxf(DIETRO_MINIMO, apertura * DIETRO)
	var giro: Basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, clampf(atan2(d.y, maxf(Vector2(d.x, d.z).length(), 1.0)), -1.4, 1.4))
	var occhio: Vector3 = aereo + giro * Vector3(0.0, lontana * SOPRA, lontana)
	var e: Vector3 = lui - occhio
	var sguardo: Basis = Basis(Vector3.UP, atan2(-e.x, -e.z)) * Basis(Vector3.RIGHT, clampf(atan2(e.y, maxf(Vector2(e.x, e.z).length(), 1.0)), -1.45, 1.45))
	return [Transform3D(sguardo, occhio), FOV]
