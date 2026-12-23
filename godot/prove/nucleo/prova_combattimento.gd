extends Prova
## Armi, balistica e danni.

const DT: float = 1.0 / 60.0

var sagome: Sagome = Sagome.new()
var armi: Armi = Armi.new()


func _aereo(id: int, tipo: StringName, squadra: int, p: Vector3, velocita: float = 100.0) -> Aereo:
	var a: Aereo = Aereo.new()
	a.id = id
	a.tipo = tipo
	a.squadra = squadra
	a.metti(p, Vector3.FORWARD, velocita)
	Danni.prepara(a, sagome, armi)
	return a


func _danni(a: Aereo) -> Danni:
	return a.danni as Danni


## n colpi sulla parte `i`, che arrivano nella direzione `verso` (assi dell'aereo) passando per il suo centro
func _concentra(a: Aereo, i: int, n: int, verso: Vector3, eventi: Eventi, caso: Caso, chiave: StringName = &"m2_50") -> void:
	var d: Danni = _danni(a)
	var w: Armi.Arma = armi.arma(chiave)
	var c: Vector3 = d.sagoma.centro(i)
	var q0: Vector3 = c - verso * 8.0
	var t: float = d.sagoma.taglia(i, q0, c + verso * 8.0)
	var entra: Vector3 = q0 + verso * 16.0 * t
	for k: int in n:
		d.colpo(a, i, entra, verso, w, w.velocita, 1.0, 99, eventi, caso)


## caduta e tempo di volo contro un calcolo fine a parte. Solo la contraerea (chi passa `dura`) tira a parabola: i colpi d'aereo
## vanno dritti (Davide, 23/12: il tracciante non deve sembrare un cono lanciato in aria che ricade)
func prova_caduta_e_tempo() -> void:
	var bal: Balistica = Balistica.new(armi)
	var mondo: MondoSim = MondoSim.new()
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(1)
	var nessuno: Array[Aereo] = []
	for chiave: StringName in [&"m2_50", &"tipo99_1"]:
		var w: Armi.Arma = armi.arma(chiave)
		bal.svuota()
		bal.lancia(Vector3(0.0, 100.0, 0.0), Vector3(0.0, 0.0, -w.velocita), w.indice, 0, 0, false, w.vita)
		var k: float = w.resistenza * MondoSim.densita_relativa(100.0)
		var t: float = 0.0
		var prima: Vector3 = bal.pos[0]
		var mete: Array[float] = [300.0, 600.0]
		var m: int = 0
		while m < 2 and bal.quanti > 0:
			bal.passo(DT, nessuno, mondo, eventi, caso)
			var ora: Vector3 = bal.pos[0]
			while m < 2 and -ora.z >= mete[m]:
				var f: float = (mete[m] + prima.z) / (prima.z - ora.z)
				var tempo: float = t + f * DT
				var caduta: float = 100.0 - lerpf(prima.y, ora.y, f)
				# calcolo di riferimento: passi di 20 microsecondi
				var x: Vector2 = Vector2.ZERO
				var v: Vector2 = Vector2(w.velocita, 0.0)
				var tr: float = 0.0
				var h: float = 0.00002
				while x.x < mete[m]:
					v += (Vector2(0.0, -Numeri.G) - v * (k * v.length())) * h
					x += v * h
					tr += h
				var analitico: float = (Numeri.espo(k * mete[m]) - 1.0) / (k * w.velocita)
				vicino(tempo, tr, 0.004, "%s tempo a %d m" % [chiave, int(mete[m])])
				vicino(tempo, analitico, 0.006, "%s tempo analitico a %d m" % [chiave, int(mete[m])])
				vicino(caduta, -x.y, 0.02 + 0.03 * -x.y, "%s caduta a %d m" % [chiave, int(mete[m])])
				nota("%s a %d m: %.3f s (rif. %.3f), caduta %.2f m (rif. %.2f)" % [chiave, int(mete[m]), tempo, tr, caduta, -x.y])
				m += 1
			prima = ora
			t += DT
		verifica(m == 2, "il colpo non arriva a 600 m")
		bal.svuota()
		bal.lancia(Vector3(0.0, 100.0, 0.0), Vector3(0.0, 0.0, -w.velocita), w.indice, 0, 0, false)
		var sceso: float = 0.0
		var arrivato: float = 0.0
		while bal.quanti > 0:
			arrivato = -bal.pos[0].z
			sceso = maxf(sceso, 100.0 - bal.pos[0].y)
			bal.passo(DT, nessuno, mondo, eventi, caso)
		verifica(sceso < 0.01, "%s da un aereo: non scende (%.2f m)" % [chiave, sceso])
		verifica(arrivato > Presa.SPARA_DA, "%s da un aereo: arriva oltre la distanza a cui parte lo sparo automatico (%.0f m)" % [chiave, arrivato])


