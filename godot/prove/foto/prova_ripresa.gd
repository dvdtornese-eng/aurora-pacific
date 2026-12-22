extends Prova
## L'ultimo abbattimento rivisto alla fine del dogfight: è la stessa partita, rifatta da un ritratto e dai comandi registrati.

const AL_MASSIMO: int = 60 * 420

class Pilota extends SorgenteComandi:
	var chi: PilotaFinto = PilotaFinto.new()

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
		nota("seme %d: %s a %.0f s, ultimo %d al passo %d, ritratti %d" % [seme, p.esito, p.passo_n / 60.0, r._preda, r._passo, r._ritratti.size()])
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
	var passo: int = r._passo
	var preda: int = r._preda
	var esito: bool = await r.mostra(s, sipario)
	Sessione.evento.disconnect(ascolta)
	verifica(esito, "nella partita rifatta cade lo stesso aereo")
	verifica(dette.has(Evento.Tipo.ABBATTUTO), "e lo si vede cadere: l'evento arriva alla scena")
	verifica(Sessione.partita != p and Sessione.in_ripresa(), "la partita vera non è stata toccata")
	verifica(Sessione.partita.passo_n >= passo and Sessione.partita.passo_n < passo + 240, "ci si ferma poco dopo (passo %d, abbattuto al %d)" % [Sessione.partita.passo_n, passo])
	uguale(Engine.time_scale, 1.0, "il tempo torna normale")
	uguale(Sessione.registrazione.passi(), p.passo_n, "la registrazione resta quella")
	verifica(not r.pronta() and r._preda == -1, "la stessa non si rivede due volte (%d)" % preda)
	Sessione.chiudi()
	s.queue_free()
	await fotogrammi(2)


func _solo_la_partita(r: RipresaFinale) -> void:
	var passo: int = r._passo
	var preda: int = r._preda
	var prima: Vector3 = Sessione.partita.giocatore.pos
	var ultimo: int = Sessione.partita.passo_n
	var p: Partita = r._da_dove().istantanea()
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


## chi le riprese le ha spente, chi perde e chi vola in campagna va dritto al risultato
func prova_quando_non_c_e() -> void:
	var r: RipresaFinale = RipresaFinale.new()
	radice.add_child(r)
	verifica(not r.pronta(), "senza partita niente")
	_gioca(1)
	verifica(not r.pronta(), "appena cominciata niente")
	(Sessione.partita as Battaglia).finita = true
	(Sessione.partita as Battaglia).esito = &"sconfitta"
	verifica(not r.pronta(), "guasto voluto: chi perde non rivede niente")
	Sessione.chiudi()
	r.queue_free()


## le due inquadrature sono scritte come vuole la regia, di lato e in piedi
func prova_le_inquadrature() -> void:
	var f: Filmato = RipresaFinale.filmato(7, 3.2)
	verifica(f != null and f.inquadrature.size() == 2, "due inquadrature")
	verifica(f.durata() < 9.0, "in meno di nove secondi: %.1f" % f.durata())
	for q: Dictionary in f.inquadrature:
		verifica(q.has("in_piedi"), "anche col telefono in piedi")
