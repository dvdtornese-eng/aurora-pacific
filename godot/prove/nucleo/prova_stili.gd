extends "res://prove/nucleo/base_battaglia.gd"
## Gli stili del compito «attacca» si vedono davvero: chi fa le passate scende, spara e risale; chi duella gira; chi sta in coda non
## molla la sua preda.

class Conto:
	extends RefCounted
	var passi: int = 0
	var passaggi: int = 0            ## passi in colpisco e scappo o passaggio di fianco
	var salite: int = 0              ## passi a riprendere quota lontano dalla lotta
	var cambi: int = 0               ## volte che ha cambiato preda con la vecchia ancora viva
	var dietro: int = 0              ## passi nel cono di coda della preda, sotto i 900 m
	var girate: float = 0.0          ## rad di virata in tutto
	var su_e_giu: float = 0.0        ## m di quota fatti in tutto, in su e in giù
	var volte: int = 0               ## passaggi cominciati
	var persi: int = 0
	var presi: int = 0
	var a_segno: int = 0


func _scontro(stile: String, chi: String, contro: String, seme: int, secondi: float = 150.0, livello: String = "normale") -> Conto:
	var dati: Dictionary = _missione([
		_gruppo("zero", chi, "giappone" if chi in ["a6m", "a5m"] else "usa", 2, [300, 3500, 0], 0, {"tipo": "attacca", "gruppi": ["preda"], "stile": stile}, {"esperienza": livello}),
		_gruppo("preda", contro, "usa" if chi in ["a6m", "a5m"] else "giappone", 3, [0, 3000, -2600], 0, {"tipo": "rotta", "punti": [[0, 3000, -9000], [9000, 3000, -9000], [9000, 3000, 0]], "poi": "gira"})])
	dati["giocatore"]["pos"] = [15000, 5500, 15000]
	var b: Battaglia = _apri(dati, seme)
	var c: Conto = Conto.new()
	var prima: Dictionary[int, int] = {}
	var tempo_e: Dictionary[int, int] = {}
	var g: GruppoMissione = b.gruppi[&"zero"]
	var prede: GruppoMissione = b.gruppi[&"preda"]
	var fermi: ComandiVolo = ComandiVolo.new()
	for i: int in int(secondi * 60.0):
		b.eventi.clear()
		b.passo(fermi)
		b.passo_n += 1
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.COLPO_AEREO:
				var chi_spara: Aereo = b.aereo_di(e.da)
				c.a_segno += 1 if chi_spara != null and g.sq.membri.has(chi_spara) else 0
		for a: Aereo in g.sq.membri:
			var p: PilotaIA = a.pilota as PilotaIA
			c.passi += 1
			c.passaggi += 1 if p.manovra in [Manovre.Tipo.PASSAGGI, Manovre.Tipo.FIANCO, Manovre.Tipo.BOOM_ZOOM] else 0
			c.salite += 1 if p.manovra == Manovre.Tipo.SALITA else 0
			c.girate += absf(Compiti.virata(a)) / 60.0
			c.su_e_giu += absf(a.vel.y) / 60.0
			var ora: int = p.tempo_e if p.manovra == Manovre.Tipo.PASSAGGI else (p.fase if p.manovra == Manovre.Tipo.FIANCO else 0)
			c.volte += 1 if ora == 1 and tempo_e.get(a.id, 0) != 1 else 0
			tempo_e[a.id] = ora
			var o: Aereo = b.aereo_di(p.bersaglio_corrente)
			if prima.has(a.id) and prima[a.id] != p.bersaglio_corrente:
				var vecchia: Aereo = b.aereo_di(prima[a.id])
				c.cambi += 1 if vecchia != null and vecchia.vivo else 0
			if o != null:
				prima[a.id] = o.id
				var d: Vector3 = o.pos - a.pos
				c.dietro += 1 if d.length() < 900.0 and o.avanti().dot(d.normalized()) > 0.8 else 0
	c.persi = 2 - g.sq.membri.size()
	c.presi = 3 - prede.sq.membri.size()
	return c


func _riga(nome: String, c: Conto) -> void:
	var n: float = maxf(1.0, c.passi)
	nota("%s: passaggi %3.0f%% del tempo (%d), risale %3.0f%%, dietro %3.0f%%, cambi %d, gira %.0f°/s, su e giù %.0f m/s, a segno %d, presi %d persi %d" % [nome,
		100.0 * c.passaggi / n, c.volte, 100.0 * c.salite / n, 100.0 * c.dietro / n, c.cambi, rad_to_deg(c.girate) / (n / 60.0), c.su_e_giu / (n / 60.0),
		c.a_segno, c.presi, c.persi])


func prova_caccia_contro_caccia() -> void:
	var passata: Conto = _scontro("passata", "a6m", "f4f", 1)
	var duello: Conto = _scontro("duello", "a6m", "f4f", 1)
	var coda: Conto = _scontro("coda", "a6m", "f4f", 2)
	_riga("passata", passata)
	_riga("duello ", duello)
	_riga("coda   ", coda)
	verifica(passata.passaggi > passata.passi * 0.8, "chi fa le passate colpisce e scappa")
	verifica(passata.volte >= 5 and passata.volte <= 30, "in due minuti e mezzo %d passaggi" % passata.volte)
	# la preda si difende (dal 22/12 il gregario attaccato non rientra più in formazione da solo): su e giù ci va anche chi duella,
	# la differenza sta nelle virate. Il confronto sulla quota si fa qui sotto, con una preda che tira dritto
	var gira_p: float = 0.0
	var gira_d: float = 0.0
	for seme: int in 4:
		var p: Conto = passata if seme == 0 else _scontro("passata", "a6m", "f4f", 1 + seme)
		var d: Conto = duello if seme == 0 else _scontro("duello", "a6m", "f4f", 1 + seme)
		gira_p += p.girate / maxf(1.0, p.passi)
		gira_d += d.girate / maxf(1.0, d.passi)
	verifica(gira_d > gira_p * 1.3, "in quattro battaglie chi duella vira più di chi fa le passate (%.2f volte)" % (gira_d / gira_p))
	verifica(duello.passaggi == 0 and duello.a_segno > 0, "chi duella resta nella lotta")
	verifica(duello.dietro > passata.dietro, "chi duella sta più tempo dietro alla preda")
	uguale(coda.cambi, 0, "chi sta in coda non cambia preda finché è viva")
	verifica(coda.dietro > coda.passi * 0.25, "e le sta dietro")