## 10000 colpi contro un bersaglio veloce di traverso, anche a bruciapelo: a passi deve colpire esattamente quando
## colpisce il tratto intero calcolato in una volta sola
func prova_nessun_attraversamento() -> void:
	var bal: Balistica = Balistica.new(armi)
	bal.gravita = 0.0
	bal.con_resistenza = false
	bal.letalita = 0.0
	var mondo: MondoSim = MondoSim.new()
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(7)
	var w: Armi.Arma = armi.arma(&"m2_50")
	var bersaglio: Aereo = _aereo(1, &"f6f", Aereo.GIAPPONE, Vector3.ZERO)
	var lista: Array[Aereo] = [bersaglio]
	var sag: Sagome.Sagoma = _danni(bersaglio).sagoma
	var colpiti: int = 0
	var attesi: int = 0
	var diversi: int = 0
	var vicini: int = 0
	for n: int in 10000:
		var p0: Vector3 = Vector3(caso.tra(-500.0, 500.0), 1000.0, caso.tra(-500.0, 500.0))
		bersaglio.metti(p0, Vector3(1.0, caso.tra(-0.2, 0.2), caso.tra(-0.2, 0.2)), 200.0)
		var lontano: float = caso.tra(3.0, 12.0) if n % 4 == 0 else caso.tra(12.0, 200.0)
		if lontano < 12.0:
			vicini += 1
		# direzione relativa: di fianco, dall'alto e dal basso
		var rel: Vector3 = Vector3(caso.tra(-0.3, 0.3), caso.tra(-0.6, 0.6), 1.0 if n % 2 == 0 else -1.0).normalized()
		var mira: Vector3 = Vector3(caso.tra(-4.0, 4.0), caso.tra(-1.5, 2.0), caso.tra(-7.0, 7.0))
		var tempo: float = lontano / 870.0
		var v: Vector3 = bersaglio.vel + rel * 870.0
		var inizio: Vector3 = p0 + bersaglio.vel * tempo + mira - v * tempo
		var durata: float = 40.0 * DT
		var inv: Quaternion = bersaglio.assetto.inverse()
		var q0: Vector3 = inv * (inizio - p0)
		var q1: Vector3 = inv * (inizio + v * durata - p0 - bersaglio.vel * durata)
		var atteso: bool = sag.primo(q0, q1) >= 0.0
		bal.svuota()
		bal.lancia(inizio, v, w.indice, 0, Aereo.USA, false)
		var prima_urti: int = bal.urti
		for k: int in 40:
			bersaglio.pos = p0 + bersaglio.vel * (float(k + 1) * DT)
			bal.passo(DT, lista, mondo, eventi, caso)
			if bal.quanti == 0:
				break
		var preso: bool = bal.urti > prima_urti
		eventi.svuota()
		if preso:
			colpiti += 1
		if atteso:
			attesi += 1
		if preso != atteso:
			diversi += 1
	verifica(diversi == 0, "colpi diversi dal calcolo intero: %d" % diversi)
	verifica(colpiti > 1500, "troppo pochi a segno: %d" % colpiti)
	nota("10000 colpi (%d sotto i 12 m), bersaglio a 200 m/s: a segno %d, attesi %d, discordi %d" % [vicini, colpiti, attesi, diversi])


## un colpo all'ala destra tocca solo parti destre
func prova_lato_destro() -> void:
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(3)
	for tipo: String in ["f6f", "p38", "b17", "a6m"]:
		var a: Aereo = _aereo(1, StringName(tipo), Aereo.USA, Vector3(0.0, 3000.0, 0.0))
		var d: Danni = _danni(a)
		for p: int in [Sagome.Parte.ALA_RADICE, Sagome.Parte.ALA_ESTERNA, Sagome.Parte.ALETTONE]:
			_concentra(a, d.sagoma.trova(p as Sagome.Parte, 1), 3, Vector3.DOWN, eventi, caso)
		for i: int in d.sagoma.quante:
			if d.sagoma.lato[i] <= 0:
				verifica(d.integ[i] == d.pieni[i] and d.perdite[i] == 0.0, "%s: toccata la parte %s lato %d" % [tipo, Sagome.NOMI_PARTI[d.sagoma.parte[i]], d.sagoma.lato[i]])
		verifica(a.menomazioni.portanza_dx < 1.0 and a.menomazioni.portanza_sx == 1.0, "%s: portanza %s %s" % [tipo, a.menomazioni.portanza_sx, a.menomazioni.portanza_dx])


