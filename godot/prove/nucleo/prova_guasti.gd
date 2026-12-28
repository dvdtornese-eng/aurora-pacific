extends "res://prove/nucleo/base_battaglia.gd"
## I guasti che le altre prove non vedevano. Il controllo del 22/12 ha rotto il nucleo in 45 punti, uno alla volta: dodici
## rotture lasciavano tutto verde. Qui c'è un controllo per ognuna, più uno per ogni difetto vero trovato quel giorno.

const DT: float = 1.0 / 60.0

var sagome: Sagome = Sagome.new()
var armi: Armi = Armi.new()
var mare: MondoSim = MondoSim.new()


func _aereo(id: int, tipo: StringName, squadra: int, p: Vector3, velocita: float = 100.0) -> Aereo:
	var a: Aereo = Aereo.new()
	a.id = id
	a.tipo = tipo
	a.squadra = squadra
	a.metti(p, Vector3.FORWARD, velocita)
	Danni.prepara(a, sagome, armi)
	return a


## il gruppo `id` di una battaglia aperta, il suo primo aereo e i danni di un aereo
func _primo(b: Battaglia, id: StringName) -> Aereo:
	return b.gruppi[id].membri[0]


func _danni(a: Aereo) -> Danni:
	return a.danni as Danni


## un serbatoio squarciato: mezzo pieno al secondo
func _perde(d: Danni) -> void:
	for i: int in d.sagoma.quante:
		if d.sagoma.parte[i] == Sagome.Parte.SERBATOIO:
			d.perdite[i] = 0.5
	d.colpi_presi = 1


## un colpo che entra da dietro nella parte `i`
func _colpisci(b: Battaglia, a: Aereo, i: int, letalita: float) -> void:
	var d: Danni = _danni(a)
	var w: Armi.Arma = b.armi.arma(&"m2_50")
	d.colpo(a, i, d.sagoma.centro(i) + Vector3(0.0, 0.02, 0.05), Vector3.FORWARD, w, w.velocita, letalita, b.giocatore.id, b._ev, b.caso)


## una battaglia col giocatore lontano e un gruppo che va dritto per conto suo
func _in_volo(tipo: String, quanti: int = 1, parte: String = "giappone", altro: Dictionary = {}) -> Battaglia:
	var b: Battaglia = _apri(_missione([_gruppo("g", tipo, parte, quanti, [0, 2500, -9000], 90, {"tipo": "rotta", "punti": [[90000, 2500, -9000]]})], altro))
	_vola(b, 0.5)
	return b


# ---- armi ----

## ogni canna spara alla cadenza della sua arma: cannoni muti o a cadenza doppia non facevano fallire niente
func prova_ogni_arma_ha_la_sua_cadenza() -> void:
	var visti: int = 0
	for tipo: StringName in [&"a6m", &"f6f", &"f4u", &"p38", &"p39", &"ki61", &"sbd", &"tbf"]:
		if not sagome.ha(tipo):
			continue
		var eventi: Eventi = Eventi.new()
		var bal: Balistica = Balistica.new(armi)
		var a: Aereo = _aereo(1, tipo, Aereo.USA, Vector3(0.0, 2000.0, 0.0))
		a.comandi.fuoco = true
		a.comandi.fuoco_cannone = true
		var prima: PackedInt32Array = PackedInt32Array()
		for g: Armi.Gruppo in _danni(a).armamento.gruppi:
			prima.append(g.colpi)
		var caso: Caso = Caso.new(3)
		for k: int in 180:
			armi.spara(a, bal, eventi, DT, caso)
			eventi.svuota()
			bal.svuota()
		for k: int in prima.size():
			var g: Armi.Gruppo = _danni(a).armamento.gruppi[k]
			var attesi: float = minf(3.0 * g.arma.cadenza_vera / 60.0 * g.bocche.size(), prima[k])
			vicino(float(prima[k] - g.colpi), attesi, attesi * 0.03 + 2.0 * g.arma.veri_per_colpo, "%s, %s: colpi in 3 secondi" % [tipo, g.arma.chiave])
			verifica(prima[k] >= 50, "%s, %s: parte carico (%d)" % [tipo, g.arma.chiave, prima[k]])
			visti += 1
	verifica(visti >= 8, "provate %d armi" % visti)


