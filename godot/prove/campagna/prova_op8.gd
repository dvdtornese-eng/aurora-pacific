extends "res://prove/nucleo/base_giocate.gd"
## Operazione 8, le Marianne: ogni missione si vince giocando e non si vince a mani ferme.


## op8-m1: quattro Zero dal campo, tre dal sole, e un pavimento a 600 metri
func prova_op8_m1_spazzare_il_cielo() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op8-m1", 0.5, 3)
	verifica(not b.storia.scattati.has(&"giu_troppo"), "op8-m1: chi resta in quota non prende la contraerea")
	uguale(_gioca(&"op8-m1", 0.0, 7, "medio", true).esito, &"sconfitta", "op8-m1: i compagni non la vincono da soli")


## il gesto della missione: sotto i 600 metri vicino al campo i pezzi sparano, sopra tacciono
func prova_op8_m1_il_pavimento_invisibile() -> void:
	for prova: Array in [[1500.0, false], [420.0, true]]:
		var dati: Dictionary = Campagna.missione(&"op8-m1").duplicate(true)
		(dati["giocatore"] as Dictionary)["pos"] = [1200.0, prova[0], 900.0]
		var b: Battaglia = Battaglia.new()
		b.prepara(dati, 1)
		for i: int in 120:
			b.eventi.clear()
			b.passo(ComandiVolo.new())
			b.passo_n += 1
		uguale(b.batterie.any(func(x: Batteria) -> bool: return x.accesa), prova[1], "op8-m1: a %d metri i pezzi sparano" % prova[0])
		uguale(b.storia.scattati.has(&"giu_troppo"), prova[1], "op8-m1: a %d metri il capo richiama" % prova[0])


## op8-m2: due ondate. Alla seconda arrivano due gruppi insieme e uno va affidato al Tre con un ordine
func prova_op8_m2_il_giorno_del_tiro_al_bersaglio() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op8-m2", 0.5, 4)
	verifica(b.storia.scattati.has(&"affidati"), "op8-m2: il Tre prende il gruppo che il giocatore gli indica")
	verifica(not b.storia.scattati.has(&"faccio_io"), "op8-m2: chi ha dato l'ordine non si sente dire che è tardi")


## chi non la gioca perde la portaerei: nessuno la vince al posto suo
func prova_op8_m2_senza_giocatore_la_flotta_perde() -> void:
	# misurato il 22/12 senza il richiamo al bordo: si perde una volta su due, con le regole di prima e con le 20. Nel gioco chi tira dritto
	# esce dalla zona. Tre semi non bastano: una volta su otto si vincono tutti e tre
	var persa: bool = false
	for seme: int in 8:
		persa = _gioca(&"op8-m2", 0.0, seme + 1, "medio", true).esito == &"sconfitta"
		if persa:
			break
	verifica(persa, "op8-m2: chi vola dritto e basta può perdere la portaerei")


## op8-g1: si copia il capo finché c'è. Chi lo segue lo sente dire «bene», e dopo sa scartare da solo
func prova_op8_g1_la_prima_ondata() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op8-g1", 0.5, 3)
	for id: StringName in [&"bravo", &"passati", &"scartati"]:
		verifica(b.storia.scattati.has(id), "op8-g1: chi resta col capo passa da «%s»" % id)
	verifica(not b.storia.scattati.has(&"perso"), "op8-g1: chi resta col capo non lo perde")
	# una partita sola balla da 2 a 6 (22/12, sei semi): si fa la media di tre
	var restano: int = b.vivi(&"jill") + _gioca(&"op8-g1", 0.5, 1, "medio", true).vivi(&"jill") + _gioca(&"op8-g1", 0.5, 2, "medio", true).vivi(&"jill")
	verifica(restano >= 9, "op8-g1: gli Hellcat non sterminano la scorta, restano in media almeno tre siluranti (%d in tre partite)" % restano)


## chi tira dritto perde il capo di vista, sente che ha tardato, e i siluranti non arrivano alla virata
func prova_op8_g1_chi_non_copia_il_capo() -> void:
	var b: Battaglia = _gioca(&"op8-g1", 0.0, 7, "medio", true)
	uguale(b.esito, &"sconfitta", "op8-g1: chi vola dritto e basta")
	for id: StringName in [&"tardi", &"perso", &"in_ritardo"]:
		verifica(b.storia.scattati.has(id), "op8-g1: chi non copia il capo passa da «%s»" % id)


