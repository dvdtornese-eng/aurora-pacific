extends Prova
## PilotaIA con VoloLontano: duelli a punti (muso sulla soluzione di tiro vera, a portata, mentre spara), difesa, suolo,
## manovre, danni, ripetibilità e costo. La balistica vera è di un altro pezzo.

const DT: float = 1.0 / 60.0
const PUNTI_VITTORIA: float = 1.5


class Duello:
	var mondo: MondoSim = MondoSim.new()
	var sit: Situazione = Situazione.new()
	var aerei: Array[Aereo] = []
	var punti: PackedFloat64Array = PackedFloat64Array()
	var usate: Dictionary = {}
	var max_durata: float = 0.0     ## la manovra più lunga, in rapporto al suo tempo massimo
	var quota_min: float = INF
	var t: float = 0.0

	func _init() -> void:
		sit.mondo = mondo
		sit.aerei = aerei

	func aggiungi(tipo: StringName, squadra: int, esperienza: int, seme: int, p: Vector3, verso: Vector3) -> Aereo:
		var a: Aereo = Aereo.new()
		a.id = aerei.size()
		a.tipo = tipo
		a.squadra = squadra
		a.metti(p, verso, VoloLontano.vel_crociera(tipo))
		a.modello = VoloLontano.new()
		a.pilota = PilotaIA.new(a, esperienza, seme)
		(a.pilota as PilotaIA).casa = Vector3(0.0, 900.0, 4000.0 if squadra == Aereo.USA else -4000.0)
		aerei.append(a)
		punti.append(0.0)
		return a

	func passo() -> void:
		t += DT
		for a: Aereo in aerei:
			var p: PilotaIA = a.pilota as PilotaIA
			p.decidi(a, sit, DT)
			if p.manovra != Manovre.Tipo.NESSUNA:
				usate[p.manovra] = true
				max_durata = maxf(max_durata, (p.tempo - p.manovra_da) / Manovre.T_MAX[p.manovra])
		for a: Aereo in aerei:
			(a.modello as VoloLontano).passo(a, DT, mondo)
			quota_min = minf(quota_min, a.pos.y)
		for i: int in aerei.size():
			var a: Aereo = aerei[i]
			if not a.intento.fuoco or a.intento.bersaglio < 0:
				continue
			var o: Aereo = aerei[a.intento.bersaglio]
			var d2: float = (o.pos - a.pos).length_squared()
			# cono di 3 gradi attorno alla soluzione vera, a non più di 450 m
			if d2 < 450.0 * 450.0 and a.avanti().dot((a.pilota as PilotaIA).mira(a, o, false)) > 0.9986:
				# da vicino i colpi arrivano, da lontano si disperdono
				punti[i] += DT * clampf(1.4 - sqrt(d2) / 400.0, 0.2, 1.0)


## due aerei a 1,2-2 km, a quote fra 1000 e 3000 m, con rotte a seme (di solito l'uno verso l'altro, senza vantaggi)
static func duello(seme: int, tipo0: StringName, tipo1: StringName, e0: int, e1: int) -> Duello:
	var d: Duello = Duello.new()
	var r: Caso = Caso.new(seme)
	var quota: float = r.tra(1200.0, 2800.0)
	var dist: float = r.tra(1200.0, 2000.0)
	var ang: float = r.tra(-Numeri.PIG, Numeri.PIG)
	var u: Vector3 = Vector3(Numeri.sen(ang), 0.0, Numeri.coseno(ang))
	var storto: float = r.tra(-0.5, 0.5)
	var lato: Vector3 = u.cross(Vector3.UP)
	var p0: Vector3 = Vector3(0, quota + r.tra(-150.0, 150.0), 0) - u * dist * 0.5
	var p1: Vector3 = Vector3(0, quota + r.tra(-150.0, 150.0), 0) + u * dist * 0.5
	d.aggiungi(tipo0, Aereo.USA, e0, seme, p0, (u + lato * storto).normalized())
	d.aggiungi(tipo1, Aereo.GIAPPONE, e1, seme, p1, (-u - lato * storto).normalized())
	return d


static func esito(d: Duello, secondi: float) -> int:
	for i: int in int(secondi * 60.0):
		d.passo()
		if d.punti[0] >= PUNTI_VITTORIA or d.punti[1] >= PUNTI_VITTORIA:
			break
	if absf(d.punti[0] - d.punti[1]) < 0.05:
		return -1
	return 0 if d.punti[0] > d.punti[1] else 1


