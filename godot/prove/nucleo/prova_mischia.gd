extends Prova
## Mischie fra squadriglie con i colpi, i danni e le manovre veri: si combatte davvero? Ogni pilota deve arrivare a sparare,
## qualcuno deve cadere, chi è più bravo deve vincere di più, e nessuno deve passare la battaglia a scappare.
## AURORA_LUNGA=1 allunga la misura (sei battaglie per tipo).

const DT: float = 1.0 / 60.0

var LUNGA: bool = OS.get_environment("AURORA_LUNGA") != ""
var _armi: Armi = Armi.new()
var _sagome: Sagome = Sagome.new()


class Esito:
	var secondi: float = 0.0
	var primo_colpo: float = -1.0
	var primo_caduto: float = -1.0
	var caduti: PackedInt32Array = [0, 0]
	var fuoco: float = 0.0        ## quota del tempo dei vivi col dito sul grilletto
	var a_segno: int = 0
	var hanno_sparato: int = 0
	var note: Dictionary[StringName, int] = {}
	var campioni: int = 0


func _battaglia(per_parte: int, seme: int, liv_a: int, liv_b: int, tipo_a: StringName, tipo_b: StringName, minuti: float, alto_a: float = 0.0, altri: int = 0) -> Esito:
	var e: Esito = Esito.new()
	var aerei: Array[Aereo] = []
	var squadre: Array[Squadriglia] = []
	var caso: Caso = Caso.new(seme)
	var eventi: Eventi = Eventi.new()
	var bal: Balistica = Balistica.new(_armi)
	var mondo: MondoSim = MondoSim.new()
	var coord: Coordinatore = Coordinatore.new()
	var sit: Situazione = Situazione.new()
	coord.automatico = true
	for parte: int in 2:
		var scarto: Vector3 = Vector3.ZERO
		for i: int in per_parte if parte == 0 or altri == 0 else altri:
			var a: Aereo = Aereo.new()
			a.id = aerei.size() + 1
			a.squadra = Mezzo.USA if parte == 0 else Mezzo.GIAPPONE
			a.tipo = tipo_a if parte == 0 else tipo_b
			var verso: float = -1.0 if parte == 0 else 1.0
			if i % 4 == 0:
				scarto = Vector3(700.0 * (i / 4) + caso.tra(-300.0, 300.0), caso.tra(-150.0, 150.0), 0.0)
			a.metti(scarto + Vector3(40.0 * (i % 4), 2500.0 + (alto_a if parte == 0 else 0.0), -verso * 2200.0), Vector3(0.0, 0.0, verso), 110.0)
			Danni.prepara(a, _sagome, _armi)
			a.pilota = PilotaIA.new(a, liv_a if parte == 0 else liv_b, seme)
			a.modello = VoloLontano.new()
			aerei.append(a)
			if i % 4 == 0:
				squadre.append(Squadriglia.new(a.id + seme * 100, 0.7))
			squadre.back().aggiungi(a)
	for s: Squadriglia in squadre:
		s.disponi(&"finger_four", true)
		if altri > 0 and s.capo.squadra == Mezzo.GIAPPONE:
			s.ordina(Squadriglia.Ordine.FORM_UP, aerei)      # bombardieri: dritti in formazione, si difendono i mitraglieri
			s.vel_crociera = 85.0
			s.meta = s.capo.pos + Vector3(0.0, 0.0, 60000.0)
			s.ha_meta = true
		else:
			s.ordina(Squadriglia.Ordine.ATTACK, aerei)
	sit.aerei = aerei
	sit.mondo = mondo
	var sparato: Dictionary[int, bool] = {}
	var vivi: int = 0
	for n: int in int(minuti * 3600.0):
		coord.aggiorna(squadre, aerei, DT)
		for a: Aereo in aerei:
			if a.vivo and (altri == 0 or a.squadra == Mezzo.USA):
				(a.pilota as PilotaIA).decidi(a, sit, DT)
		coord.anticollisione(squadre, aerei)
		for a: Aereo in aerei:
			if a.vivo:
				(a.modello as ModelloVolo).passo(a, DT, mondo)
		bal.passo(DT, aerei, mondo, eventi, caso)
		var ora: PackedInt32Array = [0, 0]
		for a: Aereo in aerei:
			(a.danni as Danni).passo(a, DT, eventi, caso, mondo)
			if a.vivo and (a.danni as Danni).stato == 0:
				ora[0 if a.squadra == Mezzo.USA else 1] += 1
		Danni.collisioni(aerei, DT, eventi)
		for a: Aereo in aerei:
			if not a.vivo:
				continue
			_armi.spara(a, bal, eventi, DT, caso)
			_armi.difesa(a, aerei, bal, eventi, DT, caso)
			vivi += 1
			if a.intento.fuoco:
				e.fuoco += 1.0
				sparato[a.id] = true
				if e.primo_colpo < 0.0:
					e.primo_colpo = n * DT
			if n % 60 == 0:
				e.campioni += 1
				e.note[a.intento.nota] = e.note.get(a.intento.nota, 0) + 1
		e.caduti = [per_parte - ora[0], (altri if altri > 0 else per_parte) - ora[1]]
		if e.primo_caduto < 0.0 and e.caduti[0] + e.caduti[1] > 0:
			e.primo_caduto = n * DT
		e.a_segno += eventi.conta(Eventi.Tipo.IMPATTO)
		eventi.svuota()
		coord.eventi.clear()
		e.secondi = n * DT
		if ora[0] == 0 or ora[1] == 0:
			break
	e.fuoco /= maxf(vivi, 1.0)
	e.hanno_sparato = sparato.size()
	return e


