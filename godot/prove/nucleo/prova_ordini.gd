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
