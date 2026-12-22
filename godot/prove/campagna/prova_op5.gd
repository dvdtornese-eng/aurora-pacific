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
