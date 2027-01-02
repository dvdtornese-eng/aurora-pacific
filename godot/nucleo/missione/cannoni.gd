class_name Cannoni
extends RefCounted
## I cannoni di bordo che tirano su un'altra nave (azione «cannoneggia», formato 20): la vampa sulla torre che guarda il bersaglio
## (SALVA_NAVE) e, dopo il volo delle granate, una fila di colonne d'acqua attorno a lui (SCOPPIO_BOMBA «mare»). In una missione
## scritta non fanno danno: quando un colpo va a segno lo dice lei con «colpisci», così chi gioca non perde una nave per caso. Fanno danno
## da soli quelli delle navi che si comandano da sé (`tira_danno`, lo mette Flotta).

const VEL_GRANATA: float = 480.0       ## m/s, media di un tiro teso a queste distanze [DA VERIFICARE]
const LARGA: float = 60.0              ## m fra una colonna e l'altra della stessa salva [scelta di gioco]
const VICINO: float = 60.0             ## m dalla fiancata: più vicino di così sembrerebbe un colpo a segno
## per classe: calibro in mm, granate per salva, forza della vampa e della colonna d'acqua
const PEZZI: Dictionary[StringName, Array] = {
	&"corazzata": [&"356", 4, 2.0, 1.9],
	&"incrociatore": [&"203", 3, 1.4, 1.35],
	&"cacciatorpediniere": [&"127", 2, 0.8, 0.7],
}
## (30/12) i cannoni lungo i ponti delle portaerei: a turno, uno per volta, e non affondano nessuno. Le granate piccole alzano uno schizzo, non una colonna
const PORTAEREI: Array = [&"127", 1, 0.8, 0.0]
const PEZZI_PORTAEREI: int = 8         ## da quanti posti lungo la nave sparano a turno
const ALTRI: Array = [&"127", 1, 0.6, 0.6]


static func ordina(n: Nave, contro: Nave, ogni_s: float, errore_m: float, t: float, caso: Caso, in_aria: bool = false) -> void:
	n.tira_a = contro.id if contro != null else -1
	n.tira_ogni = ogni_s
	n.tira_errore = errore_m
	n.tira_quando = t + caso.tra(0.1, 0.6) * ogni_s
	n.tira_da_prima = in_aria


static func passo(b: Battaglia, n: Nave) -> void:
	var t: float = b.secondi()
	while not n.granate_quando.is_empty() and n.granate_quando[0] <= t:
		var e: Evento
		if n.classe == &"portaerei":
			e = b.evento(Evento.Tipo.COLPO_MARE, n.granate_dove[0], -1, n.id)
			e.forza = 127.0
		else:
			e = b.evento(Evento.Tipo.SCOPPIO_BOMBA, n.granate_dove[0], -1, n.id)
			e.nome = &"mare"
			e.forza = _pezzi(n)[3]
		e.arma = _arma(n)
		n.granate_quando.remove_at(0)
		n.granate_dove.remove_at(0)
	if n.a_segno_su >= 0 and t >= n.a_segno_a:
		var presa: Nave = b.mezzo(n.a_segno_su) as Nave
		n.a_segno_su = -1
		if presa != null and presa.vivo and not presa.affonda:
			b.colpisci(presa.nome, n.id)
	if n.tira_a < 0 or not (t >= n.tira_quando or n.tira_da_prima) or not n.vivo or n.affonda:
		return
	var a: Nave = null
	for x: Nave in b.navi:
		if x.id == n.tira_a and x.vivo and not x.affonda:
			a = x
	if a != null and n.tira_da_prima:
		_da_prima(b, n, a, t)
	elif a != null:
		n.tira_quando = t + n.tira_ogni * b.caso.tra(0.8, 1.2)
		_salva(b, n, a, t)


## chi sparava già prima che si guardasse («in_aria»): le salve partite prima cadono adesso, una ogni «ogni_s», finché non arriva la prima vera
static func _da_prima(b: Battaglia, n: Nave, a: Nave, t: float) -> void:
	n.tira_da_prima = false
	var volo: float = _piano(a.pos - n.pos).length() / VEL_GRANATA
	var quando: float = b.caso.tra(0.2, 0.3 * n.tira_ogni)
	while quando < volo:
		_cade(b, n, a, t, quando)
		quando += n.tira_ogni * b.caso.tra(0.8, 1.2)


static func _piano(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)


static func _pezzi(n: Nave) -> Array:
	return PORTAEREI if n.classe == &"portaerei" else PEZZI.get(n.classe, ALTRI)


