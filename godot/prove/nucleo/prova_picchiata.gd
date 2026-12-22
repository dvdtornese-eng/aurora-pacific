extends Prova
## I due estremi della velocità che servono alle missioni: la picchiata del Dauntless coi freni aperti (op3-m3) e la partenza a
## 48 m/s a sette metri da terra (op1-m1).

const DT: float = 1.0 / 60.0


func _aereo(tipo: StringName, quota: float, direzione: Vector3, v: float) -> Aereo:
	var a: Aereo = Aereo.new()
	a.id = 1
	a.tipo = tipo
	a.metti(Vector3(0.0, quota, 0.0), direzione, v)
	return a


## giù a 70° da 4570 a 640 m; torna [secondi, velocità media fra 3000 e 1000 m, scarto massimo da quella media, velocità finale]
func _picchia(tipo: StringName, arcade: bool, freni: bool) -> Array[float]:
	var giu: Vector3 = Vector3(0.0, -0.94, -0.342)
	var a: Aereo = _aereo(tipo, 4570.0, giu, 95.0)
	var mondo: MondoSim = MondoSim.new()
	var pilota: Autopilota = Autopilota.new()
	if arcade:
		var v: VoloArcade = VoloArcade.new()
		v.inizia(a)
		v.muri = false
		v.tetto = 6500.0
		a.modello = v
	else:
		a.modello = VoloFisico.new(SchedeVolo.scheda(tipo))
	a.comandi.freni_picchiata = freni
	a.intento.freni_picchiata = freni
	a.intento.dir = giu
	a.intento.vel = 60.0
	var n: int = 0
	var somma: float = 0.0
	var quante: int = 0
	var minima: float = 1e9
	var massima: float = 0.0
	while a.pos.y > 640.0 and n < 60 * 90:
		n += 1
		if not arcade:
			a.intento.quota_minima = -5000.0
			pilota.comanda(a, DT)
			a.comandi.freno = false
			a.comandi.manetta = 0.0
			a.comandi.emergenza = false
		(a.modello as ModelloVolo).passo(a, DT, mondo)
		if a.pos.y < 3000.0 and a.pos.y > 1000.0:
			somma += a.tas
			quante += 1
			minima = minf(minima, a.tas)
			massima = maxf(massima, a.tas)
	var media: float = somma / maxi(quante, 1)
	return [n * DT, media, maxf(massima - media, media - minima), a.tas]


func prova_picchiata_coi_freni() -> void:
	for tipo: StringName in [&"sbd", &"d3a"]:
		for arcade: bool in [true, false]:
			var coi: Array[float] = _picchia(tipo, arcade, true)
			var senza: Array[float] = _picchia(tipo, arcade, false)
			var chi: String = "%s %s" % [tipo, "arcade" if arcade else "fisico"]
			nota("%s: coi freni %.0f s da 4570 a 640 m, %.0f m/s (±%.0f); senza freni %.0f s e %.0f m/s in fondo" % [chi, coi[0], coi[1], coi[2], senza[0], senza[3]])
			verifica(coi[1] > 115.0 and coi[1] < 132.0, "%s: coi freni aperti sta fra 115 e 132 m/s (240 nodi)" % chi)
			verifica(coi[2] < 8.0, "%s: la velocità resta ferma" % chi)
			verifica(coi[0] > 30.0 and coi[0] < 45.0, "%s: una quarantina di secondi" % chi)
			verifica(senza[3] > coi[3] + 30.0, "%s: senza freni la velocità scappa" % chi)


func prova_uscita_dalla_picchiata_senza_scatti() -> void:
	var a: Aereo = _aereo(&"sbd", 3000.0, Vector3(0.0, -0.94, -0.342), 170.0)
	var v: VoloArcade = VoloArcade.new()
	v.inizia(a)
	v.muri = false
	var mondo: MondoSim = MondoSim.new()
	var prima: float = a.tas
	var salto: float = 0.0
	for i: int in 60 * 8:
		a.comandi.beccheggio = 0.8 if a.avanti().y < 0.05 else 0.0
		v.passo(a, DT, mondo)
		salto = maxf(salto, absf(a.tas - prima))
		prima = a.tas
	verifica(salto < 2.0, "la velocità non fa scatti uscendo dalla picchiata (%.2f m/s in un passo)" % salto)
	verifica(a.avanti().y > -0.1 and a.tas < 145.0, "dopo 8 s è in volo normale a %.0f m/s" % a.tas)


