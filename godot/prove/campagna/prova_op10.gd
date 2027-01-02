extends "res://prove/nucleo/base_giocate.gd"
## Operazione 10, Okinawa e la fine: ogni missione si vince giocando e non si vince a mani ferme.


## op10-m4: due Corsair sopra due navi. Ruby Uno, senza colpi, fa sbagliare il suo; da solo e con la contraerea non basta
func prova_op10_m4_il_picchetto() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op10-m4", 0.5, 2)     # col seme 1 Ruby Uno butta giù «h4» prima di restare a secco
	for id: StringName in [&"a_secco", &"h4_giu", &"ha_sbandato", &"a_vuoto", &"cessato"]:
		verifica(b.storia.scattati.has(id), "op10-m4: si passa da «%s»" % id)
	verifica(b.vivi(&"hadley") == 1 and b.vivi(&"evans") == 1, "op10-m4: le due navi sono a galla")
	uguale(_gioca(&"op10-m4", 0.0, 1, "medio", true).esito, &"sconfitta", "op10-m4: Ruby Uno e la contraerea non bastano da soli")


## come quel giorno: chi ha finito i colpi e sta addosso agli attaccanti ne fa cadere qualcuno in mare accanto alla nave
func prova_op10_m4_senza_sparare() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op10-m4").duplicate(true), 1)
	var chi: PilotaFinto = PilotaMissione.per(&"op10-m4", 1)
	chi.bravura = 0.5
	var nel_bianco: int = 0
	while not b.finita and b.secondi() < 600.0:
		b.eventi.clear()
		var c: ComandiVolo = chi.decidi(b)
		c.fuoco = false
		b.passo(c)
		b.passo_n += 1
		nel_bianco += int(b.mondo.nuvola(b.giocatore.pos, b.secondi()) > 0.15)
	verifica(nel_bianco < b.passo_n * 0.02, "op10-m4: la battaglia si vede, non sta dentro una nuvola (%.1f%% del tempo)" % (100.0 * nel_bianco / b.passo_n))
	var fuori: int = 0
	for id: String in b.storia.scattati:
		fuori += int(id.ends_with("_giu") and id not in ["h4_giu", "due_giu"])
	nota("senza sparare: %s in %.0f s, %d attaccanti fuori strada, Hadley %d colpi, Evans %d" % [b.esito, b.secondi(), fuori, b.per_nave[&"hadley"].bombe, b.per_nave[&"evans"].bombe])
	verifica(fuori >= 2, "op10-m4: chi sta addosso senza sparare ne manda fuori strada almeno due (%d)" % fuori)


## op10-g1: chi ha i Corsair in coda entra nella nuvola, conta fino a dieci e li ritrova davanti; poi si torna a difendere il campo
func prova_op10_g1_la_nuvola() -> void:
	# con le regole 12 chi salta il filmato vince con 6 semi su 8 (perde col 4 e col 5), chi lo guarda con tutti quelli provati
	var b: Battaglia = _si_vince_e_si_perde(&"op10-g1", 0.5, 1)
	for id: StringName in [&"sparito", &"fuori_ora", &"davanti", &"mollano", &"dalla_spiaggia", &"aiuto", &"cessato"]:
		verifica(b.storia.scattati.has(id), "op10-g1: si passa da «%s»" % id)
	verifica(not b.storia.scattati.has(&"testardo"), "op10-g1: chi si nasconde non viene rimproverato")
	uguale(_gioca(&"op10-g1", 0.0, 4, "medio", true).esito, &"sconfitta", "op10-g1: il Vecchio e la contraerea non bastano da soli")


