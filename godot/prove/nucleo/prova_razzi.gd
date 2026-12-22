extends "res://prove/nucleo/base_battaglia.gd"
## I razzi sotto le ali: partono a coppie, corrono, trovano ciò che sta nel mirino, e tre a segno valgono una bomba.

const NAVE: Array = [0, 0, -1500]


## chi gioca a 500 m di quota, una nave ferma 1500 m davanti, il muso girato `fuori` radianti di lato rispetto a lei
func _in_picchiata(fuori: float, resiste: int = 3) -> Battaglia:
	var m: Dictionary = _missione([], {"navi": [{"id": "x", "tipo": "fubuki", "classe": "cacciatorpediniere", "parte": "giappone", "pos": NAVE,
		"rotta": 90, "nodi": 0, "resiste": resiste, "compito": {"tipo": "naviga", "schiva_m": 0}}]})
	m["giocatore"]["carico"] = "razzi_x8"
	m["giocatore"]["pos"] = [0, 500, 0]
	var b: Battaglia = _apri(m)
	var via: Vector3 = (Vector3(NAVE[0], NAVE[1], NAVE[2]) - b.giocatore.pos).normalized().rotated(Vector3.UP, fuori)
	b.giocatore.metti(b.giocatore.pos, via, 130.0)
	return b


## tocca lo sgancio `volte` volte, una ogni mezzo secondo, poi aspetta; il muso resta dov'era
func _spara(b: Battaglia, volte: int, dopo: float = 4.0) -> Array[Evento]:
	var tutti: Array[Evento] = []
	var c: ComandiVolo = ComandiVolo.new()
	var via: Vector3 = b.giocatore.avanti()
	for i: int in volte * 30 + int(dopo * 60.0):
		c.sgancio = i < volte * 30 and i % 30 < 5
		b.giocatore.metti(Vector3(0, 500, 0), via, 130.0)
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		tutti.append_array(b.eventi)
	return tutti


func prova_partono_a_coppie() -> void:
	var b: Battaglia = _in_picchiata(0.0)
	uguale([b.giocatore.carico_rimasto, b.giocatore.appeso], [8, &"razzo_127"], "otto sotto le ali")
	var c: ComandiVolo = ComandiVolo.new()
	c.sgancio = true
	b.passo(c)
	uguale([b.giocatore.carico_rimasto, b.ordigni.size()], [6, 2], "un tocco, due razzi")
	var lati: Array = b.ordigni.map(func(o: Ordigno) -> float: return signf((o.pos - b.giocatore.pos).dot(b.giocatore.destra())))
	lati.sort()
	uguale(lati, [-1.0, 1.0], "uno per ala")
	b.passo(c)
	uguale(b.giocatore.carico_rimasto, 6, "tenendo premuto non se ne vanno tutti")
	b = _in_picchiata(0.6)
	var e: Array[Evento] = _spara(b, 5)
	uguale([_quanti(e, Evento.Tipo.SGANCIO, &"razzo"), b.giocatore.carico_rimasto], [8, 0], "quattro tocchi, otto razzi, il quinto è a vuoto")


func prova_corre_piu_di_una_bomba() -> void:
	var b: Battaglia = _in_picchiata(0.6)
	var c: ComandiVolo = ComandiVolo.new()
	c.sgancio = true
	b.passo(c)
	var o: Ordigno = b.ordigni[0]
	var da: Vector3 = o.pos
	var svelto: float = 0.0
	var passi: int = 0
	while b.ordigni.has(o) and passi < 600:
		b.passo(c)
		passi += 1
		svelto = maxf(svelto, o.vel.length())
		if passi == 90:
			vicino(Ordigno.tempo_di_razzo(o.tipo, 130.0, o.pos.distance_to(da)), 1.5, 0.05, "il conto dice quando arriva")
	verifica(svelto > 500.0 and svelto < 620.0, "a fine spinta va a %.0f m/s" % svelto)
	verifica(passi < 240, "in fondo in %.1f s" % (passi / 60.0))


func prova_trova_la_nave_nel_mirino() -> void:
	for fuori: float in [0.0, 0.05, -0.05]:
		var b: Battaglia = _in_picchiata(fuori)
		uguale(_quanti(_spara(b, 1), Evento.Tipo.SCOPPIO_BOMBA, &"nave"), 2, "muso fuori di %.1f gradi: tutti e due a segno" % rad_to_deg(fuori))
	var lontano: Battaglia = _in_picchiata(0.2)
	uguale(_quanti(_spara(lontano, 1), Evento.Tipo.SCOPPIO_BOMBA, &"nave"), 0, "undici gradi fuori non li aiuta nessuno")


func prova_tre_valgono_una_bomba() -> void:
	var b: Battaglia = _in_picchiata(0.0, 2)
	var n: Nave = b.per_nave[&"x"]
	_spara(b, 1)
	uguale([n.razzi, n.bombe], [2, 0], "due la graffiano")
	_spara(b, 1)
	uguale([n.razzi, n.bombe, n.affonda], [4, 1, false], "il terzo vale una bomba")
	var e: Array[Evento] = _spara(b, 1)
	uguale([n.razzi, n.bombe, n.affonda], [6, 2, true], "sei affondano chi ne regge due")
	uguale(_quanti(e, Evento.Tipo.NAVE_AFFONDA), 1, "una volta sola")


func prova_stessa_partita_due_volte() -> void:
	var prima: Battaglia = _in_picchiata(0.03)
	var c: ComandiVolo = ComandiVolo.new()
	c.sgancio = true
	for i: int in 20:
		prima.passo(c)
		prima.passo_n += 1
	var copia: Battaglia = Copia.di(prima) as Battaglia
	for i: int in 60:
		for b: Battaglia in [prima, copia]:
			b.passo(c)
			b.passo_n += 1
	uguale(copia.ordigni.map(func(o: Ordigno) -> Vector3: return o.pos), prima.ordigni.map(func(o: Ordigno) -> Vector3: return o.pos), "la giocata migliore li rivede uguali")