func _veterano_novellino(da: int, a_: int) -> Array[int]:
	var conta: Array[int] = [0, 0, 0]
	var tipi: Array[StringName] = [&"f6f", &"a6m", &"f4u", &"p38"]
	for k: int in range(da, a_):
		var tipo: StringName = tipi[k % 4]
		var vet: int = (k / 4) % 2     # il veterano sta una volta di qua e una di là
		var d: Duello = duello(1000 + k, tipo, tipo, 2 if vet == 0 else 0, 2 if vet == 1 else 0)
		var v: int = esito(d, 180.0)
		conta[2 if v < 0 else (0 if v == vet else 1)] += 1
	return conta


func prova_veterano_batte_novellino() -> void:
	var c: Array[int] = _veterano_novellino(0, 48)
	nota("48 duelli a pari aereo: veterano %d, novellino %d, pari %d (%.0f%%)" % [c[0], c[1], c[2], c[0] * 100.0 / 48.0])
	verifica(c[0] >= 36, "il veterano deve vincere almeno il 75%%: %d su 48" % c[0])


## F4U contro A6M, veterani, 40 duelli di due minuti. caso: 0 alla pari, 1 Corsair 800 m più in alto,
## 2 Corsair lento in virata con lo Zero dietro. Torna [vittorie F4U, vittorie A6M, pari] ai punti
func _energia_virata(caso: int, misure: PackedFloat64Array) -> Array[int]:
	var conta: Array[int] = [0, 0, 0]
	for k: int in 40:
		var d: Duello = duello(2000 + k, &"f4u", &"a6m", 2, 2)
		var a: Aereo = d.aerei[0]
		var b: Aereo = d.aerei[1]
		if caso == 1:
			a.metti(a.pos + Vector3(0.0, 800.0, 0.0), a.avanti(), a.tas)
		elif caso == 2:
			var r: Caso = Caso.new(2031 + k)
			var q: float = a.pos.y
			a.metti(Vector3(0.0, q, 0.0), Vector3.FORWARD, r.tra(60.0, 72.0))
			b.metti(Vector3(r.tra(-150.0, 150.0), q + r.tra(-80.0, 80.0), r.tra(280.0, 450.0)), Vector3.FORWARD, VoloLontano.vel_crociera(&"a6m"))
			a.bancata = 1.0 if r.numero() < 0.5 else -1.0
		for i: int in 120 * 60:
			d.passo()
			if i % 30 == 0:
				# energia media e raggio delle virate vere (bancati oltre 45 gradi e in tiro)
				for j: int in 2:
					var x: Aereo = d.aerei[j]
					misure[j] += x.energia()
					if absf(x.bancata) > 0.8 and x.carico > 2.0:
						misure[2 + j] += x.tas / maxf(Vector2(x.omega.x, x.omega.y).length(), 0.05)
						misure[4 + j] += 1.0
				misure[6] += 1.0
			if d.punti[0] >= PUNTI_VITTORIA or d.punti[1] >= PUNTI_VITTORIA:
				break
		verifica(not a.a_terra and not b.a_terra, "nessuno in mare (seme %d)" % (2000 + k))
		conta[2 if absf(d.punti[0] - d.punti[1]) < 0.05 else (0 if d.punti[0] > d.punti[1] else 1)] += 1
	return conta


func prova_energia_contro_virata_alla_pari() -> void:
	var m: PackedFloat64Array = PackedFloat64Array([0, 0, 0, 0, 0, 0, 0])
	var c: Array[int] = _energia_virata(0, m)
	nota("alla pari: F4U %d, A6M %d, pari %d (F4U %.0f%%); energia media %.0f e %.0f m, raggio di virata %.0f e %.0f m" % [c[0], c[1], c[2], c[0] * 2.5, m[0] / m[6], m[1] / m[6], m[2] / m[4], m[3] / m[5]])
	verifica(c[0] >= 16 and c[0] <= 26, "alla pari il Corsair sta fra 40 e 65%%: %d su 40" % c[0])
	verifica(m[0] / m[6] > m[1] / m[6] + 150.0, "il caccia di energia tiene più energia")
	verifica(m[3] / m[5] < m[2] / m[4] * 0.92, "lo Zero vira più stretto")