func _lungo_passo(a: Aereo, secondi: float, eventi: Eventi, caso: Caso) -> void:
	var mondo: MondoSim = MondoSim.new()
	for k: int in int(secondi * 10.0):
		_danni(a).passo(a, 0.1, eventi, caso, mondo)


## ogni parte dà la sua conseguenza
func prova_conseguenze_per_parte() -> void:
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(11)
	var dietro: Vector3 = Vector3.FORWARD
	var alto: Vector3 = Vector3.DOWN
	var nuovo: Callable = func(tipo: StringName) -> Aereo: return _aereo(1, tipo, Aereo.USA, Vector3(0.0, 3000.0, 0.0))

	var a: Aereo = nuovo.call(&"f6f")
	_concentra(a, _danni(a).motori[0], 8, Vector3.BACK, eventi, caso)
	verifica(a.menomazioni.spinta < 0.85, "motore: spinta %s" % a.menomazioni.spinta)
	verifica(_danni(a).perdita_olio[0] > 0.0 and _danni(a).colore_fumo != Danni.Fumo.NESSUNO, "motore: niente olio o fumo")
	_lungo_passo(a, 300.0, eventi, caso)
	verifica(a.menomazioni.spinta == 0.0 and eventi.conta(Eventi.Tipo.GRIPPAGGIO) > 0 or _danni(a).fuoco > 0.0 or not _danni(a).presente(), "motore: senza olio non grippa")

	eventi.svuota()
	a = nuovo.call(&"p51")
	_concentra(a, _danni(a).sagoma.trova(Sagome.Parte.RADIATORE), 3, alto * -1.0, eventi, caso)
	verifica(_danni(a).colore_fumo == Danni.Fumo.VAPORE, "radiatore: niente vapore")
	_lungo_passo(a, 90.0, eventi, caso)
	verifica(a.menomazioni.spinta < 0.3, "radiatore: non si surriscalda (%s)" % a.menomazioni.spinta)

	a = nuovo.call(&"a6m")
	var s: int = _danni(a).sagoma.trova(Sagome.Parte.SERBATOIO, 1)
	_concentra(a, s, 3, alto, eventi, caso)
	_lungo_passo(a, 20.0, eventi, caso)
	verifica(_danni(a).carburante < 0.9 or _danni(a).fuoco > 0.0, "serbatoio: non perde (%s)" % _danni(a).carburante)

	a = nuovo.call(&"f6f")
	_concentra(a, _danni(a).sagoma.trova(Sagome.Parte.ALA_ESTERNA, -1), 4, alto, eventi, caso)
	verifica(a.menomazioni.portanza_sx < 0.95 and a.menomazioni.portanza_dx == 1.0, "ala: portanza %s" % a.menomazioni.portanza_sx)

	a = nuovo.call(&"f6f")
	_concentra(a, _danni(a).sagoma.trova(Sagome.Parte.ALETTONE, 1), 6, alto, eventi, caso)
	verifica(a.menomazioni.rollio < 0.7, "alettone: rollio %s" % a.menomazioni.rollio)

	a = nuovo.call(&"f6f")
	_concentra(a, _danni(a).sagoma.trova(Sagome.Parte.EQUILIBRATORE, 1), 6, alto, eventi, caso)
	verifica(a.menomazioni.beccheggio < 0.8 and a.menomazioni.rollio == 1.0, "equilibratore: %s" % a.menomazioni.beccheggio)

	a = nuovo.call(&"f6f")
	_concentra(a, _danni(a).sagoma.trova(Sagome.Parte.TIMONE), 6, Vector3.LEFT, eventi, caso)
	verifica(a.menomazioni.imbardata < 0.5, "timone: %s" % a.menomazioni.imbardata)

	a = nuovo.call(&"f6f")
	_concentra(a, _danni(a).sagoma.trova(Sagome.Parte.FUSOLIERA), 12, alto, eventi, caso)
	verifica(a.menomazioni.resistenza > 1.02, "fusoliera: %s" % a.menomazioni.resistenza)

	eventi.svuota()
	a = nuovo.call(&"a6m")
	_concentra(a, _danni(a).sagoma.trova(Sagome.Parte.ABITACOLO), 40, dietro, eventi, caso)
	verifica(a.menomazioni.pilota == 0.0, "abitacolo: pilota %s" % a.menomazioni.pilota)
	verifica(eventi.conta(Eventi.Tipo.PILOTA_COLPITO) > 0 and _danni(a).stato != Danni.Stato.VOLA, "pilota perso senza evento o stato")

	a = nuovo.call(&"f6f")
	_concentra(a, _danni(a).sagoma.trova(Sagome.Parte.MUNIZIONI, 1), 40, alto, eventi, caso)
	verifica((_danni(a).armamento.lati_fuori & 2) != 0, "munizioni: le armi destre sparano ancora")

	eventi.svuota()
	a = nuovo.call(&"f4u")
	_concentra(a, _danni(a).sagoma.trova(Sagome.Parte.ALA_RADICE, 1), 60, alto, eventi, caso)
	verifica(a.menomazioni.portanza_dx == 0.0 and _danni(a).stato == Danni.Stato.SMEMBRATO, "ala staccata: %s" % _danni(a).stato)
	verifica(eventi.conta(Eventi.Tipo.PEZZO_STACCATO) >= 2 and _danni(a).parti_mancanti != 0, "ala staccata senza pezzi")