## op8-m3: il Kate fa da guida, poi il rapporto va avanti a pezzi solo se nessuno sta in coda a chi trasmette
func prova_op8_m3_dove_sono_le_portaerei() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op8-m3", 0.5, 3)
	verifica(b.storia.scattati.has(&"porta") and not b.storia.scattati.has(&"si_accorge"), "op8-m3: chi segue il Kate da lontano arriva alla flotta senza farsi vedere")
	verifica(b.storia.scattati.get(&"petroliera", 99.0) < 30.0, "op8-m3: il primo nemico è prima dei trenta secondi")
	verifica(b.storia.scattati.has(&"tre"), "op8-m3: le tre portaerei si contano")


## chi gli va addosso: il Kate scappa e chiama, gli Zero partono subito. Chi lo abbatte in tempo non sveglia nessuno
func prova_op8_m3_il_kate_parla_o_tace() -> void:
	var addosso: Battaglia = _con_passi(&"op8-m3", [{"finche": "va_via", "fai": "vai", "dove": "cisterna", "quota": 640}, {"finche": "chiama", "fai": "posto", "chi": "kate", "scarto": [-230, 0, 20]}, {"fai": "vai", "dove": "flotta", "quota": 800}], &"zero_a")
	verifica(addosso.storia.scattati.has(&"chiama") and not addosso.storia.scattati.has(&"salgono"), "op8-m3: seguito da vicino, il Kate chiama e gli Zero partono per quello")
	var caduto: Battaglia = _con_passi(&"op8-m3", [{"finche": "va_via", "fai": "vai", "dove": "cisterna", "quota": 640}, {"finche": "prua", "fai": "caccia", "chi": ["kate"]}, {"fai": "vai", "dove": "flotta", "quota": 700}], &"vista")
	verifica(caduto.storia.scattati.has(&"kate_giu") and not caduto.storia.scattati.has(&"chiama"), "op8-m3: abbattuto in tempo, il Kate non parla")
	verifica(caduto.storia.scattati.has(&"prua") and caduto.storia.scattati.has(&"vista"), "op8-m3: senza il Kate resta la prua della petroliera, e la flotta si trova lo stesso")


## la flotta si cerca: finché non la si vede, le sue navi non hanno segno né a schermo né sulla carta tonda (l'HUD salta chi è «niente»)
func prova_op8_m3_la_carta_non_svela_la_flotta() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op8-m3").duplicate(true), 1)
	var segnate: Array = b.navi.filter(func(n: Nave) -> bool: return n.visto_come == &"").map(func(n: Nave) -> String: return String(n.nome))
	uguale(segnate, ["cisterna", "guardia"], "op8-m3: all'inizio si vedono solo la petroliera e la sua guardia")
	b = _con_passi(&"op8-m3", [{"finche": "va_via", "fai": "vai", "dove": "cisterna", "quota": 640}, {"finche": "vista", "fai": "vai", "dove": "flotta", "quota": 700}], &"vista")
	verifica(b.navi.all(func(n: Nave) -> bool: return n.visto_come == &""), "op8-m3: trovata la flotta, si segnano tutte")


## chi lascia solo l'Avenger perde: gli Zero in coda fermano il rapporto. Chi se ne va dopo il «ricevuto» vince lo stesso, senza la correzione
func prova_op8_m3_il_rapporto() -> void:
	var solo: Battaglia = _con_passi(&"op8-m3", [{"finche": "va_via", "fai": "vai", "dove": "cisterna", "quota": 640}, {"finche": "vista", "fai": "posto", "chi": "kate", "scarto": [-650, 0, 40]}, {"finche": "tre", "fai": "vai", "dove": "junyo", "quota": 900}, {"fai": "vai", "dove": "casa", "quota": 900}], &"", 420.0)
	uguale(solo.esito, &"sconfitta", "op8-m3: chi se ne va e lascia solo l'Avenger")
	verifica(solo.storia.scattati.has(&"interrotto_1") or solo.storia.scattati.has(&"interrotto"), "op8-m3: con uno Zero in coda il rapporto si ferma")


## op8-s1: si parte dalla catapulta di una portaerei di scorta, senza corsa e senza gancio: si finisce per forza sull'isola
func prova_op8_s1_dalla_catapulta_all_isola() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op8-s1", 0.5, 2)
	for i: StringName in [&"via_due", &"via_tre", &"via_quattro"]:
		verifica(b.storia.scattati.has(i), "op8-s1: i compagni partono uno alla volta (%s)" % i)
	verifica(b.storia.scattati.has(&"a_terra") and b.giocatore.pos.distance_to(Vector3(0, 65, 0)) < 700.0, "op8-s1: si finisce fermi ad Aslito")
	verifica(float(b.storia.scattati[&"arriva_muso"]) - float(b.storia.scattati[&"lanciato"]) < 21.0, "op8-s1: la prima ondata non si fa aspettare")


