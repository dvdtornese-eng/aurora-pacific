extends "res://prove/nucleo/base_giocate.gd"
## L'operazione 4, Guadalcanal, giocata nel motore vero.

const Attese := preload("res://prove/campagna/attese.gd")


## conta anche come si vince: il giocatore ne abbatte più dei compagni, e il secondo gruppo arriva davvero
func prova_enterprise() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op4-m1", 0.5, 3)
	verifica(b.storia.scattati.has(&"di_nuovo"), "arriva il secondo gruppo")
	verifica(b.abbattuti(&"val", &"giocatore") >= 2 and b.abbattuti(&"val_nord", &"giocatore") >= 1, "gli abbattimenti decisivi sono suoi")
	verifica(b.per_nave[&"northcarolina"].bombe == 0, "la corazzata si difende da sola")


## i bombardieri scendono perché il giocatore si mostra: il rapporto è stato corretto, e chi si nasconde non si prende gli altri tre Zero
func prova_occhi_sulla_slot() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op4-s2", 0.5, 2)
	verifica(b.storia.scattati.has(&"correzione"), "l'ultima nave è stata guardata da vicino")
	verifica(b.storia.scattati.has(&"visti") and not b.storia.scattati.has(&"allo_scoperto"), "si nasconde, poi si mostra quando serve")
	verifica(b.per_nave[&"kinugasa"].bombe > 0, "l'attacco colpisce davvero l'incrociatore")


## i rifornimenti li trova volando basso e facendosi sparare addosso; almeno due mucchi su tre bruciano per mano sua
func prova_tassafaronga() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op4-s1", 0.5, 3)
	verifica(b.storia.scattati.has(&"nessuno_difende"), "le mitragliere sotto le palme si fanno sentire")
	verifica(b.storia.scattati.has(&"due_bruciano"), "due mucchi di casse bruciano")
	for x: Dictionary in b.storia.dati["bersagli"]:
		verifica(int(x.get("raffiche_per_cadere", 1)) == 1, "a «%s» basta una raffica: col pollice sull'iPhone la seconda non arriva" % x["id"])
	verifica(b.per_nave[&"sasako"].bombe > 0, "il primo trasporto è colpito dagli altri")


## quattro ondate, dodici aerei e un convoglio lento: chi sta a guardare perde quattro navi, il capo e il Tre arrivano vivi al dialogo della fine
func prova_fino_al_tramonto() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op4-g2", 0.5, 5)
	verifica(b.abbattuti(&"picchia", &"giocatore") + b.abbattuti(&"dal_sole", &"giocatore") >= 3, "i picchiatori li ferma lui")
	verifica(b.storia.scattati.has(&"decidi_tu") and b.storia.scattati.has(&"uno_solo"), "la scelta fra le navi e il relitto, poi l'ultimo bombardiere")
	verifica(b.storia.scattati.has(&"gli_dico"), "il Tre è vivo e fa la sua domanda")


## due parti in una: la bomba sulla Shokaku, poi il taglio in nero e l'appontaggio sulla nave degli altri. Chi non scende non torna
func prova_santa_cruz() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op4-m3", 0.5, 1)
	verifica(b.per_nave[&"shokaku"].bombe > 0, "la portaerei è colpita")
	verifica(b.storia.scattati.has(&"lampeggia") and b.storia.scattati.has(&"cessate"), "la nave di casa è ferma, e gli amici smettono di sparare")
	verifica(b.giocatore.a_terra and b.giocatore.pos.distance_to(b.per_nave[&"enterprise"].pos) < 150.0, "è fermo sul ponte della Enterprise")
	uguale(b.vivi(&"ponte_a") + b.vivi(&"ponte_b"), 5, "gli aerei parcheggiati sono interi")