func prova_energia_contro_virata_dall_alto() -> void:
	var c: Array[int] = _energia_virata(1, PackedFloat64Array([0, 0, 0, 0, 0, 0, 0]))
	nota("Corsair 800 m più in alto: F4U %d, A6M %d, pari %d (F4U %.0f%%)" % [c[0], c[1], c[2], c[0] * 2.5])
	verifica(c[0] >= 28, "dall'alto il Corsair vince almeno il 70%%: %d su 40" % c[0])


func prova_energia_contro_virata_lento() -> void:
	var c: Array[int] = _energia_virata(2, PackedFloat64Array([0, 0, 0, 0, 0, 0, 0]))
	nota("Corsair lento in virata: F4U %d, A6M %d, pari %d (A6M %.0f%%)" % [c[0], c[1], c[2], c[1] * 2.5])
	verifica(c[1] >= 26, "lento e in virata vince lo Zero almeno il 65%%: %d su 40" % c[1])


func prova_difesa_toglie_dalla_coda() -> void:
	var fermo: float = 0.0
	var vivo: float = 0.0
	var tipi: Array[StringName] = [&"f6f", &"a6m"]
	for k: int in 16:
		for difende: int in 2:
			var tipo: StringName = tipi[k % 2]
			var d: Duello = Duello.new()
			var att: Aereo = d.aggiungi(tipo, Aereo.GIAPPONE, 1, 300 + k, Vector3(0, 2000, 250), Vector3.FORWARD)
			var dif: Aereo = d.aggiungi(tipo, Aereo.USA, 2, 300 + k, Vector3(0, 2000, 0), Vector3.FORWARD)
			(dif.pilota as PilotaIA).colpito(att.id)
			var in_coda: float = 0.0
			for i: int in 25 * 60:
				if difende == 1:
					d.passo()
				else:    # chi non si difende: dritto e livellato
					(att.pilota as PilotaIA).decidi(att, d.sit, DT)
					dif.intento.dir = Vector3.FORWARD
					for a: Aereo in d.aerei:
						(a.modello as VoloLontano).passo(a, DT, d.mondo)
				var u: Vector3 = (dif.pos - att.pos)
				var l: float = u.length()
				if l < 450.0 and att.avanti().dot(u) > 0.966 * l and dif.avanti().dot(u) > 0.5 * l:
					in_coda += DT
			if difende == 1:
				vivo += in_coda
			else:
				fermo += in_coda
	nota("secondi con l'attaccante in coda e il muso addosso (media su 25 s): dritto %.1f, difendendosi %.1f" % [fermo / 16.0, vivo / 16.0])
	verifica(vivo < fermo * 0.5, "la difesa deve almeno dimezzare il tempo in coda")


var _quota_min: float = INF
var _lunga: float = 0.0


## di norma 3 duelli per gruppo (24 in tutto); con AURORA_LUNGA=1 tutti e 200, circa due minuti
func _fino(da: int, a_: int) -> int:
	return a_ if OS.get_environment("AURORA_LUNGA") != "" else da + 3


func _suolo(da: int, a_: int) -> void:
	var tipi: Array[StringName] = [&"f6f", &"a6m", &"f4u", &"p47", &"p38", &"p51"]
	var toccati: int = 0
	for k: int in range(da, a_):
		var d: Duello = duello(3000 + k, tipi[k % 6], &"a6m" if k % 3 else &"f4u", k % 4, (k / 4) % 4)
		var r: Caso = Caso.new(k + 77)
		# quote di partenza 1000-3000 m
		var q: float = r.tra(1150.0, 2850.0)
		for a: Aereo in d.aerei:
			a.metti(Vector3(a.pos.x, q + r.tra(-150.0, 150.0), a.pos.z), a.avanti(), a.tas)
		for i: int in 180 * 60:
			d.passo()
		for a: Aereo in d.aerei:
			if a.a_terra:
				toccati += 1
		_quota_min = minf(_quota_min, d.quota_min)
		_lunga = maxf(_lunga, d.max_durata)
	nota("duelli %d-%d di 3 minuti: quota minima %.0f m, a terra %d, manovra più lunga %.0f%% del suo massimo" % [da, a_ - 1, _quota_min, toccati, _lunga * 100.0])
	verifica(toccati == 0, "nessuno al suolo: %d" % toccati)
	verifica(_lunga <= 1.02, "nessuna manovra oltre il tempo massimo")


func prova_suolo_0() -> void:
	_suolo(0, _fino(0, 25))


func prova_suolo_1() -> void:
	_suolo(25, _fino(25, 50))


