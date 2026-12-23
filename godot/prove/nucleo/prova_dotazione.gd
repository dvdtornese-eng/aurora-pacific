extends "res://prove/nucleo/base_battaglia.gd"
## I potenziamenti di chi gioca (nucleo/dotazione.gd): cambiano i suoi numeri, non quelli degli altri, e restano dopo una riparazione.


func _con(dotazione: Dictionary) -> Battaglia:
	var m: Dictionary = _missione([_gruppo("amico", "f6f", "usa", 1, [200, 3000, 0], 0, {"tipo": "vola", "punti": [[0, -9000]]})])
	m["senza_danni"] = true
	if not dotazione.is_empty():
		m["giocatore"]["dotazione"] = dotazione
	return _apri(m)


func prova_cambiano_solo_chi_gioca() -> void:
	var serie: Battaglia = _con({})
	var meglio: Battaglia = _con({"danno": 1.22, "fuoco": 1.8, "corazza": 0.72, "perdite": 0.55, "bombe": 1.3, "razzi": 1.45, "tracce": 0, "spinta": 1.08})
	var a: Danni = serie.giocatore.danni as Danni
	var b: Danni = meglio.giocatore.danni as Danni
	var prima: Armi.Arma = a.armamento.gruppi[0].arma
	var dopo: Armi.Arma = b.armamento.gruppi[0].arma
	vicino(dopo.danno, prima.danno * 1.22, 0.001, "danno")
	vicino(dopo.p_incendio, prima.p_incendio * 1.8, 0.00001, "incendi")
	vicino(dopo.cadenza_simulata, prima.cadenza_simulata, 0.01, "la cadenza resta")
	uguale(dopo.tracciante_ogni, 0, "senza traccianti")
	verifica(prima.tracciante_ogni > 0, "di serie i traccianti ci sono")
	vicino(b.sconto, a.sconto * 0.72, 0.001, "corazza")
	vicino(b.tenuta, 0.55, 0.001, "serbatoio")
	uguale([meglio.giocatore.potenza_bombe, meglio.giocatore.potenza_razzi], [1.3, 1.45], "ordigni")
	var suo: Aereo = meglio.gruppi[&"amico"].membri[0]
	vicino((suo.danni as Danni).armamento.gruppi[0].arma.danno, (serie.gruppi[&"amico"].membri[0].danni as Danni).armamento.gruppi[0].arma.danno, 0.0001, "il gregario resta di serie")


func prova_la_riparazione_tiene_potenziamenti_e_prova() -> void:
	var b: Battaglia = _con({"danno": 1.22, "corazza": 0.72})
	var prima: Danni = b.giocatore.danni as Danni
	var sconto: float = prima.sconto
	var danno: float = prima.armamento.gruppi[0].arma.danno
	verifica(prima.intoccabile, "in prova non si rompe")
	b.ripara(&"giocatore")
	var dopo: Danni = b.giocatore.danni as Danni
	verifica(dopo != prima, "riparato")
	verifica(dopo.intoccabile, "e in prova resta così anche dopo")
	vicino(dopo.sconto, sconto, 0.0001, "la corazza si conta una volta sola")
	vicino(dopo.armamento.gruppi[0].arma.danno, danno, 0.0001, "le armi migliori restano")


func prova_stessi_dati_stessa_partita() -> void:
	var a: Battaglia = _con({"danno": 1.22, "spinta": 1.08, "fuoco": 1.8})
	var b: Battaglia = _con({"danno": 1.22, "spinta": 1.08, "fuoco": 1.8})
	_vola(a, 3.0)
	_vola(b, 3.0)
	uguale(_impronta(a), _impronta(b), "ripetibile")
