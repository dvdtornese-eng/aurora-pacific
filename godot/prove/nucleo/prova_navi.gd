extends "res://prove/nucleo/base_battaglia.gd"
## Le navi: tengono la rotta, schivano, si colpiscono, affondano; i siluri corrono in acqua; pattuglia, guida, silura e mitraglia.


func _nave(id: String, tipo: String, classe: String, pos: Array, rotta: float, nodi: float, altro: Dictionary = {}) -> Dictionary:
	var n: Dictionary = {"id": id, "tipo": tipo, "classe": classe, "parte": "giappone", "pos": pos, "rotta": rotta, "nodi": nodi,
		"compito": {"tipo": "naviga", "schiva_m": 0}}
	n.merge(altro, true)
	return n


func prova_rotta_e_nodi() -> void:
	var b: Battaglia = _apri(_missione([], {"navi": [_nave("x", "hiryu", "portaerei", [0, 0, 6000], 90, 28)]}))
	var n: Nave = b.per_nave[&"x"]
	_vola(b, 20.0)
	vicino(n.pos.x, 28 * 0.5144 * 20.0, 3.0, "28 nodi verso est per 20 secondi")
	vicino(n.pos.z, 6000.0, 1.0, "senza deviare")
	verifica(n.avanti().x > 0.99, "la prua guarda dove va")
	verifica(absf(n.pos.y) < 1.5 and n.sopra().y > 0.99, "col mare calmo si muove appena")
	uguale(b.vivi(&"x"), 1, "conta come viva")
	verifica(b.navi.size() == 1 and b.cerca("nave_1") == n, "i filmati la trovano come nave_1")


## compito «naviga» con una rotta nuova: la nave mitragliata vira e se ne va, l'idrovolante di classe sua tiene la rotta (op7-m4)
func prova_rotta_nuova_dalla_missione() -> void:
	var b: Battaglia = _apri(_missione([], {"navi": [_nave("x", "fubuki", "cacciatorpediniere", [0, 0, 6000], 215, 34), _nave("kf", "os2u", "idrovolante", [3000, 0, 6000], 14, 25)]}))
	var n: Nave = b.per_nave[&"x"]
	b.ordina(&"x", {"tipo": "naviga", "schiva_m": 0, "rotta": 60.0})
	b.ordina(&"kf", {"tipo": "naviga", "schiva_m": 0})
	_vola(b, 10.0)
	verifica(absf(angle_difference(n.rotta, deg_to_rad(215.0))) < deg_to_rad(60.0), "vira con il timone, non di colpo")
	_vola(b, 110.0)
	vicino(angle_difference(n.rotta, deg_to_rad(60.0)), 0.0, 0.06, "e arriva sulla rotta che la missione le ha dato")
	vicino(n.nodi, 34.0, 2.0, "senza cambiare andatura")
	vicino(angle_difference(b.per_nave[&"kf"].rotta, deg_to_rad(14.0)), 0.0, 0.02, "senza una rotta nuova tiene la sua")


## azione «nodi»: il trasporto si ferma dopo i colpi e resta lì (op4-m4, op4-g2)
func prova_si_ferma_a_comando() -> void:
	var ferma: Array = [{"tipo": "colpisci", "bersaglio": "x", "colpi": 1}, {"tipo": "nodi", "nave": "x", "nodi": 0}]
	var b: Battaglia = _apri(_missione([], {"navi": [_nave("x", "hayate", "cacciatorpediniere", [0, 0, 6000], 90, 14, {"resiste": 9}), _nave("y", "hayate", "cacciatorpediniere", [0, 0, 9000], 90, 14)],
		"inneschi": [{"id": "ferma", "se": {"tipo": "tempo", "secondi": 5}, "allora": ferma}]}))
	_vola(b, 60.0)
	var n: Nave = b.per_nave[&"x"]
	var qui: float = n.pos.x
	_vola(b, 20.0)
	vicino(n.pos.x, qui, 0.5, "un minuto dopo è ferma")
	verifica(n.vivo and not n.affonda and n.integrita < 1.0, "ferita, ma a galla")
	verifica(b.per_nave[&"y"].pos.x > 500.0, "l'altra continua")


