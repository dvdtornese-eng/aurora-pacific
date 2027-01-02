extends "res://prove/nucleo/base_battaglia.gd"
## I segni con le ali (formato 5): chi li fa resta al suo posto, chi vola viene contato solo quando saluta davvero.

func _aereo(modello: ModelloVolo) -> Aereo:
	var a: Aereo = Aereo.new()
	a.tipo = &"a6m"
	a.modello = modello
	a.metti(Vector3(0, 3000, 0), Vector3.FORWARD, 85.0)
	return a


## vola con la leva come dicono le mosse [secondi, rollio] e conta i colpi d'ala alla fine
func _colpi(modello: ModelloVolo, mosse: Array[Vector2], entro_s: float = 5.0, alettoni: float = 1.0) -> int:
	var a: Aereo = _aereo(modello)
	a.menomazioni.rollio = alettoni
	var mondo: MondoSim = MondoSim.new()
	var g: Gesti = Gesti.new()
	var n: int = 0
	for m: Vector2 in mosse:
		for i: int in roundi(m.x / Partita.DT):
			a.comandi.rollio = m.y
			a.comandi.manetta = 0.8
			a.modello.passo(a, Partita.DT, mondo)
			n += 1
			if n % MotoreMissione.OGNI == 0:
				g.guarda(a, n * Partita.DT)
	return g.contati(n * Partita.DT, entro_s)


func prova_due_colpi_d_ala_si_contano() -> void:
	for tieni: float in [0.4, 0.6, 0.9] as Array[float]:
		for verso: float in [1.0, -1.0] as Array[float]:
			var saluto: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(tieni, verso), Vector2(tieni, -verso), Vector2(1.0, 0.0)]
			uguale(_colpi(VoloArcade.new(), saluto), 2, "leva di qua e di là per %.1f s, volo semplice" % tieni)
	var largo: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.8, 1.0), Vector2(1.7, -1.0), Vector2(0.8, 1.0)]
	verifica(_colpi(VoloFisico.new(SchedeVolo.scheda(&"a6m")), largo) >= 2, "anche con il volo vero")


## op4-g1: con gli alettoni feriti le ali arrivano a 33 gradi, e il saluto non si contava più
func prova_chi_e_ferito_puo_salutare() -> void:
	var saluto: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.6, 1.0), Vector2(0.6, -1.0), Vector2(1.0, 0.0)]
	for alettoni: float in [0.8, 0.57] as Array[float]:
		uguale(_colpi(VoloArcade.new(), saluto, 5.0, alettoni), 2, "alettoni al %d%%" % roundi(alettoni * 100.0))
		uguale(_colpi(VoloArcade.new(), [Vector2(0.4, 0.5), Vector2(0.4, -0.5), Vector2(0.4, 0.5)] as Array[Vector2], 5.0, alettoni), 0, "le correzioni da ferito non sono un saluto")


func prova_chi_vira_non_saluta() -> void:
	uguale(_colpi(VoloArcade.new(), [Vector2(3.0, 1.0), Vector2(3.0, -1.0)] as Array[Vector2]), 1, "una virata larga e poi l'altra")
	uguale(_colpi(VoloArcade.new(), [Vector2(0.4, 0.5), Vector2(0.4, -0.5), Vector2(0.4, 0.5)] as Array[Vector2]), 0, "le correzioni di chi tiene la formazione")
	uguale(_colpi(VoloArcade.new(), [Vector2(0.5, 1.0), Vector2(0.4, 0.0), Vector2(0.5, 1.0)] as Array[Vector2]), 1, "due volte dalla stessa parte")
	uguale(_colpi(VoloArcade.new(), [Vector2(0.5, 1.0), Vector2(0.5, -1.0), Vector2(6.0, 0.0)] as Array[Vector2]), 0, "un saluto di sei secondi fa")