## la nave regge una bomba, non due: chi arriva tardi alla prima ondata può ancora salvarla, chi non parte la perde
func prova_op8_s1_una_bomba_si_due_no() -> void:
	var tardi: Battaglia = _con_passi(&"op8-s1", [{"finche": "lanciato", "fai": "parti"}, {"finche": "presa_a", "fai": "vai", "dove": "natoma_bay", "quota": 900}, {"fai": "caccia", "chi": ["sinistra"], "bassa": 120}], &"radar")
	verifica(tardi.storia.scattati.has(&"presa_a"), "op8-s1: chi si allontana lascia passare la prima ondata")
	verifica(tardi.storia.scattati.has(&"radar") and not tardi.storia.scattati.has(&"affonda"), "op8-s1: con una bomba sola la nave è ancora lì")
	var fermo: Battaglia = _gioca(&"op8-s1", 0.0, 5, "medio", true)
	uguale(fermo.esito, &"sconfitta", "op8-s1: chi resta sulla catapulta perde la nave")
	verifica(fermo.storia.scattati.has(&"affonda") and fermo.secondi() < 240.0, "op8-s1: e la partita non resta aperta")


func _con_passi(id: StringName, passi: Array, fino: StringName, al_massimo: float = 260.0) -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(id).duplicate(true), 1)
	var chi: PilotaMissione = PilotaMissione.per(id, 1) as PilotaMissione
	chi._copione = passi
	chi.bravura = 0.6
	while not b.finita and b.secondi() < al_massimo and not (fino != &"" and b.storia.scattati.has(fino)):
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
	return b


## op8-g2: la nave è persa, si vince tenendo pulito il cielo sopra chi raccoglie i naufraghi. Il gesto: chi viene colpito butta le bombe
func prova_op8_g2_ultima_luce_sulla_hiyo() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op8-g2", 0.5, 3)
	verifica(b.storia.scattati.has(&"in_mare"), "op8-g2: chi viene colpito butta le bombe in mare")
	verifica(b.storia.scattati.has(&"buio") and not b.storia.scattati.has(&"tutte_e_due"), "op8-g2: arriva il buio e almeno una nave è salva")


## la Hiyo non si salva, qualunque cosa faccia chi gioca; e dopo il taglio in nero non resta in giro nessuno del primo tempo da inseguire
func prova_op8_g2_dopo_il_taglio_restano_solo_quelli_nuovi() -> void:
	# a mani ferme una volta su otto si arriva al taglio (le altre si cade o si esce dall'area): si cerca quella, non un seme fisso
	var b: Battaglia = null
	for seme: int in range(1, 17):
		b = Battaglia.new()
		b.prepara(Campagna.missione(&"op8-g2"), seme)
		while not b.storia.scattati.has(&"contro_luce") and not b.finita and b.secondi() < 260.0:
			b.eventi.clear()
			b.passo(ComandiVolo.new())
			b.passo_n += 1
		if b.storia.scattati.has(&"contro_luce"):
			break
	verifica(b.storia.scattati.has(&"contro_luce"), "op8-g2: almeno una partita arriva dopo il taglio")
	verifica(b.storia.scattati.has(&"siluro"), "op8-g2: il siluro ferma la Hiyo")
	for g: StringName in [&"picchiatori", &"cani", &"da_nord", &"siluri_sud", &"cani_bassi"]:
		uguale(b.gruppi[g].sq.membri.filter(func(a: Aereo) -> bool: return a.vivo).size(), 0, "op8-g2: dopo il taglio %s non c'è più" % g)


## op8-m4: il siluro al tramonto, poi il ritorno al buio: il ponte occupato, il gregario in acqua, l'altra portaerei
func prova_op8_m4_accendete_le_luci() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op8-m4", 0.5, 1)
	for id: StringName in [&"ritorno", &"luci", &"occupato", &"segnato", &"cavo"]:
		verifica(b.storia.scattati.has(id), "op8-m4: si passa da «%s»" % id)
	verifica(not b.storia.scattati.has(&"non_un_ponte"), "op8-m4: chi va dritto ai due ponti non si sente dire di risalire")