func prova_suolo_2() -> void:
	_suolo(50, _fino(50, 75))


func prova_suolo_3() -> void:
	_suolo(75, _fino(75, 100))


func prova_suolo_4() -> void:
	_suolo(100, _fino(100, 125))


func prova_suolo_5() -> void:
	_suolo(125, _fino(125, 150))


func prova_suolo_6() -> void:
	_suolo(150, _fino(150, 175))


func prova_suolo_7() -> void:
	_suolo(175, _fino(175, 200))


func prova_danneggiato_si_disimpegna() -> void:
	var disimpegnati: int = 0
	var allontanati: int = 0
	for k: int in 10:
		var d: Duello = duello(4000 + k, &"f6f", &"a6m", 1, 1)
		for i: int in 5 * 60:
			d.passo()
		var a: Aereo = d.aerei[0]
		a.menomazioni.spinta = 0.45
		a.menomazioni.rollio = 0.6
		var prima: float = (a.pos - d.aerei[1].pos).length()
		var visto: bool = false
		var nemico: Aereo = d.aerei[1]
		# il nemico da qui tira dritto: così si misura se il ferito se ne va davvero
		nemico.intento.dir = Vector3(nemico.avanti().x, 0.0, nemico.avanti().z).normalized()
		nemico.intento.fuoco = false
		for i: int in 20 * 60:
			(a.pilota as PilotaIA).decidi(a, d.sit, DT)
			for x: Aereo in d.aerei:
				(x.modello as VoloLontano).passo(x, DT, d.mondo)
			var p: PilotaIA = a.pilota as PilotaIA
			if p.obiettivo == PilotaIA.Obiettivo.DISIMPEGNO or p.obiettivo == PilotaIA.Obiettivo.RIENTRO:
				visto = true
		if visto:
			disimpegnati += 1
		if (a.pos - d.aerei[1].pos).length() > prima:
			allontanati += 1
	nota("danneggiati: scelgono disimpegno o rientro %d/10, a 20 s sono più lontani %d/10" % [disimpegnati, allontanati])
	verifica(disimpegnati >= 9 and allontanati >= 8, "un aereo danneggiato si disimpegna")


func prova_varieta_e_ripetibilita() -> void:
	var usate: Dictionary = {}
	var tipi: Array[StringName] = [&"f6f", &"a6m", &"f4u", &"p47"]
	for k: int in 40:
		var d: Duello = duello(5000 + k, tipi[k % 4], &"a6m", 1 + k % 3, 1 + (k / 3) % 3)
		for i: int in 60 * 60:
			d.passo()
		usate.merge(d.usate)
	var nomi: PackedStringArray = PackedStringArray()
	for m: int in usate:
		nomi.append(String(Manovre.NOMI[m]))
	nota("manovre usate in 40 duelli: %d (%s)" % [usate.size(), ", ".join(nomi)])
	verifica(usate.size() >= 8, "almeno 8 manovre diverse")
	var impronte: PackedInt64Array = PackedInt64Array()
	for giro: int in 3:
		var d: Duello = duello(6001 if giro < 2 else 6002, &"f4u", &"a6m", 2, 2)
		var v: PackedFloat64Array = PackedFloat64Array()
		for i: int in 60 * 60:
			d.passo()
			for a: Aereo in d.aerei:
				v.append_array(PackedFloat64Array([a.pos.x, a.pos.y, a.pos.z, a.intento.dir.x, 1.0 if a.intento.fuoco else 0.0]))
		impronte.append(Numeri.impronta(v))
	verifica(impronte[0] == impronte[1], "stesso seme, stessa impronta")
	verifica(impronte[0] != impronte[2], "seme diverso, impronta diversa")


