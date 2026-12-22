extends Prova
## L'autopilota degli aerei del computer: vola con lo stesso VoloFisico del giocatore e solo con i comandi.

const DT: float = 1.0 / 60.0


func _nuovo(tipo: String, quota: float, v: float) -> Aereo:
	var a: Aereo = Aereo.new()
	a.tipo = StringName(tipo)
	a.modello = VoloFisico.new(SchedeVolo.scheda(a.tipo), AiutiVolo.pilota_ia())
	a.metti(Vector3(0.0, quota, 0.0), Vector3.FORWARD, v)
	a.intento.dir = Vector3.FORWARD
	a.intento.vel = v
	return a


func _angolo(x: Vector3, y: Vector3) -> float:
	var u: Vector3 = x.normalized()
	var v: Vector3 = y.normalized()
	return Numeri.arcotan2(u.cross(v).length(), u.dot(v)) / Numeri.GRADI


## vola per «secondi» e racconta: [tempo di arrivo entro 1,5°, errore massimo dopo l'arrivo + 4 s, quota minima,
## incidenza massima / critica, cambi di verso del rollio dopo l'arrivo]. La tenuta si misura solo sopra «cielo» metri:
## più giù in picchiata l'autopilota comincia giustamente a richiamare e non segue più l'ordine
func _vola(ap: Autopilota, a: Aereo, secondi: float, cielo: float = 0.0) -> PackedFloat64Array:
	var m: VoloFisico = a.modello as VoloFisico
	var mondo: MondoSim = MondoSim.new()
	var arrivo: float = -1.0
	var errore: float = 0.0
	var minima: float = a.pos.y
	var incidenza: float = 0.0
	var cambi: float = 0.0
	var verso: float = 0.0
	for i: int in int(secondi * 60.0):
		ap.comanda(a, DT)
		m.passo(a, DT, mondo)
		var t: float = float(i) * DT
		var e: float = _angolo(a.vel, a.intento.dir)
		if arrivo < 0.0 and e < 1.5:
			arrivo = t
		if arrivo >= 0.0 and t > arrivo + 4.0 and a.pos.y > cielo:
			errore = maxf(errore, e)
			if absf(a.omega.z) > 0.06:
				if verso != 0.0 and signf(a.omega.z) != verso:
					cambi += 1.0
				verso = signf(a.omega.z)
		minima = minf(minima, a.pos.y)
		if i > 30:
			incidenza = maxf(incidenza, a.alfa / m.alfa_critica)
	return PackedFloat64Array([arrivo, errore, minima, incidenza, cambi])


func prova_direzioni_a_90_e_180_gradi() -> void:
	for tipo: String in ["a6m", "f4u", "f6f", "p51", "p47", "sbd", "b25", "g4m"]:
		var riga: String = tipo + ":"
		for caso: Array in [[Vector3.RIGHT, "90° a destra"], [Vector3.LEFT, "90° a sinistra"], [Vector3.BACK, "180°"]]:
			var a: Aereo = _nuovo(tipo, 1500.0, 90.0)
			a.intento.dir = caso[0]
			var r: PackedFloat64Array = _vola(Autopilota.new(), a, 50.0)
			riga += "  %s in %.1f s (poi max %.2f°, v %.0f)" % [caso[1], r[0], r[1], a.tas]
			verifica(r[0] >= 0.0 and r[0] < (45.0 if tipo in ["b25", "g4m", "sbd"] else 30.0), "%s %s: non arriva (%.1f s)" % [tipo, caso[1], r[0]])
			verifica(r[1] <= 1.5, "%s %s: non tiene la direzione (%.2f°)" % [tipo, caso[1], r[1]])
			verifica(r[2] > 1000.0, "%s %s: perde troppa quota (min %.0f)" % [tipo, caso[1], r[2]])
			verifica(r[3] < 1.0, "%s %s: supera l'incidenza critica (%.2f)" % [tipo, caso[1], r[3]])
			verifica(r[4] <= 1.0, "%s %s: oscilla di rollio (%d cambi)" % [tipo, caso[1], int(r[4])])
		nota(riga)


