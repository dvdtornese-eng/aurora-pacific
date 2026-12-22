extends "res://prove/nucleo/base_battaglia.gd"
## Gli ordini ai gregari cambiano davvero quello che fanno.


func _con_due_nemici() -> Battaglia:
	var amico: Dictionary = _gruppo("rosso", "f4f", "usa", 2, [60, 3000, 60], 0, {"tipo": "segui", "capo": "giocatore"})
	var vicini: Dictionary = _gruppo("vicini", "b5n", "giappone", 2, [2500, 3000, -2500], 0, {"tipo": "rotta", "punti": [[2500, 3000, -30000]], "poi": "avanti"}, {"ruolo": "bombardiere"})
	var davanti: Dictionary = _gruppo("davanti", "b5n", "giappone", 2, [0, 3000, -5000], 0, {"tipo": "rotta", "punti": [[0, 3000, -30000]], "poi": "avanti"}, {"ruolo": "bombardiere"})
	return _apri(_missione([amico, vicini, davanti], {"giocatore": {"tipo": "f4f", "parte": "usa", "ruolo": "caccia", "pos": [0, 3000, 0], "rotta": 0, "velocita": 90, "manetta": 0.7}}))


func _ordina(b: Battaglia, o: Ordini.Ordine) -> void:
	var c: ComandiVolo = ComandiVolo.new()
	c.ordine = o
	b.passo(c)
	b.passo_n += 1


func prova_ogni_ordine_arriva() -> void:
	var b: Battaglia = _con_due_nemici()
	uguale(b.gregari_in_ascolto(), 1, "il gruppo amico ascolta")
	var g: GruppoMissione = b.gruppi[&"rosso"]
	_ordina(b, Ordini.Ordine.ATTACCA)
	uguale(g.compito["gruppi"], ["vicini"], "ATTACK va sul gruppo più vicino")
	_ordina(b, Ordini.Ordine.IL_MIO_BERSAGLIO)
	uguale(g.compito["gruppi"], ["davanti"], "MY TARGET va su quello davanti al muso")
	_ordina(b, Ordini.Ordine.COPRIMI)
	uguale(g.compito["tipo"], "segui", "COVER resta col giocatore")
	_ordina(b, Ordini.Ordine.IN_FORMAZIONE)
	uguale(g.compito["ingaggia_m"], 0, "FORM UP non lascia il posto")
	_vola(b, 20.0)
	verifica((b.primo_di(&"rosso").pos - b.giocatore.pos).length() < 300.0, "ed è davvero lì accanto")
	_ordina(b, Ordini.Ordine.SCIOGLIETE)
	_vola(b, 1.0)
	verifica(g.sq.libero[0] == 1, "BREAK: ognuno decide da solo")
	_ordina(b, Ordini.Ordine.A_CASA)
	verifica(g.via and b.gregari_in_ascolto() == 0, "GO HOME: se ne va e non ascolta più")


## la missione sa quale ordine stanno eseguendo e contro chi, e smette di vederlo quando cambia il compito
func prova_la_missione_vede_l_ordine() -> void:
	var b: Battaglia = _con_due_nemici()
	var vede: Callable = func(c: Dictionary) -> bool: return b.storia.vera(c.merged({"tipo": "ordine"}), b)
	verifica(not vede.call({}), "nessun ordine: niente")
	_ordina(b, Ordini.Ordine.IL_MIO_BERSAGLIO)
	verifica(vede.call({}) and vede.call({"quale": "MY TARGET", "contro": "davanti", "chi": "rosso"}), "MY TARGET contro quello davanti")
	verifica(not vede.call({"quale": "ATTACK"}) and not vede.call({"contro": ["vicini"]}), "né un altro ordine né un altro bersaglio")
	for a: Mezzo in b.mezzi_di(&"davanti"):
		a.vivo = false
	verifica(not vede.call({"contro": "davanti"}), "chi non c'è più non è un bersaglio")
	b.gruppi[&"rosso"].assegna({"tipo": "segui", "capo": "giocatore"}, b.passo_n)
	verifica(not vede.call({}), "un compito della missione cancella l'ordine")


func prova_chi_attacca_ci_arriva_e_spara() -> void:
	var b: Battaglia = _con_due_nemici()
	b.primo_di(&"vicini").pos = Vector3(900.0, 2900.0, -1000.0)
	_ordina(b, Ordini.Ordine.ATTACCA)
	var spari: Array[Evento] = _vola(b, 80.0).filter(func(e: Evento) -> bool: return e.tipo == Evento.Tipo.SPARO and b.gruppo_di(e.chi) == &"rosso")
	verifica(spari.size() > 0, "l'ordine d'attacco finisce con i gregari che sparano (%d raffiche)" % spari.size())


func prova_la_missione_puo_dire_di_no() -> void:
	var g: Dictionary = _gruppo("rosso", "f4f", "usa", 1, [60, 3000, 60], 0, {"tipo": "segui", "capo": "giocatore"}, {"obbedisce": false})
	var b: Battaglia = _apri(_missione([g]))
	uguale(b.gregari_in_ascolto(), 0, "chi comanda non prende ordini")
	verifica(not Ordini.dai(b, Ordini.Ordine.ATTACCA), "e l'ordine non parte")


## chi riceve un ordine risponde: il più vicino, con due frasi a turno. Un ordine che nessuno sente lo dice il pilota
func prova_la_radio_risponde() -> void:
	var b: Battaglia = _con_due_nemici()
	var dette: Array[String] = []
	for o: Ordini.Ordine in [Ordini.Ordine.COPRIMI, Ordini.Ordine.COPRIMI, Ordini.Ordine.A_CASA, Ordini.Ordine.ATTACCA]:
		b.eventi.clear()
		_ordina(b, o)
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.RADIO and String(e.nome).begins_with("comune."):
				dette.append(String(e.nome))
				uguale(e.chi, b.giocatore.id if dette.size() == 4 else b.primo_di(&"rosso").id, "chi parla nella risposta %d" % dette.size())
	uguale(dette, ["comune.radio.ordine_1", "comune.radio.ordine_1_b", "comune.radio.ordine_6", "comune.radio.nessuno_risponde_b"] as Array[String], "le risposte")
	for d: String in dette:
		verifica(Campagna.testo(StringName(d), &"it") != d and Campagna.testo(StringName(d), &"it") != "", d + " ha il suo testo")


func prova_senza_bersaglio_davanti_non_risponde_a_vanvera() -> void:
	var b: Battaglia = _con_due_nemici()
	for id: StringName in [&"davanti", &"vicini"]:
		for a: Mezzo in b.mezzi_di(id):
			a.pos = Vector3(0.0, 3000.0, 3000.0)
	_ordina(b, Ordini.Ordine.IL_MIO_BERSAGLIO)
	verifica(b.eventi.any(func(e: Evento) -> bool: return e.tipo == Evento.Tipo.RADIO and e.nome == &"comune.radio.niente_bersaglio"), "chi ha sentito dice che non vede nessuno")
	verifica(not b.eventi.any(func(e: Evento) -> bool: return e.tipo == Evento.Tipo.RADIO and String(e.nome).begins_with("comune.radio.ordine")), "e non finge di obbedire")