## azione «sbanda» (op9-m2, op10-m3): la nave ferita si inclina piano dalla parte chiesta, abbassa la prua, resta a galla; se poi affonda si
## rovescia da quella parte. E in virata una nave si inclina verso l'esterno: con il timone a dritta la fiancata di dritta si alza
func prova_nave_ferita_si_inclina() -> void:
	var fa: Array = [{"tipo": "sbanda", "nave": "x", "gradi": -20, "prua_gradi": 2}, {"tipo": "sbanda", "nave": "y", "gradi": 12, "subito": true}]
	var b: Battaglia = _apri(_missione([], {"navi": [_nave("x", "haruna", "corazzata", [0, 0, 6000], 90, 10, {"resiste": 4}), _nave("y", "haruna", "corazzata", [0, 0, 9000], 90, 10, {"resiste": 4}),
			_nave("z", "haruna", "corazzata", [0, 0, 12000], 90, 24)],
		"inneschi": [{"id": "ferite", "se": {"tipo": "tempo", "secondi": 1}, "allora": fa},
			{"id": "colate", "se": {"tipo": "tempo", "secondi": 100}, "allora": [{"tipo": "colpisci", "bersaglio": "x", "colpi": 4}, {"tipo": "colpisci", "bersaglio": "y", "colpi": 4}]}]}))
	var x: Nave = b.per_nave[&"x"]
	var y: Nave = b.per_nave[&"y"]
	var z: Nave = b.per_nave[&"z"]
	b.ordina(&"z", {"tipo": "naviga", "schiva_m": 0, "rotta": 200.0})
	_vola(b, 11.0)
	verifica((x.assetto * Vector3.RIGHT).y > 0.02 and (x.assetto * Vector3.RIGHT).y < 0.1, "si inclina piano: dopo dieci secondi si vede appena")
	verifica((y.assetto * Vector3.RIGHT).y < -0.17, "chi deve pendere subito pende già")
	verifica(z.timone > 0.5 and (z.assetto * Vector3.RIGHT).y > 0.03, "in virata a dritta la fiancata di dritta si alza")
	_vola(b, 84.0)
	vicino(rad_to_deg(asin((x.assetto * Vector3.RIGHT).y)), 20.0, 1.5, "dopo un minuto e mezzo pende di venti gradi a sinistra")
	vicino(rad_to_deg(asin((y.assetto * Vector3.RIGHT).y)), -12.0, 1.5, "l'altra pende a dritta")
	verifica(x.avanti().y < -0.02 and x.vivo and not x.affonda, "la prua è bassa, ma sta a galla")
	_vola(b, 45.0)
	uguale([x.affonda_come, y.affonda_come], [&"di_lato", &"di_lato"], "chi pendeva si rovescia, anche con tanti colpi insieme")
	verifica((x.assetto * Vector3.RIGHT).y > 0.95 and (y.assetto * Vector3.RIGHT).y < -0.95, "ognuna dalla sua parte (%.2f e %.2f)" % [(x.assetto * Vector3.RIGHT).y, (y.assetto * Vector3.RIGHT).y])


## azione «carica»: a terra si cambia arma, prima il siluro e poi le bombe (op4-m4)
func prova_si_ricarica() -> void:
	var b: Battaglia = _apri(_missione([_gruppo("s", "tbf", "usa", 2, [3000, 900, 3000], 0, {"tipo": "rotta", "punti": [[3000, 900, -9000]], "poi": "avanti"}, {"carico": "siluro_mk13", "ruolo": "silurante"})],
		{"inneschi": [{"id": "armi", "se": {"tipo": "tempo", "secondi": 5}, "allora": [{"tipo": "carica", "gruppo": "giocatore", "carico": "bombe_500_100_100"}, {"tipo": "carica", "gruppo": "s", "carico": "bombe_250_250"}]}]}))
	b._molla(b.primo_di(&"s"), &"s", null, Vector3.ZERO)
	uguale(b.primo_di(&"s").carico_rimasto, 0, "il siluro è andato")
	_vola(b, 6.0)
	uguale([b.giocatore.carico_rimasto, b.giocatore.appeso], [3, &"bomba_500"], "il giocatore ha le sue tre bombe")
	uguale([b.primo_di(&"s").carico_rimasto, b.primo_di(&"s").appeso], [2, &"bomba_250"], "e i compagni le loro")
	b._molla(b.giocatore, &"giocatore", null, Vector3.ZERO)
	uguale([b.giocatore.carico_rimasto, b.giocatore.appeso], [2, &"bomba_100"], "si sganciano in ordine")


