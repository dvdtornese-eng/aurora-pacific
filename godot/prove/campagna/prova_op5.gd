extends "res://prove/nucleo/base_giocate.gd"
## Operazione 5, la Nuova Guinea: ogni missione si vince giocando e non si vince a mani ferme.


## op5-m1: giù sui bombardieri, via dritti quando gli Zero sono alle spalle, e di nuovo in quota
func prova_op5_m1_fulmini_sopra_buna() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op5-m1", 0.5, 3)
	for id: StringName in [&"scappato", &"in_alto", &"tornano", &"addosso", &"salvo"]:
		verifica(b.storia.scattati.has(id), "op5-m1: chi la vince passa da «%s»" % id)
	uguale(_gioca(&"op5-m1", 0.0, 7, "medio", true).esito, &"sconfitta", "op5-m1: i compagni non la vincono da soli")


## chi entra «accanto» al giocatore comincia alle sue spalle dovunque lui sia arrivato, e non dove lui era partito
func prova_op5_m1_gli_zero_arrivano_alle_spalle() -> void:
	for dove: Vector3 in [Vector3(4000.0, 2600.0, -9000.0), Vector3(-6000.0, 900.0, -3000.0)]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op5-m1"), 1)
		b.giocatore.metti(dove, Vector3(1.0, -0.3, 0.0), 150.0)
		b.entra(&"alti", {"a": "giocatore", "scarto": [-1300.0, 250.0, 500.0]})
		var z: Array[Aereo] = b.in_scena(&"alti")
		uguale(z.size(), 3, "op5-m1: entrano tutti")
		vicino((z[0].pos - dove - Vector3(-1300.0, 500.0, 250.0)).length(), 0.0, 1.0, "op5-m1: il capo è 1300 metri dietro, a destra e più in alto")
		for a: Aereo in z:
			verifica((a.pos - z[0].pos).length() < 250.0, "op5-m1: i compagni gli stanno vicino")
			verifica(a.vel.x > 100.0, "op5-m1: volano dalla stessa parte del giocatore")


## op5-m2: tre trasporti scendono uno per volta sulla pista in salita; chi li segue giù glieli toglie di dosso, chi sta a guardare ne perde due
func prova_op5_m2_il_ponte_di_wau() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op5-m2", 0.5, 3)
	for id: StringName in [&"libero_uno", &"terra_uno", &"bombardieri", &"ferito", &"dalla_montagna", &"finita"]:
		verifica(b.storia.scattati.has(id), "op5-m2: chi la vince passa da «%s»" % id)
	var pista: Ponte = Portaerei.di(b, &"wau")
	var fermi: Array[Aereo] = []
	for g: StringName in [&"uno", &"due"]:
		var a: Aereo = b.primo_di(g)
		if a != null and a.vivo:
			fermi.append(a)
			var dove: Vector3 = pista.dentro(a.pos)
			verifica(a.a_terra and pista.sopra(dove.x, dove.z), "op5-m2: «%s» è fermo sulla pista" % g)
	if fermi.size() == 2:
		verifica((fermi[0].pos - fermi[1].pos).length() > 25.0, "op5-m2: e non uno dentro l'altro")
	uguale(_gioca(&"op5-m2", 0.0, 7, "medio", true).esito, &"sconfitta", "op5-m2: i compagni non la vincono da soli")


## un trasporto può cadere anche senza che la storia lo decida (una collina, un urto): la missione lo sa e va avanti. Prima l'aspettava per sempre
func prova_op5_m2_un_trasporto_caduto_da_solo_conta_come_perso() -> void:
	for g: StringName in [&"uno", &"due", &"tre"]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op5-m2"), 1)
		for i: int in 60 * 14:
			if i == 120:
				b.abbatti(g, 1, false)
			b.eventi.clear()
			b.passo(ComandiVolo.new())
			b.passo_n += 1
		var suo: StringName = StringName("perso_" + g)
		verifica(b.storia.scattati.has(suo), "op5-m2: «%s» caduto da solo fa scattare «%s»" % [g, suo])


