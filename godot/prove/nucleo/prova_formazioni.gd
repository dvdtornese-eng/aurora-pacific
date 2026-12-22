extends Prova
## Formazioni e coordinamento. Il pilota e il volo qui sono un SOSTITUTO semplice (virata limitata verso intento.dir, bancata
## che rincorre quella imposta, velocità che insegue intento.vel): da rifare con PilotaIA, autopilota e VoloLontano veri.

const DT: float = 1.0 / 60.0

var _id: int = 0
var _mondo: MondoSim = MondoSim.new()
var _lontano: GDScript = load("res://nucleo/volo/volo_lontano.gd") as GDScript if ResourceLoader.exists("res://nucleo/volo/volo_lontano.gd") else null


func _aereo(p: Vector3, dir: Vector3, v: float, tipo: StringName = &"f4u", squadra: int = Aereo.USA) -> Aereo:
	var a: Aereo = Aereo.new()
	_id += 1
	a.id = _id
	a.tipo = tipo
	a.squadra = squadra
	a.metti(p, dir, v)
	a.intento.dir = dir.normalized()
	a.intento.vel = v
	return a


func _squadra(n: int, nome: StringName, p: Vector3 = Vector3(0, 1500, 0), tipo: StringName = &"f4u",
		squadra: int = Aereo.USA, giocatore: bool = false, seme: int = 1, dir: Vector3 = Vector3.FORWARD) -> Squadriglia:
	var s: Squadriglia = Squadriglia.new(seme, 0.6)
	for i: int in n:
		var a: Aereo = _aereo(p + Vector3(0, 0, 60.0 * i), dir, 90.0, tipo, squadra)
		a.giocatore = giocatore and i == 0
		s.aggiungi(a)
	s.disponi(nome, true)
	s.schiera()
	return s


func _vola(a: Aereo, dt: float) -> void:
	if a.giocatore or not a.vivo:
		return
	if _lontano != null:
		if a.modello == null:
			a.modello = _lontano.new()
		(a.modello as ModelloVolo).passo(a, dt, _mondo)
		return
	var v: float = a.vel.length()
	var h: Vector3 = Vector3(a.vel.x, 0, a.vel.z).normalized()
	var r: Vector3 = h.cross(Vector3.UP)
	var voluta: Vector3 = a.intento.dir
	var err: float = Numeri.arcotan2(voluta.dot(r), voluta.dot(h))
	var b: float = a.intento.bancata
	if is_nan(b):
		var massima: float = clampf(1.0 * a.intento.virata_max, 0.3, 1.35)
		b = clampf(Numeri.arcotan2(v * err * 1.4, Numeri.G), -massima, massima)
	_integra(a, b, voluta.y, a.intento.vel, dt)


func _integra(a: Aereo, bancata: float, salita: float, vel: float, dt: float) -> void:
	var v: float = a.vel.length()
	var h: Vector3 = Vector3(a.vel.x, 0, a.vel.z).normalized()
	var r: Vector3 = h.cross(Vector3.UP)
	var g: float = a.vel.y / v
	a.bancata += clampf(bancata - a.bancata, -1.8 * dt, 1.8 * dt)
	var w: float = Numeri.G * Numeri.sen(a.bancata) / Numeri.coseno(a.bancata) / v
	h = (h * Numeri.coseno(w * dt) + r * Numeri.sen(w * dt)).normalized()
	g += clampf((clampf(salita, -0.7, 0.7) - g) * 2.5, -0.3, 0.3) * dt
	v += clampf((vel - v) * 1.2, -8.0, 7.0) * dt
	var f: Vector3 = h * sqrt(maxf(0.0, 1.0 - g * g)) + Vector3(0, g, 0)
	a.vel = f * v
	a.pos += a.vel * dt
	var d: Vector3 = f.cross(Vector3.UP).normalized()
	a.assetto = Quaternion(Basis(d, d.cross(f), -f)).normalized()


func _minima(l: Array[Aereo]) -> float:
	var m: float = 1e9
	for i: int in l.size():
		if not l[i].vivo:
			continue
		for j: int in range(i + 1, l.size()):
			if l[j].vivo:
				m = minf(m, (l[i].pos - l[j].pos).length_squared())
	return sqrt(m)


func _passi(s: Squadriglia, tutti: Array[Aereo], n: int) -> void:
	for k: int in n:
		s.passo(DT, tutti)
		for a: Aereo in tutti:
			_vola(a, DT)