## a parità di colpi sul serbatoio lo Zero brucia molto più spesso dell'Hellcat
func prova_incendio_serbatoi() -> void:
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(23)
	var quanti: Array[int] = [0, 0]
	var tipi: Array[StringName] = [&"a6m", &"f6f"]
	for k: int in 2:
		for n: int in 800:
			var a: Aereo = _aereo(n, tipi[k], Aereo.USA, Vector3(0.0, 3000.0, 0.0))
			_concentra(a, _danni(a).sagoma.trova(Sagome.Parte.SERBATOIO, 0), 4, Vector3.DOWN, eventi, caso)
			if _danni(a).fuoco > 0.0:
				quanti[k] += 1
	verifica(quanti[0] > 4 * quanti[1], "A6M %d incendi, F6F %d" % [quanti[0], quanti[1]])
	nota("4 colpi del gioco (.50) sul serbatoio di fusoliera, 800 prove: A6M %d incendi, F6F %d" % [quanti[0], quanti[1]])
	# in picchiata veloce un incendio piccolo si spegne
	var a: Aereo = _aereo(1, &"f6f", Aereo.USA, Vector3(0.0, 3000.0, 0.0))
	_danni(a)._accendi(a, _danni(a).sagoma.trova(Sagome.Parte.SERBATOIO, 0), 0.4, eventi)
	a.vel = Vector3(0.0, -120.0, -120.0)
	a.tas = a.vel.length()
	_lungo_passo(a, 10.0, eventi, caso)
	verifica(_danni(a).fuoco == 0.0 and eventi.conta(Eventi.Tipo.INCENDIO_SPENTO) > 0, "la picchiata non spegne: %s" % _danni(a).fuoco)
	# uno lasciato crescere finisce in esplosione
	_danni(a)._accendi(a, _danni(a).sagoma.trova(Sagome.Parte.SERBATOIO, 1), 0.8, eventi)
	a.vel = Vector3(0.0, 0.0, -90.0)
	a.tas = 90.0
	_lungo_passo(a, 40.0, eventi, caso)
	verifica(_danni(a).stato == Danni.Stato.ESPLOSO and not a.vivo, "l'incendio non fa esplodere (%s)" % _danni(a).stato)


func prova_ala_cede_a_6g() -> void:
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(5)
	var a: Aereo = _aereo(1, &"f6f", Aereo.USA, Vector3(0.0, 3000.0, 0.0))
	var d: Danni = _danni(a)
	a.carico = 6.0
	_lungo_passo(a, 1.0, eventi, caso)
	verifica(d.stato == Danni.Stato.VOLA, "ala intatta cede a 6 g")
	var i: int = d.sagoma.trova(Sagome.Parte.ALA_RADICE, -1)
	d.integ[i] = d.pieni[i] * 0.3
	d.colpi_presi = 1
	a.carico = 2.0
	_lungo_passo(a, 1.0, eventi, caso)
	verifica(d.stato == Danni.Stato.VOLA and a.menomazioni.portanza_sx > 0.0, "ala indebolita cede a 2 g")
	a.carico = 6.0
	_lungo_passo(a, 0.2, eventi, caso)
	verifica(d.stato == Danni.Stato.SMEMBRATO and a.menomazioni.portanza_sx == 0.0, "ala indebolita non cede a 6 g")


