extends Prova
## La guida (Davide, 22/12: «gli fai capire bene cosa deve fare prima di partire durante il gioco. Deve essere tutto facilitato e
## guidato»): di ogni missione della campagna si sa che cosa fare prima di partire, e in volo c'è sempre una riga che lo dice.

const Obiettivi := preload("res://interfaccia/hud/obiettivi.gd")
const Guida := preload("res://interfaccia/hud/guida.gd")
const BancoVolo := preload("res://prove/interfaccia/banco_volo.gd")
const FintaVolo := preload("res://prove/interfaccia/finta_volo.gd")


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


## il taccuino (Davide, 23/12): ogni missione ha le sue caselle e la pagina sta sul telefono, di lato e in piedi, in tutte le lingue
func prova_il_taccuino_di_ogni_missione() -> void:
	var prima: String = Traduzioni.lingua
	var t: Taccuino = Taccuino.new()
	radice.add_child(t)
	for lingua: String in Traduzioni.LINGUE:
		Traduzioni.imposta(lingua)
		for id: StringName in Campagna.giocabili():
			var m: Dictionary = Campagna.missione(id)
			verifica(FoglioMissione.serve(id, m), "%s: ha il suo taccuino" % id)
			t.metti(m, {})
			var caselle: Array = t.righe.filter(func(r: Dictionary) -> bool: return r["genere"] == "obiettivo")
			verifica(caselle.size() >= 1 and t.spunte() == 0, "%s %s: alla partenza caselle vuote (%d)" % [lingua, id, caselle.size()])
			for misura: Vector2 in [Vector2(315, 309), Vector2(340, 700)]:      # telefono di lato e in piedi, in punti
				var alto: float = t.disponi(misura.x, 1.0, misura.y)
				verifica(alto <= misura.y, "%s %s: la pagina è alta %.0f punti, ce ne stanno %.0f" % [lingua, id, alto, misura.y])
	Traduzioni.imposta(prima)
	var due: Dictionary = Campagna.missione(&"op3-m1")
	t.metti(due, {"difendi": 1, "salva_tre": -1})
	uguale(t.spunte(), 2, "un obiettivo riuscito e uno fallito portano il segno")
	t.metti(due, {})
	verifica(not t.righe.any(func(r: Dictionary) -> bool: return r["id"] == "salva_tre"), "un obiettivo che deve ancora arrivare non si legge prima")
	verifica(not FoglioMissione.serve(&"scuola", due) and not FoglioMissione.serve(&"", due), "nei voli liberi e a scuola non c'è")
	t.queue_free()


func prova_il_taccuino_si_chiude_da_se_o_con_un_tocco() -> void:
	var tocco: InputEventScreenTouch = InputEventScreenTouch.new()
	tocco.pressed = true
	for caso: Array in [[true, FoglioMissione.SORDO_S / 2.0, true, 0], [true, FoglioMissione.SORDO_S + 0.1, true, 1],
			[true, FoglioMissione.RESTA_S + 0.1, false, 1], [false, FoglioMissione.RESTA_S + 1.0, false, 0]]:
		var f: FoglioMissione = FoglioMissione.new()
		f.prepara(Campagna.missione(&"op3-m1"), {}, caso[0], 1.0, Rect2(0, 0, 844, 390))
		radice.add_child(f)
		var chiuso: Array[int] = [0]
		f.chiuso.connect(func() -> void: chiuso[0] += 1)
		f._process(caso[1])
		if caso[2]:
			f._input(tocco)
		uguale(chiuso[0], caso[3], "alla partenza=%s dopo %.2f s%s" % [caso[0], caso[1], " e un tocco" if caso[2] else ""])
		f.free()


## sul Mac non c'è niente da toccare: il taccuino dice di fare clic (Davide, 23/12: collaudo)
func prova_il_taccuino_dice_tocca_solo_dove_si_tocca() -> void:
	for caso: Array in [["iphone-di-lato", 1, "TAP TO FLY"], ["mac", 0, "CLICK TO FLY"]]:
		var b: BancoVolo = BancoVolo.new(radice, caso[0], null, caso[1])
		Sessione.inizia(FintaVolo.new(), Campagna.missione(&"op3-m1"), 1, b.comandi)
		b.ui.fotogramma(1.0 / 60.0)
		verifica(b.ui.foglio != null, "%s: il taccuino si apre" % caso[0])
		if b.ui.foglio != null:
			uguale(b.ui.foglio._tocca.text, Traduzioni.t(caso[2]), "%s: la scritta giusta" % caso[0])
			b.ui.foglio.chiudi()
		b.smonta()


## in volo: compare da solo alla partenza col gioco fermo, si riapre toccando il riquadro in alto, e sta anche in pausa
func prova_il_taccuino_in_volo() -> void:
	var b: BancoVolo = BancoVolo.new(radice, "iphone-di-lato")
	Sessione.inizia(FintaVolo.new(), Campagna.missione(&"op3-m1"), 1, b.comandi)
	b.ui.fotogramma(1.0 / 60.0)
	verifica(b.ui.foglio != null and radice.get_tree().paused, "alla partenza si apre e il gioco è fermo")
	if b.ui.foglio != null:
		b.ui.foglio.chiudi()
	verifica(b.ui.foglio == null and not radice.get_tree().paused, "chiuso, si vola")
	b.ui.fotogramma(1.0 / 60.0)
	verifica(b.ui.foglio == null, "non si ripresenta da solo")
	# il taccuino si apre quando la frase è già comparsa sotto la riga: segnata come letta, chi sta attorno va rimesso a posto
	var passo: Dictionary = { "id": "x", "azione": &"segui", "testo": "Scorta i bombardieri fino al bersaglio", "distanza": 200.0, "quanti": 0, "amico": true }
	b.hud.guida.azzera()
	b.hud.guida.metti(passo, {}, 1.0 / 60.0)
	var con_frase: float = b.hud.guida.altezza()
	verifica(con_frase > b.hud.guida.ALTA + 1.0, "la frase di un obiettivo nuovo compare sotto la riga")
	b.hud.guida.letti([{ "genere": "obiettivo", "id": "x" }] as Array[Dictionary])
	var da_rimettere: bool = b.hud.guida.metti(passo, {}, 1.0 / 60.0)
	verifica(da_rimettere and b.hud.guida.altezza() < con_frase, "letta sul taccuino, il riquadro non resta col vuoto sotto")
	var tocco: InputEventScreenTouch = InputEventScreenTouch.new()
	tocco.pressed = true
	tocco.position = b.hud.contatori.get_global_rect().get_center()
	b.ui._unhandled_input(tocco)
	verifica(b.ui.foglio != null and not b.ui.foglio.partenza, "toccando il riquadro in alto si riapre")
	b.ui.apri_pausa()
	verifica(b.ui.foglio == null and b.ui.pausa != null and b.ui.pausa.pagina != null, "in pausa il taccuino sta accanto ai tasti")
	b.ui.chiudi_pausa()
	verifica(not radice.get_tree().paused, "dopo la pausa si vola")
	b.smonta()


## nessuno tocca niente: l'aereo va avanti da solo
class Ferma:
	extends SorgenteComandi

	func leggi(_c: ComandiVolo, _passo: int) -> void:
		pass
