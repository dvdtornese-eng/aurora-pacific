class_name Coordinatore
extends RefCounted
## Sopra le squadriglie: divide i bersagli, conduce gli attacchi coordinati e le difese. Lui decide DOVE e QUANDO; il tiro
## fine lo fa PilotaIA (chi attacca è `libero`, con il bersaglio assegnato).

enum Piano { NESSUNO, TENAGLIA, ESCA, SUCCESSIONE, MARTELLO, PICCHIATA, SERRA, DISIMPEGNO }
## fasi di un aereo in un attacco
enum Fase { POSTO, VIA, FUORI }

const INTERVALLO: float = 4.0       ## s fra un passaggio di caccia e il successivo [scelta di gioco]
const INTERVALLO_PICCHIATA: float = 5.0   ## s: i picchiatori scendono in fila a circa 5 s (fonti: SBD)
const SGANCIO_SILURO: float = 900.0 ## m: fonti, in media 1370 m e alcuni a 275; scelta di gioco nel mezzo
const SGANCIO_BOMBA: float = 500.0  ## m sopra il bersaglio: SBD 450-750, D3A circa 400 (fonti)

class Azione:
	extends RefCounted
	var squadra: Squadriglia
	var piano: Piano = Piano.NESSUNO
	var bersaglio: int = -1
	var nave_pos: Vector3 = Vector3.ZERO
	var nave_vel: Vector3 = Vector3.ZERO
	var t: float = 0.0
	var t_via: float = -1.0
	var fase: Dictionary[int, int] = {}       ## id aereo → Fase
	var da_quando: Dictionary[int, float] = {}

var azioni: Array[Azione] = []
var eventi: Array[StringName] = []
var automatico: bool = true          ## copertura della coda e disimpegno decisi da sé
var _passi: int = 0
const RAGGIO_VICINI: float = 600.0
const RIFA_VICINI: int = 12
var _vicini: Dictionary[int, Array] = {}
var _da_quanto: int = 0
var _quanti_erano: int = -1


func azione_di(sq: Squadriglia) -> Azione:
	for z: Azione in azioni:
		if z.squadra == sq:
			return z
	var n: Azione = Azione.new()
	n.squadra = sq
	azioni.append(n)
	return n


## un attacco coordinato su un aereo
func attacca(sq: Squadriglia, piano: Piano, chi: int) -> void:
	var z: Azione = azione_di(sq)
	_avvia(z, piano)
	z.bersaglio = chi


## siluri (MARTELLO) o bombe in picchiata su una nave: posizione e velocità di adesso (chi la muove le aggiorna)
func attacca_nave(sq: Squadriglia, piano: Piano, pos: Vector3, vel: Vector3) -> void:
	var z: Azione = azione_di(sq)
	_avvia(z, piano)
	z.nave_pos = pos
	z.nave_vel = vel


func _avvia(z: Azione, piano: Piano) -> void:
	z.piano = piano
	z.t = 0.0
	z.t_via = -1.0
	z.fase.clear()
	z.da_quando.clear()
	z.squadra.stato = Squadriglia.Stato.ATTACCO
	eventi.append(&"attacco_coordinato")


## chi va su chi: a coppie (chi spara e chi copre), senza mettere tutti sullo stesso finché ci sono bersagli liberi.
## `prima` (stessa lunghezza, o vuoto) tiene il bersaglio di prima se non c'è di molto meglio.
static func distribuisci(attaccanti: Array[Aereo], bersagli: Array[Aereo], prima: PackedInt32Array = PackedInt32Array()) -> PackedInt32Array:
	var esito: PackedInt32Array = PackedInt32Array()
	esito.resize(attaccanti.size())
	esito.fill(-1)
	var presi: Dictionary[int, int] = {}
	var i: int = 0
	while i < attaccanti.size():
		var a: Aereo = attaccanti[i]
		var meglio: int = -1
		var costo: float = 1e18
		for b: Aereo in bersagli:
			if not b.vivo or b.squadra == a.squadra:
				continue
			var c: float = (b.pos - a.pos).length() + 100000.0 * presi.get(b.id, 0)
			if i < prima.size() and prima[i] == b.id:
				c -= 500.0
			# chi sta in coda a uno dei nostri viene prima
			for amico: Aereo in attaccanti:
				if Squadriglia.in_coda(b, amico, 800.0):
					c -= 1500.0
					break
			if c < costo:
				costo = c
				meglio = b.id
		if meglio >= 0:
			presi[meglio] = presi.get(meglio, 0) + 1
			esito[i] = meglio
			if i + 1 < attaccanti.size():
				esito[i + 1] = meglio      # il gregario copre il suo capo sullo stesso bersaglio
		i += 2
	return esito


