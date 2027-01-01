extends "res://prove/nucleo/base_battaglia.gd"
## Il duello in coda, richiesta di Davide del 23/12: chi si insegue va al passo di chi gioca anche da colpito, non gli arriva addosso,
## fa le piroette e, abbattuto, gli lascia libera la strada. Ogni prova confronta con l'inseguimento spento, cioè col difetto.


## un caccia solo, trecento metri davanti, stessa rotta, che ce l'ha con chi gioca
func _duello(acceso: bool, seme: int = 1) -> Battaglia:
	var b: Battaglia = _apri(_missione([_gruppo("preda", "a6m", "giappone", 1, [0, 3000, -300], 0, {"tipo": "attacca", "gruppi": ["giocatore"]})]), seme)
	b.inseguimento.accesa = acceso
	b.mischia.accesa = false
	_senza_duello(b)      # qui si prova il passo di chi non è ancora nel duello; il duello è in prova_duello_vicino
	return b


func _preda(b: Battaglia) -> Aereo:
	return b.gruppi[&"preda"].membri[0]


## il motore quasi fermo e le lamiere aperte, come dopo una buona raffica
func _rompi_il_motore(b: Battaglia, a: Aereo) -> void:
	var dn: Danni = a.danni as Danni
	for i: int in dn.sagoma.quante:
		dn.integ[i] = minf(dn.integ[i], dn.pieni[i] * 0.55)
	for i: int in dn.motori:
		dn.integ[i] = minf(dn.integ[i], dn.pieni[i] * 0.06)
	dn.aggiorna(a, b._ev)


## vola seguendo la preda col pollice finto; restituisce il passo più lento di lei e il più lento di chi gioca, m/s, dopo l'avvio
func _insegui(b: Battaglia, secondi: float, ferita: bool) -> Vector2:
	var chi: Pollice = Pollice.new()
	chi._caso = Caso.new(7)
	var a: Aereo = _preda(b)
	var lenta: float = INF
	var mio: float = INF
	for i: int in int(secondi * 60.0):
		if ferita:
			_rompi_il_motore(b, a)
		b.eventi.clear()
		var c: ComandiVolo = chi.decidi(b)
		c.fuoco = false
		b.passo(c)
		b.passo_n += 1
		if i > 4 * 60 and a.vivo and a.passo_coda >= 0.0 and a.pos.distance_to(b.giocatore.pos) < 600.0:
			lenta = minf(lenta, a.tas)
			mio = minf(mio, b.giocatore.tas)
	return Vector2(lenta, mio)


func prova_da_colpito_tiene_il_passo() -> void:
	var con: Vector2 = _insegui(_duello(true), 20.0, true)
	var senza: Vector2 = _insegui(_duello(false), 20.0, true)
	nota("preda col motore rotto: la più lenta a %.0f m/s (spento: %.0f), chi insegue a %.0f" % [con.x, senza.x, con.y])
	verifica(senza.x < 62.0, "senza, rallenta fino a farsi tamponare: la prova misura il difetto (%.0f m/s)" % senza.x)
	verifica(con.x > 68.0, "inseguita, non scende sotto il passo di chi la insegue (%.0f m/s)" % con.x)
	verifica(con.y > 60.0, "e chi insegue non resta appeso (%.0f m/s)" % con.y)


func prova_fa_le_figure() -> void:
	var b: Battaglia = _duello(true)
	var a: Aereo = _preda(b)
	var p: PilotaIA = a.pilota as PilotaIA
	var chi: Pollice = Pollice.new()
	chi._caso = Caso.new(7)
	var rovescio: int = 0          # passi a testa in giù: la botte
	var dietro: int = 0
	var su: float = -INF
	var giu: float = INF
	var viste: Dictionary[int, bool] = {}
	for i: int in 40 * 60:
		b.eventi.clear()
		var c: ComandiVolo = chi.decidi(b)
		c.fuoco = false
		b.passo(c)
		b.passo_n += 1
		if p.dietro == null:
			continue
		dietro += 1
		rovescio += int(a.sopra().y < -0.5)
		su = maxf(su, a.pos.y)
		giu = minf(giu, a.pos.y)
		if p.manovra == Manovre.Tipo.DANZA:
			viste[Manovre.FIGURE[p.figura % Manovre.FIGURE.size()]] = true
	nota("inseguita %d s su 40: %d figure diverse, %.0f m di quota, %.1f s a testa in giù" % [dietro / 60, viste.size(), su - giu, rovescio / 60.0])
	verifica(dietro > 20 * 60, "si lascia inseguire (%d s)" % [dietro / 60])
	verifica(viste.size() >= 4, "non fa sempre la stessa cosa (%d)" % viste.size())
	verifica(su - giu > 80.0, "va su e giù (%.0f m)" % (su - giu))
	verifica(rovescio > 30, "e fa la piroetta, a testa in giù per un momento (%.1f s)" % (rovescio / 60.0))