func prova_urti() -> void:
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(5)
	var a: Aereo = _aereo(1, &"f6f", Aereo.USA, Vector3(0.0, 1000.0, 0.0))
	var b: Aereo = _aereo(2, &"a6m", Aereo.GIAPPONE, Vector3(8.0, 1000.0, -1.0))          # ali sovrapposte di mezzo metro abbondante: a -3 bastava rimisurare l'ala dell'F6F per mancarsi
	var c: Aereo = _aereo(3, &"a6m", Aereo.GIAPPONE, Vector3(40.0, 1000.0, 0.0))
	b.vel = Vector3(-30.0, 0.0, 60.0)
	var lista: Array[Aereo] = [a, b, c]
	Danni.collisioni(lista, DT, eventi)
	verifica(eventi.conta(Eventi.Tipo.COLLISIONE) == 1, "urti: %d" % eventi.conta(Eventi.Tipo.COLLISIONE))
	verifica(_danni(a).colpi_presi > 0 and _danni(b).colpi_presi > 0 and _danni(c).colpi_presi == 0, "urto sugli aerei sbagliati")
	a.pos.y = 0.5
	_danni(a).passo(a, DT, eventi, caso, MondoSim.new())
	verifica(_danni(a).stato == Danni.Stato.SCHIANTATO and a.a_terra and not a.vivo, "non si schianta")
	verifica(eventi.conta(Eventi.Tipo.SPLASH) == 1, "niente splash")


func prova_armi_e_mitraglieri() -> void:
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(9)
	var bal: Balistica = Balistica.new(armi)
	verifica(armi.letalita("arcade") > armi.letalita("realistica"), "profili di letalità")
	var a: Aereo = _aereo(1, &"f6f", Aereo.USA, Vector3(0.0, 1000.0, 0.0))
	a.comandi.fuoco = true
	for k: int in 120:
		armi.spara(a, bal, eventi, DT, caso)
		eventi.svuota()
	# 6 canne a 800 colpi al minuto, 4 veri per colpo: 20 colpi del gioco al secondo
	vicino(float(bal.quanti), 40.0, 4.0, "colpi del gioco in 2 s")
	vicino(float(2400 - _danni(a).armamento.colpi_rimasti()), float(bal.quanti * 4), 0.1, "munizioni consumate")
	# convergenza: le canne esterne passano vicino all'asse alla distanza scelta
	var m: Armi.Armamento = _danni(a).armamento
	for conv: float in [150.0, 300.0]:
		m.convergenza = conv
		m.versori()
		var bocca: Vector3 = m.gruppi[0].bocche[0]
		var v: Vector3 = m._versori[0][0]
		var t: float = (-conv - bocca.z) / v.z
		vicino(bocca.x + v.x * t, 0.0, 0.2, "convergenza a %d m" % int(conv))
	# mitraglieri: il B-17 tira a chi sta dietro e non a chi sta dritto davanti
	var b17: Aereo = _aereo(2, &"b25", Aereo.USA, Vector3(0.0, 2000.0, 0.0))
	var z: Aereo = _aereo(3, &"a6m", Aereo.GIAPPONE, Vector3(0.0, 1995.0, -300.0))
	var lista: Array[Aereo] = [b17, z]
	bal.svuota()
	for k: int in 60:
		armi.difesa(b17, lista, bal, eventi, DT, caso)
	verifica(bal.quanti == 0, "il B-25 spara dal muso: %d" % bal.quanti)
	z.pos = Vector3(0.0, 2005.0, 300.0)
	for k: int in 150:                  # un secondo circa per inquadrarlo, poi una raffica
		armi.difesa(b17, lista, bal, eventi, DT, caso)
	verifica(bal.quanti > 3, "il mitragliere di coda tace")
	# il mitragliere del giocatore non spara a chi nessuno ha ancora riconosciuto; quello di un compagno sa già chi è
	z.visto_come = &"ignoto"
	bal.svuota()
	for k: int in 150:
		armi.difesa(b17, lista, bal, eventi, DT, caso)
	verifica(bal.quanti > 3, "il mitragliere di un compagno aspetta il giocatore")
	b17.giocatore = true
	bal.svuota()
	for k: int in 150:
		armi.difesa(b17, lista, bal, eventi, DT, caso)
	uguale(bal.quanti, 0, "il mitragliere del giocatore spara a uno che non si sa di chi è")
	z.visto_come = &""
	b17.giocatore = false
	z.pos = Vector3(0.0, 2005.0, 300.0)
	lista = [b17, z]
	# e a 300 m, stessa rotta: in venti secondi qualche colpo arriva, ma i più vanno fuori
	var mondo: MondoSim = MondoSim.new()
	var munizioni: int = _danni(b17).armamento.torrette[1].colpi
	for k: int in 1200:
		b17.pos += b17.vel * DT
		z.pos += z.vel * DT
		bal.passo(DT, lista, mondo, eventi, caso)
		armi.difesa(b17, lista, bal, eventi, DT, caso)
	munizioni -= _danni(b17).armamento.torrette[1].colpi
	nota("mitragliere di coda su chi sta fermo a 300 m: %d a segno su %d in 20 s" % [bal.urti, munizioni])
	verifica(bal.urti < munizioni * 0.4, "un uomo che brandeggia una mitragliatrice non è un cecchino: %d a segno su %d" % [bal.urti, munizioni])
	verifica(bal.urti > 0, "nessun colpo di coda a segno")
	verifica(armi.in_mira(z, lista) > 0.0 and armi.bersaglio_in_mira == b17.id, "mira assistita: non vede chi ha davanti")