## premere e lasciare il grilletto non spara più in fretta che tenerlo premuto
func prova_il_grilletto_a_scatti() -> void:
	var sparati: Array[int] = []
	for scatti: bool in [false, true]:
		var eventi: Eventi = Eventi.new()
		var bal: Balistica = Balistica.new(armi)
		var a: Aereo = _aereo(1, &"f6f", Aereo.USA, Vector3(0.0, 2000.0, 0.0))
		var caso: Caso = Caso.new(3)
		for k: int in 180:
			a.comandi.fuoco = not scatti or k % 2 == 0
			armi.spara(a, bal, eventi, DT, caso)
			eventi.svuota()
		sparati.append(bal.quanti)
	verifica(sparati[1] <= sparati[0], "a scatti %d colpi, tenendo premuto %d" % [sparati[1], sparati[0]])


## un proiettile smette di esistere quando finisce la sua vita
func prova_i_colpi_finiscono() -> void:
	for chiave: StringName in [&"m2_50", &"an_30", &"tipo97", &"tipo99_1", &"tipo99_2"]:
		var w: Armi.Arma = armi.arma(chiave)
		var bal: Balistica = Balistica.new(armi)
		var eventi: Eventi = Eventi.new()
		bal.lancia(Vector3(0.0, 5000.0, 0.0), Vector3(0.0, 0.0, -w.velocita), w.indice, 1, 0, false)
		bal.lancia(Vector3(0.0, 5000.0, 0.0), Vector3(0.0, 0.0, -w.velocita), w.indice, 1, 0, false, w.vita * 3.0)
		var fine: PackedFloat64Array = PackedFloat64Array()
		for k: int in 1200:
			var c: int = bal.quanti
			bal.passo(DT, [], mare, eventi, null)
			if bal.quanti < c:
				fine.append((k + 1) * DT)
			if bal.quanti == 0:
				break
		uguale(fine.size(), 2, "%s: i due colpi finiscono, uno alla volta" % chiave)
		if fine.size() == 2:
			vicino(fine[0], w.vita, 0.05, "%s: la vita di un colpo d'aereo" % chiave)
			vicino(fine[1], w.vita * 3.0, 0.05, "%s: chi tira più lontano lo dice" % chiave)
		verifica(w.velocita * w.vita < 2200.0 * armi.gittata, "%s: nessuno colpisce a più di due chilometri e mezzo" % chiave)      # 2,2 km fino al 25/12, poi Davide ha chiesto la gittata più lunga


## dove l'ala non c'è più, il colpo passa
func prova_la_parte_che_manca_non_ferma_i_colpi() -> void:
	var a: Aereo = _aereo(1, &"a6m", Aereo.GIAPPONE, Vector3.ZERO)
	var s: Sagome.Sagoma = _danni(a).sagoma
	var i: int = s.trova(Sagome.Parte.ALA_ESTERNA, -1)
	var c: Vector3 = s.centro(i)
	verifica(s.primo(c + Vector3.UP * 5.0, c - Vector3.UP * 5.0) >= 0.0 and s.ultima == i, "con l'ala il colpo si ferma")
	var chi: int = s.ultima
	s.primo(c + Vector3.UP * 5.0, c - Vector3.UP * 5.0, 1 << i)
	verifica(s.ultima != chi, "senza l'ala no")


# ---- danni ----

## senza nessuno ai comandi, senza motori, senza benzina: un aereo intero non resta in volo
func prova_chi_non_puo_volare_cade() -> void:
	for caso: String in ["pilota", "motori", "benzina"]:
		var b: Battaglia = _in_volo("a6m")
		var a: Aereo = _primo(b, &"g")
		var d: Danni = _danni(a)
		if caso == "pilota":
			d.piloti_vivi = 0
			d.salute_pilota = 0.0
		elif caso == "motori":
			for i: int in d.motori:
				d.integ[i] = 0.0
		else:
			_perde(d)
		d.aggiorna(a, b._ev)
		var e: Array[Evento] = _vola(b, 4.0)
		uguale(a.vivo, false, "senza %s non combatte più" % caso)
		verifica(d.fuori_combattimento(), "senza %s è perduto" % caso)
		uguale(_quanti(e, Evento.Tipo.ABBATTUTO), 1, "senza %s: annunciato una volta sola" % caso)
		verifica(a.modello is VoloCaduta, "senza %s cade, non vola" % caso)
		var alto: float = a.pos.y
		e = _vola(b, 90.0)
		verifica(a.pos.y < alto - 500.0, "senza %s scende (%.0f m)" % [caso, alto - a.pos.y])
		uguale(_quanti(e, Evento.Tipo.SCHIANTO_MARE), 1, "senza %s finisce in mare" % caso)
		verifica(not b.aerei.has(a), "senza %s: il relitto esce dall'elenco" % caso)