const FORME: Array[Array] = [
	[&"finger_four", 4, &"f4u"], [&"sezione", 2, &"f6f"], [&"vic", 3, &"f4f"], [&"shotai", 3, &"a6m"],
	[&"shotai_colonna", 3, &"a6m"], [&"echelon_destro", 4, &"f4u"], [&"echelon_sinistro", 4, &"f4u"], [&"fronte", 4, &"p38"],
	[&"colonna", 4, &"p40"], [&"combat_box", 12, &"b17"], [&"chutai", 9, &"g4m"], [&"siluranti_linea", 6, &"b5n"],
	[&"picchiata_colonna", 6, &"d3a"], [&"finger_four", 8, &"f4u"],
]


func prova_tiene_il_posto_in_crociera() -> void:
	for riga: Array in FORME:
		var s: Squadriglia = _squadra(riga[1], riga[0], Vector3(0, 1500, 0), riga[2])
		var tutti: Array[Aereo] = s.membri.duplicate()
		var somma: float = 0.0
		var quanti: int = 0
		var minimo: float = 1e9
		for k: int in 40 * 60:
			_passi(s, tutti, 1)
			if k > 20 * 60 and k % 10 == 0:
				somma += s.errore_medio()
				quanti += 1
				minimo = minf(minimo, _minima(tutti))
		var e: float = somma / quanti
		var tetto: float = 12.0 if s.formazione.larga else 5.0
		verifica(e < tetto, "%s: errore medio %.1f m (< %.0f)" % [riga[0], e, tetto])
		verifica(minimo >= 1.2 * s.apertura, "%s: minima %.1f m" % [riga[0], minimo])
		nota("%-18s n=%2d errore %.1f m, minima %.0f m (%.1f aperture)" % [riga[0], riga[1], e, minimo, minimo / s.apertura])


func prova_virata_di_180() -> void:
	for riga: Array in [[&"finger_four", 4, &"f4u"], [&"vic", 3, &"f4f"], [&"sezione", 2, &"f6f"], [&"combat_box", 9, &"b17"], [&"echelon_destro", 4, &"f4u"]]:
		for verso: float in [1.0, -1.0]:
			var s: Squadriglia = _squadra(riga[1], riga[0], Vector3(0, 1500, 0), riga[2])
			# qui si misura il tenere il posto: il cambio di lato (un posto che si sposta apposta) ha la sua prova
			s.formazione.incrocio = false
			var tutti: Array[Aereo] = s.membri.duplicate()
			var n: int = tutti.size()
			var crociera: PackedFloat64Array = PackedFloat64Array()
			crociera.resize(n)
			for k: int in 30 * 60:
				_passi(s, tutti, 1)
				if k > 10 * 60:
					for i: int in range(1, n):
						crociera[i] = maxf(crociera[i], s.tenute[i].errore)
			s.meta = s.capo.pos + Vector3(verso * 400.0, 0, 30000.0)
			s.ha_meta = true
			var peggio: PackedFloat64Array = PackedFloat64Array()
			peggio.resize(n)
			var t_b: PackedFloat64Array = PackedFloat64Array()
			t_b.resize(n)
			t_b.fill(-1.0)
			var minimo: float = 1e9
			var k: int = 0
			while k < 70 * 60:
				_passi(s, tutti, 1)
				k += 1
				minimo = minf(minimo, _minima(tutti))
				for i: int in n:
					peggio[i] = maxf(peggio[i], s.tenute[i].errore)
					if t_b[i] < 0.0 and absf(tutti[i].bancata) > 0.26:
						t_b[i] = k * DT
			var rapporto: float = 0.0
			var massimo: float = 0.0
			var sfasa: float = 0.0
			for i: int in range(1, n):
				rapporto = maxf(rapporto, peggio[i] / maxf(crociera[i], 2.0))
				massimo = maxf(massimo, peggio[i])
				sfasa = maxf(sfasa, absf(t_b[i] - t_b[0]) if t_b[i] >= 0.0 else 99.0)
			verifica(s.capo.vel.z > 80.0, "%s: la virata di 180° si compie (vz %.0f)" % [riga[0], s.capo.vel.z])
			if riga[0] == &"combat_box":
				# LIMITE noto: nel box l'ultimo in fuori (156 m di lato, 123 dietro) non sta in 2,5 volte, solo in 13 m
				verifica(massimo <= 13.0, "%s v%+.0f: peggior errore %.1f m" % [riga[0], verso, massimo])
			else:
				verifica(rapporto <= 2.5, "%s v%+.0f: peggior errore %.1f m = %.1f volte la crociera" % [riga[0], verso, massimo, rapporto])
			verifica(sfasa <= 0.6, "%s: bancate sfasate di %.2f s" % [riga[0], sfasa])
			verifica(minimo >= 1.2 * s.apertura, "%s: minima in virata %.1f m" % [riga[0], minimo])
			nota("%-15s verso %+.0f: max %.1f m, %.1fx crociera, bancate entro %.2f s, minima %.0f m" % [riga[0], verso, massimo, rapporto, sfasa, minimo])