func prova_schiva() -> void:
	var c: Dictionary = {"compito": {"tipo": "naviga", "schiva_m": 3500}}
	var silurante: Dictionary = _gruppo("s", "tbf", "usa", 1, [3000, 40, 6000], 270, {"tipo": "rotta", "punti": [[-9000, 40, 6000]], "poi": "avanti"}, {"carico": "siluro_mk13", "ruolo": "silurante"})
	var b: Battaglia = _apri(_missione([silurante], {"navi": [_nave("x", "hiryu", "portaerei", [0, 0, 6000], 0, 28, c)]}))
	var n: Nave = b.per_nave[&"x"]
	_vola(b, 30.0)
	var verso: Vector3 = (b.primo_di(&"s").pos - n.pos)
	verso.y = 0.0
	verifica(absf(n.rotta) > 0.4, "vira appena il silurante è a tiro (rotta %.0f)" % (n.rotta / Numeri.GRADI))
	_vola(b, 5.0)
	verifica(n.timone != 0.0 or absf(n.avanti().dot(verso.normalized())) > 0.9, "gli offre la prua o la poppa")
	b.primo_di(&"s").carico_rimasto = 0
	_vola(b, 130.0)
	vicino(n.rotta, 0.0, 0.06, "passato il pericolo torna in rotta")


func prova_bombe_e_affondamento() -> void:
	var b: Battaglia = _apri(_missione([], {"navi": [_nave("x", "hayate", "cacciatorpediniere", [0, 0, 6000], 0, 0, {"resiste": 2}), _nave("y", "akagi", "portaerei", [3000, 0, 6000], 0, 0)]}))
	var n: Nave = b.per_nave[&"x"]
	b.giocatore.carico_rimasto = 3
	b._carichi[b.giocatore.id] = [&"bomba_500", &"bomba_500", &"bomba_500"]
	b._molla(b.giocatore, &"giocatore", n, Vector3.ZERO)
	b.ordigni[0].pos = n.pos + Vector3(0.0, 400.0, 20.0)
	var e: Array[Evento] = _vola(b, 12.0)
	uguale(_quanti(e, Evento.Tipo.NAVE_COLPITA), 1, "una bomba sul ponte la prende")
	uguale(_quanti(e, Evento.Tipo.SCOPPIO_BOMBA, &"nave"), 1, "e lo scoppio è sulla nave")
	vicino(n.integrita, 0.5, 0.001, "ne regge due")
	b._molla(b.giocatore, &"giocatore", n, Vector3.ZERO)
	b.ordigni[0].pos = n.pos + Vector3(40.0, 400.0, 0.0)
	e = _vola(b, 12.0)
	uguale(_quanti(e, Evento.Tipo.NAVE_COLPITA), 0, "a 40 metri di lato la manca")
	uguale(_quanti(e, Evento.Tipo.SCOPPIO_BOMBA, &"mare"), 1, "e finisce in mare")
	b._molla(b.giocatore, &"giocatore", n, Vector3.ZERO)
	b.ordigni[0].pos = n.pos + Vector3(0.0, 400.0, -10.0)
	e = _vola(b, 12.0)
	uguale(_quanti(e, Evento.Tipo.NAVE_AFFONDA), 1, "la seconda l'affonda")
	uguale(b.vivi(&"x"), 0, "per la missione è persa subito")
	verifica(n.vivo and n.allagamento > 0.0, "ma in mare si vede ancora")
	_vola(b, 135.0)
	verifica(not n.vivo and n.pos.y < -20.0, "due minuti dopo è sotto (%.0f m)" % n.pos.y)
	# i colpi della storia
	b.colpisci(&"y", -1)
	b.colpisci(&"y", -1)
	verifica(not b.per_nave[&"y"].affonda and b.per_nave[&"y"].integrita < 0.7, "senza «resiste» brucia ma non affonda")