## la nuvola del gesto c'è davvero, sulla strada del giocatore: quando il Vecchio conta si è dentro, e quando si esce i Corsair sono vicini
func prova_op10_g1_la_nuvola_c_e() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op10-g1").duplicate(true), 1)
	var chi: PilotaFinto = PilotaMissione.per(&"op10-g1", 1)
	chi.bravura = 0.5
	var fermo: float = 15.0      # come chi guarda il filmato: dritto finché non finisce
	var dentro: Dictionary[StringName, bool] = {}
	var vicini_m: float = INF
	while not b.finita and b.secondi() < 80.0:
		b.eventi.clear()
		b.passo(chi.decidi(b) if b.secondi() >= fermo else ComandiVolo.new())
		b.passo_n += 1
		for id: StringName in [&"sparito", &"nel_bianco", &"fuori_ora"]:
			if b.storia.scattati.has(id) and not dentro.has(id):
				dentro[id] = b.mondo.nuvola(b.giocatore.pos, b.secondi()) > 0.35
		if b.storia.scattati.has(&"fuori_ora"):
			for a: Mezzo in b.mezzi_di(&"coppia"):
				vicini_m = minf(vicini_m, a.pos.distance_to(b.giocatore.pos))
	nota("dentro la nuvola: %s; all'uscita i Corsair a %.0f m" % [dentro, vicini_m])
	for id: StringName in [&"sparito", &"nel_bianco", &"fuori_ora"]:
		verifica(dentro.get(id, false), "op10-g1: a «%s» si è dentro una nuvola" % id)
	verifica(vicini_m < 600.0, "op10-g1: quando si esce i Corsair sono vicini (%.0f m)" % vicini_m)


## op10-s2: gli aerei in bella vista sono finti e non bruciano mai; quelli veri si trovano nel bosco, e si vince bruciandone tre file
func prova_op10_s2_gli_spaventapasseri() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op10-s2", 0.5, 1)
	for id: StringName in [&"non_brucia", &"alberi", &"brucia_uno", &"decollano", &"basta", &"fuori"]:
		verifica(b.storia.scattati.has(id), "op10-s2: si passa da «%s»" % id)
	for i: int in range(1, 6):
		verifica(b.in_piedi(StringName("finti_%d" % i)), "op10-s2: la fila finta %d non è bruciata" % i)


## il gesto: chi rientra da un lato nuovo trova la contraerea che tace, chi torna da quello di prima la trova sveglia e si sente dire perché
func prova_op10_s2_cambiare_lato() -> void:
	var nuovo: Dictionary = _entra_due_volte([-6300, 0])
	var stesso: Dictionary = _entra_due_volte([5200, 0])
	nota("batterie sveglie rientrando: da un lato nuovo %d, dallo stesso %d" % [nuovo["sveglie"], stesso["sveglie"]])
	uguale(nuovo["sveglie"], 0, "op10-s2: da un lato nuovo tacciono tutte")
	verifica(int(stesso["sveglie"]) >= 3, "op10-s2: dal lato di prima sono già sveglie (%d)" % stesso["sveglie"])
	verifica(not nuovo["detto"] and stesso["detto"], "op10-s2: il Due lo dice solo a chi torna dallo stesso lato")


## passa sulle file finte da est, va fino a `da` e rientra: quante batterie leggere sono sveglie quando è di nuovo sul campo
func _entra_due_volte(da: Array) -> Dictionary:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op10-s2").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op10-s2", 1) as PilotaMissione
	chi.bravura = 0.5
	var volta: int = 0            # 0 la prima passata, 1 fuori dal lato scelto, 2 rientra
	while b.secondi() < 260.0:
		var d: float = Vector2(b.giocatore.pos.x + 560.0, b.giocatore.pos.z + 200.0).length()
		if volta == 0 and b.storia.scattati.has(&"passati"):
			volta = 1
			chi._copione = [{"fai": "vai", "dove": da, "quota": 420.0}]
		elif volta == 1 and d > 4200.0:
			volta = 2
			chi._copione = [{"fai": "vai", "dove": [-560, -200], "quota": 420.0}]
		elif volta == 2 and d < 2300.0:
			var sveglie: int = b.batterie.filter(func(x: Batteria) -> bool: return x.accesa and String(x.nome).begins_with("lato_")).size()
			for i: int in 120:
				b.eventi.clear()
				b.passo(chi.decidi(b))
				b.passo_n += 1
			return {"sveglie": sveglie, "detto": b.storia.scattati.keys().any(func(id: String) -> bool: return id.begins_with("stesso_"))}
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	return {"sveglie": -1, "detto": false}


