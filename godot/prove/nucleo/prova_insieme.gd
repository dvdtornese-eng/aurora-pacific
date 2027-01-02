extends "res://prove/nucleo/base_battaglia.gd"
## Combattere in squadra: i piani d'attacco («insieme»), la difesa a due («tesse») e la quota delle pattuglie.
## Quanto rendono è misurato in docs/godot/g1/volo-ia (24 battaglie per caso): qui si prova che succeda ciò che promettono.


func _agguato(insieme: String, seme: int = 1) -> Battaglia:
	var c: Dictionary = {"tipo": "attacca", "gruppi": ["n"], "stile": "duello"}
	if insieme != "":
		c["insieme"] = insieme
	return _apri(_missione([
			_gruppo("g", "f4f", "usa", 4, [-8000, 3100, -5700], 340, c, {"formazione": "sezione", "esperienza": "veterano"}),
			_gruppo("n", "a6m", "giappone", 4, [-9000, 2500, -8000], 0, {"tipo": "rotta", "punti": [[-9000, 2500, -90000]], "poi": "gira"})]), seme)


func _inseguiti(tesse: bool, seme: int = 1, altri: Dictionary = {}) -> Battaglia:
	var c: Dictionary = {"tipo": "rotta", "punti": [[-9000, 2500, -90000]], "poi": "gira"}
	if tesse:
		c["tesse"] = true
	c.merge(altri, true)
	return _apri(_missione([
			_gruppo("g", "f4f", "usa", 4, [-9000, 2500, -8000], 0, c, {"formazione": "sezione", "esperienza": "veterano", "velocita": 95}),
			_gruppo("n", "a6m", "giappone", 4, [-8900, 2900, -6900], 0, {"tipo": "attacca", "gruppi": ["g"], "stile": "duello"}, {"velocita": 95})]), seme)


## la tenaglia prende posto dai due lati, poi scioglie e ognuno combatte
func prova_la_tenaglia_arriva_dai_due_lati() -> void:
	var b: Battaglia = _agguato("tenaglia")
	var g: GruppoMissione = b.gruppi[&"g"]
	var largo: float = 0.0
	var quando: float = -1.0
	for k: int in 60 * 60:
		_vola(b, 0.017)
		if g.sciolti:
			quando = k / 60.0
			break
		var preda: Aereo = b.aereo_di(b.coordinatore.azione_di(g.sq).bersaglio)
		if preda == null or g.membri.size() < 4:
			continue
		var destra: Vector3 = Vector3(preda.vel.x, 0.0, preda.vel.z).normalized().cross(Vector3.UP)
		var lati: Array[float] = []
		for a: Aereo in g.membri:
			lati.append((a.pos - preda.pos).dot(destra))
		largo = maxf(largo, minf(lati[0], lati[1]) - maxf(lati[2], lati[3]))
	nota("fra le due coppie %.0f m di lato, sciolti dopo %.0f s" % [largo, quando])
	verifica(largo > 200.0, "le due coppie si allargano ai due lati (%.0f m)" % largo)
	verifica(quando > 3.0 and quando < 45.0, "poi ognuno combatte da sé (%.0f s)" % quando)
	var e: Array[Evento] = _vola(b, 90.0)
	verifica(b.gruppi[&"n"].vivi() < 4, "e l'attacco arriva davvero: %d nemici su 4 ancora in volo, %d eventi" % [b.gruppi[&"n"].vivi(), e.size()])


## nessun piano lascia aerei fermi al loro posto per sempre: dopo un minuto e mezzo tutti hanno combattuto o hanno finito
func prova_nessun_piano_resta_appeso() -> void:
	for piano: String in Insieme.PIANI:
		for seme: int in 2:
			var b: Battaglia = _agguato(piano, 10 + seme)
			_vola(b, 90.0)
			var g: GruppoMissione = b.gruppi[&"g"]
			var appesi: int = 0
			for a: Aereo in g.membri:
				appesi += int(a.vivo and a.intento.nota == &"posizionamento")
			verifica(appesi == 0, "«%s» (seme %d): %d ancora in attesa del posto" % [piano, seme, appesi])
			verifica(b.gruppi[&"n"].vivi() < 4, "«%s» (seme %d): almeno un nemico abbattuto" % [piano, seme])