func prova_siluro() -> void:
	for guasto: bool in [false, true]:
		var b: Battaglia = _apri(_missione([], {"navi": [_nave("x", "akagi", "portaerei", [0, 0, 1000], 90, 0)], "regole": {"siluri_difettosi": guasto}}))
		var io: Aereo = b.giocatore
		io.carico_rimasto = 1
		b._carichi[io.id] = [&"siluro_mk13"]
		b._molla(io, &"giocatore", null, Vector3(0.0, 0.0, 70.0))
		uguale(b.eventi.back().nome, &"siluro", "lo sgancio dice siluro")
		b.ordigni[0].pos = Vector3(0.0, 30.0, 0.0)
		var e: Array[Evento] = _vola(b, 70.0)
		uguale(_quanti(e, Evento.Tipo.SILURO_IN_ACQUA), 1, "da 30 metri entra in acqua")
		uguale(_quanti(e, Evento.Tipo.SILURO_A_SEGNO), 1, "e arriva alla nave")
		uguale(_quanti(e, Evento.Tipo.NAVE_COLPITA), 0 if guasto else 1, "scoppia solo se la missione non dice che sono difettosi")
	var alto: Battaglia = _apri(_missione([], {"navi": [_nave("x", "akagi", "portaerei", [0, 0, 1000], 90, 0)]}))
	alto.giocatore.carico_rimasto = 1
	alto._carichi[alto.giocatore.id] = [&"siluro_mk13"]
	alto._molla(alto.giocatore, &"giocatore", null, Vector3(0.0, 0.0, 70.0))
	alto.ordigni[0].pos = Vector3(0.0, 150.0, 0.0)
	var t: Array[Evento] = _vola(alto, 20.0)
	uguale(_quanti(t, Evento.Tipo.SILURO_IN_ACQUA), 0, "da 150 metri si rompe")
	uguale(_quanti(t, Evento.Tipo.SCOPPIO_BOMBA, &"mare"), 1, "e la missione lo sa")


func prova_siluranti() -> void:
	var g: Dictionary = _gruppo("s", "tbf", "usa", 3, [0, 700, 14000], 0, {"tipo": "silura", "bersagli": ["x"], "aerei_per_bersaglio": 3, "separa_a_m": 1500, "uscita": "via"},
			{"carico": "siluro_mk13", "ruolo": "silurante", "velocita": 82})
	var m: Dictionary = _missione([g], {"punti": {"via": [-9000, 60, -9000]}, "navi": [_nave("x", "akagi", "portaerei", [0, 0, 4000], 90, 20)]})
	var b: Battaglia = _apri(m)
	var alti: float = 0.0
	var sganci: int = 0
	var in_acqua: int = 0
	for i: int in 190 * 60:
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.SGANCIO:
				sganci += 1
				alti = maxf(alti, e.pos.y)
			in_acqua += int(e.tipo == Evento.Tipo.SILURO_IN_ACQUA)
	uguale(sganci, 3, "lanciano tutti e tre")
	verifica(alti < 45.0, "a pelo d'acqua (il più alto a %.0f m)" % alti)
	uguale(in_acqua, 3, "e nessun siluro si rompe entrando in acqua")
	uguale(b.vivi(&"s"), 3, "nessuno finisce in mare o contro la nave")
	uguale(b.attivi(&"s"), 0, "poi hanno finito")


func prova_pallottole_sulla_nave() -> void:
	var b: Battaglia = _apri(_missione([], {"navi": [_nave("x", "kisaragi", "cacciatorpediniere", [0, 0, 0], 0, 0), _nave("amica", "clark", "cacciatorpediniere", [500, 0, 0], 0, 0, {"parte": "usa"})]}))
	var w: Armi.Arma = b.armi.arma(&"m2_50")
	for k: int in 20:
		b.colpi.lancia(Vector3(0.0, 80.0, 300.0 + k), Vector3(0.0, -75.0, -300.0).normalized() * 850.0, w.indice, b.giocatore.id, Mezzo.USA, false)
		b.colpi.lancia(Vector3(500.0, 80.0, 300.0 + k), Vector3(0.0, -75.0, -300.0).normalized() * 850.0, w.indice, b.giocatore.id, Mezzo.USA, false)
	var e: Array[Evento] = _vola(b, 1.5)
	var sulla: int = 0
	for x: Evento in e:
		if x.tipo == Evento.Tipo.COLPO_NAVE:
			sulla += 1
			uguale(b.gruppo_di(x.chi), &"x", "è la nave nemica")
			uguale(b.gruppo_di(x.da), &"giocatore", "l'ha colpita il giocatore")
	verifica(sulla >= 15, "le pallottole la prendono (%d su 20)" % sulla)
	uguale(b.per_nave[&"x"].bombe, 0, "ma non l'affondano")