## op10-m3: si gira dietro la poppa, si colpisce il fianco che si alza e la nave si rovescia dalla parte dove pendeva
func prova_op10_m3_il_fianco_scoperto() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op10-m3", 0.5, 1)
	for id: StringName in [&"dietro", &"la_pancia", &"sganciato_1", &"giusto_1", &"mia_1", &"voltatevi", &"si_rovescia", &"silenzio"]:
		verifica(b.storia.scattati.has(id), "op10-m3: si passa da «%s»" % id)
	verifica(not b.storia.scattati.has(&"tocca_al_sei"), "op10-m3: chi colpisce il lato giusto non ha una seconda corsa")
	var lei: Nave = b.per_nave[&"yamato"]
	uguale(lei.affonda_come, &"di_lato", "op10-m3: si rovescia")
	nota("op10-m3: alla fine la Yamato è in (%.0f, %.0f), rotta %.0f, inclinata di %.0f gradi" % [lei.pos.x, lei.pos.z, rad_to_deg(lei.rotta), rad_to_deg((lei.assetto * Vector3.UP).angle_to(Vector3.UP))])
	verifica((lei.assetto * Vector3.RIGHT).y > 0.8, "op10-m3: distesa sul lato sinistro, con il fianco di dritta in aria (%.2f)" % (lei.assetto * Vector3.RIGHT).y)


## op10-m3: un siluro a segno sul lato della corazza non basta; poi tocca al sesto Avenger, dall'altra parte
func prova_op10_m3_il_lato_della_corazza() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op10-m3").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op10-m3", 1) as PilotaMissione
	chi.bravura = 0.5
	chi._copione = chi._copione.filter(func(p: Dictionary) -> bool: return not p.get("dove") in ["poppa", "fianco"])
	var lei: Nave = b.per_nave[&"yamato"]
	var preso: bool = false
	while not b.finita and b.secondi() < 500.0:
		b.eventi.clear()
		# il siluro arriva di sicuro: qui si prova la storia, non la mira
		if not preso and b.storia.scattati.has(&"sganciato_1") and b.storia.scattati[&"sganciato_1"] < b.secondi() - 20.0:
			preso = true
			b._nave_presa(lei, 3, lei.pos, b.giocatore.id)
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(b.storia.scattati.has(&"corazza_1") and not b.storia.scattati.has(&"mia_1"), "op10-m3: da sinistra prende la corazza, e non conta")
	verifica(b.storia.scattati.has(&"tocca_al_sei") and b.storia.scattati.has(&"mia_2"), "op10-m3: il sesto Avenger trova il fianco scoperto")
	uguale(b.esito, &"vittoria", "op10-m3: e basta quello")


## op10-g2: gli ultimi minuti di copertura alla Yamato, in tempo reale. Chi non combatte arriva alle dieci con i ricognitori ancora sopra
func prova_op10_g2_fino_alle_dieci() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op10-g2", 0.5, 1)
	for id: StringName in [&"via_a", &"via_b", &"via_c", &"sopra", &"dieci", &"bastano", &"salto", &"compagnia", &"lampada"]:
		verifica(b.storia.scattati.has(id), "op10-g2: si passa da «%s»" % id)
	verifica(absf(b.storia.scattati.get(&"dieci", 0.0) - 270.0) < 0.5, "op10-g2: le dieci suonano a 270 secondi, comunque vada")
	uguale(_gioca(&"op10-g2", 0.0, 1, "medio", true).esito, &"sconfitta", "op10-g2: il compagno da solo non ne ricaccia tre")


