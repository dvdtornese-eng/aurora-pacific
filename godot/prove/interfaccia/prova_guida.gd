extends Prova
## La guida (Davide, 22/12: «gli fai capire bene cosa deve fare prima di partire durante il gioco. Deve essere tutto facilitato e
## guidato»): di ogni missione della campagna si sa che cosa fare prima di partire, e in volo c'è sempre una riga che lo dice.

const Obiettivi := preload("res://interfaccia/hud/obiettivi.gd")
const Guida := preload("res://interfaccia/hud/guida.gd")
const SchedaPiano := preload("res://interfaccia/guida/scheda_piano.gd")


func prova_ogni_missione_ha_il_suo_piano() -> void:
	var quante: Dictionary = {}
	for id: StringName in Campagna.giocabili():
		var t: Array[Dictionary] = PianoVolo.tappe(Campagna.missione(id))
		verifica(t.size() >= 1 and t.size() <= PianoVolo.TAPPE_MASSIME, "%s: da una a %d tappe (%d)" % [id, PianoVolo.TAPPE_MASSIME, t.size()])
		var azioni: Array = t.map(func(x: Dictionary) -> StringName: return x["azione"])
		verifica(azioni.any(func(a: StringName) -> bool: return a != &"esegui" and a != &"decolla"), "%s: il piano dice che cosa fare (%s)" % [id, azioni])
		for i: int in range(1, azioni.size()):
			verifica(azioni[i] != azioni[i - 1], "%s: due tappe uguali di fila (%s)" % [id, azioni])
		for a: StringName in azioni:
			quante[a] = int(quante.get(a, 0)) + 1
	nota("tappe nelle missioni: %s" % quante)


## qualche secondo di volo in ognuna: c'è sempre un passo, con la parola e, quando si va da qualche parte, il posto
func prova_in_volo_c_e_sempre_che_cosa_fare() -> void:
	var senza_meta: PackedStringArray = []
	var azioni: Dictionary = {}
	for id: StringName in Campagna.giocabili():
		var m: Dictionary = Campagna.missione(id)
		var b: Battaglia = Battaglia.new()
		Sessione.inizia(b, m, 1, Ferma.new())
		for i: int in 120:
			Sessione.un_passo()
		var o: Obiettivi = Obiettivi.new()
		o.aggiorna(b)
		var passo: Dictionary = PassoVolo.ora(b, m, o, o.segnati(b, m, false), false)
		verifica(not passo.is_empty(), "%s: nessun passo" % id)
		if not passo.is_empty():
			verifica(PianoVolo.PAROLE.has(passo["azione"]), "%s: azione senza parola (%s)" % [id, passo["azione"]])
			azioni[passo["azione"]] = int(azioni.get(passo["azione"], 0)) + 1
			if passo["distanza"] < 0.0:
				senza_meta.append("%s(%s)" % [id, passo["azione"]])
		Sessione.chiudi()
	nota("primo passo: %s" % azioni)
	nota("senza distanza: %d %s" % [senza_meta.size(), " ".join(senza_meta)])
	verifica(senza_meta.size() <= Campagna.giocabili().size() / 5, "troppe missioni partono senza dire quanto è lontano: %d" % senza_meta.size())


## la riga a schermo: la parola sta nel riquadro in tutte le lingue, «fatto» compare quando un obiettivo si chiude
func prova_la_riga_sta_in_tutte_le_lingue() -> void:
	var prima: String = Traduzioni.lingua
	var g: Guida = Guida.new()
	radice.add_child(g)
	g.k = 1.0
	g.size = Vector2(200.0, Guida.ALTA)
	for lingua: String in Traduzioni.LINGUE:
		Traduzioni.imposta(lingua)
		for azione: StringName in PianoVolo.PAROLE:
			g.azzera()
			g.metti({"id": "x", "azione": azione, "testo": "", "distanza": 12400.0, "quanti": 0}, {"x": 0}, 0.016)
			verifica(g.visible, "la riga si vede")
			var male: PackedStringArray = g.testi_stretti()
			verifica(male.is_empty(), "%s: %s" % [lingua, male])
		# quello che il riquadro in alto dice già non si ripete
		for coppia: Array in [["", "12.4 KM"], ["15", "12.4 KM"], ["4.2 KM", ""]]:
			g.in_alto = coppia[0]
			g.metti({"id": "x", "azione": &"raggiungi", "testo": "", "distanza": 12400.0, "quanti": 0}, {"x": 0}, 0.016)
			uguale(g._destra(), coppia[1], "a destra, col riquadro «%s»" % coppia[0])
		g.in_alto = ""
		g.metti({"id": "y", "azione": &"casa", "testo": "", "distanza": 900.0, "quanti": 0}, {"x": 1, "y": 0}, 0.016)
		verifica(g.esito_s > 0.0 and g.riuscito, "un obiettivo riuscito si dice")
		verifica(g.testi_stretti().is_empty(), "%s: l'esito sta nella riga" % lingua)
	Traduzioni.imposta(prima)
	g.queue_free()


func prova_il_piano_sta_nel_briefing() -> void:
	var prima: String = Traduzioni.lingua
	var piano: SchedaPiano = SchedaPiano.new()
	radice.add_child(piano)
	for lingua: String in Traduzioni.LINGUE:
		Traduzioni.imposta(lingua)
		for id: StringName in [&"op1-m1", &"op2-m1", &"op3-m1"]:
			piano.metti(Campagna.missione(id))
			for largo: float in [220.0, 330.0, 366.0]:
				var alto: float = piano.disponi(largo, 1.0, largo < 360.0)
				verifica(alto > 0.0, "%s: il piano occupa posto" % id)
				for r: Rect2 in piano.riquadri():
					verifica(r.position.x >= 0.0 and r.end.x <= largo + 0.5, "%s %s: una tappa esce (%s in %d)" % [lingua, id, r, largo])
				if largo >= 360.0:
					verifica(piano.righe() <= 2, "%s %s: in piedi al massimo due righe (%d)" % [lingua, id, piano.righe()])
	Traduzioni.imposta(prima)
	piano.queue_free()


## nessuno tocca niente: l'aereo va avanti da solo
class Ferma:
	extends SorgenteComandi

	func leggi(_c: ComandiVolo, _passo: int) -> void:
		pass