## ogni bombardiere armato si difende da chi gli sta in coda (il Nell non aveva armi nei dati: nessuno se ne era accorto)
func prova_i_bombardieri_si_difendono() -> void:
	var eventi: Eventi = Eventi.new()
	for tipo: StringName in [&"b17", &"b25", &"b26", &"g3m", &"g4m", &"tbf", &"tbd", &"sbd", &"b5n", &"d3a"]:
		var caso: Caso = Caso.new(5)
		var bal: Balistica = Balistica.new(armi)
		var a: Aereo = _aereo(1, tipo, Aereo.USA, Vector3(0.0, 2000.0, 0.0))
		var z: Aereo = _aereo(2, &"a6m", Aereo.GIAPPONE, Vector3(0.0, 2030.0, 280.0))
		var lista: Array[Aereo] = [a, z]
		for k: int in 240:
			armi.difesa(a, lista, bal, eventi, DT, caso)
		eventi.svuota()
		verifica(bal.quanti > 3, "%s: chi gli sta in coda non riceve colpi (%d)" % [tipo, bal.quanti])


## colpi del gioco a segno (da dietro e di quartiere, a caso sulla sagoma) per mettere fuori combattimento
func _colpi_per_abbattere(tipo: StringName, chiave: StringName, prove: int, seme: int) -> float:
	var caso: Caso = Caso.new(seme)
	var eventi: Eventi = Eventi.new()
	var mondo: MondoSim = MondoSim.new()
	var w: Armi.Arma = armi.arma(chiave)
	var somma: int = 0
	for n: int in prove:
		var a: Aereo = _aereo(n, tipo, Aereo.USA, Vector3(0.0, 3000.0, 0.0))
		var d: Danni = _danni(a)
		var sag: Sagome.Sagoma = d.sagoma
		var lungo: Vector2 = sag.limiti_z()
		var colpi: int = 0
		while not d.fuori_combattimento() and colpi < 600:
			var verso: Vector3 = Vector3(caso.tra(-0.6, 0.6), caso.tra(-0.45, 0.45), -1.0).normalized()
			var p: Vector3 = Vector3(caso.tra(-0.5, 0.5) * sag.apertura, caso.tra(-1.2, 1.8), caso.tra(lungo.x, lungo.y))
			var t: float = sag.primo(p - verso * 30.0, p + verso * 30.0)
			if t < 0.0:
				continue
			colpi += 1
			d.colpo(a, sag.ultima, p + verso * (60.0 * t - 30.0), verso, w, w.velocita * 0.85, 1.0, 99, eventi, caso)
			d.passo(a, 0.15, eventi, caso, mondo)
			eventi.svuota()
		somma += colpi
	return float(somma) / float(prove)


func prova_tabella_abbattimento() -> void:
	var tipi: Array[StringName] = [&"a6m", &"b5n", &"d3a", &"p51", &"f4u", &"p38", &"sbd", &"tbf", &"f6f", &"p47", &"g4m", &"b25", &"b17"]
	var chiavi: Array[StringName] = [&"m2_50", &"tipo97", &"tipo99_1"]
	var t: Dictionary = {}
	nota("colpi del gioco a segno per abbattere (x veri_per_colpo = colpi veri), Realistica")
	nota("tipo    .50     7,7     20 mm")
	for tipo: StringName in tipi:
		var riga: Array[float] = []
		for chiave: StringName in chiavi:
			riga.append(_colpi_per_abbattere(tipo, chiave, 20, 101))
		t[tipo] = riga[0]
		nota("%-6s %6.1f  %6.1f  %6.1f" % [tipo, riga[0], riga[1], riga[2]])
	verifica(t[&"b17"] > 1.8 * maxf(t[&"f6f"], t[&"p47"]), "B-17 non abbastanza duro")
	verifica(minf(t[&"f6f"], t[&"p47"]) > t[&"f4u"] * 1.05, "F6F/P-47 non più duri dell'F4U")
	verifica(t[&"f4u"] > t[&"a6m"] * 1.2, "F4U non più duro dell'A6M")