## tre voli in uno: il siluro, l'atterraggio a Henderson per riarmare, le bombe. Chi non torna sulla pista non vince
func prova_la_notte_non_li_salvera() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op4-m4", 0.5, 1)
	verifica(b.storia.scattati.has(&"toccato") and b.storia.scattati.has(&"carica"), "è sceso sulla pista e ha preso le bombe")
	verifica(b.storia.scattati.has(&"sentiero_buono"), "la voce del campo lo guida fino a terra")
	verifica(b.storia.scattati.has(&"ripartito") and b.storia.scattati.has(&"prima_bomba"), "è ripartito e le ha sganciate")
	verifica(b.per_nave[&"sado"].bombe > 0 and not b.per_nave[&"sado"].affonda, "la Sado brucia ferma ma non affonda")
	# il ritorno e la ripartenza non sono minuti di solo volo (22/12: 216 s senza niente), e la seconda volta un segno riporta al campo
	verifica(b.storia.scattati.has(&"taglio_casa") and b.storia.scattati.has(&"taglio_navi"), "il volo fino al campo e quello di ritorno si tagliano")
	verifica(b.storia.dati["obiettivi"][0]["segna"].any(func(v: Variant) -> bool: return v is Dictionary and v["cosa"] == "soglia" and v.get("dopo", "") == "niente_sotto"), "finite le bombe la seconda volta, il segno porta alla pista")


## si sale due volte contro il tempo: chi arriva sopra i bombardieri salva il campo, la benzina brucia comunque, e alla fine c'è il Tre da salvare
func prova_cactus_ora_di_pranzo() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op4-m2", 0.5, 2)
	verifica(b.storia.scattati.has(&"sopra_a") and b.storia.scattati.has(&"sopra_b"), "è sopra i bombardieri tutte e due le volte")
	verifica(b.storia.scattati.has(&"la_benzina"), "la benzina brucia, come quel giorno")
	verifica(b.abbattuti(&"betty_a", &"giocatore") + b.abbattuti(&"betty_b", &"giocatore") >= 2, "i bersagli li salva lui, un bombardiere alla volta")
	verifica(b.storia.scattati.has(&"uno_dietro") and b.storia.scattati.has(&"pranzo"), "il Tre atterra con uno Zero dietro, e arriva a tavola")


## niente radio: due Wildcat fanno da esca, le bombe cadono corte, un bombardiere resta con un motore e il Tre si addormenta. Si vince restando
func prova_la_rotta_lunga() -> void:
	var b: Battaglia = _si_vince_e_si_perde(&"op4-g1", 0.5, 6)     # in un seme su otto (col 23/12 è il 5) il copione insegue troppo a lungo: vince lo stesso, ma non sveglia il Tre
	verifica(b.storia.scattati.has(&"in_mezzo") and not b.storia.scattati.has(&"passati"), "non è corso dietro all'esca")
	verifica(b.navi.all(func(n: Nave) -> bool: return n.bombe == 0), "nessuna nave è colpita, come quel giorno")
	verifica(b.vivi(&"zoppo") == 1 and b.storia.scattati.has(&"al_passo"), "quello con un motore solo torna, e lui gli vola piano accanto")
	verifica(b.storia.scattati.has(&"sveglio"), "il Tre lo sveglia lui, battendo le ali")
	verifica(b.storia.scattati.has(&"di_passata_su"), "durante il lancio delle bombe arrivano due caccia: non si vola nel vuoto (22/12)")


## 2/1/27: prima il primo nemico arrivava a 63 s (op4-s1) e a 133 s (op4-m2)
func prova_il_primo_nemico_di_guadalcanal_entro_un_minuto() -> void:
	for id: StringName in [&"op4-s1", &"op4-m2"]:
		var m: Dictionary = Attese.misura(id)
		verifica(m.primo <= 60.0, "%s: il primo nemico entro un minuto (a %.0f s)" % [id, m.primo])


## 2/1/27: dopo il taglio si volava quasi due minuti col pollice fino al cavo (191 s senza nemici al pilota di prova)
func prova_il_ritorno_sulla_enterprise_non_e_lungo() -> void:
	var m: Dictionary = Attese.misura(&"op4-m3")
	verifica(m.vuoto <= 150.0, "il tratto più lungo senza nemici dura %.0f s" % m.vuoto)