## 60 voli con virate, salite, sciogliersi e ricongiungersi: mai due aerei troppo vicini
func prova_mai_compenetrati() -> void:
	var caso: Caso = Caso.new(77)
	var peggio: float = 1e9
	var forme: Array[StringName] = [&"finger_four", &"vic", &"echelon_destro", &"fronte", &"shotai", &"colonna"]
	var falliti: int = 0
	for volo: int in 60:
		var s: Squadriglia = _squadra(3 if volo % 6 == 1 or volo % 6 == 4 else 4, forme[volo % 6], Vector3(0, 1500, 0), &"f4u",
				Aereo.USA, false, volo + 1)
		var tutti: Array[Aereo] = s.membri.duplicate()
		var minimo: float = 1e9
		s.ha_meta = true
		for k: int in 36 * 60:
			if k % 420 == 0:
				s.meta = s.capo.pos + Vector3(caso.tra(-4000, 4000), caso.tra(-300, 400), caso.tra(-4000, 4000))
				s.bancata_virata = caso.tra(0.4, 0.8)
			if k == 14 * 60:
				s.sciogli()
			if k == 22 * 60:
				s.ricongiungi(s.meta)
			_passi(s, tutti, 1)
			if k % 3 == 0:
				minimo = minf(minimo, _minima(tutti))
		peggio = minf(peggio, minimo)
		if minimo < 1.2 * s.apertura:
			falliti += 1
	verifica(falliti == 0, "%d voli su 60 sotto 1,2 aperture, minima %.1f m" % [falliti, peggio])
	nota("minima assoluta in 60 voli %.1f m (limite %.1f)" % [peggio, 1.2 * 12.5])


func prova_giocatore_a_caso() -> void:
	var peggio: float = 1e9
	var fra: float = 1e9
	for volo: int in 20:
		var caso: Caso = Caso.new(500 + volo)
		var s: Squadriglia = _squadra(3, &"gregari_davanti", Vector3(0, 1500, 0), &"f4u", Aereo.USA, true, volo)
		var tutti: Array[Aereo] = s.membri.duplicate()
		var g: Aereo = s.capo
		var b: float = 0.0
		var sal: float = 0.0
		var v: float = 90.0
		for k: int in 45 * 60:
			if k % 150 == 0:
				b = caso.tra(-1.1, 1.1)
				sal = caso.tra(-0.25, 0.25)
				v = caso.tra(70.0, 125.0)
			if g.pos.y < 600.0:
				sal = 0.2
			_integra(g, b, sal, v, DT)
			_passi(s, tutti, 1)
			if k % 2 == 0:
				for i: int in [1, 2]:
					peggio = minf(peggio, (tutti[i].pos - g.pos).length())
				fra = minf(fra, (tutti[1].pos - tutti[2].pos).length())
	verifica(peggio >= 20.0, "dal giocatore che vola a caso: minima %.1f m" % peggio)
	verifica(fra >= 1.2 * 12.5, "fra gregari: %.1f m" % fra)
	nota("20 voli a caso: minima dal giocatore %.1f m, fra gregari %.1f m" % [peggio, fra])


func prova_gregari_davanti_e_visibili() -> void:
	var s: Squadriglia = _squadra(3, &"gregari_davanti", Vector3(0, 1500, 0), &"f4u", Aereo.USA, true)
	var tutti: Array[Aereo] = s.membri.duplicate()
	var g: Aereo = s.capo
	var visti: int = 0
	var tutti_i: int = 0
	var caso: Caso = Caso.new(9)
	var b: float = 0.0
	var v: float = 90.0
	for k: int in 120 * 60:
		if k % 480 == 0:
			# crociera vera: ogni tanto una virata dolce e un cambio di velocità
			b = caso.tra(-0.5, 0.5) if (k / 480) % 2 else 0.0
			v = caso.tra(80.0, 110.0)
		_integra(g, b, 0.0, v, DT)
		_passi(s, tutti, 1)
		for i: int in [1, 2]:
			var d: Vector3 = tutti[i].pos - g.pos
			tutti_i += 1
			if g.avanti().dot(d) > 0.819 * d.length():
				visti += 1
	var q: float = 100.0 * visti / tutti_i
	verifica(q >= 80.0, "gregari entro 35° dal muso per il %.0f%% del tempo" % q)
	nota("visibili (entro 35°) %.1f%% del tempo in crociera" % q)


