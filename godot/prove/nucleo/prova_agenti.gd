extends Prova
## Gli agenti (docs/godot/agenti/): nascono, si muovono, si sparano, cadono, rinascono; si colpiscono e colpiscono; la partita non cresce.


func _libera(seme: int, aereo: String = "f6f") -> Battaglia:
	var m: Dictionary = Modi.missione(&"libera", {"aereo": aereo, "seme": seme, "difficolta": "medio"})
	m["difficolta"] = "medio"
	var b: Battaglia = Battaglia.new()
	b.prepara(m, seme)
	return b


func _a_terra(b: Battaglia) -> int:
	var n: int = 0
	for x: Veicolo in b.schiera.veicoli:
		if b.mondo.quota_suolo(x.pos.x, x.pos.z) <= 0.0:
			n += 1
	return n


func prova_la_battaglia_libera_e_viva_per_dieci_minuti_e_non_cresce() -> void:
	var b: Battaglia = _libera(3)
	uguale(b.schiera.veicoli.size(), 17, "carri, jeep e contraerea in campo")
	uguale(_a_terra(b), 0, "tutti all'asciutto")
	var partenza: Dictionary[StringName, Vector3] = {}
	for x: Veicolo in b.schiera.veicoli:
		partenza[x.nome] = x.pos
	var c: ComandiVolo = ComandiVolo.new()
	var conta: Dictionary[int, int] = {}
	var massimo: Array[int] = [0, 0, 0]
	var mosso: float = 0.0
	for i: int in 60 * 600:
		# chi prova sta lontano e non si fa uccidere: qui si guarda che cosa fanno gli altri
		b.giocatore.pos = Vector3(20000.0, 3000.0, 20000.0)
		b.giocatore.vel = Vector3(100.0, 0.0, 0.0)
		b.passo(c)
		b.passo_n += 1
		for e: Evento in b.eventi:
			conta[e.tipo] = conta.get(e.tipo, 0) + 1
		b.eventi.clear()
		if i == 60 * 30:
			for x: Veicolo in b.schiera.veicoli:
				if partenza.has(x.nome):
					mosso = maxf(mosso, x.pos.distance_to(partenza[x.nome]))
		if i % 600 == 0:
			massimo = [maxi(massimo[0], b.altri.size()), maxi(massimo[1], b.aerei.size()), maxi(massimo[2], b.batterie.size())]
	var caduti: int = conta.get(Evento.Tipo.ESPLOSIONE, 0)
	print("  in dieci minuti: %d colpi di terra e d'aria, %d esplosioni, al massimo %s mezzi a terra, aerei e batterie" % [conta.get(Evento.Tipo.SPARO, 0), caduti, massimo])
	verifica(mosso > 100.0, "si muovono (%d m in 30 s)" % int(mosso))
	verifica(caduti >= 3, "si distruggono a vicenda, al massimo uno su tre: il resto è di chi gioca (%d esplosioni)" % caduti)
	uguale(_a_terra(b), 0, "nessuno è finito in mare")
	for id: StringName in [&"presidio", &"sbarco_carri", &"cannoni_isola"]:
		verifica(b.schiera.vivi(b, id) >= 1, "%s: dopo dieci minuti c'è ancora (rinascono)" % id)
	verifica(massimo[0] < 60 and massimo[1] < 60 and massimo[2] < 30, "la partita non cresce: %s" % [massimo])


func prova_chi_gioca_li_colpisce_e_loro_colpiscono_lui() -> void:
	var b: Battaglia = _libera(3)
	var nemico: Veicolo = null
	for x: Veicolo in b.schiera.veicoli:
		if x.squadra != b.giocatore.squadra and x.cosa == &"carro":
			nemico = x
			break
	# tre passate di mitragliatrice bastano
	for passata: int in 3:
		for colpo: int in Installazione.COLPI_A_RAFFICA:
			b._mitragliata(nemico.pos, b.giocatore.id)
		b.passo_n += Installazione.PAUSA + 1
	verifica(not nemico.vivo, "un carro nemico si distrugge a raffiche")
	var c: ComandiVolo = ComandiVolo.new()
	var scoppi: int = 0
	for i: int in 60 * 20:
		b.giocatore.pos = Vector3(-2500.0, 600.0, 100.0)
		b.giocatore.vel = Vector3(100.0, 0.0, 0.0)
		b.passo(c)
		b.passo_n += 1
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.SCOPPIO_FLAK and e.pos.distance_to(b.giocatore.pos) < 250.0:
				scoppi += 1
			elif e.tipo == Evento.Tipo.SPARO and e.pos.y < 20.0 and (e.verso.y > 0.3):
				scoppi += 1
		b.eventi.clear()
	verifica(scoppi > 5, "la contraerea dell'isola spara a chi ci passa sopra (%d)" % scoppi)


func prova_stesso_seme_stessa_guerra() -> void:
	var impronte: Array[String] = []
	for volta: int in 2:
		var b: Battaglia = _libera(9)
		var c: ComandiVolo = ComandiVolo.new()
		for i: int in 60 * 90:
			b.passo(c)
			b.passo_n += 1
			b.eventi.clear()
		var t: String = ""
		for x: Veicolo in b.schiera.veicoli:
			t += "%s %s %s;" % [x.nome, x.pos.snapped(Vector3.ONE * 0.01), x.vivo]
		impronte.append(t)
	uguale(impronte[0], impronte[1], "stesso seme, stessa guerra")


func prova_una_missione_senza_agenti_resta_com_era() -> void:
	var m: Dictionary = Campagna.missione(&"op3-m1")
	m["difficolta"] = "medio"
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 1)
	uguale(b.schiera.veicoli.size(), 0, "nessun agente dove la missione non li chiede")


## in ogni missione sopra uno sbarco a terra ci si combatte, senza contraerea né mitragliere e lontano dai bersagli
func prova_nella_campagna_la_guerra_a_terra_non_tocca_la_missione() -> void:
	var con: PackedStringArray = []
	var senza: PackedStringArray = []
	for id: StringName in Campagna.giocabili():
		var m: Dictionary = Campagna.missione(id)
		if not String((m["ambiente"] as Dictionary)["mappa"]) in Contorno.SBARCHI:
			continue
		m["difficolta"] = "medio"
		var b: Battaglia = Battaglia.new()
		b.prepara(m, 1)
		if b.schiera.veicoli.is_empty():
			senza.append(id)
			continue
		con.append(id)
		verifica(b.schiera.veicoli.size() == 17, "%s: diciassette mezzi (%d)" % [id, b.schiera.veicoli.size()])
		verifica(b.schiera.veicoli.all(func(x: Veicolo) -> bool: return x.batteria == null), "%s: nessuno spara agli aerei" % id)
		for x: Veicolo in b.schiera.veicoli:
			for n: StringName in b.installazioni:
				if b.installazioni[n] is Veicolo:
					continue
				verifica(Compiti.piano(b.installazioni[n].pos, x.pos) > 150.0, "%s: %s lontano da %s" % [id, x.nome, n])
	print("  guerra a terra in %d missioni; senza un posto adatto: %s" % [con.size(), senza])
	verifica(con.size() > 10, "in più di dieci missioni (%d)" % con.size())