## dà a una squadriglia un gruppo di bersagli: a coppie, ognuna sul suo, e li lascia liberi di combattere
func assegna(sq: Squadriglia, bersagli: Array[Aereo]) -> void:
	var chi: PackedInt32Array = distribuisci(sq.membri, bersagli, sq.bersaglio)
	for i: int in sq.membri.size():
		if sq.membri[i].giocatore:
			continue
		sq.bersaglio[i] = chi[i]
		sq.libero[i] = 1 if chi[i] >= 0 else 0
		sq.comandato[i] = 0
	sq.ordine = Squadriglia.Ordine.ATTACK
	sq.stato = Squadriglia.Stato.ATTACCO


func aggiorna(squadre: Array[Squadriglia], tutti: Array[Aereo], dt: float) -> void:
	_passi += 1
	for sq: Squadriglia in squadre:
		sq.aggiorna(dt, tutti)
	for z: Azione in azioni:
		if z.piano != Piano.NESSUNO and z.squadra.capo != null:
			_conduci(z, tutti, dt)
			z.squadra._istruisci_piloti()
	if automatico and _passi % 30 == 0:
		for sq: Squadriglia in squadre:
			if sq.capo != null:
				_copri_coda(sq, tutti)
				_valuta_disimpegno(sq, tutti)


## la separazione di tutte le squadriglie. Ognuno guarda solo chi gli sta entro 600 m: l'elenco si rifà ogni 12 passi, e in
## 0,2 s nessuno arriva da oltre 600 m ai 500 che contano per Formazione.evita, quindi il risultato è lo stesso
func anticollisione(squadre: Array[Squadriglia], tutti: Array[Aereo]) -> void:
	if _da_quanto <= 0 or _quanti_erano != tutti.size():
		_trova_vicini(tutti)
		_da_quanto = RIFA_VICINI
		_quanti_erano = tutti.size()
	_da_quanto -= 1
	for sq: Squadriglia in squadre:
		for a: Aereo in sq.membri:
			if a.vivo and not a.giocatore:
				var chi: Array[Aereo] = _vicini.get(a.id, tutti)
				if not chi.is_empty():
					Formazione.evita(a, chi, sq.apertura)
				sq._suolo(a)


func _trova_vicini(tutti: Array[Aereo]) -> void:
	var n: int = tutti.size()
	var fila: PackedInt64Array = PackedInt64Array()
	fila.resize(n)
	var liste: Array[PackedInt32Array] = []
	liste.resize(n)
	for i: int in n:
		fila[i] = (int(floorf(tutti[i].pos.x * 16.0)) + 0x10000000) << 12 | i
	fila.sort()
	for s: int in n:
		var i: int = fila[s] & 0xFFF
		var p: Vector3 = tutti[i].pos
		for k: int in range(s + 1, n):
			var j: int = fila[k] & 0xFFF
			var r: Vector3 = tutti[j].pos - p
			if r.x > RAGGIO_VICINI:
				break
			if r.length_squared() < RAGGIO_VICINI * RAGGIO_VICINI:
				liste[i].append(j)
				liste[j].append(i)
	_vicini.clear()
	for i: int in n:
		liste[i].sort()    # stesso ordine di `tutti`: le somme vengono uguali
		var chi: Array[Aereo] = []
		for j: int in liste[i]:
			chi.append(tutti[j])
		_vicini[tutti[i].id] = chi


