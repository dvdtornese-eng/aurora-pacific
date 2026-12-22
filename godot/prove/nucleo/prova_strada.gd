extends "res://prove/nucleo/base_battaglia.gd"
## I tratti vuoti passano in fretta (Strada). Il difetto (22/12): rigiocando tutte le missioni metà del tempo si volava dritti senza niente
## intorno, fino a due minuti e mezzo di fila. E ciò che non deve cambiare: la formazione, la velocità dell'aereo, chi combatte.


func _con(nemico_a: float, altri: Array = []) -> Battaglia:
	var gruppi: Array = [_gruppo("val", "d3a", "giappone", 1, [0, 1500, -nemico_a], 180, {"tipo": "pattuglia", "centro": "la", "raggio_m": 500, "ingaggia_m": 0})]
	gruppi.append(_gruppo("due", "f4f", "usa", 1, [80, 1500, 60], 0, {"tipo": "segui", "capo": "giocatore", "scarto": [80, 60, 0]}))
	gruppi.append_array(altri)
	var m: Dictionary = _missione(gruppi, {"punti": {"la": [0, 1500, -nemico_a]}})
	m["giocatore"]["pos"] = [0, 1500, 0]
	return _apri(m)


func _avanti(b: Battaglia, secondi: float, a_dito: bool = true) -> void:
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = a_dito
	for i: int in int(secondi * 60.0):
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1


func prova_il_vuoto_passa_in_fretta() -> void:
	var b: Battaglia = _con(16000.0)
	_avanti(b, 14.0)
	var da: Vector3 = b.giocatore.pos
	var due: Vector3 = b.primo_di(&"due").pos - da
	_avanti(b, 20.0)
	var fatta: float = Compiti.piano(b.giocatore.pos, da)
	nota("in 20 s %.0f m a %.0f m/s" % [fatta, b.giocatore.vel.length()])
	verifica(fatta > b.giocatore.vel.length() * 20.0 * 2.2, "verso una meta lontana si fa più del doppio della strada (%.0f m)" % fatta)
	verifica(b.giocatore.vel.length() < 140.0, "ma l'aereo vola come prima")
	verifica((b.primo_di(&"due").pos - b.giocatore.pos).distance_to(due) < 90.0, "e il gregario resta dov'era")


func prova_col_nemico_vicino_si_vola_al_passo_di_sempre() -> void:
	var b: Battaglia = _con(9000.0)
	var peggio: float = 0.0
	var corsa: float = 1.0
	for i: int in 80:
		_avanti(b, 0.5)
		corsa = maxf(corsa, b.strada.quanto)
		if Compiti.piano(b.primo_di(&"val").pos if b.primo_di(&"val") != null else Vector3.ZERO, b.giocatore.pos) < Strada.CALMA - 700.0:
			peggio = maxf(peggio, b.strada.quanto)
	verifica(corsa > 2.0, "prima si corre (%.1f)" % corsa)
	uguale(peggio, 1.0, "quando il nemico è a tiro d'occhio non più")


func prova_quando_non_si_corre() -> void:
	var b: Battaglia = _con(16000.0)
	_avanti(b, 20.0, false)
	uguale(b.strada.quanto, 1.0, "chi vola con la tastiera")
	var scorta: Array = [_gruppo("amici", "b17", "usa", 1, [400, 1500, -300], 0, {"tipo": "rotta", "punti": [[400, 1500, -20000]]}, {"ruolo": "bombardiere"})]
	b = _con(16000.0, scorta)
	_avanti(b, 14.0)
	uguale(b.strada.quanto, 1.0, "chi ha un amico da accompagnare lì accanto")
	b = _con(16000.0)
	b.giocatore.metti(Vector3(0.0, 1500.0, 0.0), Vector3(0.0, 0.0, 1.0), 90.0)
	(b.giocatore.modello as VoloArcade).inizia(b.giocatore)
	_avanti(b, 14.0)
	uguale(b.strada.quanto, 1.0, "chi se ne va dalla parte sbagliata")


func prova_due_partite_uguali() -> void:
	var a: Battaglia = _con(12000.0)
	var b: Battaglia = _con(12000.0)
	_avanti(a, 40.0)
	_avanti(b, 40.0)
	uguale(_impronta(a), _impronta(b), "stesso seme e stessi comandi, stessa partita")