func prova_abbattuto_lascia_la_strada() -> void:
	var scarti: Array[float] = []
	for acceso: bool in [true, false]:
		var b: Battaglia = _duello(acceso)
		var a: Aereo = _preda(b)
		_vola(b, 1.0)
		var io: Aereo = b.giocatore
		a.metti(io.pos + io.avanti() * 150.0, io.avanti(), 80.0)
		(a.danni as Danni).abbatti(a, io.id, b._ev)
		var linea: Vector3 = io.avanti()
		var da: Vector3 = io.pos
		_vola(b, 2.5)
		var r: Vector3 = a.pos - da
		scarti.append(Vector2(r.x - linea.x * r.dot(linea), r.z - linea.z * r.dot(linea)).length())
	nota("abbattuto a 150 m, dopo 2,5 s è di lato di %.0f m (spento: %.0f)" % [scarti[0], scarti[1]])
	verifica(scarti[0] > 30.0 and scarti[0] > scarti[1] + 20.0, "il relitto scarta via dal muso (%.0f m contro %.0f)" % [scarti[0], scarti[1]])


func prova_colpito_non_torna_addosso() -> void:
	var passa: Array[float] = []
	for acceso: bool in [true, false]:
		var b: Battaglia = _duello(acceso)
		var a: Aereo = _preda(b)
		_vola(b, 1.0)
		var io: Aereo = b.giocatore
		# di fronte, sulla stessa linea, e lo abbiamo appena colpito
		a.metti(io.pos + io.avanti() * 600.0, -io.avanti(), 90.0)
		(a.pilota as PilotaIA).colpito(io.id)
		var vicino: float = INF
		for i: int in 6 * 60:
			_vola(b, 1.0 / 60.0)
			vicino = minf(vicino, a.pos.distance_to(b.giocatore.pos))
		passa.append(vicino)
	nota("colpito e di fronte: passa a %.0f m (spento: %.0f)" % [passa[0], passa[1]])
	verifica(passa[0] > 100.0 and passa[0] > passa[1] + 40.0, "gli passa di lato, non addosso (%.0f m contro %.0f)" % [passa[0], passa[1]])


## anche chi arriva da dietro: l'urto in coda abbatteva chi vola dritto (trovato su op8-g2)
func prova_non_tampona() -> void:
	var passa: Array[float] = []
	for acceso: bool in [true, false]:
		var b: Battaglia = _duello(acceso)
		var a: Aereo = _preda(b)
		_vola(b, 1.0)
		var io: Aereo = b.giocatore
		a.metti(io.pos - io.avanti() * 130.0, io.avanti(), io.tas + 30.0)
		var vicino: float = INF
		for i: int in 5 * 60:
			_vola(b, 1.0 / 60.0)
			vicino = minf(vicino, a.pos.distance_to(b.giocatore.pos))
		passa.append(vicino)
	nota("arriva da dietro: passa a %.0f m (spento: %.0f)" % [passa[0], passa[1]])
	verifica(passa[0] > 15.0 and passa[0] > passa[1] + 8.0, "non gli finisce in coda (%.0f m contro %.0f)" % [passa[0], passa[1]])


## il «Realistico» resta com'era, e la copia di un inseguimento a metà va avanti uguale
func prova_realistico_e_copia() -> void:
	var m: Dictionary = VoloLibero.dati({"quanti": 4})
	m["volo"] = {"profilo": "realistica"}
	var r: Battaglia = _apri(m)
	_vola(r, 20.0)
	for a: Aereo in r.aerei:
		verifica(a.passo_coda == 0.0 and (a.pilota == null or (a.pilota as PilotaIA).dietro == null), "col volo fisico nessuno va al passo")
	var b: Battaglia = _duello(true)
	_insegui(b, 9.0, false)
	verifica((_preda(b).pilota as PilotaIA).dietro != null, "l'inseguimento è cominciato")
	var c: Battaglia = b.istantanea() as Battaglia
	_vola(b, 8.0)
	_vola(c, 8.0)
	uguale(_impronta(c), _impronta(b), "la copia va avanti identica")


## 25/12, Battaglia aperta: chi mitragliava l'aeroporto, chi scortava i bombardieri e chi si era appena staccato dal ponte tirava dritto con chi
## gioca in coda (15 su 56). Ci si mette dietro a ognuno che sta eseguendo un ordine, e dopo un secondo deve pensare a sé
func prova_chi_ha_un_ordine_lo_lascia() -> void:
	const CHE: Array[String] = ["mitraglia", "scorta", "appena decollato"]
	var ordini: Dictionary[String, int] = {}
	var tira_dritto: Array[String] = []             # una lista vera: un PackedStringArray passato a una funzione è una copia
	for seme: int in [1, 2, 3, 4, 5, 6, 7]:         # chi parte per primo cambia da una partita all'altra: si va avanti finché non si sono visti tutti e tre
		if not ordini.has_all(CHE):
			_insegui_chi_ha_un_ordine(seme, ordini, tira_dritto)
	nota("inseguiti mentre eseguivano un ordine: %s" % ordini)
	for che: String in CHE:
		verifica(ordini.has(che), "ce n'è almeno uno: %s" % che)
	verifica(tira_dritto.is_empty(), "nessuno tira dritto con chi gioca in coda: %s" % ", ".join(tira_dritto))