static func _salva(b: Battaglia, n: Nave, a: Nave, t: float) -> void:
	var p: Array = _pezzi(n)
	var via: Vector3 = _piano(a.pos - n.pos)
	var lontano: float = via.length()
	if lontano < 1.0:
		return
	via /= lontano
	var volo: float = lontano / VEL_GRANATA
	var bocca: Vector3 = _bocca(n, a, t)
	var e: Evento = b.evento(Evento.Tipo.SALVA_NAVE, bocca, n.id)
	e.nome = p[0]
	e.verso = (via + Vector3.UP * 0.18).normalized()
	e.vel = n.vel
	e.forza = p[2]
	_cade(b, n, a, t, volo)
	if n.tira_danno > 0.0 and n.a_segno_su < 0 and b.caso.numero() < n.tira_danno * clampf(n.tira_bene / lontano, 0.3, 1.5):
		n.a_segno_su = a.id
		n.a_segno_a = t + volo
		_in_volo(b, n, bocca, a.pos + a.vel * volo + Vector3(0.0, a.ponte(), 0.0), volo, volo)     # anche quella che lo prende si vede arrivare


## da dove parte il colpo: la torre che guarda il bersaglio; sulle portaerei la fiancata, un cannone dopo l'altro
static func _bocca(n: Nave, a: Nave, t: float) -> Vector3:
	if n.classe == &"portaerei":
		var posto: float = (float(roundi(t / n.tira_ogni) % PEZZI_PORTAEREI) + 0.5) / float(PEZZI_PORTAEREI)
		return n.pos + n.assetto * Vector3(n.larga() * (0.45 if n.dentro(a.pos).x > 0.0 else -0.45), n.ponte() - 2.0, lerpf(-0.42, 0.42, posto) * n.lunga())
	var a_prua: bool = n.dentro(a.pos).z < 0.0
	return n.pos + n.assetto * Vector3(0.0, n.ponte() + 5.0, n.lunga() * (-0.27 if a_prua else 0.27)) + _piano(a.pos - n.pos).normalized() * 12.0


static func _arma(n: Nave) -> StringName:
	return StringName("granata_" + String(_pezzi(n)[0]))


## la granata da `bocca` a `dove` in `tutto` secondi, quando gliene mancano `mancano`: chi disegna la vede dov'è adesso (è solo da
## vedere: non tira a sorte e non cambia la partita)
static func _in_volo(b: Battaglia, n: Nave, bocca: Vector3, dove: Vector3, tutto: float, mancano: float) -> void:
	var va: Vector3 = (dove - bocca) / maxf(tutto, 0.1)
	var e: Evento = b.evento(Evento.Tipo.GRANATA, dove - va * mancano, n.id, n.id)
	e.vel = va
	e.verso = va.normalized()
	e.forza = mancano
	e.arma = _arma(n)


## fra `volo` secondi, una fila di colonne d'acqua attorno ad `a`
static func _cade(b: Battaglia, n: Nave, a: Nave, t: float, volo: float) -> void:
	var p: Array = _pezzi(n)
	var via: Vector3 = _piano(a.pos - n.pos).normalized()
	var bocca: Vector3 = _bocca(n, a, t)
	# la rosa cade attorno a dove sarà il bersaglio: corta, lunga o di lato, mai sullo scafo
	var fuori: float = a.lunga() * 0.5 + VICINO
	var giro: float = b.caso.tra(0.0, Numeri.DUE_PI)
	var quanto: float = b.caso.tra(0.35, 1.0) * n.tira_errore
	var centro: Vector3 = _piano(a.pos + a.vel * volo) + Vector3(Numeri.coseno(giro), 0.0, Numeri.sen(giro)) * (fuori + quanto)
	for i: int in int(p[1]):
		var scarto: float = (float(i) - 0.5 * (int(p[1]) - 1)) * LARGA
		var dove: Vector3 = centro + via * scarto + Vector3(b.caso.tra(-14.0, 14.0), 0.0, b.caso.tra(-14.0, 14.0))
		n.granate_dove.append(dove)
		n.granate_quando.append(t + volo + 0.12 * i)
		# la colonna d'acqua ha la sua causa: la granata che si vede volare dalla nave fin lì
		var tutto: float = _piano(a.pos - n.pos).length() / VEL_GRANATA
		_in_volo(b, n, bocca, dove, maxf(tutto, volo + 0.12 * i), volo + 0.12 * i)