## op5-m3: si spazza il ponte, la bomba salta sull'acqua, e il cacciatorpediniere colpito dal capo finisce addosso a uno dei suoi
func prova_op5_m3_il_mare_di_bismarck() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op5-m3", 0.5, 3)
	for id: StringName in [&"tacciono", &"prima_giu", &"due_giu", &"arashio_presa", &"urto"]:
		verifica(b.storia.scattati.has(id), "op5-m3: chi la vince passa da «%s»" % id)
	uguale(_gioca(&"op5-m3", 0.0, 7, "medio", true).esito, &"sconfitta", "op5-m3: i compagni non la vincono da soli")


## chi gioca a dito ha l'aereo che si tiene fuori dall'acqua da solo: deve poter scendere lo stesso abbastanza da far rimbalzare la bomba
func prova_op5_m3_col_dito_si_scende_abbastanza() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op5-m3"), 2)
	var chi: PilotaFinto = PilotaMissione.per(&"op5-m3", 2)
	chi.bravura = 0.6
	var dove: Dictionary[StringName, int] = {}
	while not b.finita and b.secondi() < 100.0:
		b.eventi.clear()
		var c: ComandiVolo = chi.decidi(b)
		c.automatico = true
		c.fuoco_automatico = true
		b.passo(c)
		b.passo_n += 1
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.RIMBALZO and e.da == b.giocatore.id:
				dove[e.nome] = dove.get(e.nome, 0) + 1
	verifica(dove.has(&"mare") and dove.has(&"nave"), "op5-m3: la bomba salta e arriva (%s)" % dove)
	verifica(b.storia.scattati.has(&"tacciono"), "op5-m3: lo sparo automatico fa tacere la contraerea della nave")


## col pollice, senza BOOST (250 km/h), la bomba salta solo da una trentina di metri: da poco più su arriva dritta e vale uno. Quattro bombe
## tutte a segno devono bastare lo stesso: due sulla nave grossa davanti («ce ne vorranno due») e due su un'altra
func prova_op5_m3_quattro_bombe_dritte_bastano() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op5-m3"), 1)
	var dritte: int = 0
	for nome: StringName in [&"oigawa", &"oigawa", &"kembu", &"kembu"]:
		var n: Nave = b.per_nave[nome]
		var lato: Vector3 = Vector3(cos(n.rotta), 0.0, sin(n.rotta))             # al traverso: tutta la nave davanti
		b.giocatore.metti(n.pos + lato * 215.0 + Vector3.UP * 55.0, -lato, 69.0)
		for i: int in 60 * 8:
			if i == 30:                          # lasciata la bomba si torna alti e lontani, fuori dai guai
				b.giocatore.metti(Vector3(0.0, 1500.0, 6000.0), Vector3(0.0, 0.0, 1.0), 100.0)
			var c: ComandiVolo = ComandiVolo.new()
			c.sgancio = i == 0
			b.eventi.clear()
			b.passo(c)
			b.passo_n += 1
			for e: Evento in b.eventi:
				dritte += int(e.tipo == Evento.Tipo.RIMBALZO and e.nome == &"diretta" and e.da == b.giocatore.id)
	uguale(dritte, 4, "op5-m3: da 55 metri le bombe arrivano dritte sulla nave")
	verifica(b.storia.scattati.has(&"due_giu"), "op5-m3: quattro bombe a segno affondano due trasporti")


## op5-g2: i P-38 non si inseguono in giù, si aspettano in cima; chi li ferma lì salva i bimotori, e i compagni da soli non bastano
func prova_op5_g2_scorta_su_port_moresby() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op5-g2", 0.5, 3)
	for id: StringName in [&"passati_1", &"sei_sul_campo", &"vogliono_te", &"passati_3", &"oltre"]:
		verifica(b.storia.scattati.has(id), "op5-g2: chi la vince passa da «%s»" % id)
	verifica(b.storia.scattati.has(&"presi_1") or b.storia.scattati.has(&"presi_2") or b.storia.scattati.has(&"presi_3"), "op5-g2: almeno un'ondata si ferma in cima")
	for k: int in [1, 2, 3]:
		verifica(b.storia.scattati.has(StringName("presi_%d" % k)) != b.storia.scattati.has(StringName("caduto_%d" % k)), "op5-g2: l'ondata %d finisce in un modo solo" % k)
	uguale(_gioca(&"op5-g2", 0.0, 7, "medio", true).esito, &"sconfitta", "op5-g2: i compagni non la vincono da soli")