## con un motore solo un bimotore continua
func prova_il_bimotore_torna_con_un_motore() -> void:
	var b: Battaglia = _in_volo("p38", 1, "usa")
	var a: Aereo = _primo(b, &"g")
	_danni(a).integ[_danni(a).motori[0]] = 0.0
	_danni(a).aggiorna(a, b._ev)
	var basso: float = INF
	for k: int in 12:
		_vola(b, 10.0)
		basso = minf(basso, a.pos.y)
	verifica(a.vivo and basso > 60.0, "con un motore torna a casa: in due minuti mai sotto %.0f m" % basso)
	vicino(a.menomazioni.spinta, 0.5, 0.02, "con mezza spinta")


## chi la storia protegge non muore in nessun modo finché dura; dopo, sì
func prova_chi_e_protetto() -> void:
	var b: Battaglia = _in_volo("a6m", 1, "giappone")
	var a: Aereo = _primo(b, &"g")
	var d: Danni = _danni(a)
	b.proteggi(&"g", b.secondi() + 10.0, 0.4)
	_vola(b, 0.1)
	_perde(d)
	_vola(b, 3.0)
	vicino(d.carburante, 0.15, 0.001, "la benzina si ferma al 15%")
	for k: int in 6:
		for i: int in d.sagoma.quante:
			for n: int in 12:
				_colpisci(b, a, i, 1.0)
			d._botta(a, i, 400.0, b._ev)
		d.schegge(a, 400.0, b._ev, b.caso)
		_vola(b, 1.0)
	verifica(a.vivo and not d.fuori_combattimento(), "protetto: sei secondi di colpi, urti, schegge e benzina che esce")
	for i: int in d.sagoma.quante:
		verifica(d.frazione(i) >= 0.399, "la parte %d resta sopra il minimo (%.2f)" % [i, d.frazione(i)])
	_vola(b, 1.5)
	for i: int in d.sagoma.quante:
		d._botta(a, i, 4000.0, b._ev)
	_vola(b, 0.5)
	uguale(a.vivo, false, "finita la protezione cade come tutti")


## un colpo alla cassetta delle munizioni del muso ammutolisce le armi del muso, non quelle delle ali
func prova_munizioni_del_muso() -> void:
	var a: Aereo = _aereo(1, &"p38", Aereo.USA, Vector3(0.0, 2000.0, 0.0))
	var d: Danni = _danni(a)
	var i: int = d.sagoma.trova(Sagome.Parte.MUNIZIONI)
	verifica(i >= 0, "il P-38 ha le munizioni nella sagoma")
	uguale(d.sagoma.lato[i], 0, "stanno al centro")
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(4)
	for k: int in 400:
		if d.armamento.lati_fuori != 0:
			break
		d._ferisci_parte(a, i, 0.01, Vector3.FORWARD, armi.arma(&"m2_50"), 1.0, 1.0, eventi, caso)
	uguale(d.armamento.lati_fuori, 4, "tacciono le armi del muso")
	var bal: Balistica = Balistica.new(armi)
	a.comandi.fuoco = true
	a.comandi.fuoco_cannone = true
	for k: int in 60:
		armi.spara(a, bal, eventi, DT, caso)
	uguale(bal.quanti, 0, "e il P-38 non spara più")