## un passo del piano di una sola squadriglia, per chi non usa aggiorna()
func conduci(sq: Squadriglia, tutti: Array[Aereo], dt: float) -> void:
	_conduci(azione_di(sq), tutti, dt)
	eventi.clear()


## il piano finisce qui: ognuno combatte da solo
func lascia(sq: Squadriglia) -> void:
	azione_di(sq).piano = Piano.NESSUNO
	eventi.clear()


func _conduci(z: Azione, tutti: Array[Aereo], dt: float) -> void:
	var sq: Squadriglia = z.squadra
	z.t += dt
	match z.piano:
		Piano.SERRA:
			_serra(z, tutti)
			return
		Piano.DISIMPEGNO:
			return
		Piano.MARTELLO:
			_martello(z, dt)
			return
		Piano.PICCHIATA:
			_picchiata(z, dt)
			return
	var b: Aereo = Squadriglia.per_id(tutti, z.bersaglio)
	if b == null or not b.vivo:
		_fine(z)
		return
	var f: Vector3 = Vector3(b.vel.x, 0.0, b.vel.z).normalized()
	var r: Vector3 = f.cross(Vector3.UP)
	var n: int = sq.membri.size()
	var pronti: int = 0
	var in_posto: int = 0
	for i: int in n:
		var a: Aereo = sq.membri[i]
		if a.giocatore:
			continue
		var fase: int = z.fase.get(a.id, Fase.POSTO)
		var gruppo: int = 0 if i < (n + 1) / 2 else 1
		var fianco: float = 70.0 * float(i % maxi(1, (n + 1) / 2))
		if fase == Fase.VIA:
			_via(z, i, b)
			continue
		var punto: Vector3 = b.pos + b.vel * 4.0
		match z.piano:
			Piano.TENAGLIA:
				var lato: float = 1.0 if gruppo == 0 else -1.0
				punto += r * lato * (450.0 + fianco) + Vector3(0.0, 90.0 + 40.0 * gruppo, 0.0) - f * 120.0
			Piano.ESCA:
				if gruppo == 0:
					# l'esca passa davanti e sotto, e tira dritto per farsi inseguire
					punto = b.pos + f * (350.0 + fianco) + r * 60.0 + Vector3(0.0, -60.0, 0.0)
				else:
					punto += -f * (600.0 + fianco) + Vector3(0.0, 380.0, 0.0)
			_:
				punto += -f * (500.0 + 90.0 * i) + Vector3(0.0, 450.0 + 25.0 * i, 0.0)
		sq.comandato[i] = 1
		sq.libero[i] = 0
		_vai(a, punto, b.vel, sq)
		a.intento.nota = &"esca" if z.piano == Piano.ESCA and gruppo == 0 else &"posizionamento"
		a.intento.bersaglio = b.id
		pronti += 1
		if (punto - a.pos).length() < 200.0:
			in_posto += 1
	if z.t_via < 0.0:
		var scatta: bool = false
		match z.piano:
			Piano.TENAGLIA: scatta = in_posto == pronti or z.t > 30.0
			Piano.SUCCESSIONE: scatta = in_posto >= 1 or z.t > 30.0
			Piano.ESCA:
				# il cacciatore parte quando il nemico punta l'esca (o dopo 20 s)
				for i: int in (n + 1) / 2:
					var e: Vector3 = sq.membri[i].pos - b.pos
					if z.t > 6.0 and e.length() < 700.0 and b.avanti().dot(e) > 0.93 * e.length():
						scatta = true
				scatta = scatta or z.t > 20.0
		if scatta:
			z.t_via = z.t
			eventi.append(&"via")
		return
	for i: int in n:
		var a: Aereo = sq.membri[i]
		if a.giocatore or z.fase.get(a.id, Fase.POSTO) == Fase.VIA:
			continue
		var gruppo: int = 0 if i < (n + 1) / 2 else 1
		var parte: bool = false
		match z.piano:
			Piano.TENAGLIA: parte = z.fase.get(a.id, Fase.POSTO) == Fase.POSTO
			Piano.ESCA: parte = gruppo == 1 and z.fase.get(a.id, Fase.POSTO) == Fase.POSTO
			Piano.SUCCESSIONE:
				var quando: float = z.da_quando.get(a.id, z.t_via + INTERVALLO * i)
				parte = z.t >= quando
		if parte:
			z.fase[a.id] = Fase.VIA
			z.da_quando[a.id] = z.t
			sq.comandato[i] = 0
			sq.libero[i] = 1
			sq.bersaglio[i] = b.id
			eventi.append(&"passaggio")