## op5-m4: tre file di aerei parcheggiati, una fila di bombe col paracadutino per tocco, sempre bassi; e chi le lascia ne resta fuori
func prova_op5_m4_pioggia_di_paracadute() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op5-m4", 0.5, 3)
	for id: StringName in [&"boram_a_segno", &"wewak", &"miccia", &"gira", &"caccia", &"boram_ancora", &"abbastanza"]:
		verifica(b.storia.scattati.has(id), "op5-m4: chi la vince passa da «%s»" % id)
	uguale(_gioca(&"op5-m4", 0.0, 7, "medio", true).esito, &"sconfitta", "op5-m4: i compagni non la vincono da soli")


## il capo e il Tre seminano la loro fila lungo la strada che fanno: le file accanto a quelle del giocatore bruciano davvero
func prova_op5_m4_i_compagni_seminano_la_loro_fila() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op5-m4"), 3)
	var chi: PilotaFinto = PilotaMissione.per(&"op5-m4", 3)
	while not b.finita and b.secondi() < 80.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	for fila: Array in [["c", 6], ["s", 6]]:
		var giu: int = 0
		for i: int in fila[1]:
			giu += int(not b.bersaglio(StringName("%s%d" % [fila[0], i + 1])).vivo)
		verifica(giu >= 3, "op5-m4: della fila «%s» ne bruciano almeno tre (%d)" % [fila[0], giu])
	verifica(b.giocatore.vivo and b.giocatore.salute > 0.6, "op5-m4: le proprie bombe non lo toccano (%.2f)" % b.giocatore.salute)


## op5-s2: niente armi, solo le macchine fotografiche: la foto viene a chi tiene l'aereo dritto lungo la pista, non a chi la taglia di traverso
func prova_op5_s2_gli_occhi_su_wewak() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op5-s2", 0.5, 3)
	for id: StringName in [&"w_due", &"b_due", &"nascosti", &"p_due", &"fuori", &"mollano"]:
		verifica(b.storia.scattati.has(id), "op5-s2: chi la vince passa da «%s»" % id)
	verifica((b.giocatore.danni as Danni).armamento.gruppi.is_empty(), "op5-s2: l'F-5 non ha armi")


func prova_op5_s2_di_traverso_la_foto_non_viene() -> void:
	var dati: Dictionary = Campagna.missione(&"op5-s2")
	var dove: Array = []
	for x: Dictionary in dati["bersagli"]:
		if x["id"] == "w2":
			dove = x["pos"]
	for di_traverso: bool in [false, true]:
		var b: Battaglia = Battaglia.new()
		b.prepara(dati, 1)
		var lungo: Vector3 = (b.luogo("coda_w") - b.luogo("testa_w")).normalized()
		var rotta: Vector3 = lungo.rotated(Vector3.UP, deg_to_rad(35.0)) if di_traverso else lungo
		b.giocatore.metti(Vector3(dove[0], 340.0, dove[1]) - rotta * 250.0, rotta, 135.0)
		var c: ComandiVolo = ComandiVolo.new()
		for i: int in 120:
			b.passo(c)
			b.passo_n += 1
		uguale(b.storia.scattati.has(&"foto_w2"), not di_traverso, "op5-s2: foto %s" % ("di traverso" if di_traverso else "lungo la pista"))