## chi segue il giocatore e fa un segno: si vede da fuori, e dopo è ancora al suo posto
func prova_chi_fa_un_segno_tiene_il_posto() -> void:
	for gesto: String in ["ali", "rovescio"] as Array[String]:
		var b: Battaglia = _apri(_missione([_gruppo("tre", "a6m", "usa", 1, [-45, 3005, -20], 0, {"tipo": "segui", "capo": "giocatore", "scarto": [20, -45, 5]}, {"formazione": "colonna"})],
			{"inneschi": [{"id": "segno", "se": {"tipo": "tempo", "secondi": 12}, "allora": [{"tipo": "gesto", "gruppo": "tre", "gesto": gesto}]}]}))
		_vola(b, 11.9)
		var a: Aereo = b.primo_di(&"tre")
		var prima: float = (a.pos - b.giocatore.pos).length()
		var destra: float = 0.0
		var sinistra: float = 0.0
		var giu: float = 0.0
		var lontano: float = 0.0
		for i: int in 150:
			_vola(b, 0.1)
			destra = maxf(destra, a.bancata)
			sinistra = minf(sinistra, a.bancata)
			giu += 0.1 if (a.assetto * Vector3.UP).y < -0.8 else 0.0
			lontano = maxf(lontano, absf((a.pos - b.giocatore.pos).length() - prima))
		nota("%s: %d gradi a destra, %d a sinistra, %.1f s a testa in giù, si sposta di %.0f m" % [gesto, roundi(rad_to_deg(destra)), roundi(rad_to_deg(sinistra)), giu, lontano])
		if gesto == "ali":
			verifica(destra > deg_to_rad(28.0) and sinistra < deg_to_rad(-28.0) and giu == 0.0, "due colpi d'ala che si vedono")
		else:
			verifica(giu > 3.5 and giu < 8.0, "a testa in giù per qualche secondo: %.1f" % giu)
		verifica(lontano < 40.0, "%s: resta al suo posto, si sposta di %.0f m" % [gesto, lontano])
		verifica((a.assetto * Vector3.UP).y > 0.9, "%s: alla fine le ali sono in piano" % gesto)


## la condizione della missione: il giocatore saluta, e l'innesco scatta; se non fa niente, no
func prova_la_missione_vede_il_saluto() -> void:
	var m: Dictionary = _missione([], {"inneschi": [{"id": "visto", "se": {"tipo": "ali", "chi": "giocatore", "volte": 2, "entro_s": 5}, "allora": [{"tipo": "fase", "id": "visto"}]}]})
	for saluta: bool in [false, true] as Array[bool]:
		var b: Battaglia = _apri(m)
		var c: ComandiVolo = ComandiVolo.new()
		c.manetta = 0.8
		var visto: int = 0
		for i: int in 360:
			c.rollio = 0.0 if not saluta or i < 120 or i >= 200 else (1.0 if i < 160 else -1.0)
			b.passo(c)
			visto += _quanti(b.eventi, Evento.Tipo.FASE, &"visto")
			b.eventi.clear()
		uguale(visto, 1 if saluta else 0, "saluto %s" % saluta)


## op1-g1: lo Zero messo in coda a un P-40 scappava, perché un compagno del P-40 era «un nemico troppo vicino a chi si segue»
func prova_chi_segue_un_nemico_gli_resta_dietro() -> void:
	var b: Battaglia = _apri(_missione([
		_gruppo("preda", "a6m", "usa", 2, [2000, 3000, 0], 0, {"tipo": "rotta", "punti": [[2000, 3000, -25000]], "poi": "gira"}, {"formazione": "colonna"}),
		_gruppo("coda", "p40", "giappone", 1, [2000, 3030, 300], 0, {"tipo": "segui", "capo": "preda", "scarto": [-260, 0, 0]}, {"formazione": "colonna", "esperienza": "novellino"})]))
	_senza_duello(b)
	var lontano: float = 0.0
	var distratto: bool = false
	for i: int in 60:
		_vola(b, 0.5)
		if b.attivi(&"preda") < 2 or b.attivi(&"coda") == 0:
			break
		distratto = distratto or b.gruppi[&"coda"].sq.libero[0] == 1
		lontano = maxf(lontano, (b.primo_di(&"coda").pos - b.primo_di(&"preda").pos).length())
	verifica(lontano < 700.0, "resta in coda (al più a %.0f m)" % lontano)
	verifica(not distratto, "e non lo lascia per il compagno che gli vola dietro")