func prova_contro_la_nave() -> void:
	var b: Battaglia = _apri(_missione([], {"navi": [_nave("x", "akagi", "portaerei", [0, 0, 0], 0, 0)]}))
	b.giocatore.metti(Vector3(0.0, 10.0, 400.0), Vector3.FORWARD, 90.0)
	b.giocatore.modello = VoloLontano.new()
	b.giocatore.intento.dir = Vector3.FORWARD
	b.giocatore.intento.vel = 90.0
	var e: Array[Evento] = _vola(b, 5.0)
	verifica(not b.giocatore.vivo and _quanti(e, Evento.Tipo.ESPLOSIONE) >= 1, "chi la centra in pieno esplode")


func prova_contraerea_di_bordo() -> void:
	var m: Dictionary = _missione([], {"navi": [_nave("x", "akagi", "portaerei", [0, 0, -1200], 90, 28)],
		"contraerea": [{"id": "f", "parte": "giappone", "nave": "x", "arma": "mitragliere_25", "portata_m": 2200, "efficacia": 0.3}]})
	m["giocatore"]["pos"] = [0, 40, 0]
	var b: Battaglia = _apri(m)
	b.batterie[0].accesa = true
	var e: Array[Evento] = _vola(b, 6.0)
	verifica(_quanti(e, Evento.Tipo.SPARO) > 10, "tira anche a chi arriva a 40 metri dall'acqua")
	verifica((b.batterie[0].pos - b.per_nave[&"x"].pos).length() < 60.0, "e si muove con la nave")
	verifica(not b.altri.has(b.batterie[0]), "non è un mezzo a parte da disegnare")


func prova_pattuglia() -> void:
	var g: Dictionary = _gruppo("p", "a6m", "giappone", 2, [2500, 1500, 0], 180, {"tipo": "pattuglia", "centro": "qui", "raggio_m": 2500, "ingaggia_m": 0}, {"velocita": 95})
	var b: Battaglia = _senza_duello(_apri(_missione([g], {"punti": {"qui": [0, 0, 0]}})))
	b.giocatore.metti(Vector3(0.0, 4000.0, 15000.0), Vector3.FORWARD, 80.0)
	_vola(b, 60.0)
	var fuori: float = 0.0
	for i: int in 60:
		_vola(b, 1.0)
		var a: Aereo = b.primo_di(&"p")
		fuori = maxf(fuori, absf(Vector2(a.pos.x, a.pos.z).length() - 2500.0))
	verifica(fuori < 450.0, "tiene il cerchio (al più %.0f m fuori)" % fuori)
	vicino(b.primo_di(&"p").pos.y, 1500.0, 120.0, "alla quota della partenza")
	uguale(b.primo_di(&"p").intento.nota, &"in pattuglia", "senza badare a nessuno")
	# con una distanza d'ingaggio attacca chi entra
	g["compito"]["ingaggia_m"] = 4000
	b = _senza_duello(_apri(_missione([g], {"punti": {"qui": [0, 0, 0]}})))
	b.giocatore.metti(Vector3(0.0, 1800.0, 9000.0), Vector3.FORWARD, 80.0)
	_vola(b, 15.0)
	uguale(b.gruppi[&"p"].sq.libero[0], 0, "finché è lontano gira")
	_vola(b, 65.0)
	uguale(b.gruppi[&"p"].sq.libero[0], 1, "quando entra lo attacca")


func prova_guida() -> void:
	var g: Dictionary = _gruppo("sei", "tbf", "usa", 1, [150, 3000, 0], 90, {"tipo": "guida", "chi": "giocatore", "punti": [[9000, 3000, 0], [9000, 3000, 9000]], "davanti_m": 250})
	var m: Dictionary = _missione([g])
	m["giocatore"]["rotta"] = 90
	var b: Battaglia = _apri(m)
	_vola(b, 60.0)
	var d: Vector3 = b.primo_di(&"sei").pos - b.giocatore.pos
	verifica(d.x > 100.0 and d.length() < 700.0, "gli sta davanti e non lo semina (%.0f m)" % d.length())
	b.giocatore.metti(Vector3(-4000.0, 3000.0, 0.0), Vector3.RIGHT, 70.0)
	_vola(b, 80.0)
	verifica((b.primo_di(&"sei").pos - b.giocatore.pos).length() < 1600.0, "se resta indietro torna a prenderlo (%.0f m)" % (b.primo_di(&"sei").pos - b.giocatore.pos).length())