func _via(z: Azione, i: int, b: Aereo) -> void:
	var sq: Squadriglia = z.squadra
	var a: Aereo = sq.membri[i]
	# il passaggio dall'alto finisce sotto o dopo il bersaglio: si risale e ci si rimette in coda
	if z.piano == Piano.SUCCESSIONE and z.t - z.da_quando[a.id] > 3.0:
		var d: Vector3 = b.pos - a.pos
		if a.pos.y < b.pos.y - 30.0 or (d.length() < 120.0) or z.t - z.da_quando[a.id] > 16.0:
			z.fase[a.id] = Fase.POSTO
			z.da_quando[a.id] = z.t + INTERVALLO * sq.membri.size()
			sq.libero[i] = 0
			sq.comandato[i] = 1


func _vai(a: Aereo, punto: Vector3, vel_punto: Vector3, sq: Squadriglia) -> void:
	var d: Vector3 = punto - a.pos
	var l: float = d.length()
	var passo: Vector3 = vel_punto * 3.0 + d
	a.intento.dir = passo.normalized() if passo.length_squared() > 1.0 else a.avanti()
	# la manetta guarda quanto il punto è avanti (o già superato), non solo quanto è lontano
	# e chi è ancora lontano scende forte: la quota si spende per arrivare presto, non per planare
	var massima: float = VoloLontano.vel_limite(a.tipo) if l > 500.0 else sq.vel_max
	a.intento.vel = clampf(vel_punto.length() + clampf(a.avanti().dot(d) * 0.15, -15.0, 80.0 if l > 500.0 else 45.0), sq.vel_min, massima)
	a.intento.virata_max = 1.2
	a.intento.bancata = NAN
	a.intento.ali_livellate = false
	a.intento.fuoco = false


# siluranti dai due lati della prua, a pelo d'acqua, sgancio insieme: la nave non può virare bene per nessuno dei due
func _martello(z: Azione, dt: float) -> void:
	var sq: Squadriglia = z.squadra
	z.nave_pos += z.nave_vel * dt
	var f: Vector3 = Vector3(z.nave_vel.x, 0.0, z.nave_vel.z)
	f = f.normalized() if f.length_squared() > 0.1 else Vector3.FORWARD
	var r: Vector3 = f.cross(Vector3.UP)
	var n: int = sq.membri.size()
	var in_posto: int = 0
	var fermi: int = 0
	for i: int in n:
		var a: Aereo = sq.membri[i]
		if a.giocatore:
			continue
		sq.comandato[i] = 1
		sq.libero[i] = 0
		var lato: float = 1.0 if i % 2 == 0 else -1.0
		var fascia: float = 60.0 * float(i / 2)
		var fase: int = z.fase.get(a.id, Fase.POSTO)
		var punto: Vector3 = z.nave_pos + f * (1300.0 - fascia) + r * lato * (1300.0 + fascia)
		punto.y = 40.0
		var it: Intento = a.intento
		it.fuoco = false
		if fase == Fase.POSTO:
			# se il proprio lato è oltre la nave, si passa avanti alla prua, fuori dal tiro, non sopra
			if (a.pos - z.nave_pos).dot(r) * lato < 0.0:
				punto = z.nave_pos + f * (2400.0 - fascia) + r * lato * (900.0 + fascia) + Vector3(0.0, 120.0 + fascia, 0.0)
			_vai(a, punto, z.nave_vel, sq)
			it.nota = &"martello_posto"
			fermi += 1
			if Vector2(punto.x - a.pos.x, punto.z - a.pos.z).length() < 300.0:
				in_posto += 1
		elif fase == Fase.VIA:
			var d: Vector3 = z.nave_pos - a.pos
			var mira: Vector3 = d + z.nave_vel * (Vector2(d.x, d.z).length() / 100.0)
			mira.y = 30.0 - a.pos.y
			_vai(a, a.pos + mira, Vector3.ZERO, sq)
			it.vel = 90.0
			it.nota = &"martello_corsa"
			if Vector2(d.x, d.z).length() < SGANCIO_SILURO:
				z.fase[a.id] = Fase.FUORI
				z.da_quando[a.id] = z.t
				eventi.append(&"siluro")
		else:
			var via: Vector3 = a.pos - z.nave_pos
			via.y = 0.0
			it.dir = (via.normalized() + Vector3(0.0, 0.12, 0.0)).normalized()
			it.vel = sq.vel_max
			it.nota = &"disimpegno"
	if z.t_via < 0.0 and (in_posto == fermi or z.t > 120.0):
		z.t_via = z.t
		for i: int in n:
			z.fase[sq.membri[i].id] = Fase.VIA
		eventi.append(&"via")


