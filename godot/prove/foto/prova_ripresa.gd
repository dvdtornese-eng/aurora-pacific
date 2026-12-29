extends Prova
## La giocata migliore rivista a fine missione: è la stessa partita, rifatta da un ritratto e dai comandi registrati.

const AL_MASSIMO: int = 60 * 420

class Pilota extends SorgenteComandi:
	var chi: PilotaFinto = PilotaFinto.new()

	func _init() -> void:
		chi.mira_precisa = false          # la ripresa rifà la partita dai soli comandi

	func leggi(c: ComandiVolo, _passo: int) -> void:
		var suoi: ComandiVolo = chi.decidi(Sessione.partita as Battaglia)
		for campo: Dictionary in c.get_property_list():
			if campo["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				c.set(campo["name"], suoi.get(campo["name"]))


## gioca un dogfight fino in fondo. Senza scena: qui conta solo la partita
func _gioca(seme: int) -> Dictionary:
	var m: Dictionary = Modi.missione(&"dogfight", {"aereo": "f6f", "seme": seme, "difficolta": "facile"})
	Sessione.inizia(Battaglia.new(), m, seme, Pilota.new())
	return m


func prova_si_rivede_lo_stesso_abbattimento() -> void:
	var r: RipresaFinale = RipresaFinale.new()
	radice.add_child(r)
	var sipario: Sipario = Sipario.new()
	radice.add_child(sipario)
	var peggio: int = 0
	var viste: int = 0
	for seme: int in [1, 2, 3, 4]:
		var m: Dictionary = _gioca(seme)
		var p: Partita = Sessione.partita
		while p.passo_n < AL_MASSIMO and not p.finita:
			Sessione.un_passo()
			var t: int = Time.get_ticks_usec()
			r._physics_process(0.0)
			peggio = maxi(peggio, Time.get_ticks_usec() - t)
		nota("seme %d: %s a %.0f s, ultimo %d al passo %d, ritratti %d" % [seme, p.esito, p.passo_n / 60.0, r.migliore.preda if r.migliore != null else -1, r.migliore.passo if r.migliore != null else -1, r._ritratti.size()])
		if not r.pronta():
			Sessione.chiudi()
			continue
		viste += 1
		if viste == 1:                       # una con la scena vera, le altre basta la partita
			await _con_la_scena(r, sipario, m, p)
		else:
			_solo_la_partita(r)
		Sessione.chiudi()
		if viste == 2:
			break
	verifica(viste == 2, "due dogfight vinti si possono rivedere (%d)" % viste)
	nota("un ritratto costa al massimo %.1f ms" % (peggio / 1000.0))
	r.queue_free()
	sipario.queue_free()


func _con_la_scena(r: RipresaFinale, sipario: Sipario, m: Dictionary, p: Partita) -> void:
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	s.missione = m
	radice.add_child(s)
	var dette: Array[Evento.Tipo] = []
	var ascolta: Callable = func(e: Evento) -> void: dette.append(e.tipo)
	Sessione.evento.connect(ascolta)
	var passo: int = r.migliore.passo
	var preda: int = r.migliore.preda
	for g: GruppoMissione in (p as Battaglia).gruppi.values():    # qualcuno può essere scappato: basta che nessuno combatta più
		if g.squadra != p.giocatore.squadra:
			uguale(g.attivi(), 0, "non combatte più nessuno")
	r.prepara()
	while r._corre.passo_n < passo - RipresaFinale.PRIMA:      # si rifà mentre si vola ancora, la partita vera non se ne accorge
		Sessione.un_passo()
		r._avanti(2000)
	var esito: bool = await r.mostra(s, sipario)
	Sessione.evento.disconnect(ascolta)
	verifica(esito, "nella partita rifatta cade lo stesso aereo")
	verifica(dette.has(Evento.Tipo.ABBATTUTO), "e lo si vede cadere: l'evento arriva alla scena")
	verifica(Sessione.partita != p and Sessione.in_ripresa(), "la partita vera non è stata toccata")
	verifica(Sessione.partita.passo_n >= passo and Sessione.partita.passo_n < passo + 240, "ci si ferma poco dopo (passo %d, abbattuto al %d)" % [Sessione.partita.passo_n, passo])
	uguale(Engine.time_scale, 1.0, "il tempo torna normale")
	uguale(Sessione.registrazione.passi(), p.passo_n, "la registrazione resta quella")
	verifica(not r.pronta() and r.migliore == null, "la stessa non si rivede due volte (%d)" % preda)
	Sessione.chiudi()
	s.queue_free()
	await fotogrammi(2)


func _solo_la_partita(r: RipresaFinale) -> void:
	var passo: int = r.migliore.passo
	var preda: int = r.migliore.preda
	var prima: Vector3 = Sessione.partita.giocatore.pos
	var ultimo: int = Sessione.partita.passo_n
	var p: Partita = r.migliore.ritratto.istantanea()
	verifica(passo - p.passo_n <= RipresaFinale.TROPPO, "si riparte da vicino")
	r._mia = true
	Sessione.rigioca(p)
	while p.passo_n < passo - 1:
		Sessione.un_passo()
	var m: Mezzo = p.mezzo(preda)
	verifica(m != null and m.vivo, "un passo prima vola ancora")
	Sessione.un_passo()
	verifica(p.mezzo(preda) == null or not p.mezzo(preda).vivo, "cade allo stesso passo (%d)" % passo)
	while p.passo_n < ultimo:
		Sessione.un_passo()
	verifica(p.giocatore.pos.is_equal_approx(prima), "e tutto finisce nello stesso punto")
	r._mia = false


## il percorso intero: si vince, si vola ancora un attimo, si rivede la giocata, un tocco la salta e arriva il rapporto della partita vera
func prova_dal_volo_al_rapporto() -> void:
	var g: Principale = (load("res://avvio/principale.tscn") as PackedScene).instantiate() as Principale
	g.nuovi_comandi = func() -> SorgenteComandi: return Pilota.new()
	g.missione = Modi.missione(&"dogfight", {"aereo": "f6f", "seme": 1, "difficolta": "facile"})
	g.seme = 1
	radice.add_child(g)
	if g.scena != &"volo":
		g.vai(&"volo")
		await g.scena_cambiata
	var p: Battaglia = Sessione.partita as Battaglia
	while p.passo_n < AL_MASSIMO and g._finale.migliore == null:
		Sessione.un_passo()
		g._finale._physics_process(0.0)
	verifica(g._finale.migliore != null, "un abbattimento a %.0f s" % p.secondi())
	p.esito = &"vittoria"
	p.finita = true
	Sessione.un_passo()
	var alla_fine: float = p.secondi()      # poi si vola ancora qualche secondo: quelli non sono del volo
	for i: int in 900:
		if Sessione.in_ripresa() and (g.attuale as ScenaVolo).regia.filmato != null:
			break
		await radice.get_tree().process_frame
	verifica(Sessione.in_ripresa() and Sessione.partita != p, "si rivede la giocata")
	verifica(p.passo_n - g._finale.migliore.passo < 600, "senza aspettare: %d passi dopo il colpo" % (p.passo_n - g._finale.migliore.passo))
	# 22/12, solo su GitHub: finito il filmato la battaglia rifatta vola ancora qualche istante dietro il sipario, e un altro abbattimento restava segnato
	var mio: Evento = Evento.new()
	mio.tipo = Evento.Tipo.ABBATTUTO
	mio.da = Sessione.partita.giocatore.id
	mio.chi = g._finale.migliore.preda
	g._finale._mia = false
	g._finale.dimentica()
	g._finale._ritratti.append(Sessione.partita.istantanea())
	Sessione.partita.passo_n += 1
	Sessione.evento.emit(mio)
	verifica(g._finale.migliore == null, "la ripresa non si segna i suoi colpi")
	g._finale._mia = true
	(g.attuale as ScenaVolo).regia.salta()
	while g.scena != &"debriefing":
		await g.scena_cambiata
	await fotogrammi(4)
	var d: SchermataDebriefing = g.attuale as SchermataDebriefing
	verifica(d.vinta and is_equal_approx(d._secondi, alla_fine), "il rapporto è della partita vera, col tempo alla fine del volo")
	verifica(not Sessione.in_ripresa() and g._finale.migliore == null, "e la ripresa è finita")
	uguale(Engine.time_scale, 1.0, "il tempo è quello normale")
	Sessione.chiudi()
	g.queue_free()
	await fotogrammi(2)


## in campagna si rivede il colpo più bello, non l'ultimo: la nave più del caccia, due in fila più di uno
func prova_quale_si_sceglie() -> void:
	var caccia: Aereo = Aereo.new()
	var bombardiere: Aereo = Aereo.new()
	bombardiere.ruolo = &"bombardiere"
	var nave: Nave = Nave.new()
	nave.classe = &"cacciatorpediniere"
	var portaerei: Nave = Nave.new()
	portaerei.classe = &"portaerei"
	var v: Callable = func(m: Mezzo, insieme: int = 0, distanza: float = 250.0, quota: float = 1500.0, ultimo: bool = false) -> float:
		return RipresaFinale.valore(m, insieme, distanza, quota, ultimo)
	verifica(v.call(bombardiere) > v.call(caccia), "un bombardiere più di un caccia")
	verifica(v.call(nave) > v.call(bombardiere, 1), "una nave più di due aerei")
	verifica(v.call(portaerei) > v.call(nave, 1, 100.0, 40.0), "una portaerei più di tutto")
	verifica(v.call(caccia, 1) > v.call(bombardiere), "due in pochi secondi più di uno")
	verifica(v.call(caccia, 0, 100.0) > v.call(caccia) and v.call(caccia) > v.call(caccia, 0, 600.0), "da vicino più che da lontano")
	verifica(v.call(caccia, 0, 600.0, 1500.0, true) > v.call(caccia, 0, 100.0), "e l'ultimo rimasto più degli altri caccia")


## una nave affondata in una missione vera: si rifà, affonda allo stesso passo e la camera la guarda dalla parte di chi l'ha colpita
func prova_una_nave() -> void:
	var r: RipresaFinale = RipresaFinale.new()
	radice.add_child(r)
	var m: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/op4-m4.json"))
	Sessione.inizia(Battaglia.new(), m, 5, Pilota.new())
	var b: Battaglia = Sessione.partita as Battaglia
	for i: int in 300:
		Sessione.un_passo()
	var nemica: Nave = null
	for n: Nave in b.navi:
		if n.squadra != b.giocatore.squadra and (nemica == null or n.lunga() > nemica.lunga()):
			nemica = n
	r._ritratti.append(b.istantanea())
	for i: int in 240:
		Sessione.un_passo()
	b.eventi.clear()
	b.evento(Evento.Tipo.NAVE_AFFONDA, nemica.pos, nemica.id, b.giocatore.id)
	Sessione.evento.emit(b.eventi[0])
	verifica(r.migliore != null and r.migliore.preda == nemica.id and r.migliore.lunga == nemica.lunga(), "la nave è il momento migliore")
	verifica(is_equal_approx(r.migliore.lato.length(), 1.0), "si sa da che parte sta chi l'ha colpita")
	for via: Vector2 in [r.migliore.lato, Vector2(0.0, 1.0), Vector2(0.0, -1.0)]:
		r.migliore.lato = Vector2(maxf(absf(via.x), 0.7 * absf(via.y)), via.y).normalized()
		_fuori_dallo_scafo(RipresaFinale.filmato_bersaglio(r.migliore, 3.2), nemica)
	r._evento(Evento.new(Evento.Tipo.SALTO))
	verifica(r.migliore == null and r._ritratti.is_empty(), "guasto voluto: un momento tagliato dal salto in un altro posto non si rivede")
	Sessione.chiudi()
	r.queue_free()


func _fuori_dallo_scafo(f: Filmato, nemica: Nave) -> void:
	verifica(f != null and f.inquadrature.size() == 2 and f.durata() < 9.0, "due inquadrature, meno di nove secondi")
	uguale(f.inquadrature[0]["chi"], "giocatore", "prima chi l'ha colpita")
	for q: Dictionary in f.inquadrature.slice(1):
		for dove: Array in [q["da"], q["a"], (q["in_piedi"] as Dictionary)["da"], (q["in_piedi"] as Dictionary)["a"]]:
			verifica((absf(dove[0]) > nemica.larga() * 0.5 + 8.0 or absf(dove[2]) > nemica.lunga() * 0.5 + 8.0) and float(dove[1]) > 3.0,
				"la camera sta fuori dallo scafo e sopra il mare: %s, scafo %.0f × %.0f" % [dove, nemica.larga(), nemica.lunga()])


## chi le riprese le ha spente e chi perde va dritto al risultato
func prova_quando_non_c_e() -> void:
	var r: RipresaFinale = RipresaFinale.new()
	radice.add_child(r)
	verifica(not r.pronta(), "senza partita niente")
	_gioca(1)
	verifica(not r.pronta(), "appena cominciata niente")
	(Sessione.partita as Battaglia).finita = true
	(Sessione.partita as Battaglia).esito = &"sconfitta"
	r.migliore = RipresaFinale.Momento.new()
	verifica(not r.pronta(), "guasto voluto: chi perde non rivede niente")
	Sessione.partita.missione = &"sopravvivenza"
	verifica(r.pronta(), "nella sopravvivenza si cade sempre: lì sì")
	Impostazioni.scrivi("gioco/riprese", false)
	verifica(not r.pronta(), "riprese spente: niente")
	Impostazioni.scrivi("gioco/riprese", true)
	Sessione.chiudi()
	r.queue_free()


## le due inquadrature sono scritte come vuole la regia, di lato e in piedi
func prova_le_inquadrature() -> void:
	var f: Filmato = RipresaFinale.filmato(7, 3.2)
	verifica(f != null and f.inquadrature.size() == 2, "due inquadrature")
	verifica(f.durata() < 9.0, "in meno di nove secondi: %.1f" % f.durata())
	for q: Dictionary in f.inquadrature:
		verifica(q.has("in_piedi"), "anche col telefono in piedi")