## la radio dice «esce dove finisce la nuvola»: in quel punto una nuvola ci deve essere davvero. E chi tira dritto davanti all'Asashimo vince lo stesso
func prova_op10_g2_le_nuvole_e_l_asashimo() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op10-g2").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op10-g2", 1) as PilotaMissione
	chi._copione = chi._copione.slice(0, 7) + [{"fai": "vai", "dove": "casa", "quota": 400}]
	chi.bravura = 0.5
	var dentro: Dictionary = {}
	var di_scena: int = 0                 # colpi presi da «f» per mano dell'Asashimo, che ha «efficacia» zero
	var uscite: Dictionary[StringName, StringName] = {&"a": &"fuori_1", &"b": &"fuori_2", &"c": &"fuori_3"}
	while not b.finita and b.secondi() < 500.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.COLPO_AEREO and b.gruppo_di(e.da) == &"asashimo":
				di_scena += 1
		for g: StringName in uscite:
			var suo: Aereo = b.primo_di(g)
			if suo != null and suo.pos.y > 660.0 and suo.pos.y < 820.0 and not b.storia.scattati.has(uscite[g]) and b.passo_n % 6 == 0:
				var conti: Array = dentro.get_or_add(g, [0, 0])
				conti[0] += int(b.mondo.nuvola(suo.pos, b.secondi()) > 0.1)
				conti[1] += 1
	for g: StringName in uscite:
		var conti: Array = dentro.get(g, [0, 1])
		# un decimo di secondo l'uno; il resto del tempo è lui che scarta, se chi gioca gli è già addosso
		verifica(conti[0] >= 25, "op10-g2: «%s» prima di uscire sta dentro una nuvola almeno due secondi e mezzo (%d decimi su %d)" % [g, conti[0], conti[1]])
	uguale(di_scena, 0, "op10-g2: la contraerea di scena non colpisce nessuno")
	uguale(b.esito, &"vittoria", "op10-g2: chi tira dritto verso casa ha finito il suo turno")
	verifica(b.storia.scattati.has(&"oltre") and not b.storia.scattati.has(&"via_f"), "op10-g2: l'Asashimo resta indietro")


## op10-s1: fare da esca. Il primo nemico arriva in meno di un minuto, e chi non fa niente perde l'idrovolante
func prova_op10_s1_uomini_in_mare() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op10-s1", 0.5, 2)
	for id: StringName in [&"esca", &"vado", &"zero_a", &"spento", &"a_bordo", &"parte", &"salvo"]:
		verifica(b.storia.scattati.has(id), "op10-s1: si passa da «%s»" % id)
	verifica(b.storia.scattati.get(&"zero_a", 99.0) < 60.0, "op10-s1: i primi Zero arrivano entro un minuto")
	verifica(b.secondi() < 360.0, "op10-s1: dura meno di sei minuti")
	uguale(_gioca(&"op10-s1", 0.0, 1, "medio", true).esito, &"sconfitta", "op10-s1: il compagno da solo non salva l'idrovolante")