# picchiata in colonna: in alto fino sopra la nave, poi giù uno alla volta
func _picchiata(z: Azione, dt: float) -> void:
	var sq: Squadriglia = z.squadra
	z.nave_pos += z.nave_vel * dt
	var n: int = sq.membri.size()
	for i: int in n:
		var a: Aereo = sq.membri[i]
		if a.giocatore:
			continue
		var fase: int = z.fase.get(a.id, Fase.POSTO)
		var d: Vector3 = z.nave_pos - a.pos
		var piano: float = Vector2(d.x, d.z).length()
		var it: Intento = a.intento
		if fase == Fase.POSTO:
			if z.t_via < 0.0 and i == 0 and (piano < 700.0 or z.t > 90.0):
				z.t_via = z.t
				eventi.append(&"via")
			if z.t_via >= 0.0 and z.t >= z.t_via + INTERVALLO_PICCHIATA * i and (piano < 900.0 or z.t > z.t_via + INTERVALLO_PICCHIATA * i + 12.0):
				z.fase[a.id] = Fase.VIA
				eventi.append(&"picchiata")
				continue
			if i == 0 or z.t_via >= 0.0:
				sq.comandato[i] = 1
				var punto: Vector3 = z.nave_pos + Vector3(0.0, a.pos.y - z.nave_pos.y, 0.0)
				_vai(a, punto, z.nave_vel, sq)
				it.vel = sq.vel_crociera
				it.nota = &"avvicinamento"
		elif fase == Fase.VIA:
			sq.comandato[i] = 1
			var mira: Vector3 = d + z.nave_vel * (d.length() / 120.0)
			it.dir = mira.normalized()
			it.vel = 120.0
			it.freni_picchiata = it.dir.y < -0.7
			it.virata_max = 1.5
			it.bancata = NAN
			it.ali_livellate = false
			it.nota = &"picchiata"
			if a.pos.y - z.nave_pos.y < SGANCIO_BOMBA:
				z.fase[a.id] = Fase.FUORI
				eventi.append(&"bomba")
		else:
			sq.comandato[i] = 1
			var via: Vector3 = Vector3(a.vel.x, 0.0, a.vel.z).normalized()
			it.dir = (via + Vector3(0.0, 0.25 if a.pos.y < 300.0 else 0.05, 0.0)).normalized()
			it.vel = sq.vel_max
			it.virata_max = 1.8
			it.nota = &"disimpegno"


# i bombardieri serrano e uniscono il fuoco sull'attaccante più vicino al centro della formazione
func _serra(z: Azione, tutti: Array[Aereo]) -> void:
	var sq: Squadriglia = z.squadra
	var c: Vector3 = Vector3.ZERO
	for a: Aereo in sq.membri:
		c += a.pos
	c /= float(sq.membri.size())
	var minaccia: Aereo = null
	var dm: float = 1100.0
	for o: Aereo in tutti:
		if o.vivo and o.squadra != sq.capo.squadra and (o.pos - c).length() < dm:
			dm = (o.pos - c).length()
			minaccia = o
	sq.serra += ((0.72 if minaccia != null else 1.0) - sq.serra) * 0.01
	for a: Aereo in sq.membri:
		a.intento.bersaglio = minaccia.id if minaccia != null else -1
		a.intento.fuoco = minaccia != null and (minaccia.pos - a.pos).length() < 600.0