## chi l'ha ridotto male resta l'autore, anche se poi lo finisce una scheggia della contraerea
func prova_l_abbattimento_resta_di_chi_l_ha_colpito() -> void:
	var b: Battaglia = _in_volo("a6m")
	var a: Aereo = _primo(b, &"g")
	var d: Danni = _danni(a)
	_colpisci(b, a, d.sagoma.trova(Sagome.Parte.FUSOLIERA), 0.1)
	for k: int in 40:
		b.scoppio_flak(a.pos + Vector3.UP, 26.0, Mezzo.USA, false)
	var e: Array[Evento] = _vola(b, 1.0)
	for x: Evento in e:
		if x.tipo == Evento.Tipo.ABBATTUTO:
			uguale(x.da, b.giocatore.id, "l'abbattimento è del giocatore")
	uguale(_quanti(e, Evento.Tipo.ABBATTUTO), 1, "è caduto")


# ---- urti e contraerea ----

func prova_due_aerei_che_si_centrano() -> void:
	var b: Battaglia = _in_volo("a6m", 2)
	var x: Aereo = _primo(b, &"g")
	var y: Aereo = b.gruppi[&"g"].membri[1]
	x.metti(Vector3(0.0, 2500.0, -9000.0), Vector3.FORWARD, 90.0)
	y.metti(Vector3(0.3, 2500.0, -9040.0), Vector3.BACK, 90.0)      # a due decimi di secondo: nessuno fa in tempo a scansarsi
	for a: Aereo in [x, y]:
		a.modello = VoloLontano.new()
	var e: Array[Evento] = _vola(b, 1.0)
	verifica(_quanti(e, Evento.Tipo.COLLISIONE) >= 1, "l'urto si sente")
	verifica(not x.vivo or not y.vivo, "a 180 m/s uno scontro non si supera")


## un urto si annuncia una volta, non a ogni passo in cui i due aerei si toccano (22/12: decine di eventi in op1-g1)
func prova_un_urto_si_conta_una_volta() -> void:
	var b: Battaglia = _in_volo("a6m", 2)
	var x: Aereo = _primo(b, &"g")
	var y: Aereo = b.gruppi[&"g"].membri[1]
	var ev: Eventi = Eventi.new()
	x.metti(Vector3(0.0, 2500.0, -9000.0), Vector3.FORWARD, 90.0)
	var lista: Array[Aereo] = [x, y]
	for k: int in 20:                                 # uno dentro l'altro, piano
		y.metti(x.pos + Vector3(4.0 - k * 0.1, 0.6, 1.0), Vector3.FORWARD, 88.0)
		Danni.collisioni(lista, 1.0 / 60.0, ev)
	uguale(ev.conta(Eventi.Tipo.COLLISIONE), 1, "un terzo di secondo a contatto è un urto solo")
	verifica((x.danni as Danni).colpi_presi in range(1, 13), "una botta per parte, non una per passo (%d)" % (x.danni as Danni).colpi_presi)
	y.metti(x.pos + Vector3(200.0, 0.0, 0.0), Vector3.FORWARD, 90.0)
	for k: int in 40:
		Danni.collisioni(lista, 1.0 / 60.0, ev)
	verifica((x.danni as Danni).urtato.is_empty(), "lontani, l'urto è finito")


## l'IA anticipa con la velocità delle armi che ha: i 20 mm dello Zero partono a 600 m/s, i calibro .50 a 890
func prova_la_mira_conosce_la_propria_arma() -> void:
	for tipo: String in ["a6m", "a5m", "f4f", "p40", "p38"]:
		var b: Battaglia = _in_volo(tipo, 1)
		var x: Aereo = _primo(b, &"g")
		x.metti(Vector3(0.0, 2500.0, -9000.0), Vector3.FORWARD, 100.0)
		for d: float in [150.0, 300.0]:
			var o: Aereo = Aereo.new()
			o.pos = x.pos + Vector3(0.0, 0.0, -d)
			o.vel = Vector3(90.0, 0.0, 0.0)
			var u: Vector3 = PilotaIA.new(x).mira(x, o, false)
			var forte: Armi.Gruppo = null
			for g: Armi.Gruppo in (x.danni as Danni).armamento.gruppi:
				if forte == null or g.arma.danno * g.arma.cadenza_vera * g.bocche.size() > forte.arma.danno * forte.arma.cadenza_vera * forte.bocche.size():
					forte = g
			var p: Vector3 = x.pos
			var v: Vector3 = x.vel + u * forte.arma.velocita
			var k: float = forte.arma.resistenza * MondoSim.densita_relativa(x.pos.y)
			var q: Vector3 = o.pos
			var manca: float = 1e9
			for i: int in 600:
				v = (v + Vector3(0.0, -Numeri.G / 600.0, 0.0)) / (1.0 + k * v.length() / 600.0)
				p += v / 600.0
				q += o.vel / 600.0
				manca = minf(manca, p.distance_to(q))
			verifica(manca < 0.6 + 0.012 * d, "%s a %.0f m: l'arma che fa più male passa a %.1f m" % [tipo, d, manca])