func _insegui_chi_ha_un_ordine(seme: int, ordini: Dictionary[String, int], tira_dritto: Array[String]) -> void:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": "f4f", "seme": seme})
	m["difficolta"] = "medio"
	m["senza_danni"] = true
	var b: Battaglia = _apri(m, seme)
	var c: ComandiVolo = ComandiVolo.new()
	var provati: Dictionary[int, bool] = {}
	while b.secondi() < 330.0:           # le ondate che mitragliano arrivano dopo i due minuti e mezzo
		# si comincia presto: con tanti aerei insieme la scorta dei primi bombardieri passa dall'ordine alla mischia già al secondo 17
		var a: Aereo = _con_un_ordine(b, provati, ordini) if b.secondi() > 6.0 else null
		if a == null:
			# fra un inseguimento e l'altro nessuno lo pilota: senza rimetterlo in quota prima o poi finisce in mare o contro una nave
			if b.giocatore.pos.y < 900.0 or b.giocatore.pos.y > 2500.0:
				b.giocatore.metti(Vector3(b.giocatore.pos.x, 1500.0, b.giocatore.pos.z), Vector3.FORWARD, 100.0)
				(b.giocatore.modello as VoloArcade).inizia(b.giocatore)
			_un_passo(b, c)
			continue
		provati[a.id] = true
		var g: GruppoMissione = b.gruppi[b.gruppo_di(a.id)]
		var ordine: String = _ordine(g)
		var figure: int = 0
		var da_altri: bool = false          # abbattuto da un terzo mentre lo si inseguiva: non dice niente su come scappa, se ne prova un altro
		for i: int in 4 * 60:
			if not a.vivo:
				da_altri = b.eventi.any(func(e: Evento) -> bool: return e.tipo == Evento.Tipo.ABBATTUTO and e.chi == a.id and e.da >= 0 and e.da != a.id)
				break
			# alla sua quota, non sulla sua scia: dietro a chi sale dal ponte, 350 m più giù, c'è la nave
			var dove: Vector3 = Vector3(a.vel.x, 0.0, a.vel.z).normalized()
			b.giocatore.metti(a.pos - dove * 350.0, dove, a.vel.length())
			(b.giocatore.modello as VoloArcade).inizia(b.giocatore)
			_un_passo(b, c)
			if (a.pilota as PilotaIA).manovra == Manovre.Tipo.DANZA:
				figure += 1
		if da_altri:
			continue
		ordini[ordine] = ordini.get(ordine, 0) + 1
		if figure < 2 * 60 or not a.vivo:
			tira_dritto.append("%s (%s) al secondo %.0f: figure per %.1f s su 4" % [g.nome, ordine, b.secondi(), figure / 60.0])
	verifica(b.giocatore.vivo, "chi gioca è sempre rimasto in volo, se no non insegue nessuno")


func _un_passo(b: Battaglia, c: ComandiVolo) -> void:
	b.eventi.clear()
	b.passo(c)
	b.passo_n += 1


func _ordine(g: GruppoMissione) -> String:
	return "appena decollato" if g.partenza == GruppoMissione.Partenza.SUL_PONTE else String(g.compito["tipo"])


## prima chi si è appena staccato dal ponte: fra pochi secondi non lo è più. Poi chi esegue un ordine non ancora visto: anche la scorta dura poco,
## appena i bombardieri hanno sganciato torna a casa con loro
func _con_un_ordine(b: Battaglia, provati: Dictionary[int, bool], ordini: Dictionary[String, int]) -> Aereo:
	var altro: Aereo = null
	for a: Aereo in b.aerei:
		if a.vivo and not a.a_terra and a.squadra != b.giocatore.squadra and a.ruolo == &"caccia" and a.pilota != null and not (a.modello is Rullaggio) \
				and not provati.has(a.id) and not (a.pilota as PilotaIA).libero and a.pos.y > 100.0:
			var g: GruppoMissione = b.gruppi[b.gruppo_di(a.id)]
			if g.partenza == GruppoMissione.Partenza.SUL_PONTE:
				return a
			if altro == null or (ordini.has(_ordine(b.gruppi[b.gruppo_di(altro.id)])) and not ordini.has(_ordine(g))):
				altro = a
	return altro