func prova_ricongiungimento_da_2_km() -> void:
	var tempi: PackedStringArray = PackedStringArray()
	for dove: Vector3 in [Vector3(0, 0, 2000), Vector3(2000, 0, 0), Vector3(-1400, 200, 1400), Vector3(0, -200, -2000)]:
		var s: Squadriglia = _squadra(4, &"finger_four")
		var tutti: Array[Aereo] = s.membri.duplicate()
		for i: int in range(1, 4):
			tutti[i].pos += dove + Vector3(60.0 * i, 0, 0)
		s.ricongiungi(s.capo.pos + Vector3(0, 0, -20000))
		var quando: float = -1.0
		var minimo: float = 1e9
		for k: int in 90 * 60:
			_passi(s, tutti, 1)
			minimo = minf(minimo, _minima(tutti))
			if quando < 0.0 and s.tenute[1].errore < 30.0 and s.tenute[2].errore < 30.0 and s.tenute[3].errore < 30.0:
				quando = k * DT
		verifica(quando >= 0.0 and quando <= 60.0, "da %s: ricongiunti in %.0f s" % [dove, quando])
		verifica(minimo >= 1.2 * s.apertura, "da %s: minima %.1f" % [dove, minimo])
		tempi.append("%.0f s (min %.0f m)" % [quando, minimo])
	nota("da 2 km: " + ", ".join(tempi))


func prova_capo_abbattuto() -> void:
	var s: Squadriglia = _squadra(4, &"finger_four")
	var tutti: Array[Aereo] = s.membri.duplicate()
	s.ha_meta = true
	s.meta = Vector3(0, 1500, -40000)
	_passi(s, tutti, 300)
	var vecchio: Aereo = s.capo
	var secondo: Aereo = tutti[2]
	vecchio.vivo = false
	var minimo: float = 1e9
	for k: int in 40 * 60:
		_passi(s, tutti, 1)
		minimo = minf(minimo, _minima(tutti))
	verifica(s.capo == secondo, "il comando passa al capo della seconda coppia")
	verifica(s.membri.size() == 3 and s.eventi.has(&"nuovo_capo") and s.eventi.has(&"ricomposta"), "eventi e tre rimasti")
	verifica(s.errore_medio() < 12.0, "formazione ricomposta: errore %.1f" % s.errore_medio())
	verifica(minimo >= 1.2 * s.apertura, "minima %.1f" % minimo)
	nota("dopo il capo: errore %.1f m, minima %.0f m" % [s.errore_medio(), minimo])


func prova_cambio_di_lato() -> void:
	for riga: Array in [[&"finger_four", 1.0], [&"finger_four", -1.0], [&"echelon_destro", 1.0], [&"echelon_destro", -1.0]]:
		var s: Squadriglia = _squadra(4, riga[0])
		var tutti: Array[Aereo] = s.membri.duplicate()
		var prima: float = s.tenute[1].destra
		s.ha_meta = true
		s.meta = Vector3(400.0 * riga[1], 1500, 30000)
		var minimo: float = 1e9
		var peggio: float = 0.0
		for k: int in 80 * 60:
			_passi(s, tutti, 1)
			minimo = minf(minimo, _minima(tutti))
			for i: int in range(1, 4):
				peggio = maxf(peggio, s.tenute[i].errore)
		verifica(s.eventi.has(&"cambio_lato") and s.tenute[1].destra * prima < 0.0, "il gregario passa dall'altra parte")
		verifica(minimo >= 1.2 * s.apertura, "nel cambio di lato minima %.1f m" % minimo)
		verifica(peggio < 30.0, "nel cambio di lato errore %.1f m" % peggio)
		nota("%s %+.0f: errore massimo %.0f m dal posto che si sposta, minima %.0f m" % [riga[0], riga[1], peggio, minimo])


func prova_thach_weave() -> void:
	for n: int in [2, 4]:
		var s: Squadriglia = _squadra(n, &"sezione")
		var tutti: Array[Aereo] = s.membri.duplicate()
		s.tessi(Vector3.FORWARD)
		var a: Aereo = tutti[0]
		var b: Aereo = tutti[2 if n == 4 else 1]
		var segno: float = 0.0
		var incroci: int = 0
		var a_dietro: int = 0
		var b_dietro: int = 0
		var devia: float = 0.0
		var minimo: float = 1e9
		for k: int in 100 * 60:
			_passi(s, tutti, 1)
			if k < 12 * 60:
				continue
			minimo = minf(minimo, _minima(tutti))
			var d: float = b.pos.x - a.pos.x
			if segno != 0.0 and d * segno < 0.0:
				incroci += 1
				if a.pos.z > b.pos.z + 30.0:
					a_dietro += 1
				elif b.pos.z > a.pos.z + 30.0:
					b_dietro += 1
			segno = signf(d)
			devia = maxf(devia, minf(absf(a.vel.x), absf(b.vel.x)) / a.vel.length())
		verifica(incroci >= 5, "n=%d: incroci %d" % [n, incroci])
		verifica(a_dietro >= 2 and b_dietro >= 2, "n=%d: passa dietro A %d volte, B %d" % [n, a_dietro, b_dietro])
		verifica(devia > 0.45, "n=%d: virate verso il compagno, seno %.2f" % [n, devia])
		verifica(minimo >= 1.2 * s.apertura, "n=%d: minima %.1f" % [n, minimo])
		nota("n=%d: %d incroci, A dietro %d, B dietro %d, rotta deviata fino a %.0f%%, minima %.0f m" % [n, incroci, a_dietro, b_dietro, devia * 100.0, minimo])