## senza il campo nella missione non cambia niente: nessun piano, nessuna tessitura
func prova_solo_se_la_missione_lo_chiede() -> void:
	var b: Battaglia = _agguato("")
	_vola(b, 20.0)
	verifica(b.coordinatore.azioni.is_empty(), "nessun piano avviato")
	var c: Battaglia = _inseguiti(false)
	var tessuto: bool = false
	for k: int in 60:
		_vola(c, 1.0)
		tessuto = tessuto or (c.gruppi[&"g"].sq != null and c.gruppi[&"g"].sq.tesse())
	verifica(not tessuto, "senza «tesse» nessuno incrocia le rotte")


## con un nemico in coda la formazione incrocia le rotte, non si scontra con sé stessa, e quando il nemico non c'è più torna al compito
func prova_la_tessitura_comincia_e_finisce() -> void:
	var tornati: int = 0
	for seme: int in [1, 2, 3]:            # in una partita sola possono essere colpiti quasi tutti: allora a tornare in formazione non c'è nessuno
		tornati += _tesse_e_torna(seme)
	verifica(tornati >= 4, "chi non è stato colpito torna in formazione (%d in tre partite)" % tornati)


func _tesse_e_torna(seme: int) -> int:
	var b: Battaglia = _inseguiti(true, seme)
	var g: GruppoMissione = b.gruppi[&"g"]
	var tesse: int = 0
	var vicini: float = INF
	for k: int in 60 * 60:
		_vola(b, 0.017)
		if g.sq == null or g.vivi() < 2:
			break
		tesse += int(g.sq.tesse())
		for i: int in g.sq.membri.size():
			for j: int in range(i + 1, g.sq.membri.size()):
				vicini = minf(vicini, (g.sq.membri[i].pos - g.sq.membri[j].pos).length())
	nota("tessono per %.0f s su 60, mai più vicini di %.0f m" % [tesse / 60.0, vicini])
	verifica(tesse > 60 * 10, "tessono (%.0f s)" % (tesse / 60.0))
	verifica(vicini > 12.0, "incrociando non si toccano (%.0f m)" % vicini)
	for a: Aereo in b.gruppi[&"n"].membri.duplicate():
		a.metti(Vector3(15000.0, 4000.0, 15000.0), Vector3.RIGHT, 95.0)
	_vola(b, 0.5)
	b.gruppi[&"n"].assegna({"tipo": "rotta", "punti": [[19000, 4000, 19000]], "poi": "gira"}, b.passo_n)
	_vola(b, 15.0)
	verifica(g.sq != null and not g.sq.tesse(), "via i nemici, smettono")
	var dritti: int = 0
	var a_casa: int = 0
	for a: Aereo in g.membri:
		if a.vivo and a.intento.nota in [&"capo", &"formazione", &"ricongiungimento"]:
			dritti += 1
		elif a.vivo and (a.danni as Danni).colpi_presi > 0 and a.intento.nota in [&"mi allontano", &"rientro"]:
			a_casa += 1                                # chi è stato colpito può andarsene
	verifica(dritti + a_casa == g.vivi(), "e tornano in formazione: %d, più %d colpiti che se ne vanno, su %d" % [dritti, a_casa, g.vivi()])
	return dritti


## la ripresa a metà di un piano o di una tessitura porta alla stessa partita
func prova_la_ripresa_li_ricorda() -> void:
	for b: Battaglia in [_agguato("tenaglia", 3), _inseguiti(true, 3)]:
		_vola(b, 22.0)
		var c: Battaglia = Copia.di(b)
		_vola(b, 25.0)
		_vola(c, 25.0)
		uguale(_impronta(c), _impronta(b), "ripresa a 22 s: stessa partita dopo altri 25 s")


## una pattuglia gira alla quota del suo punto, se il punto è in cielo; se è una nave o un posto a terra resta alla quota di partenza
func prova_la_pattuglia_tiene_la_quota_del_punto() -> void:
	for caso: Array in [["alto", [-9000, 3200, -9000], 3200.0], ["terra", [-9000, 15, -9000], 1200.0]]:
		var b: Battaglia = _apri(_missione([_gruppo("g", "a6m", "giappone", 3, [-9000, 1200, -9000], 0, {"tipo": "pattuglia", "centro": "qui", "raggio_m": 1500, "ingaggia_m": 0})],
				{"punti": {"qui": caso[1]}}), 2)
		_vola(b, 300.0)
		var y: float = b.gruppi[&"g"].membri[0].pos.y
		verifica(absf(y - caso[2]) < 120.0, "centro «%s»: gira a %.0f m, attesi %.0f" % [caso[0], y, caso[2]])