func _riga(nome: String, e: Esito) -> void:
	var chiavi: Array = e.note.keys()
	chiavi.sort_custom(func(x: StringName, y: StringName) -> bool: return e.note[x] > e.note[y])
	var t: String = ""
	for k: StringName in chiavi.slice(0, 9):
		t += "%s %d%% · " % [k, 100 * e.note[k] / maxi(e.campioni, 1)]
	nota("%s: %.0f s, primo colpo %.0f s, primo caduto %.0f s, caduti %d-%d, spara il %.1f%% del tempo, hanno sparato %d, colpi a segno %d (%.1f per secondo di fuoco)" % [nome, e.secondi, e.primo_colpo, e.primo_caduto, e.caduti[0], e.caduti[1], e.fuoco * 100.0, e.hanno_sparato, e.a_segno, e.a_segno / maxf(e.fuoco * e.campioni, 1.0)])
	nota("      " + t)


func prova_quattro_contro_quattro() -> void:
	var sparano: int = 0
	var battaglie: int = 6 if LUNGA else 2
	for seme: int in battaglie:
		var e: Esito = _battaglia(4, seme, 2, 2, &"f6f", &"a6m", 4.0)
		_riga("4 F6F - 4 Zero, seme %d" % seme, e)
		sparano += e.hanno_sparato
		verifica(e.hanno_sparato >= 3, "si combatte: hanno sparato in %d su 8" % e.hanno_sparato)
		verifica(e.caduti[0] + e.caduti[1] >= 1, "in 4 minuti qualcuno cade")
		verifica(e.primo_colpo >= 0.0 and e.primo_colpo < 70.0, "il primo colpo arriva entro un minuto (%.0f s)" % e.primo_colpo)
	verifica(sparano >= 5 * battaglie, "di solito sparano almeno in cinque: %d in %d battaglie" % [sparano, battaglie])


func prova_otto_contro_otto() -> void:
	for seme: int in (6 if LUNGA else 1):
		var e: Esito = _battaglia(8, seme, 1, 1, &"f4u", &"a6m", 4.0)
		_riga("8 F4U - 8 Zero, seme %d" % seme, e)
		verifica(e.hanno_sparato >= 10, "si combatte: hanno sparato in %d su 16" % e.hanno_sparato)
		verifica(e.caduti[0] + e.caduti[1] >= 2, "in 4 minuti ne cadono almeno due")


## caccia contro bombardieri col mitragliere in coda: chi sa volare passa di fianco dall'alto, il novellino si mette in coda
func prova_caccia_contro_bombardieri() -> void:
	var persi: PackedInt32Array = [0, 0]
	var presi: PackedInt32Array = [0, 0]
	for seme: int in (6 if LUNGA else 2):
		for k: int in 2:
			var e: Esito = _battaglia(4, seme, 2 * k, 1, &"f4f", &"g4m", 3.0, 300.0, 6)
			_riga("4 F4F (%s) - 6 G4M, seme %d" % ["veterani" if k else "novellini", seme], e)
			persi[k] += e.caduti[0]
			presi[k] += e.caduti[1]
	nota("contro i G4M: novellini persi %d presi %d, veterani persi %d presi %d" % [persi[0], presi[0], persi[1], presi[1]])
	verifica(persi[1] < persi[0], "chi passa di fianco si salva più di chi si mette in coda al cannone")
	verifica(presi[1] >= presi[0], "e ne abbatte almeno altrettanti")