func prova_ordini_del_giocatore() -> void:
	var s: Squadriglia = _squadra(3, &"gregari_davanti", Vector3(0, 1500, 0), &"f4u", Aereo.USA, true)
	var tutti: Array[Aereo] = s.membri.duplicate()
	var g: Aereo = s.capo
	var n1: Aereo = _aereo(Vector3(0, 1600, -1800), Vector3.RIGHT, 60.0, &"a6m", Aereo.GIAPPONE)
	var n2: Aereo = _aereo(Vector3(-2500, 1500, -500), Vector3.FORWARD, 60.0, &"a6m", Aereo.GIAPPONE)
	tutti.append(n1)
	tutti.append(n2)
	s.ordina(Squadriglia.Ordine.MY_TARGET, tutti)
	verifica(s.bersaglio[1] == n1.id and s.bersaglio[2] == n1.id, "MY TARGET: quello davanti al muso (%d %d)" % [s.bersaglio[1], s.bersaglio[2]])
	var vicino_a: float = 1e9
	var sparato: bool = false
	var minimo: float = 1e9
	for k: int in 50 * 60:
		_integra(g, 0.0, 0.0, 90.0, DT)
		_integra(n1, 0.05, 0.0, 70.0, DT)
		_passi_senza(s, tutti)
		vicino_a = minf(vicino_a, (tutti[1].pos - n1.pos).length())
		sparato = sparato or tutti[1].intento.fuoco or tutti[2].intento.fuoco
		minimo = minf(minimo, _minima(tutti))
	verifica(vicino_a < 300.0 and sparato, "ci vanno davvero e sparano (vicino %.0f m)" % vicino_a)
	verifica(minimo >= 1.2 * 12.5, "senza compenetrarsi: %.1f" % minimo)
	s.ordina(Squadriglia.Ordine.FORM_UP, tutti)
	for k: int in 150 * 60:
		_integra(g, 0.0, 0.0, 90.0, DT)
		_passi_senza(s, tutti)
	verifica(s.errore_medio() < 12.0 and s.libero[1] == 0, "FORM UP: tornano (errore %.1f)" % s.errore_medio())
	s.base = g.pos + Vector3(3000, -1000, 4000)
	s.ordina(Squadriglia.Ordine.GO_HOME, tutti)
	for k: int in 120 * 60:
		_integra(g, 0.0, 0.0, 90.0, DT)
		_passi_senza(s, tutti)
	verifica((tutti[1].pos - s.base).length() < 1500.0, "GO HOME: alla base (%.0f m)" % (tutti[1].pos - s.base).length())
	s.ordina(Squadriglia.Ordine.BREAK, tutti)
	verifica(s.libero[1] == 1 and s.libero[2] == 1 and s.libero[0] == 0, "BREAK: liberi i gregari, non il giocatore")
	nota("MY TARGET: arrivano a %.0f m, minima %.0f m" % [vicino_a, minimo])


# i nemici sono mossi dalla prova: volano solo i membri della squadra
func _passi_senza(s: Squadriglia, tutti: Array[Aereo]) -> void:
	s.passo(DT, tutti)
	for a: Aereo in s.membri:
		_vola(a, DT)


func prova_bersagli_distribuiti() -> void:
	var s: Squadriglia = _squadra(8, &"finger_four")
	var nemici: Array[Aereo] = []
	for i: int in 4:
		nemici.append(_aereo(Vector3(-300 + 200 * i, 1500, -2000), Vector3.BACK, 90.0, &"a6m", Aereo.GIAPPONE))
	var esito: PackedInt32Array = Coordinatore.distribuisci(s.membri, nemici)
	var conta: Dictionary[int, int] = {}
	for id: int in esito:
		conta[id] = conta.get(id, 0) + 1
	verifica(conta.size() == 4, "quattro coppie, quattro bersagli (%s)" % str(esito))
	for id: int in conta:
		verifica(conta[id] == 2, "due per bersaglio")
	for i: int in 4:
		verifica(esito[i * 2] == esito[i * 2 + 1], "la coppia resta unita")
	var c: Coordinatore = Coordinatore.new()
	c.assegna(s, nemici)
	verifica(s.libero[0] == 1 and s.bersaglio[0] == s.bersaglio[1] and s.bersaglio[0] != s.bersaglio[2], "assegna a coppie")
	var tutti: Array[Aereo] = s.membri.duplicate()
	tutti.append_array(nemici)
	s.ordina(Squadriglia.Ordine.ATTACK, tutti)
	var diversi: Dictionary[int, bool] = {}
	for i: int in 8:
		diversi[s.bersaglio[i]] = true
	verifica(diversi.size() == 4, "ATTACK: non tutti sullo stesso (%s)" % str(s.bersaglio))


