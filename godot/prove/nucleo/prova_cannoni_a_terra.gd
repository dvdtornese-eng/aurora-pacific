extends Prova
## «Tutto deve essere giocabile» (Davide, 23/12): i cannoni a terra delle missioni sparano e si possono distruggere, con una bomba o
## con due passate di mitraglia; distrutti, tacciono.


func _cannoni(b: Battaglia) -> Array[Batteria]:
	var r: Array[Batteria] = []
	for x: Batteria in b.batterie:
		if x.a_bordo == null and not x.agente:
			r.append(x)
	return r


func prova_i_cannoni_a_terra_sono_bersagli_in_tutte_le_missioni() -> void:
	var missioni: int = 0
	var cannoni: int = 0
	for id: StringName in Campagna.giocabili():
		var b := Battaglia.new()
		b.prepara(Campagna.missione(id), 3)
		var terra: Array[Batteria] = _cannoni(b)
		missioni += int(not terra.is_empty())
		cannoni += terra.size()
		for x: Batteria in terra:
			verifica(b.installazioni.get(x.nome) == x and b.altri.has(x), "%s: il cannone «%s» non è un bersaglio" % [id, x.nome])
	verifica(missioni >= 31 and cannoni >= 100, "trovati %d cannoni in %d missioni" % [cannoni, missioni])


func prova_una_bomba_o_due_passate_lo_distruggono_e_tace() -> void:
	var b: Battaglia = null
	var terra: Array[Batteria] = []
	for id: StringName in Campagna.giocabili():
		b = Battaglia.new()
		b.prepara(Campagna.missione(id), 3)
		terra = _cannoni(b)
		if terra.size() >= 2:
			break
	verifica(terra.size() >= 2, "una missione con almeno due cannoni a terra")
	var uno: Batteria = terra[0]
	b.colpisci(uno.nome, b.giocatore.id)
	verifica(not uno.vivo, "una bomba a segno lo distrugge")
	var due: Batteria = terra[1]
	for passata: int in 2:
		b.passo_n += Installazione.PAUSA + 1
		for i: int in Installazione.COLPI_A_RAFFICA:
			b._mitragliata(due.pos, b.giocatore.id)
		uguale(due.vivo, passata == 0, "cade alla seconda passata di mitraglia (passata %d)" % (passata + 1))
	# distrutto non spara più, anche se acceso e con un aereo sopra
	due.accesa = true
	due.a_tutti = true
	b.giocatore.pos = due.pos + Vector3(0.0, 200.0, 0.0)
	b.eventi.clear()
	for i: int in 240:
		due.passo(1.0 / 60.0, b)
	for e: Evento in b.eventi:
		verifica(e.tipo != Evento.Tipo.SPARO or e.chi != due.id, "un cannone distrutto ha sparato")