## i segni della foto stanno in fila sopra la pista, a quota di volo: chi li segue uno dopo l'altro porta via tre foto. Segnati gli aerei a terra
## si puntava il muso in basso e di sbieco, e col pollice finto si perdeva 3 volte su 3 (22/12)
func prova_op5_s2_chi_segue_i_segni_fa_le_foto() -> void:
	var dati: Dictionary = Campagna.missione(&"op5-s2")
	var segnati: Array = (dati["obiettivi"][0]["segna"] as Array).map(func(v: Dictionary) -> String: return v["cosa"])
	for pista: String in ["w", "b", "p"]:
		var b: Battaglia = Battaglia.new()
		b.prepara(dati, 1)
		var posti: Array[Vector3] = []
		for n: int in [1, 2, 3]:
			verifica(segnati.has("sopra_%s%d" % [pista, n]), "op5-s2: il segno sulla pista «%s», foto %d" % [pista, n])
			posti.append(b.luogo("sopra_%s%d" % [pista, n]))
		var rotta: Vector3 = (posti[2] - posti[0]).normalized()
		b.storia.scattati[&"nascosti"] = 0.0
		b.giocatore.metti(posti[0] - rotta * 250.0, rotta, 135.0)
		var c: ComandiVolo = ComandiVolo.new()
		for i: int in 60 * 11:
			b.passo(c)
			b.passo_n += 1
		for n: int in [1, 2, 3]:
			verifica(b.storia.scattati.has(StringName("foto_%s%d" % [pista, n])), "op5-s2: dritto da un segno all'altro viene la foto %d della pista «%s»" % [n, pista])


## op5-g1: i quadrimotori in alto sono un trucco. Il gesto: lasciarli perdere e buttarsi sui bimotori a pelo d'acqua
func prova_op5_g1_l_inganno_dei_quadrimotori() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op5-g1", 0.5, 3)
	verifica(b.storia.scattati.has(&"in_mare"), "op5-g1: chi viene colpito prima dello sgancio butta le bombe in mare")
	verifica(b.storia.scattati.has(&"cambio") and not b.storia.scattati.has(&"tutte"), "op5-g1: arriva il cambio del turno e una nave naviga ancora")


## chi resta in alto a guardare perde tutto il convoglio, una nave dopo l'altra, e il capo lo richiama giù
func prova_op5_g1_chi_guarda_in_alto_perde_le_navi() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op5-g1"), 2)
	while not b.storia.scattati.has(&"altri") and not b.finita and b.secondi() < 160.0:
		b.eventi.clear()
		b.passo(ComandiVolo.new())
		b.passo_n += 1
	verifica(b.storia.scattati.has(&"scendi"), "op5-g1: il capo richiama chi resta in alto")
	verifica(b.storia.scattati.has(&"presa_a_uno") and b.storia.scattati.has(&"presa_a_due"), "op5-g1: chi arriva indisturbato prende la sua nave")


## op5-s1: quattro stormi di fila, muso contro muso, poi l'ultimo da raggiungere prima della benzina
func prova_op5_s1_allarme_su_port_moresby() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op5-s1", 0.5, 3)
	for id: StringName in [&"seconda_passata", &"zeri", &"quarta_passata", &"tre_soli", &"uno", &"tre_giu", &"deciso"]:
		verifica(b.storia.scattati.has(id), "op5-s1: chi la vince passa da «%s»" % id)
	uguale(_gioca(&"op5-s1", 0.0, 7, "medio", true).esito, &"sconfitta", "op5-s1: i compagni non la vincono da soli")


## il gesto deve pagare: in otto passaggi di muso (due partite) ne cadono almeno tre, prima di girarsi a inseguire
func prova_op5_s1_di_muso_cadono() -> void:
	var giu: int = 0
	for seme: int in [3, 5]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op5-s1"), seme)
		var chi: PilotaFinto = PilotaMissione.per(&"op5-s1", seme)
		while not b.finita and not b.storia.scattati.has(&"tre_soli"):
			b.eventi.clear()
			b.passo(chi.decidi(b))
			b.passo_n += 1
			for e: Evento in b.eventi:
				giu += int(e.tipo == Evento.Tipo.ABBATTUTO and e.da == b.giocatore.id)
	verifica(giu >= 3, "op5-s1: di muso ne cadono (%d in otto passaggi)" % giu)