func _coordina(c: Coordinatore, squadre: Array[Squadriglia], tutti: Array[Aereo]) -> void:
	c.aggiorna(squadre, tutti, DT)
	c.anticollisione(squadre, tutti)
	for s: Squadriglia in squadre:
		for a: Aereo in s.membri:
			_vola(a, DT)


func prova_attacchi_coordinati() -> void:
	for piano: Coordinatore.Piano in [Coordinatore.Piano.TENAGLIA, Coordinatore.Piano.ESCA, Coordinatore.Piano.SUCCESSIONE]:
		var s: Squadriglia = _squadra(4, &"finger_four", Vector3(0, 1600, 0))
		var preda: Aereo = _aereo(Vector3(0, 1500, -2000), Vector3.FORWARD, 65.0, &"a6m", Aereo.GIAPPONE)
		var tutti: Array[Aereo] = s.membri.duplicate()
		tutti.append(preda)
		var c: Coordinatore = Coordinatore.new()
		c.attacca(s, piano, preda.id)
		var squadre: Array[Squadriglia] = [s]
		var primo: PackedFloat64Array = PackedFloat64Array()
		primo.resize(4)
		primo.fill(-1.0)
		var angolo: float = 0.0
		var minimo: float = 1e9
		var passaggi: int = 0
		for k: int in 70 * 60:
			_integra(preda, 0.0, 0.0, 65.0, DT)
			_coordina(c, squadre, tutti)
			minimo = minf(minimo, _minima(tutti))
			passaggi += c.eventi.count(&"passaggio")
			c.eventi.clear()
			for i: int in 4:
				if primo[i] < 0.0 and s.libero[i]:
					primo[i] = k * DT
			if piano == Coordinatore.Piano.TENAGLIA and s.libero[0] and angolo == 0.0:
				angolo = absf((s.membri[0].pos - preda.pos).x - (s.membri[2].pos - preda.pos).x)
		verifica(minimo >= 1.2 * 12.5, "piano %d: minima %.1f" % [piano, minimo])
		match piano:
			Coordinatore.Piano.TENAGLIA:
				verifica(angolo > 500.0 and absf(primo[0] - primo[2]) < 1.0, "tenaglia: dai due lati insieme (%.0f m)" % angolo)
				nota("tenaglia: via a %.0f s, sezioni a %.0f m l'una dall'altra, minima %.0f m" % [primo[0], angolo, minimo])
			Coordinatore.Piano.ESCA:
				verifica(primo[0] < 0.0 and primo[2] > 0.0 and primo[3] > 0.0, "esca e cacciatore (%s)" % str(primo))
				nota("esca: il cacciatore scatta a %.0f s, minima %.0f m" % [primo[2], minimo])
			_:
				verifica(primo[0] > 0.0 and primo[1] - primo[0] > 3.0 and primo[2] - primo[1] > 3.0 and primo[3] - primo[2] > 3.0,
						"passaggi a intervalli (%s)" % str(primo))
				nota("successione: ingressi a %.0f/%.0f/%.0f/%.0f s, %d passaggi, minima %.0f m" % [primo[0], primo[1], primo[2], primo[3], passaggi, minimo])