func prova_salita_e_discesa() -> void:
	for tipo: String in ["f6f", "a6m", "b25"]:
		for caso: Array in [[Vector3(1.0, 0.25, -1.0), "su"], [Vector3(-1.0, -0.4, -0.3), "giù"], [Vector3(0.0, -2.0, -1.0), "molto in basso"], [Vector3(0.2, -1.0, 1.0), "giù e indietro"]]:
			# quasi in verticale serve più cielo per arrivare sulla direzione prima del richiamo
			var partenza: float = 4000.0
			if caso[1] == "molto in basso":
				partenza = 7000.0 if tipo == "b25" else 6000.0    # il bombardiere ci mette 20 s a girarsi in giù
			var a: Aereo = _nuovo(tipo, partenza, 100.0)
			var d: Vector3 = caso[0]
			# un bombardiere non sale a 10°: gli si chiede quello che il motore dà
			if tipo == "b25" and d.y > 0.0:
				d.y = 0.07
			a.intento.dir = d.normalized()
			var r: PackedFloat64Array = _vola(Autopilota.new(), a, 35.0, 2000.0 if d.y < -0.2 else 0.0)
			# nelle picchiate lunghe si controlla l'arrivo; la tenuta finché c'è cielo
			nota("%s %s: in %.1f s, poi max %.2f°, quota %.0f→%.0f, v %.0f" % [tipo, caso[1], r[0], r[1], partenza, a.pos.y, a.tas])
			verifica(r[0] >= 0.0 and r[0] < 30.0, "%s %s: non arriva" % [tipo, caso[1]])
			verifica(r[3] < 1.0, "%s %s: supera l'incidenza critica (%.2f)" % [tipo, caso[1], r[3]])
			# a 63° e oltre 200 m/s il richiamo comincia già in quota: lì si controlla solo che ci arrivi
			if caso[1] != "molto in basso":
				verifica(r[1] <= 1.5, "%s %s: non tiene (%.2f°)" % [tipo, caso[1], r[1]])
			verifica(r[2] > 20.0, "%s %s: finisce al suolo" % [tipo, caso[1]])


func prova_il_suolo_non_si_tocca() -> void:
	for tipo: String in ["a6m", "f4u", "p47", "tbf", "g4m"]:
		for caso: Array in [[500.0, 90.0, Vector3(0.0, -1.0, -0.5)], [1500.0, 140.0, Vector3(0.0, -1.0, -0.05)], [250.0, 100.0, Vector3(1.0, -0.5, 0.0)], [150.0, 80.0, Vector3(0.0, -0.3, 1.0)]]:
			var quota: float = caso[0]
			var v: float = caso[1]
			var a: Aereo = _nuovo(tipo, quota, v)
			var d: Vector3 = caso[2]
			a.intento.dir = d.normalized()
			var r: PackedFloat64Array = _vola(Autopilota.new(), a, 30.0)
			verifica(r[2] > 20.0, "%s da %.0f m: minima %.0f m" % [tipo, quota, r[2]])
			if quota == 250.0:
				nota("%s chiesto di picchiare da 250 m: minima %.0f m" % [tipo, r[2]])
		# già in picchiata ripida e veloce, con l'ordine di continuare
		var giu: Aereo = _nuovo(tipo, 1200.0, 130.0)
		giu.metti(Vector3(0.0, 1200.0, 0.0), Vector3(0.0, -2.0, -1.0), 130.0)
		giu.intento.dir = Vector3(0.0, -1.0, 0.0)
		var rg: PackedFloat64Array = _vola(Autopilota.new(), giu, 30.0)
		nota("%s in picchiata a 63° da 1200 m: minima %.0f m" % [tipo, rg[2]])
		verifica(rg[2] > 20.0, "%s: non esce dalla picchiata (minima %.0f)" % [tipo, rg[2]])


func prova_velocita_voluta() -> void:
	for tipo: String in ["f6f", "a6m", "sbd"]:
		for voluta: float in [70.0, 105.0]:
			var a: Aereo = _nuovo(tipo, 2000.0, 90.0)
			a.intento.vel = voluta
			_vola(Autopilota.new(), a, 40.0)
			nota("%s: chiesti %.0f m/s, tiene %.1f" % [tipo, voluta, a.tas])
			vicino(a.tas, voluta, 4.0, tipo + " velocità voluta")


func prova_bancata_imposta_e_ali_livellate() -> void:
	var a: Aereo = _nuovo("b25", 2000.0, 90.0)
	a.intento.bancata = 30.0 * Numeri.GRADI
	var ap: Autopilota = Autopilota.new()
	_vola(ap, a, 12.0)
	nota("bancata imposta 30°: %.1f°, quota %.0f" % [a.bancata / Numeri.GRADI, a.pos.y])
	vicino(a.bancata / Numeri.GRADI, 30.0, 2.0, "bancata imposta")
	verifica(absf(a.pos.y - 2000.0) < 80.0, "in virata sincronizzata tiene la quota")
	var b: Aereo = _nuovo("b25", 2000.0, 90.0)
	b.intento.ali_livellate = true
	b.intento.dir = Vector3(0.35, 0.0, -1.0).normalized()
	var m: VoloFisico = b.modello as VoloFisico
	var mondo: MondoSim = MondoSim.new()
	var apb: Autopilota = Autopilota.new()
	var peggio: float = 0.0
	for i: int in 60 * 40:
		apb.comanda(b, DT)
		m.passo(b, DT, mondo)
		peggio = maxf(peggio, absf(b.bancata))
	nota("ali livellate, 19° di prua: bancata massima %.0f°, errore finale %.1f°" % [peggio / Numeri.GRADI, _angolo(b.vel, b.intento.dir)])
	verifica(peggio < 20.0 * Numeri.GRADI, "con ali_livellate la bancata resta piccola")
	verifica(_angolo(b.vel, b.intento.dir) < 2.0, "con ali_livellate arriva lo stesso")