## indovinare dove sarà il bersaglio è più difficile con un colpo lento: l'errore di mira cresce col tempo che ci mette ad arrivare.
## Senza, coi cannoni che adesso anticipano giusto, gli Zero facevano dal 22 al 25% di danno in più e tre missioni non tornavano
func prova_col_colpo_lento_si_sbaglia_di_piu() -> void:
	var largo: Dictionary[String, float] = {}
	for tipo: String in ["a6m", "f4f"]:
		var b: Battaglia = _in_volo(tipo, 1)
		var x: Aereo = _primo(b, &"g")
		x.metti(Vector3(0.0, 2500.0, -9000.0), Vector3.FORWARD, 100.0)
		var o: Aereo = Aereo.new()
		o.pos = x.pos + Vector3(0.0, 0.0, -300.0)
		o.carico = 4.0
		var pi: PilotaIA = PilotaIA.new(x, ProfiliIA.Esperienza.VETERANO, 7)
		pi.bers = o
		var somma: float = 0.0
		for k: int in 400:
			pi.tempo += 2.0
			pi._fuoco(x, 1.0 / 60.0)
			somma += absf(pi._err_x1) + absf(pi._err_y1)
		largo[tipo] = somma / 800.0
	var volte: float = largo["a6m"] / largo["f4f"]
	verifica(volte > 1.15 and volte < 1.8, "a 300 m lo Zero sbaglia %.2f volte quanto un Wildcat (%s)" % [volte, largo])
	nota("a 300 m lo Zero sbaglia %.2f volte quanto un Wildcat" % volte)


## lo scoppio ferisce i nemici vicini, mai i propri; chi spara a tutti ferisce tutti
func prova_la_contraerea_sceglie() -> void:
	for a_tutti: bool in [false, true]:
		var b: Battaglia = _apri(_missione([
				_gruppo("loro", "a6m", "giappone", 1, [0, 2500, -9000], 90, {"tipo": "rotta", "punti": [[90000, 2500, -9000]]}),
				_gruppo("nostri", "f4f", "usa", 1, [0, 2500, -9400], 90, {"tipo": "rotta", "punti": [[90000, 2500, -9400]]})]))
		_vola(b, 0.2)
		for g: StringName in [&"loro", &"nostri"]:
			for k: int in 6:
				b.scoppio_flak(_primo(b, g).pos + Vector3.UP * 4.0, 26.0, Mezzo.USA, a_tutti)
		verifica(_danni(_primo(b, &"loro")).salute() < 1.0, "il nemico è ferito")
		uguale(_danni(_primo(b, &"nostri")).colpi_presi > 0, a_tutti, "il compagno %s" % ("anche: sparano a chiunque" if a_tutti else "no"))


## la mitragliera nel panico colpisce anche i suoi, e i suoi proiettili arrivano alla portata dichiarata
func prova_la_mitragliera_arriva_dove_dice() -> void:
	for a_tutti: bool in [false, true]:
		var b: Battaglia = _apri(_missione([], {"contraerea": [{"id": "f", "parte": "usa", "pos": [0, 0], "arma": "mitragliere_127", "portata_m": 1800, "efficacia": 1.0}]}))
		_vola(b, 0.1)
		var f: Batteria = b.batterie[0]
		f.a_tutti = a_tutti
		b.colpi.svuota()
		f._mitraglia(b.giocatore, b)
		uguale(b.colpi.quanti, 1, "un colpo parte")
		uguale(b.colpi.squadra[0], -1 if a_tutti else int(Mezzo.USA), "di chi è il colpo")
		var da: Vector3 = b.colpi.pos[0]
		var lontano: float = 0.0
		b.colpi.vel[0] = Vector3(0.0, 0.5, -0.866) * b.colpi.vel[0].length()
		while b.colpi.quanti > 0:
			lontano = (b.colpi.pos[0] - da).length()
			b.colpi.passo(DT, [], b.mondo, b._ev, b.caso)
		verifica(lontano >= 1750.0, "arriva a %.0f m, ne dichiara 1800" % lontano)