func prova_mitraglia() -> void:
	var fila: Dictionary = {"tipo": "caccia_parcheggiati", "parte": "usa", "rotta": 330, "raggio_m": 25, "bombe_per_cadere": 1, "raffiche_per_cadere": 2, "brucia": "medio"}
	var m: Dictionary = _missione([_gruppo("giro", "d3a", "giappone", 4, [-3074, 250, 2600], 0,
			{"tipo": "mitraglia", "bersagli": ["a", "b"], "rotta": 0, "giro": "destra", "quota_m": 25, "ogni_s": 45}, {"velocita": 72})],
			{"bersagli": [fila.merged({"id": "a", "pos": [-3074, 667]}), fila.merged({"id": "b", "pos": [-3010, 640]})]})
	m["ambiente"] = {"mappa": "midway", "ora": 9.0, "livello": 0.2, "foschia": 0.1, "vento": [0, 0, 0]}
	var b: Battaglia = _apri(m)
	b.limite_bot = false      # qui si guarda come mitragliano, non quanti ne possono distruggere
	b.giocatore.metti(Vector3(-15000.0, 4000.0, 0.0), Vector3.FORWARD, 80.0)
	verifica(b.installazioni[&"a"].pos.y > 0.5, "il bersaglio sta sulla sabbia")
	var e: Array[Evento] = _vola(b, 150.0)
	verifica(_quanti(e, Evento.Tipo.SPARO) > 40, "sparano (%d)" % _quanti(e, Evento.Tipo.SPARO))
	verifica(b.installazioni[&"a"].raffiche >= 2 and not b.installazioni[&"a"].vivo, "due passate a segno e il primo brucia (%d)" % b.installazioni[&"a"].raffiche)
	verifica(b.installazioni[&"b"].raffiche >= 1, "poi tocca al secondo")
	uguale(b.vivi(&"giro"), 4, "e nessuno finisce a terra")


func prova_condizioni_a_tempo() -> void:
	var m: Dictionary = _missione([_gruppo("z", "a6m", "giappone", 1, [0, 3000, 250], 0, {"tipo": "segui", "capo": "giocatore", "scarto": [-250, 0, 0]}, {"velocita": 75})], {
		"punti": {"davanti": [0, 2000, -3500], "dietro": [0, 0, 4000]},
		"inneschi": [
			{"id": "coda", "se": {"tipo": "inseguito", "chi": "giocatore", "da": ["z"], "entro_m": 600, "secondi": 4}, "allora": []},
			{"id": "visto", "se": {"tipo": "tutte", "di": [{"tipo": "osservato", "cosa": "davanti", "entro_m": 6000, "secondi": 3}]}, "allora": []},
			{"id": "non_visto", "se": {"tipo": "osservato", "cosa": "dietro", "entro_m": 9000, "secondi": 3}, "allora": []}]})
	var b: Battaglia = _apri(m)
	_senza_duello(b)          # si guarda la condizione della missione: nel duello chi è in coda non ci resta quattro secondi di fila
	_vola(b, 2.0)
	verifica(not b.storia.scattati.has("coda"), "due secondi in coda non bastano")
	_vola(b, 6.0)
	verifica(b.storia.scattati.has("coda"), "quattro di fila sì")
	verifica(b.storia.scattati.has("visto"), "ciò che sta davanti è osservato, anche dentro un «tutte»")
	verifica(not b.storia.scattati.has("non_visto"), "ciò che sta alle spalle no")