## battaglia ripetibile: 24 aerei che sparano; ritorna impronta, microsecondi per passo, colpi in volo massimi
func _battaglia(seme: int, passi: int, riempi: int) -> Array[float]:
	var bal: Balistica = Balistica.new(armi)
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(seme)
	var mondo: MondoSim = MondoSim.new()
	var lista: Array[Aereo] = []
	for i: int in 24:
		var sq: int = i % 2
		var a: Aereo = _aereo(i, &"f6f" if sq == 1 else &"a6m", sq,
				Vector3(float((i / 2) % 6) * 30.0 - 75.0, 1500.0 + float(i / 12) * 20.0, -250.0 if sq == 0 else 250.0), 90.0)
		if sq == 0:
			a.metti(a.pos, Vector3.BACK, 90.0)
		a.comandi.fuoco = true
		lista.append(a)
	var tempo: int = 0
	var massimo: int = 0
	var somma_colpi: int = 0
	var w: Armi.Arma = armi.arma(&"m2_50")
	for k: int in passi:
		for a: Aereo in lista:
			if a.vivo:
				a.pos += a.vel * DT
				if (k % 240) == 239:
					a.metti(a.pos, -a.vel, 90.0)
		while bal.quanti < riempi:
			var a: Aereo = lista[int(caso.numero() * 24.0)]
			var dir: Vector3 = Armi.disperdi(a.avanti(), 0.12, caso)
			bal.lancia(a.pos + dir * 8.0 + Vector3(0.0, caso.tra(-30.0, 30.0), 0.0), dir * w.velocita, w.indice, a.id, a.squadra, false)
		var t0: int = Time.get_ticks_usec()
		bal.passo(DT, lista, mondo, eventi, caso)
		for a: Aereo in lista:
			(a.danni as Danni).passo(a, DT, eventi, caso, mondo)
		tempo += Time.get_ticks_usec() - t0
		massimo = maxi(massimo, bal.quanti)
		somma_colpi += bal.quanti
		for a: Aereo in lista:
			armi.spara(a, bal, eventi, DT, caso)
		eventi.svuota()
	var h: int = bal.impronta()
	for a: Aereo in lista:
		h = (a.danni as Danni).impronta(h)
	return [float(h), float(tempo) / float(passi), float(massimo), float(somma_colpi) / float(passi), float(bal.urti)]


func prova_stesso_seme_e_memoria() -> void:
	var uno: Array[float] = _battaglia(31, 300, 0)
	var due: Array[float] = _battaglia(31, 300, 0)
	var tre: Array[float] = _battaglia(32, 300, 0)
	verifica(uno[0] == due[0], "stesso seme, impronta diversa")
	verifica(uno[0] != tre[0], "seme diverso, stessa impronta")
	verifica(uno[4] > 0.0, "nessun colpo a segno nella battaglia")
	_battaglia(31, 60, 600)
	var prima: int = OS.get_static_memory_usage()
	_battaglia(31, 300, 600)
	var dopo: int = OS.get_static_memory_usage()
	verifica(absi(dopo - prima) < 400000, "memoria cresciuta di %d byte" % (dopo - prima))
	nota("24 aerei, 5 s: %d a segno; impronta %d; memoria fra due battaglie %+d byte" % [int(uno[4]), int(uno[0]), dopo - prima])


func prova_costo() -> void:
	var r: Array[float] = _battaglia(4, 300, 600)
	nota("24 aerei e circa %d colpi in volo: %.0f us per passo (balistica + danni), %d a segno in 5 s" % [int(r[3]), r[1], int(r[4])])
	verifica(r[2] >= 600.0, "meno di 600 colpi in volo")
	verifica(r[1] < 6000.0, "troppo lento: %.0f us" % r[1])