# ---- siluri ----

## prima di avere corso il tratto di sicurezza un siluro non scoppia
func prova_il_siluro_vuole_la_sua_corsa() -> void:
	for metri: float in [90.0, 700.0]:
		var b: Battaglia = _apri(_missione([], {"navi": [{"id": "x", "tipo": "akagi", "classe": "portaerei", "parte": "giappone", "pos": [0, 0, 0], "rotta": 90, "nodi": 0, "compito": {"tipo": "naviga", "schiva_m": 0}}]}))
		b.giocatore.carico_rimasto = 1
		b._carichi[b.giocatore.id] = [&"siluro_mk13"]
		b._molla(b.giocatore, &"giocatore", null, Vector3(0.0, 0.0, -70.0))
		b.ordigni[0].pos = Vector3(0.0, 0.5, metri)
		var e: Array[Evento] = _vola(b, 60.0)
		uguale(_quanti(e, Evento.Tipo.SILURO_A_SEGNO), 1, "da %d m arriva alla nave" % int(metri))
		uguale(_quanti(e, Evento.Tipo.NAVE_COLPITA), 0 if metri < 180.0 else 1, "da %d m %s" % [int(metri), "è troppo vicino per scoppiare" if metri < 180.0 else "scoppia"])


## gli aerosiluranti mirano dove la nave sarà: su una nave che corre il siluro arriva lo stesso
func prova_i_siluri_hanno_l_anticipo() -> void:
	var a_segno: int = 0
	for seme: int in [1, 2, 3]:
		var g: Dictionary = _gruppo("s", "tbf", "usa", 3, [9000, 300, 0], 270, {"tipo": "silura", "bersagli": ["x"], "aerei_per_bersaglio": 3, "separa_a_m": 1500, "uscita": "via"},
				{"carico": "siluro_mk13", "ruolo": "silurante", "velocita": 82, "esperienza": "asso"})
		var b: Battaglia = _apri(_missione([g], {"punti": {"via": [-9000, 60, 9000]},
				"navi": [{"id": "x", "tipo": "akagi", "classe": "portaerei", "parte": "giappone", "pos": [0, 0, 0], "rotta": 0, "nodi": 24, "compito": {"tipo": "naviga", "schiva_m": 0}}]}), seme)
		a_segno += _quanti(_vola(b, 190.0), Evento.Tipo.SILURO_A_SEGNO)
	nota("siluri a segno di traverso su una portaerei a 24 nodi: %d su 9" % a_segno)
	verifica(a_segno >= 4, "i siluri arrivano su una nave che corre: %d su 9" % a_segno)


# ---- la partita ripresa ----

## una partita ripresa da metà resta uguale anche quando entrano gruppi nuovi: i piloti guardano gli aerei della loro copia
func prova_la_ripresa_vede_chi_arriva_dopo() -> void:
	var b: Battaglia = _apri(_missione([
			_gruppo("noi", "f4f", "usa", 2, [0, 3000, 800], 0, {"tipo": "caccia", "bersagli": ["loro", "dopo"]}),
			_gruppo("loro", "a6m", "giappone", 2, [0, 3200, -3000], 180, {"tipo": "caccia", "bersagli": ["noi", "giocatore"]}),
			_gruppo("dopo", "a6m", "giappone", 3, [1500, 3400, -3000], 180, {"tipo": "caccia", "bersagli": ["noi", "giocatore"]}, {"in_attesa": true})],
			{"inneschi": [{"id": "ora", "se": {"tipo": "tempo", "secondi": 12}, "allora": [{"tipo": "entra", "gruppo": "dopo"}]}]}), 7)
	_vola(b, 6.0)
	var c: Battaglia = b.istantanea() as Battaglia
	verifica(is_same(c.sit.aerei, c.aerei), "i piloti della copia guardano l'elenco della copia")
	verifica(not is_same(c.aerei, b.aerei), "che non è quello di prima")
	_vola(b, 40.0)
	verifica(b.gruppi[&"dopo"].in_volo, "il gruppo tardivo è entrato")
	_vola(c, 40.0)
	uguale(_impronta(c), _impronta(b), "stesso seguito, quaranta secondi dopo")