func prova_nuvole_uguali_a_quelle_viste() -> void:
	var s: MondoSim = MondoSim.new()
	s.livello = 0.4
	var dentro: Vector3 = Vector3.ZERO
	for k: int in 4000:
		var p: Vector3 = Vector3(-16000.0 + 500.0 * (k % 64), 1000.0, -16000.0 + 500.0 * (k / 64))
		if s.nuvola(p, 0.0) > 0.6:
			dentro = p
			break
	verifica(dentro != Vector3.ZERO, "col cielo a cumuli una nuvola a mille metri c'è")
	uguale(s.nuvola(Vector3(dentro.x, 300.0, dentro.z), 0.0), 0.0, "sotto la base no")
	var dopo: Vector3 = dentro + Vector3(s.vento_nuvole.x, 0.0, s.vento_nuvole.y) * 60.0
	vicino(s.nuvola(dopo, 60.0), s.nuvola(dentro, 0.0), 0.02, "un minuto dopo si è spostata col vento")
	# non Mondo.vento di adesso: una prova di prima può averlo cambiato con la sua missione. Un Mondo appena nato ha quello di partenza
	# (get_property_default_value qui non serve: fuori dall'editor dà niente)
	var nuovo: Node = (Mondo.get_script() as GDScript).new() as Node
	uguale(MondoSim.VENTO_NUVOLE, nuovo.get(&"vento"), "il vento di partenza è quello della scena")
	nuovo.free()


func prova_copia_con_navi() -> void:
	var c: Dictionary = {"compito": {"tipo": "naviga", "schiva_m": 3500}}
	var g: Dictionary = _gruppo("s", "tbf", "usa", 2, [0, 200, 9000], 0, {"tipo": "silura", "bersagli": ["x"], "aerei_per_bersaglio": 2, "separa_a_m": 1500, "uscita": "via"}, {"carico": "siluro_mk13", "ruolo": "silurante"})
	var b: Battaglia = _apri(_missione([g], {"punti": {"via": [-9000, 60, -9000]}, "navi": [_nave("x", "akagi", "portaerei", [0, 0, 4000], 90, 20, c)]}))
	_vola(b, 62.0)
	var r: Battaglia = b.istantanea() as Battaglia
	verifica(r.per_nave[&"x"] == r.navi[0] and r.navi[0] != b.navi[0], "le navi della copia sono sue")
	_vola(b, 20.0)
	_vola(r, 20.0)
	uguale(_impronta(r), _impronta(b), "e da lì vanno avanti identiche")
	uguale(r.navi[0].pos, b.navi[0].pos, "anche la nave")


func prova_bombardieri_su_una_nave() -> void:
	var g: Dictionary = _gruppo("b", "g4m", "giappone", 9, [9000, 3500, 0], 270, {"tipo": "bombarda", "bersagli": ["x"], "aerei_per_bersaglio": 9, "separa_a_m": 0, "errore_m": 40, "uscita": "via"},
			{"carico": "bombe_250_250", "ruolo": "bombardiere", "velocita": 90, "formazione": "chutai"})
	var b: Battaglia = _apri(_missione([g], {"punti": {"via": [-12000, 3500, 0]}, "navi": [_nave("x", "lexington", "portaerei", [0, 0, 0], 0, 14, {"parte": "usa"})]}))
	var e: Array[Evento] = _vola(b, 125.0)
	uguale(_quanti(e, Evento.Tipo.SGANCIO), 18, "la formazione sgancia tutta, due bombe ciascuno, anche con «separa_a_m» zero")
	uguale(b.vivi(&"b"), 9, "senza toccarsi")
	verifica(_quanti(e, Evento.Tipo.NAVE_COLPITA) >= 1, "e su una nave che non schiva qualcosa arriva (%d)" % _quanti(e, Evento.Tipo.NAVE_COLPITA))


## «segui» una nave con lo scarto sotto il ponte: ci si butta contro. Prima il limite dei 30 metri lo teneva sopra gli alberi (op10-m4)
func prova_chi_si_butta_arriva_sulla_nave() -> void:
	var g: Dictionary = _gruppo("k", "a6m", "giappone", 1, [6000, 700, 0], 270, {"tipo": "segui", "capo": "x", "scarto": [0, 0, -55]}, {"velocita": 100})
	var b: Battaglia = _apri(_missione([g], {"navi": [_nave("x", "fletcher", "cacciatorpediniere", [0, 0, 0], 0, 15, {"parte": "usa"})]}))
	var vicino_m: float = INF
	var quota: float = INF
	for i: int in 90 * 60:
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		if b.vivi(&"k") == 0:
			break
		if b.distanza(&"k", &"x") < vicino_m:
			vicino_m = b.distanza(&"k", &"x")
			quota = b.primo_di(&"k").pos.y
	verifica(vicino_m < 56.0, "arriva sulla nave (%.0f m dal centro)" % vicino_m)
	verifica(quota < 16.0, "più basso della plancia (%.0f m)" % quota)
	b = _apri(_missione([_gruppo("k", "a6m", "giappone", 1, [3000, 300, 0], 270, {"tipo": "segui", "capo": "x", "scarto": [0, 0, -55]}, {"velocita": 100})],
			{"punti": {"via": [-9000, 300, 0]}, "navi": [_nave("x", "fletcher", "cacciatorpediniere", [0, 0, 0], 0, 15, {"parte": "usa"})]}))
	_vola(b, 15.0)
	b.ordina(&"k", {"tipo": "rotta", "punti": [[-9000, 300, 0]], "poi": "avanti"})
	_vola(b, 40.0)
	uguale(b.vivi(&"k"), 1, "chi riceve un altro ordine torna a tenersi alto sul mare")