## contro chi non può scansarsi la differenza è nella quota
func prova_contro_chi_tira_dritto() -> void:
	var passata: Conto = _scontro("passata", "a6m", "c47", 1, 60.0)
	var duello: Conto = _scontro("duello", "a6m", "c47", 1, 60.0)
	_riga("passata", passata)
	_riga("duello ", duello)
	verifica(passata.su_e_giu / passata.passi > duello.su_e_giu / duello.passi * 1.5, "chi fa le passate scende e risale più di chi duella")


func prova_contro_chi_ha_un_mitragliere() -> void:
	var passata: Conto = _scontro("passata", "a6m", "tbf", 1)
	var coda: Conto = _scontro("coda", "a6m", "tbf", 1)
	_riga("passata", passata)
	_riga("coda   ", coda)
	# una battaglia sola non basta: spostare di mezzo metro i cannoni dello Zero o la torretta dell'Avenger la cambia dall'inizio alla fine
	# (22/12). Si contano quattro battaglie; il tempo in coda balla da solo, i colpi a segno no (su otto semi 546 contro 186)
	var volte: int = 0
	var sta: Array[float] = [0.0, 0.0]
	var segno: Array[int] = [0, 0]
	for seme: int in 4:
		var p: Conto = passata if seme == 0 else _scontro("passata", "a6m", "tbf", 1 + seme)
		var c: Conto = coda if seme == 0 else _scontro("coda", "a6m", "tbf", 1 + seme)
		volte += p.volte
		sta[0] += p.dietro / maxf(1.0, p.passi)
		sta[1] += c.dietro / maxf(1.0, c.passi)
		segno[0] += p.a_segno
		segno[1] += c.a_segno
	verifica(volte >= 20 and volte <= 100, "%d passaggi veri in quattro battaglie, non attacchi e fughe a ogni passo" % volte)
	verifica(sta[1] > sta[0], "chi sta in coda si mette dietro più di chi passa (%.2f volte)" % (sta[1] / sta[0]))
	verifica(segno[1] > segno[0] * 3 / 2, "e col rischio che costa colpisce molto di più (%d contro %d)" % [segno[1], segno[0]])
	verifica(passata.a_segno > 10 and coda.a_segno > 10, "colpiscono (%d e %d)" % [passata.a_segno, coda.a_segno])


func prova_lo_stile_cambia_col_compito() -> void:
	var b: Battaglia = _apri(_missione([
		_gruppo("zero", "a6m", "giappone", 2, [0, 3000, 5000], 0, {"tipo": "attacca", "gruppi": ["preda"], "stile": "coda"}),
		_gruppo("preda", "f4f", "usa", 1, [0, 3000, -3000], 0, {"tipo": "rotta", "punti": [[0, 3000, -9000]], "poi": "gira"})]))
	_vola(b, 0.1)
	var g: GruppoMissione = b.gruppi[&"zero"]
	uguale((g.sq.membri[0].pilota as PilotaIA).stile, PilotaIA.Stile.CODA, "lo stile della missione arriva al pilota")
	g.assegna({"tipo": "pattuglia", "centro": "preda", "raggio_m": 1500, "ingaggia_m": 0}, b.passo_n)
	_vola(b, 0.1)
	uguale((g.sq.membri[0].pilota as PilotaIA).stile, PilotaIA.Stile.LIBERO, "con un altro compito torna a decidere lui")


## chi arriva da molto più in alto scende e attacca: in op8-g1 due Hellcat, 2900 m sopra la preda, continuavano a salire e non attaccavano mai,
## mentre la radio diceva «ci sono passati accanto» (22/12)
func prova_chi_e_molto_sopra_scende_e_attacca() -> void:
	for seme: int in 3:
		var dati: Dictionary = _missione([
			_gruppo("alti", "f6f", "usa", 2, [0, 5900, 6000], 0, {"tipo": "attacca", "gruppi": ["preda"], "stile": "passata"}, {"velocita": 130}),
			_gruppo("preda", "a6m", "giappone", 2, [0, 3000, 0], 0, {"tipo": "rotta", "punti": [[0, 3000, -9000], [9000, 3000, -9000], [9000, 3000, 0]], "poi": "gira"})])
		dati["giocatore"]["pos"] = [15000, 5500, 15000]
		var b: Battaglia = _apri(dati, 1 + seme)
		var vicino: float = INF
		for s: int in 90:
			_vola(b, 1.0)
			for a: Aereo in b.gruppi[&"alti"].membri:
				for o: Aereo in b.gruppi[&"preda"].membri:
					vicino = minf(vicino, a.pos.distance_to(o.pos)) if a.vivo and o.vivo else vicino
		verifica(vicino < 500.0, "seme %d: in un minuto e mezzo sono addosso alla preda (%.0f m)" % [1 + seme, vicino])