# ---- bimotori ----

## il fumo esce dal motore colpito, non sempre dallo stesso: l'evento dice dove
func prova_il_fumo_esce_dal_motore_giusto() -> void:
	for tipo: String in ["p38", "b25"]:
		for lato: int in [-1, 1]:
			var b: Battaglia = _in_volo(tipo)
			var a: Aereo = _primo(b, &"g")
			var d: Danni = _danni(a)
			var i: int = d.sagoma.trova(Sagome.Parte.MOTORE, lato)
			d.integ[i] = 0.0
			d.colpi_presi = 1
			var visti: int = 0
			for k: int in 60:
				for e: Evento in _vola(b, 0.017):
					if e.tipo == Evento.Tipo.FUMO and e.chi == a.id:
						visti += 1
						var x: float = (a.assetto.inverse() * (e.pos - a.pos)).x
						verifica(x * lato > 1.0, "%s, motore %s: il fumo esce a x = %.1f" % [tipo, "sinistro" if lato < 0 else "destro", x])
			verifica(visti > 0, "%s: un motore fermo fuma" % tipo)


## lo stesso aereo con altre armi, quando la missione lo dice: il B-25 di Doolittle non ha niente in coda e niente fisso in avanti
func prova_il_b25_di_doolittle() -> void:
	var normale: Armi.Armamento = armi.armamento(&"b25")
	uguale(normale.torrette.size(), 2, "senza versione le armi di sempre")
	verifica(normale.torrette[1].asse.z > 0.9, "con la coda armata")
	for posto: String in ["giocatore", "g"]:
		var m: Dictionary = _missione([_gruppo("g", "b25", "usa", 1, [0, 2500, -9000], 90, {"tipo": "rotta", "punti": [[90000, 2500, -9000]]}, {"versione": "doolittle"})])
		(m["giocatore"] as Dictionary).merge({"tipo": "b25", "versione": "doolittle"}, true)
		var b: Battaglia = _apri(m)
		var a: Aereo = b.giocatore if posto == "giocatore" else _primo(b, &"g")
		var t: Array[Armi.Torretta] = _danni(a).armamento.torrette
		uguale(_danni(a).armamento.gruppi.size(), 0, "%s: niente di fisso in avanti" % posto)
		uguale(t.size(), 2, "%s: muso e dorso" % posto)
		verifica(t[0].asse.z < -0.9 and t[0].canne == 1 and t[0].arma.chiave == &"an_30_dif", "%s: una 7,62 mobile nel muso" % posto)
		for x: Armi.Torretta in t:
			verifica(x.asse.z < 0.9, "%s: nessuno spara dalla coda (%s)" % [posto, x.nome])


## e quella del muso spara davvero a chi arriva di fronte
func prova_il_muso_del_b25_spara() -> void:
	for versione: String in ["", "doolittle"]:
		var altro: Dictionary = {} if versione == "" else {"versione": versione}
		var b: Battaglia = _apri(_missione([_gruppo("g", "b25", "usa", 1, [0, 2500, -9000], 0, {"tipo": "rotta", "punti": [[0, 2500, -90000]]}, altro),
				_gruppo("n", "a6m", "giappone", 1, [0, 2380, -9900], 180, {"tipo": "rotta", "punti": [[0, 2380, 90000]]})]))
		var avanti: int = 0
		for e: Evento in _vola(b, 4.0):
			if e.tipo == Evento.Tipo.SPARO and e.chi == _primo(b, &"g").id and e.verso.z < -0.7:
				avanti += 1
		verifica((avanti > 0) == (versione == "doolittle"), "B-25 «%s»: %d colpi in avanti" % [versione, avanti])