func prova_partenza_da_terra() -> void:
	var b: Battaglia = _apri(_missione([_gruppo("c", "f4f", "usa", 1, [0, 300, 500], 0, {"tipo": "rotta", "punti": [[0, 600, -20000]], "poi": "avanti"}, {"velocita": 48})]))
	_vola(b, 25.0)
	verifica(b.primo_di(&"c").tas > 62.0, "chi si è appena staccato da terra poi prende velocità (%.0f m/s)" % b.primo_di(&"c").tas)


## i Tipo 91 sono più veloci dei Mk 13: chi li lancia deve puntare meno avanti. Prima passavano tutti davanti alla prua
func prova_siluri_giapponesi_a_segno() -> void:
	var g: Dictionary = _gruppo("s", "b5n", "giappone", 3, [5000, 300, 1500], 270, {"tipo": "silura", "bersagli": ["x"], "aerei_per_bersaglio": 3, "separa_a_m": 3500, "uscita": "via"},
			{"carico": "siluro_91", "ruolo": "silurante", "velocita": 85})
	var b: Battaglia = _apri(_missione([g], {"punti": {"via": [-9000, 60, 9000]}, "navi": [_nave("x", "yorktown", "portaerei", [0, 0, 4000], 0, 28, {"parte": "usa"})]}))
	var a_segno: int = 0
	for i: int in 130 * 60:
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		for e: Evento in b.eventi:
			a_segno += int(e.tipo == Evento.Tipo.SILURO_A_SEGNO and e.forza > 0.0)
	verifica(a_segno >= 2, "contro una nave che va dritta almeno due su tre (%d)" % a_segno)


## col mare più mosso nessuno si rovescia: un idrovolante di 10 m, con il conto dei cacciatorpediniere, finiva a testa in giù (op10-s1, 22/12)
func prova_col_mare_grosso_nessuno_si_rovescia() -> void:
	for classe: StringName in Nave.MISURE:
		var n: Nave = Nave.new()
		n.classe = classe
		var storto: float = 0.0
		var alto: float = 0.0
		for id: int in 17:
			n.id = id
			for s: int in range(0, 240, 2):
				Navigazione.posa(n, s, 4.6)      # il mare del temporale: 1 + 1,2 × livello 3
				storto = maxf(storto, rad_to_deg((n.assetto * Vector3.UP).angle_to(Vector3.UP)))
				alto = maxf(alto, absf(n.pos.y))
		verifica(storto < 20.0, "%s: col mare grosso si inclina di %.0f gradi" % [classe, storto])
		verifica(alto < 2.2, "%s: e balla di %.1f m" % [classe, alto])


## 22/12, op7-m4: rollio e sussulto crescono quanto più lo scafo è corto, e l'idrovolante di dieci metri si rovesciava a pancia in su
func prova_nessuna_nave_si_rovescia_sull_onda() -> void:
	for classe: StringName in Nave.MISURE:
		var n: Nave = Nave.new()
		n.classe = classe
		n.tipo = classe
		var storta: float = 0.0
		var salto: float = 0.0
		for i: int in 17 * 60:                         # diciassette navi (la fase viene dall'id) per due minuti, col mare più mosso
			n.id = i % 17
			Navigazione.posa(n, i * 0.12, 2.2)
			storta = maxf(storta, n.sopra().angle_to(Vector3.UP))
			salto = maxf(salto, absf(n.pos.y))
		verifica(rad_to_deg(storta) < 10.0 and salto < 1.7, "%s: sull'onda si inclina di %.0f gradi e sale di %.1f m" % [classe, rad_to_deg(storta), salto])