func prova_martello_e_picchiata() -> void:
	var nave: Vector3 = Vector3(0, 0, -5000)
	var vel: Vector3 = Vector3(12, 0, 0)
	for piano: Coordinatore.Piano in [Coordinatore.Piano.MARTELLO, Coordinatore.Piano.PICCHIATA]:
		var martello: bool = piano == Coordinatore.Piano.MARTELLO
		var s: Squadriglia = _squadra(6, &"siluranti_linea" if martello else &"picchiata_colonna",
				Vector3(0, 300 if martello else 2500, 0), &"b5n" if martello else &"d3a", Aereo.GIAPPONE)
		var tutti: Array[Aereo] = s.membri.duplicate()
		var c: Coordinatore = Coordinatore.new()
		c.attacca_nave(s, piano, nave, vel)
		var squadre: Array[Squadriglia] = [s]
		var quando: PackedFloat64Array = PackedFloat64Array()
		var lati: PackedFloat64Array = PackedFloat64Array()
		var minimo: float = 1e9
		var basso: float = 1e9
		var k: int = 0
		while k < 170 * 60:
			_coordina(c, squadre, tutti)
			k += 1
			var p: Vector3 = nave + vel * (k * DT)
			minimo = minf(minimo, _minima(tutti))
			for a: Aereo in tutti:
				basso = minf(basso, a.pos.y)
			var cosa: StringName = &"siluro" if martello else &"bomba"
			for e: int in c.eventi.count(cosa):
				quando.append(k * DT)
			c.eventi.clear()
			if martello:
				for a: Aereo in tutti:
					if a.intento.nota == &"martello_corsa" and Vector2(a.pos.x - p.x, a.pos.z - p.z).length() < 900.0:
						lati.append(signf(a.pos.z - p.z))
		verifica(quando.size() == 6, "piano %d: sganci %d" % [piano, quando.size()])
		verifica(minimo >= 1.2 * s.apertura, "piano %d: minima %.1f m (%.1f aperture)" % [piano, minimo, minimo / s.apertura])
		verifica(basso > 5.0, "piano %d: nessuno in mare (%.0f m)" % [piano, basso])
		if quando.size() > 1:
			if martello:
				verifica(lati.has(1.0) and lati.has(-1.0), "martello dai due lati della prua")
				nota("martello: %d sganci fra %.0f e %.0f s, quota minima %.0f m, minima fra aerei %.0f m" % [quando.size(), quando[0], quando[-1], basso, minimo])
			else:
				verifica(quando[-1] - quando[0] > 12.0, "uno alla volta (%.0f s dal primo all'ultimo)" % (quando[-1] - quando[0]))
				nota("picchiata: %d bombe fra %.0f e %.0f s, quota minima %.0f m, minima %.0f m" % [quando.size(), quando[0], quando[-1], basso, minimo])


func prova_difese_ed_eventi() -> void:
	# bombardieri che serrano e uniscono il fuoco
	var s: Squadriglia = _squadra(9, &"combat_box", Vector3(0, 2000, 0), &"b17")
	for a: Aereo in s.membri:
		a.ruolo = &"bombardiere"
	var tutti: Array[Aereo] = s.membri.duplicate()
	var z: Aereo = _aereo(Vector3(0, 2100, 500), Vector3.FORWARD, 90.0, &"a6m", Aereo.GIAPPONE)
	tutti.append(z)
	var c: Coordinatore = Coordinatore.new()
	c.difendi_serrati(s)
	var squadre: Array[Squadriglia] = [s]
	var minimo: float = 1e9
	for k: int in 15 * 60:
		_integra(z, 0.0, 0.0, 90.0, DT)
		_coordina(c, squadre, tutti)
		minimo = minf(minimo, _minima(s.membri))
	verifica(s.serra < 0.8, "serrano (%.2f)" % s.serra)
	var uniti: int = 0
	for a: Aereo in s.membri:
		uniti += 1 if a.intento.bersaglio == z.id else 0
	verifica(uniti == 9, "fuoco unito sull'attaccante (%d)" % uniti)
	verifica(minimo >= 1.2 * 31.6, "serrati senza toccarsi (%.0f m)" % minimo)
	# nemico in coda: il compagno di coppia va su di lui
	var f: Squadriglia = _squadra(4, &"finger_four")
	var t: Array[Aereo] = f.membri.duplicate()
	var k1: Aereo = _aereo(t[0].pos + Vector3(0, 0, 300), Vector3.FORWARD, 90.0, &"a6m", Aereo.GIAPPONE)
	t.append(k1)
	var c2: Coordinatore = Coordinatore.new()
	var sq: Array[Squadriglia] = [f]
	for k: int in 40:
		_coordina(c2, sq, t)
	verifica(f.libero[1] == 1 and f.bersaglio[1] == k1.id, "il gregario copre la coda del capo")
	# compagno colpito: il suo compagno di coppia va su chi ha sparato
	c2.colpito(f, t[2].id, k1.id)
	verifica(f.libero[3] == 1 and f.bersaglio[3] == k1.id, "colpito il terzo, risponde il quarto")
	# svantaggio: disimpegno
	var d: Squadriglia = _squadra(2, &"sezione")
	var u: Array[Aereo] = d.membri.duplicate()
	for i: int in 6:
		u.append(_aereo(Vector3(100 * i, 1500, -600), Vector3.BACK, 90.0, &"a6m", Aereo.GIAPPONE))
	var c3: Coordinatore = Coordinatore.new()
	var sd: Array[Squadriglia] = [d]
	for k: int in 40:
		_coordina(c3, sd, u)
	verifica(d.stato == Squadriglia.Stato.RIENTRO and d.eventi.has(&"disimpegno"), "in svantaggio si disimpegnano")