func prova_missioni_e_ordini() -> void:
	# picchiata, siluro, bombardamento: sganciano dove devono
	var casi: Array = [[&"sbd", Vector3(0, 1900, 3000)], [&"tbf", Vector3(0, 300, 3000)], [&"b25", Vector3(0, 1500, 4000)]]
	for c: Array in casi:
		var d: Duello = Duello.new()
		var a: Aereo = d.aggiungi(c[0], Aereo.USA, 2, 9, c[1], Vector3.FORWARD)
		var p: PilotaIA = a.pilota as PilotaIA
		p.ha_carico = true
		p.bersaglio_a_terra = Vector3.ZERO
		var sgancio: Vector3 = Vector3.INF
		var pendenza: float = 0.0
		for i: int in 100 * 60:
			d.passo()
			pendenza = minf(pendenza, a.avanti().y)
			if p.sgancio:
				sgancio = a.pos
				break
		var oriz: float = Vector2(sgancio.x, sgancio.z).length()
		nota("%s: sgancio a quota %.0f, a %.0f m dal bersaglio, muso più basso %.2f" % [c[0], sgancio.y, oriz, pendenza])
		verifica(sgancio != Vector3.INF, "%s deve sganciare" % c[0])
		if c[0] == &"sbd":
			verifica(pendenza < -0.85 and sgancio.y < 600.0 and oriz < 400.0, "picchiata a 70 gradi e sgancio basso")
		elif c[0] == &"tbf":
			verifica(sgancio.y < 60.0 and oriz < 960.0, "siluro da basso")
		else:
			var lungo: float = a.tas * sqrt(sgancio.y * 2.0 / Numeri.G)
			verifica(absf(oriz - lungo) < 80.0 and absf(a.bancata) < 0.13, "bombardamento ad ali piatte sul punto")
		for i: int in 15 * 60:
			d.passo()
		verifica(not a.a_terra, "%s se ne va vivo" % c[0])
	# in formazione non si tocca l'intento; con un nemico in coda si chiede di uscire
	var d: Duello = Duello.new()
	var a: Aereo = d.aggiungi(&"f6f", Aereo.USA, 2, 1, Vector3(0, 2000, 0), Vector3.FORWARD)
	var n: Aereo = d.aggiungi(&"a6m", Aereo.GIAPPONE, 2, 1, Vector3(0, 2000, 300), Vector3.FORWARD)
	var p: PilotaIA = a.pilota as PilotaIA
	p.ordine = &"formazione"
	p.libero = false
	a.intento.nota = &"in formazione"
	a.intento.dir = Vector3.RIGHT
	p.colpito(n.id)
	var scritto: bool = false
	for i: int in 3 * 60:
		scritto = p.decidi(a, d.sit, DT) or scritto
	verifica(not scritto and a.intento.dir == Vector3.RIGHT and a.intento.nota == &"in formazione", "l'intento resta di chi coordina")
	verifica(p.chiede_sgancio, "minacciato: chiede di uscire dalla formazione")
	p.libero = true
	verifica(p.decidi(a, d.sit, DT), "libero: decide lui")
	for i: int in 60:
		p.decidi(a, d.sit, DT)
	verifica(p.obiettivo == PilotaIA.Obiettivo.DIFESA and a.intento.nota != &"", "si difende e dice che cosa fa: %s" % a.intento.nota)


func prova_costo() -> void:
	var d: Duello = Duello.new()
	for k: int in 16:
		var su: bool = k % 2 == 0
		d.aggiungi(&"f6f" if su else &"a6m", Aereo.USA if su else Aereo.GIAPPONE, 1 + k % 3, k, Vector3(k * 120.0 - 900.0, 2000.0, 700.0 if su else -700.0), Vector3.FORWARD if su else Vector3.BACK)
	var passi: int = 20 * 60
	var t_dec: int = 0
	var t_sit: int = 0
	var n_sit: int = 0
	var t_vol: int = 0
	for i: int in passi:
		var t0: int = Time.get_ticks_usec()
		for a: Aereo in d.aerei:
			(a.pilota as PilotaIA).decidi(a, d.sit, DT)
		var t1: int = Time.get_ticks_usec()
		for a: Aereo in d.aerei:
			(a.modello as VoloLontano).passo(a, DT, d.mondo)
		t_dec += t1 - t0
		t_vol += Time.get_ticks_usec() - t1
		if i % 60 == 0:
			var t2: int = Time.get_ticks_usec()
			for a: Aereo in d.aerei:
				var p: PilotaIA = a.pilota as PilotaIA
				d.sit.percepisci(a, p)
				p._scegli_obiettivo(a, d.sit)
				Manovre.scegli(p, a, d.sit)
				n_sit += 1
			t_sit += Time.get_ticks_usec() - t2
	var n: float = passi * 16.0
	nota("16 aerei su questo computer: decidi() a ogni passo %.1f µs, di cui una decisione completa %.1f µs; VoloLontano.passo %.1f µs" % [t_dec / n, t_sit / float(n_sit), t_vol / n])
	verifica(t_dec / n < 200.0, "decidi troppo caro")