## il gesto della missione: la nave spara a chi le è più vicino. Prima è l'Avenger sul canotto, dopo che le si passa sopra è chi gioca;
## e una coppia di Zero lascia l'idrovolante quando le si taglia la strada
func prova_op10_s1_l_esca() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op10-s1").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op10-s1", 1) as PilotaMissione
	chi.bravura = 0.5
	var cannoni: Batteria = b.batterie.filter(func(x: Batteria) -> bool: return x.nome == &"cannoni")[0]
	var prima: Aereo = null
	while not b.finita and b.secondi() < 300.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		if prima == null and b.secondi() > 8.0:
			prima = cannoni._bersaglio(b.aerei)
			uguale(prima, b.primo_di(&"avenger"), "op10-s1: all'inizio la nave spara all'Avenger che segna il canotto")
		if b.storia.scattati.has(&"esca"):
			break
	uguale(cannoni._bersaglio(b.aerei), b.giocatore, "op10-s1: chi le passa sopra si prende i cannoni")
	uguale(b.gruppi[&"b"].compito["tipo"], "mitraglia", "op10-s1: la coppia bassa vuole l'idrovolante")
	while not b.finita and b.secondi() < 300.0 and not b.storia.scattati.has(&"preso_b"):
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(b.storia.scattati.has(&"preso_b"), "op10-s1: una coppia abbocca")
	uguale(b.gruppi[&"b"].compito["gruppi"], ["giocatore"], "op10-s1: chi abbocca insegue chi gioca")


## chi non passa sul cacciatorpediniere può ancora vincere, ma l'idrovolante parte più tardi
func prova_op10_s1_senza_esca() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op10-s1").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op10-s1", 1) as PilotaMissione
	chi._copione = [{"finche": "da_solo", "fai": "vai", "dove": "dumbo", "quota": 500}] + chi._copione.slice(1)
	chi.bravura = 0.6
	while not b.finita and b.secondi() < 360.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(b.storia.scattati.has(&"da_solo") and not b.storia.scattati.has(&"vado"), "op10-s1: senza esca l'idrovolante parte da solo, più tardi")
	uguale(b.esito, &"vittoria", "op10-s1: e si può vincere lo stesso")


func prova_op10_m1_la_spiaggia_nera() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op10-m1", 0.5, 2)
	for id: StringName in [&"prima", &"seconda_fila", &"ordine", &"apre_monte", &"salgono", &"finito", &"nera"]:
		verifica(b.storia.scattati.has(id), "op10-m1: si passa da «%s»" % id)
	verifica(b.storia.scattati.get(&"prima", 99.0) < 40.0, "op10-m1: la prima postazione cade nel primo minuto")
	verifica(b.secondi() < 360.0, "op10-m1: dura meno di sei minuti")
	for x: String in ["barca_1", "barca_6", "barca_12"]:
		var n: Nave = b.per_nave[StringName(x)]
		var suolo: float = b.mondo.quota_suolo(n.pos.x, n.pos.z)
		verifica(n.nodi < 0.5 and absf(suolo) < 3.0, "op10-m1: %s è ferma sulla riva (il fondo è a %.1f m)" % [x, suolo])
	uguale(_gioca(&"op10-m1", 0.0, 1, "medio", true).esito, &"sconfitta", "op10-m1: chi non spara perde la spiaggia")


## il gesto della missione: sulla stessa sabbia, prima dell'ordine una raffica non costa niente, dopo cade sui nostri
func prova_op10_m1_allungare() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op10-m1").duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(&"op10-m1", 1) as PilotaMissione
	chi.bravura = 0.5
	_spara_sulla_sabbia(b, &"sabbia_1")
	while not b.finita and b.secondi() < 300.0 and not b.storia.scattati.has(&"smettere"):
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(b.storia.scattati.has(&"prima_sabbia_1") and not b.storia.scattati.has(&"nostri_sabbia_1"), "op10-m1: prima dell'ordine la sabbia è ancora loro")
	for r: int in range(1, 9):
		verifica(not b.in_piedi(StringName("riva_%d" % r)), "op10-m1: all'ordine nessuna postazione di riva resta in piedi in mezzo ai nostri")
	var prima: int = b.installazioni[&"marines"].colpi
	# il pilota di prova può aver già raso lui una sabbia prima dell'ordine (dipende da come va la partita): se ne prende una ancora loro
	var sabbia: int = 2 if b.in_piedi(&"sabbia_2") else 3
	verifica(b.in_piedi(StringName("sabbia_%d" % sabbia)), "op10-m1: all'ordine resta una sabbia ancora loro (la %d)" % sabbia)
	_spara_sulla_sabbia(b, StringName("sabbia_%d" % sabbia))
	for k: int in 30:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	verifica(b.storia.scattati.has(StringName("nostri_sabbia_%d" % sabbia)), "op10-m1: dopo l'ordine una raffica lì cade sui nostri")
	uguale(b.installazioni[&"marines"].colpi, prima + 3, "op10-m1: e lo sbarco ne paga il prezzo")
	uguale(b.storia.stati.get("allunga", &""), &"fallito", "op10-m1: l'obiettivo di allungare è perso")