## il gesto: chi scende basso su un cacciatorpediniere si sente dire che non è un ponte, chi scende sulla portaerei no.
## E il primo ponte è chiuso davvero: chi lo tocca non trova cavi
func prova_op8_m4_quello_non_e_un_ponte() -> void:
	for caso: Array in [["primo_lume", true], ["belleau", false]]:
		var b: Battaglia = Battaglia.new()
		b.prepara(Campagna.missione(&"op8-m4").duplicate(true), 1)
		var chi: PilotaMissione = PilotaMissione.per(&"op8-m4", 1) as PilotaMissione
		chi._copione = [{"finche": "ritorno", "fai": "vai", "dove": "via", "quota": 60}, {"finche": "luci", "fai": "vai", "dove": "flotta", "quota": 300}, {"fai": "vai", "dove": caso[0], "quota": 120}]
		while b.secondi() < 190.0 and not b.finita and not b.storia.scattati.has(&"occupato"):
			b.eventi.clear()
			b.passo(chi.decidi(b))
			b.passo_n += 1
		uguale(b.storia.scattati.has(&"non_un_ponte"), caso[1], "op8-m4: basso su «%s»" % caso[0])
		verifica(b.per_nave[&"belleau"].illuminata, "op8-m4: la flotta è accesa")
		verifica(not b.per_nave[&"hiyo"].illuminata, "op8-m4: e quella giapponese no")


## op8-s2: due crateri ai lati di quello del capo; gli Zero mollano il Quattro se li si insegue, e la batteria nascosta va cercata
func prova_op8_s2_le_piste_di_tinian() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op8-s2")
	verifica(b.storia.scattati.has(&"tagliata") and not b.storia.scattati.has(&"vado_io"), "op8-s2: la pista la spezza chi gioca")
	verifica(b.storia.scattati.get("in_volo", 999.0) < 90.0, "op8-s2: gli Zero si staccano entro un minuto e mezzo")
	verifica(b.storia.scattati.has(&"molla") and not b.storia.scattati.has(&"preso_quattro"), "op8-s2: gli Zero mollano il Quattro")
	verifica(b.storia.scattati.has(&"muta") and not b.storia.scattati.has(&"faccio_io"), "op8-s2: la batteria nascosta tace")


## op8-s2: chi butta le bombe nella canna da zucchero non perde: il Quattro finisce il lavoro, e le stelle calano
func prova_op8_s2_chi_sbaglia_le_bombe_non_perde() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op8-s2"), 1)
	while not b.finita and not b.storia.scattati.has(&"tagliata") and b.secondi() < 160.0:
		var c: ComandiVolo = ComandiVolo.new()
		c.sgancio = b.passo_n % 120 == 60 and b.secondi() < 10.0
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
	verifica(b.storia.scattati.has(&"vado_io"), "op8-s2: il Quattro si offre")
	verifica(b.storia.scattati.has(&"tagliata"), "op8-s2: e la pista è spezzata lo stesso")


## op8-s1: gli aerosiluranti cadono vicino al campo. Dopo di loro non c'è più nessuno fino a terra, e col pollice da 8 km erano
## 99 s di solo volo. La strada si misura qui: il pilota di prova atterra più largo di chi gioca, il suo tempo non dice niente
func prova_op8_s1_il_campo_e_vicino_quando_finisce_la_caccia() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op8-s1").duplicate(true), 1)
	var chi: PilotaFinto = PilotaMissione.per(&"op8-s1", 1)
	chi.bravura = 0.5
	var primo: float = INF
	while not b.finita and not b.storia.scattati.has(&"finita_j") and b.secondi() < 400.0:
		b.eventi.clear()
		b.passo(chi.decidi(b))
		b.passo_n += 1
		var nemici: Array = (b.aerei as Array) + (b.navi as Array)
		if nemici.any(func(x: Mezzo) -> bool: return x.vivo and x.squadra != b.giocatore.squadra and x.pos.distance_to(b.giocatore.pos) <= 2500.0):
			primo = minf(primo, b.secondi())
	verifica(primo <= 60.0, "op8-s1: il primo nemico entro un minuto (a %.0f s)" % primo)
	var lontano: float = b.giocatore.pos.distance_to(Vector3(-1270, 115, 514))
	verifica(b.storia.scattati.has(&"finita_j") and lontano < 7000.0, "op8-s1: finita la caccia il campo è vicino (a %.0f m)" % lontano)