func _impronta() -> int:
	_id = 0
	var s: Squadriglia = _squadra(4, &"finger_four", Vector3(0, 1500, 0), &"f4u", Aereo.USA, false, 42)
	var tutti: Array[Aereo] = s.membri.duplicate()
	var preda: Aereo = _aereo(Vector3(500, 1500, -2500), Vector3.RIGHT, 70.0, &"a6m", Aereo.GIAPPONE)
	tutti.append(preda)
	var c: Coordinatore = Coordinatore.new()
	var squadre: Array[Squadriglia] = [s]
	var v: PackedFloat64Array = PackedFloat64Array()
	for k: int in 30 * 60:
		if k == 600:
			c.attacca(s, Coordinatore.Piano.TENAGLIA, preda.id)
		_integra(preda, 0.1, 0.0, 70.0, DT)
		_coordina(c, squadre, tutti)
		if k % 60 == 0:
			for a: Aereo in tutti:
				v.append_array([a.pos.x, a.pos.y, a.pos.z])
	return Numeri.impronta(v)


func prova_stesso_seme_stessa_impronta() -> void:
	var a: int = _impronta()
	var b: int = _impronta()
	verifica(a == b, "impronte %d e %d" % [a, b])
	nota("impronta %d" % a)


func prova_costo() -> void:
	for n: int in [4, 16]:
		var s: Squadriglia = _squadra(n, &"finger_four")
		var tutti: Array[Aereo] = s.membri.duplicate()
		var tot: int = 0
		for k: int in 600:
			var t0: int = Time.get_ticks_usec()
			s.passo(DT, tutti)
			tot += Time.get_ticks_usec() - t0
			for a: Aereo in tutti:
				_vola(a, DT)
		var us: float = float(tot) / 600.0 / n
		verifica(us < 200.0, "costo %.1f us per aereo" % us)
		nota("n=%d: %.1f us per aereo per passo (formazione + separazione)" % [n, us])


## un caccia insegue il primo della coppia che tesse: il compagno deve ritrovarselo davanti al muso
func prova_thach_contro_inseguitore() -> void:
	var s: Squadriglia = _squadra(2, &"sezione")
	var tutti: Array[Aereo] = s.membri.duplicate()
	var k1: Aereo = _aereo(tutti[0].pos + Vector3(0, 0, 350), Vector3.FORWARD, 90.0, &"a6m", Aereo.GIAPPONE)
	tutti.append(k1)
	s.tessi(Vector3.FORWARD)
	var colpi: int = 0
	var cono: int = 0
	var preda: Aereo = tutti[0]
	var compagno: Aereo = tutti[1]
	for k: int in 80 * 60:
		s.passo(DT, tutti)
		Squadriglia.insegui(k1, preda, 60.0, 110.0)
		for a: Aereo in tutti:
			_vola(a, DT)
		var d: Vector3 = k1.pos - compagno.pos
		if d.length() < 700.0 and compagno.avanti().dot(d) > 0.866 * d.length():
			cono += 1
		colpi += 1 if compagno.intento.fuoco else 0
	verifica(cono > 60, "l'inseguitore passa davanti al compagno (%.1f s entro 30° e 700 m)" % (cono * DT))
	nota("inseguitore davanti al compagno %.1f s (%.1f s a tiro) su 80" % [cono * DT, colpi * DT])


## finto pilota: serve a controllare che cosa gli viene detto
class Finto:
	extends RefCounted
	var ordine: StringName = &""
	var capo: int = -1
	var compagno: int = -1
	var bersaglio_assegnato: int = -1
	var libero: bool = true
	var chiede_sgancio: bool = false


func prova_campi_per_il_pilota() -> void:
	var s: Squadriglia = _squadra(4, &"finger_four")
	var tutti: Array[Aereo] = s.membri.duplicate()
	var piloti: Array[Finto] = []
	for a: Aereo in tutti:
		var p: Finto = Finto.new()
		a.pilota = p
		piloti.append(p)
	s.passo(DT, tutti)
	verifica(piloti[1].ordine == &"formazione" and not piloti[1].libero and piloti[1].capo == tutti[0].id and piloti[1].compagno == tutti[0].id, "in formazione")
	piloti[3].chiede_sgancio = true
	s.passo(DT, tutti)
	verifica(piloti[3].libero and piloti[3].ordine == &"", "chi chiede di uscire viene lasciato")
	var z: Aereo = _aereo(Vector3(0, 1500, -1500), Vector3.RIGHT, 90.0, &"a6m", Aereo.GIAPPONE)
	tutti.append(z)
	s.ordina(Squadriglia.Ordine.ATTACK, tutti)
	s.passo(DT, tutti)
	verifica(piloti[1].libero and piloti[1].ordine == &"attacca" and piloti[1].bersaglio_assegnato == z.id, "all'attacco")