func prova_virata_stretta_brucia_energia() -> void:
	var tempi: PackedFloat64Array = PackedFloat64Array()
	var energie: PackedFloat64Array = PackedFloat64Array()
	for quanto: float in [0.6, 1.0, 2.5]:
		var a: Aereo = _nuovo("f6f", 2000.0, 120.0)
		a.intento.dir = Vector3.BACK
		a.intento.virata_max = quanto
		var e0: float = a.energia()
		var r: PackedFloat64Array = _vola(Autopilota.new(), a, 40.0)
		tempi.append(r[0])
		var b: Aereo = _nuovo("f6f", 2000.0, 120.0)
		b.intento.dir = Vector3.BACK
		b.intento.virata_max = quanto
		_vola(Autopilota.new(), b, r[0])
		energie.append(b.energia() - e0)
		nota("virata_max %.1f: 180° in %.1f s, energia %+.0f m" % [quanto, r[0], b.energia() - e0])
	verifica(tempi[2] < tempi[1] and tempi[1] < tempi[0], "più virata_max, più in fretta gira")
	verifica(energie[2] < energie[0] - 50.0, "tirare di più costa energia")


func prova_con_un_ala_colpita_e_direzioni_a_caso() -> void:
	var ferito: Aereo = _nuovo("f6f", 2000.0, 100.0)
	ferito.menomazioni.portanza_sx = 0.4
	ferito.intento.dir = Vector3.RIGHT
	var r: PackedFloat64Array = _vola(Autopilota.new(), ferito, 40.0)
	nota("ala al 40%%: 90° in %.1f s, poi max %.2f°" % [r[0], r[1]])
	verifica(r[0] >= 0.0 and r[1] < 3.0 and r[2] > 1500.0, "con un'ala colpita tiene comunque la rotta")
	var caso: Caso = Caso.new(11)
	var mondo: MondoSim = MondoSim.new()
	var minima: float = 1.0e9
	var rotti: int = 0
	for tipo: String in SchedeVolo.tipi():
		var a: Aereo = _nuovo(tipo, 600.0, 95.0)
		var ap: Autopilota = Autopilota.new()
		var m: VoloFisico = a.modello as VoloFisico
		for i: int in 60 * 90:
			if i % 240 == 0:
				a.intento.dir = Vector3(caso.tra(-1.0, 1.0), caso.tra(-0.8, 0.6), caso.tra(-1.0, 1.0)).normalized()
				a.intento.vel = caso.tra(55.0, 140.0)
				a.intento.virata_max = caso.tra(0.3, 2.5)
			ap.comanda(a, DT)
			m.passo(a, DT, mondo)
			minima = minf(minima, a.pos.y)
			if not (a.pos.is_finite() and a.vel.is_finite() and a.assetto.is_finite()):
				rotti += 1
	nota("12 aerei, 90 s di ordini a caso da 600 m: quota minima %.0f m" % minima)
	verifica(rotti == 0, "numeri non validi")
	verifica(minima > 20.0, "con ordini a caso non si tocca il suolo (minima %.0f)" % minima)


func prova_costo() -> void:
	var mondo: MondoSim = MondoSim.new()
	var a: Aereo = _nuovo("f6f", 2000.0, 100.0)
	a.intento.dir = Vector3.RIGHT
	var ap: Autopilota = Autopilota.new()
	var m: VoloFisico = a.modello as VoloFisico
	var t0: int = Time.get_ticks_usec()
	for i: int in 20000:
		ap.comanda(a, DT)
	var solo: float = float(Time.get_ticks_usec() - t0) / 20000.0
	t0 = Time.get_ticks_usec()
	for i: int in 10000:
		ap.comanda(a, DT)
		m.passo(a, DT, mondo)
	var tutto: float = float(Time.get_ticks_usec() - t0) / 10000.0
	nota("autopilota %.1f µs, autopilota + volo %.1f µs per aereo e per passo (qui, senza finestra)" % [solo, tutto])
	verifica(solo < 60.0, "autopilota troppo caro")