func prova_partenza_a_48_metri_al_secondo() -> void:
	for tipo: StringName in [&"p51", &"f4f", &"f6f"]:
		for profilo: String in ["VoloArcade", "fisico arcade", "fisico realistico"]:
			var a: Aereo = _aereo(tipo, 7.0, Vector3(0.0, 0.0, -1.0), 48.0)
			if profilo == "VoloArcade":
				var v: VoloArcade = VoloArcade.new()
				v.inizia(a)
				v.muri = false
				a.modello = v
			else:
				a.modello = VoloFisico.new(SchedeVolo.scheda(tipo), AiutiVolo.arcade() if profilo == "fisico arcade" else AiutiVolo.realistica())
			a.comandi.manetta = 1.0
			var minima: float = 7.0
			var bancata: float = 0.0
			for i: int in 60 * 6:
				(a.modello as ModelloVolo).passo(a, DT, MondoSim.new())
				minima = minf(minima, a.pos.y)
				bancata = maxf(bancata, absf(a.bancata))
			nota("%s %s: comandi fermi 6 s, quota minima %.1f m, poi %.0f m a %.0f m/s, bancata massima %.0f°" % [tipo, profilo, minima, a.pos.y, a.tas, rad_to_deg(bancata)])
			verifica(minima > 2.0 or profilo == "fisico realistico", "%s %s: non tocca terra con i comandi fermi" % [tipo, profilo])


## gli aerei del computer: picchiata coi freni e siluranti a pelo d'acqua, col volo vero e con quello leggero
func prova_ordini_bassi_e_ripidi() -> void:
	for leggero: bool in [true, false]:
		var nome: String = "leggero" if leggero else "fisico"
		var a: Aereo = _aereo(&"sbd", 4000.0, Vector3(0.0, 0.0, -1.0), 100.0)
		a.modello = VoloLontano.new() if leggero else VoloFisico.new(SchedeVolo.scheda(&"sbd"), AiutiVolo.pilota_ia())
		var pilota: Autopilota = Autopilota.new()
		a.intento.dir = Vector3(0.0, -0.94, -0.342)
		a.intento.vel = 123.0
		a.intento.freni_picchiata = true
		a.intento.quota_minima = 60.0
		var massima: float = 0.0
		for i: int in 60 * 35:
			if not leggero:
				pilota.comanda(a, DT)
			(a.modello as ModelloVolo).passo(a, DT, MondoSim.new())
			massima = maxf(massima, a.tas)
			if a.pos.y < 1200.0:
				break
		verifica(massima < 133.0 and a.pos.y < 1200.0, "SBD %s in picchiata: massimo %.0f m/s, quota %.0f m" % [nome, massima, a.pos.y])
		var s: Aereo = _aereo(&"tbf", 200.0, Vector3(0.0, 0.0, -1.0), 90.0)
		s.modello = VoloLontano.new() if leggero else VoloFisico.new(SchedeVolo.scheda(&"tbf"), AiutiVolo.pilota_ia())
		s.intento.vel = 90.0
		s.intento.quota_minima = 20.0
		var minima: float = 200.0
		for i: int in 60 * 40:
			s.intento.dir = Vector3(0.0, clampf((30.0 - s.pos.y) / 250.0, -0.2, 0.15), -1.0).normalized()
			if not leggero:
				pilota.comanda(s, DT)
			(s.modello as ModelloVolo).passo(s, DT, MondoSim.new())
			minima = minf(minima, s.pos.y)
		verifica(minima > 15.0 and s.pos.y < 45.0, "TBF %s in corsa di siluro: sta a %.0f m (minima %.0f)" % [nome, s.pos.y, minima])
		nota("%s: picchiata al massimo %.0f m/s; siluro a %.0f m sull'acqua, minima %.0f" % [nome, massima, s.pos.y, minima])