## una passata di chi gioca su un bersaglio: tante pallottole quante ne servono perché conti
func _spara_sulla_sabbia(b: Battaglia, dove: StringName) -> void:
	for k: int in Installazione.COLPI_A_RAFFICA:
		b._mitragliata(b.installazioni[dove].pos, b.giocatore.id)





func prova_op10_m2_la_prima_rotta_lunga() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op10-m2", 0.5, 2)
	# col seme 8 la scorta da sola ferma i passaggi: senza chi gioca la missione è persa lo stesso
	verifica(_gioca(&"op10-m2", 0.0, 8).esito in NON_VINTA, "op10-m2: chi non spara non vince, nemmeno se la scorta fa da sola")
	for id: StringName in [&"davanti", &"rotta_1", &"non_spara", &"bombe", &"taglio", &"ripresa", &"resta", &"arrivano_ultimi", &"costa", &"tre_ore"]:
		verifica(b.storia.scattati.has(id), "op10-m2: si passa da «%s»" % id)
	verifica(b.storia.scattati.get(&"rotta_1", 99.0) < 60.0, "op10-m2: il primo scontro è nel primo minuto")
	verifica(b.secondi() < 360.0, "op10-m2: dura meno di sei minuti")
	verifica(not b.in_piedi(&"officina_c"), "op10-m2: le bombe dei B-29 arrivano sulla fabbrica")
	for g: StringName in [&"guida", &"onda_1", &"raiden"]:
		verifica(b.primo_di(g) == null or not b.aerei.has(b.primo_di(g)), "op10-m2: dopo il taglio «%s» non resta a volare dall'altra parte della città" % g)


## il gesto della missione: l'ondata che nessuno disturba porta via un B-29, quella presa di muso si rompe
func prova_op10_m2_davanti_ai_bombardieri() -> void:
	for bravura: float in [0.0, 0.5]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op10-m2").duplicate(true), 2)
		var chi: PilotaMissione = PilotaMissione.per(&"op10-m2", 2) as PilotaMissione
		chi.bravura = bravura
		while not b.finita and b.secondi() < 50.0:
			b.eventi.clear()
			b.passo(chi.decidi(b))
			b.passo_n += 1
		var vivi: int = 0
		for a: Aereo in b.gruppi[&"guida"].membri:
			vivi += int(a.vivo)
		uguale(vivi, 3 if bravura > 0.0 else 2, "op10-m2: B-29 della prima sezione ancora in volo, con bravura %.1f" % bravura)
		uguale(b.storia.scattati.has(&"rotta_1"), bravura > 0.0, "op10-m2: l'ondata si rompe solo se qualcuno le va incontro")


## il primo nemico entro un minuto e nessun tratto di oltre un minuto e mezzo senza niente entro 2500 m (anche a terra)
func prova_op10_il_primo_nemico_entro_un_minuto() -> void:
	for id: StringName in [&"op10-m1", &"op10-s2"]:
		var t: Array[float] = preload("res://prove/campagna/prova_op6.gd").nemici_e_vuoti(id)
		verifica(t[0] <= 60.0, "%s: il primo nemico entro un minuto (a %.0f s)" % [id, t[0]])
		verifica(t[1] <= 90.0, "%s: mai un minuto e mezzo senza nemici (%.0f s)" % [id, t[1]])
