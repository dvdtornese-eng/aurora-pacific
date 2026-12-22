class_name Insieme
extends RefCounted
## Combattere in squadra. Chi attacca «insieme» prende posto e parte a un segnale (i piani del Coordinatore), poi ognuno combatte il
## suo; chi «tesse» e si trova un nemico in coda incrocia le rotte col compagno, così ognuno copre le spalle dell'altro (la
## tessitura di Thach, usata dai Wildcat a Midway). Lo chiede la missione nel compito; senza, ognuno fa per sé.

## l'esca non c'è apposta: misurata, fa perdere più aerei di quanti ne abbatte (docs/godot/g1/volo-ia, «Attacchi in squadra»)
const PIANI: Dictionary[String, Coordinatore.Piano] = {"tenaglia": Coordinatore.Piano.TENAGLIA, "successione": Coordinatore.Piano.SUCCESSIONE}
const TROPPO_VICINO: float = 900.0      ## m: sotto, non c'è più il tempo di prendere posto [scelta di gioco]
const PRENDI_POSTO: float = 4500.0      ## m: più lontano si vola in formazione verso di lui [scelta di gioco]
const IN_CODA: float = 800.0            ## m: un nemico in coda a questa distanza rompe il piano, o fa cominciare la tessitura
const TREGUA: float = 8.0               ## s senza nemici vicini: si smette di tessere


## conduce l'attacco coordinato. Falso quando ognuno deve combattere da solo: finito il piano, in contatto, o mai chiesto
static func attacca(b: Battaglia, g: GruppoMissione, prede: Array[Aereo], dt: float) -> bool:
	var sq: Squadriglia = g.sq
	var piano: Coordinatore.Piano = PIANI.get(g.compito.get("insieme", ""), Coordinatore.Piano.NESSUNO)
	if piano == Coordinatore.Piano.NESSUNO or sq.membri.size() < 2 or prede.is_empty():
		return _sciogli(b, g)
	var z: Coordinatore.Azione = b.coordinatore.azione_di(sq)
	if z.piano == Coordinatore.Piano.NESSUNO:
		var chi: Aereo = null
		var lontano: float = INF
		for o: Aereo in prede:
			var d: float = (o.pos - sq.capo.pos).length()
			if d < lontano:
				lontano = d
				chi = o
		if lontano < TROPPO_VICINO:
			return _sciogli(b, g)
		if lontano > PRENDI_POSTO:
			for i: int in sq.membri.size():
				g.libera(i, 0)
			sq.meta = chi.pos
			sq.ha_meta = true
			return true
		b.coordinatore.attacca(sq, piano, chi.id)
		g.colpi_prima = _colpi(sq)
	b.coordinatore.conduci(sq, b.aerei, dt)
	if z.piano == Coordinatore.Piano.NESSUNO or _colpi(sq) > g.colpi_prima:
		return _sciogli(b, g)
	# tutti partiti (la tenaglia insieme, la successione uno alla volta): da qui ognuno combatte il suo
	var partiti: int = 0
	for a: Aereo in sq.membri:
		partiti += int(z.da_quando.has(a.id))
	if z.t_via >= 0.0 and (piano == Coordinatore.Piano.TENAGLIA or partiti == sq.membri.size()):
		return _sciogli(b, g)
	for a: Aereo in sq.membri:
		if _in_coda(b, a) != null:
			return _sciogli(b, g)
	return true


static func _sciogli(b: Battaglia, g: GruppoMissione) -> bool:
	g.sciolti = true
	if g.compito.has("insieme"):
		b.coordinatore.lascia(g.sq)
	return false


static func _colpi(sq: Squadriglia) -> int:
	var n: int = 0
	for a: Aereo in sq.membri:
		n += (a.danni as Danni).colpi_presi
	return n


static func _in_coda(b: Battaglia, a: Aereo) -> Aereo:
	for o: Aereo in b.aerei:
		if o.vivo and o.squadra != a.squadra and Squadriglia.in_coda(o, a, IN_CODA):
			return o
	return null


## vero finché il gruppo tesse: allora nessun altro compito lo guida
static func tesse(b: Battaglia, g: GruppoMissione, dt: float) -> bool:
	var sq: Squadriglia = g.sq
	if sq.tesse():
		var vicini: bool = false
		for o: Aereo in b.aerei:
			if o.vivo and o.squadra != g.squadra and (o.pos - sq.capo.pos).length_squared() < 1400.0 * 1400.0:
				vicini = true
				break
		g.tregua = 0.0 if vicini else g.tregua + dt
		if g.tregua < TREGUA and sq.membri.size() >= 2:
			return true
		sq.smetti_di_tessere()
		for i: int in sq.membri.size():
			g.libera(i, 0)
		return false
	if sq.membri.size() < 2 or b.passo_n % Compiti.GUARDA != sq.capo.id % Compiti.GUARDA:
		return false
	for a: Aereo in sq.membri:
		if _in_coda(b, a) != null:
			var rif: Aereo = b.primo_di(StringName(g.compito.get("gruppo", "")))
			sq.tessi(rif.vel if rif != null else sq.capo.vel)
			for i: int in sq.membri.size():
				g.libera(i, 2)
			g.tregua = 0.0
			return true
	return false