## bombardieri (e chiunque debba stare unito): serrare e difendersi insieme
func difendi_serrati(sq: Squadriglia) -> void:
	var z: Azione = azione_di(sq)
	z.piano = Piano.SERRA
	eventi.append(&"serrate")


func _fine(z: Azione) -> void:
	z.piano = Piano.NESSUNO
	for i: int in z.squadra.membri.size():
		z.squadra.comandato[i] = 0
		z.squadra.libero[i] = 0
		z.squadra.bersaglio[i] = -1
	z.squadra.stato = Squadriglia.Stato.RICONGIUNGIMENTO
	eventi.append(&"attacco_finito")


# un nemico in coda a uno dei nostri: ci va il compagno di coppia (se libero di andare), se no il più vicino
func _copri_coda(sq: Squadriglia, tutti: Array[Aereo]) -> void:
	# durante un piano coordinato comanda il piano (l'esca DEVE avere il nemico in coda)
	if azione_di(sq).piano != Piano.NESSUNO or sq.ordine == Squadriglia.Ordine.FORM_UP or sq.ordine == Squadriglia.Ordine.GO_HOME or sq.tesse():
		return
	for i: int in sq.membri.size():
		var a: Aereo = sq.membri[i]
		if a.ruolo != &"caccia":
			continue
		for o: Aereo in tutti:
			if not o.vivo or o.squadra == a.squadra or not Squadriglia.in_coda(o, a, 600.0):
				continue
			var j: int = -1
			var c: Aereo = sq.compagno(i)
			if c != null and not c.giocatore:
				j = i ^ 1
			else:
				var dm: float = 1e18
				for k: int in sq.membri.size():
					if k != i and not sq.membri[k].giocatore and (sq.membri[k].pos - o.pos).length() < dm:
						dm = (sq.membri[k].pos - o.pos).length()
						j = k
			if j >= 0 and sq.bersaglio[j] != o.id:
				sq.bersaglio[j] = o.id
				sq.libero[j] = 1
				sq.comandato[j] = 0
				sq.eventi.append(&"copertura_coda")
			return


## un compagno colpito: il suo compagno di coppia va su chi ha sparato
func colpito(sq: Squadriglia, id: int, da: int) -> void:
	for i: int in sq.membri.size():
		if sq.membri[i].id != id:
			continue
		var c: Aereo = sq.compagno(i)
		if c != null and not c.giocatore and sq.ordine != Squadriglia.Ordine.FORM_UP:
			sq.bersaglio[i ^ 1] = da
			sq.libero[i ^ 1] = 1
		sq.eventi.append(&"compagno_colpito")


# squadra in svantaggio (ne restano meno di metà, o i nemici lì attorno sono più del doppio dei NOSTRI lì attorno, non della sola
# squadriglia: in una battaglia grande altrimenti scappavano tutti e due gli schieramenti): segnale e via verso casa
func _valuta_disimpegno(sq: Squadriglia, tutti: Array[Aereo]) -> void:
	if sq.del_giocatore or sq.stato == Squadriglia.Stato.RIENTRO:
		return
	var vicini: int = 0
	var nostri: int = 0
	for o: Aereo in tutti:
		if o.vivo and o.ruolo == &"caccia" and (o.pos - sq.capo.pos).length_squared() < 1500.0 * 1500.0:
			if o.squadra == sq.capo.squadra:
				nostri += 1
			else:
				vicini += 1
	nostri = maxi(nostri, sq.membri.size())
	var perse: bool = sq.iniziali >= 3 and sq.membri.size() * 2 <= sq.iniziali
	if vicini == 0 or not (perse or vicini > nostri * 2):
		return
	azione_di(sq).piano = Piano.DISIMPEGNO
	sq.ordina(Squadriglia.Ordine.GO_HOME, tutti)
	sq.eventi.append(&"disimpegno")
	eventi.append(&"disimpegno")
