extends "res://prove/nucleo/base_battaglia.gd"
## Vicino a terra: chi pilota richiama in tempo, chi non può più pilotare si schianta davvero (non resta fermo a un metro dal suolo).


func prova_chi_pilota_richiama() -> void:
	var mondo: MondoSim = MondoSim.new()
	for tipo: StringName in [&"a6m", &"f4f", &"d3a", &"b5n", &"g4m"]:
		var a: Aereo = Aereo.new()
		a.tipo = tipo
		a.modello = VoloLontano.new()
		# in giù a 30 gradi con l'ordine sbagliato di continuare, da 600 m
		var giu: Vector3 = Vector3(0.0, -0.5, -0.866)
		a.metti(Vector3(0.0, 600.0, 0.0), giu, 95.0)
		var minima: float = INF
		for i: int in 1200:
			a.intento.dir = giu
			a.intento.vel = 95.0
			(a.modello as ModelloVolo).passo(a, 1.0 / 60.0, mondo)
			minima = minf(minima, a.pos.y)
		verifica(minima > 2.0 and minima < 120.0, "%s: scende e richiama (%.1f m)" % [tipo, minima])
		verifica(a.vivo and not a.a_terra, "%s: vola ancora" % tipo)


## la virata verso un punto alle spalle si fa in piano: nessuno in fila per mitragliare si rovescia verso terra
func prova_il_giro_basso_resta_alto() -> void:
	var m: Dictionary = _missione([_gruppo("giro", "a6m", "giappone", 6, [0, 300, 2600], 0,
			{"tipo": "mitraglia", "bersagli": ["a"], "rotta": 0, "giro": "sinistra", "quota_m": 20, "ogni_s": 40}, {"velocita": 76})],
			{"bersagli": [{"id": "a", "pos": [0, 600], "tipo": "caccia_parcheggiati", "parte": "usa", "rotta": 0, "raggio_m": 25, "bombe_per_cadere": 1, "raffiche_per_cadere": 90, "brucia": "medio"}]})
	var b: Battaglia = _apri(m)
	b.giocatore.metti(Vector3(-15000.0, 4000.0, 0.0), Vector3.FORWARD, 80.0)
	var minima: float = INF
	var ripida: float = 0.0
	for i: int in 180 * 60:
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		for a: Aereo in b.gruppi[&"giro"].membri:
			minima = minf(minima, a.pos.y)
			ripida = minf(ripida, a.vel.y)
	uguale(b.vivi(&"giro"), 6, "tutti ancora in volo dopo tre minuti di passate")
	verifica(minima > 4.0, "la passata più bassa: %.1f m" % minima)
	verifica(ripida > -45.0, "nessuno scende a piombo: %.0f m/s" % ripida)


func prova_chi_non_pilota_si_schianta() -> void:
	var b: Battaglia = _apri(_missione([_gruppo("solo", "g4m", "giappone", 1, [0, 400, -9000], 0, {"tipo": "rotta", "punti": [[0, 400, -30000]], "poi": "gira"})]))
	var a: Aereo = b.gruppi[&"solo"].membri[0]
	var e: Array[Evento] = []
	for i: int in 40 * 60:
		b.eventi.clear()
		a.menomazioni.pilota = 0.0
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		e.append_array(b.eventi)
	verifica(not a.vivo, "nessuno ai comandi: è caduto, non fermo a un metro dall'acqua")
	uguale(_quanti(e, Evento.Tipo.SCHIANTO_MARE), 1, "uno schianto solo")
	uguale(b.vivi(&"solo"), 0, "e la missione lo sa")


## un bombardiere che gira resta alla sua quota: prima, tirando oltre la bancata che ha, saliva a spirale per centinaia di metri
func prova_il_bombardiere_gira_in_piano() -> void:
	var mondo: MondoSim = MondoSim.new()
	for tipo: StringName in [&"g4m", &"g3m", &"b17", &"b25"]:
		var a: Aereo = Aereo.new()
		a.tipo = tipo
		a.modello = VoloLontano.new()
		a.metti(Vector3(0.0, 2000.0, 0.0), Vector3.FORWARD, 85.0)
		for i: int in 60 * 60:
			a.intento.dir = Vector3(-a.vel.z, 0.0, a.vel.x).normalized()     # sempre a destra
			a.intento.vel = 85.0
			(a.modello as ModelloVolo).passo(a, 1.0 / 60.0, mondo)
		verifica(absf(a.pos.y - 2000.0) < 80.0, "%s: un minuto di virata, quota %.0f da 2000" % [tipo, a.pos.y])


## chi «segue» una nave nemica le va addosso davvero (il Betty di op1-m4), e gli eventi del copione contano come gli altri
func prova_addosso_alla_nave() -> void:
	var m: Dictionary = _missione([_gruppo("ultimo", "g4m", "giappone", 1, [0, 1800, -6000], 180, {"tipo": "segui", "capo": "lex", "scarto": [0, 0, 10]})],
			{"navi": [{"id": "lex", "tipo": "lexington", "classe": "portaerei", "parte": "usa", "pos": [0, 0, 0], "rotta": 90, "nodi": 25, "compito": {"tipo": "naviga", "schiva_m": 0}}],
			"inneschi": [{"id": "tocca", "se": {"tipo": "distanza", "a": "ultimo", "b": "lex", "sotto_m": 200}, "allora": [{"tipo": "colpisci", "bersaglio": "lex", "colpi": 2}]},
			{"id": "sentito", "se": {"tipo": "evento", "evento": "NAVE_COLPITA", "chi": "lex", "almeno": 2}, "allora": [{"tipo": "fase", "id": "colpita"}]}]})
	var b: Battaglia = _apri(m)
	b.giocatore.metti(Vector3(-15000.0, 4000.0, 0.0), Vector3.FORWARD, 80.0)
	for i: int in 120 * 60:
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
		if b.storia.scattati.has(&"sentito"):
			break
	verifica(b.storia.scattati.has(&"tocca"), "arriva sul ponte")
	verifica(b.storia.scattati.has(&"sentito"), "e i colpi del copione contano per le condizioni")