## 22/12: un serbatoio bucato si annuncia una volta sola e lascia la sua riga finché c'è carburante; la missione può bucarlo da sé
func prova_serbatoio_bucato_dalla_missione() -> void:
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(5)
	var a: Aereo = _aereo(1, &"b5n", Aereo.GIAPPONE, Vector3(0.0, 3000.0, 0.0))
	_lungo_passo(a, 1.0, eventi, caso)
	uguale(eventi.conta(Eventi.Tipo.PERDITA), 0, "serbatoi sani: nessuna riga")
	_danni(a).buca(0.002)
	_lungo_passo(a, 60.0, eventi, caso)
	uguale(eventi.conta(Eventi.Tipo.PERDITA), 1, "una perdita, un evento")
	verifica(_danni(a).carburante < 0.9 and _danni(a).carburante > 0.85, "in un minuto se ne va il 12%% (%s)" % _danni(a).carburante)
	verifica(_danni(a).presente() and _danni(a).fuoco == 0.0, "vola ancora e non brucia")
	_danni(a).buca(0.02)
	_lungo_passo(a, 60.0, eventi, caso)
	uguale(_danni(a).perdita, 0.0, "finito il carburante finisce la riga")
	uguale(eventi.conta(Eventi.Tipo.PERDITA), 3, "si allarga, poi finisce")


## la missione pianta un motore: un bimotore resta in volo con metà spinta e il fumo, chi ne ha uno solo non se ne accorge
func prova_motore_piantato_dalla_missione() -> void:
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(5)
	var a: Aereo = _aereo(1, &"g4m", Aereo.GIAPPONE, Vector3(0.0, 3000.0, 0.0))
	_danni(a).pianta()
	_lungo_passo(a, 120.0, eventi, caso)
	verifica(_danni(a).presente() and _danni(a).fuoco == 0.0, "vola ancora e non brucia")
	uguale(_danni(a).motore_fermo, 1, "si ferma quello di destra, da dove esce il fumo")
	verifica(absf(a.menomazioni.spinta - 0.5) < 0.02, "spinge la metà (%.2f)" % a.menomazioni.spinta)
	verifica(_danni(a).fumo > 0.3 and eventi.conta(Eventi.Tipo.FUMO) == 1, "un filo di fumo, detto una volta sola")
	var solo: Aereo = _aereo(2, &"a6m", Aereo.GIAPPONE, Vector3(500.0, 3000.0, 0.0))
	_danni(solo).pianta()
	_lungo_passo(solo, 5.0, eventi, caso)
	uguale(_danni(solo).motore_fermo, 0, "con un motore solo non si pianta niente")
	uguale(_danni(solo).salute(), 1.0, "e resta intero")


## 22/12: chi la storia protegge cadeva lo stesso, senza benzina, un minuto dopo una raffica nei serbatoi
func prova_chi_e_protetto_non_resta_a_secco() -> void:
	var eventi: Eventi = Eventi.new()
	var caso: Caso = Caso.new(5)
	var a: Aereo = _aereo(1, &"b5n", Aereo.GIAPPONE, Vector3(0.0, 3000.0, 0.0))
	_danni(a).minimo = 0.4
	_danni(a).buca(0.03)
	_lungo_passo(a, 120.0, eventi, caso)
	verifica(_danni(a).presente() and _danni(a).perdita > 0.9, "perde a fiumi e vola ancora")
	_danni(a).minimo = 0.0
	_lungo_passo(a, 20.0, eventi, caso)
	uguale(_danni(a).carburante, 0.0, "finita la protezione finisce anche il carburante")


## di muso un bimotore non è «duro»: davanti ci sono i vetri, i piloti e i motori (op5-s1). Un caccia e un monomotore non cambiano
func prova_di_muso_un_bimotore_regge_meno() -> void:
	var bal: Balistica = Balistica.new(armi)
	for caso: Array in [[&"g4m", true, Balistica.DI_MUSO], [&"d3a", true, 0.6], [&"a6m", false, 1.0]]:
		var a: Aereo = _aereo(7, caso[0], 1, Vector3(0.0, 1000.0, 0.0))
		if caso[1]:
			bal.duri[a.id] = 0.6
		else:
			bal.duri.erase(a.id)
		uguale(bal._quanto_regge(a, Vector3(0.0, 0.0, 1.0)), caso[2], "%s: di muso" % caso[0])
		for verso: Vector3 in [Vector3(0.0, 0.0, -1.0), Vector3(1.0, 0.0, 0.0), Vector3(0.6, 0.0, 0.8)]:
			uguale(bal._quanto_regge(a, verso), 0.6 if caso[1] else 1.0, "%s: da %s" % [caso[0], verso])
