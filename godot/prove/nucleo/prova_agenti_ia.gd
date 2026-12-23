extends "res://prove/nucleo/base_battaglia.gd"
## Gli aerei che vivono per conto loro (`Mezzo.agente`): non cercano ciò che la missione chiede a chi gioca, quelli nemici non si accalcano
## su di lui oltre il limite, e da lontano ragionano più di rado senza smettere di combattere.


func _scena(dist_bombardieri: float = 1500.0) -> Battaglia:
	var m: Dictionary = _missione([
			_gruppo("amici", "f4f", "usa", 3, [0, 3000, -600], 0, {"tipo": "pattuglia", "centro": "qui", "raggio_m": 3000, "ingaggia_m": 6000}),
			_gruppo("bombe", "g3m", "giappone", 3, [200, 3000, -dist_bombardieri], 180, {"tipo": "rotta", "punti": [[200, 3000, 20000]]}),
			_gruppo("zeri", "a6m", "giappone", 2, [-300, 3200, -dist_bombardieri], 180, {"tipo": "pattuglia", "centro": "qui", "raggio_m": 3000, "ingaggia_m": 6000})],
			{"punti": {"qui": [0, 3000, -900]}, "esito": {"vittoria": {"se": {"tipo": "vivi", "gruppo": "bombe", "al_massimo": 0}, "attesa_s": 5}, "sconfitta": {"se": {"tipo": "vivi", "gruppo": "giocatore", "al_massimo": 0}, "attesa_s": 3}}})
	var b: Battaglia = _apri(m)
	for a: Aereo in b.in_scena(&"amici"):
		a.agente = true
	return b


func prova_gli_agenti_non_toccano_i_bersagli_della_missione() -> void:
	var b: Battaglia = _scena()
	verifica(b.in_scena(&"bombe").all(func(a: Aereo) -> bool: return a.riservato), "i bombardieri da abbattere sono riservati")
	verifica(b.in_scena(&"zeri").all(func(a: Aereo) -> bool: return not a.riservato), "gli Zero di scorta no")
	var scelti: int = 0
	var su_zeri: int = 0
	for i: int in 40 * 60:
		_vola(b, DT_PROVA)
		for a: Aereo in b.in_scena(&"amici"):
			var id: int = (a.pilota as PilotaIA).bersaglio_corrente
			for o: Aereo in b.in_scena(&"bombe"):
				scelti += 1 if o.id == id else 0
			for o: Aereo in b.in_scena(&"zeri"):
				su_zeri += 1 if o.id == id else 0
	uguale(scelti, 0, "nessun agente amico punta un bombardiere")
	verifica(su_zeri > 60, "ma combattono gli Zero (%d passi)" % su_zeri)


const DT_PROVA: float = 1.0 / 60.0


func prova_i_nemici_agenti_rispettano_il_turno() -> void:
	var b: Battaglia = _scena(900.0)
	for a: Aereo in b.in_scena(&"zeri") + b.in_scena(&"bombe"):
		a.agente = true
	var troppi: int = 0
	for i: int in 30 * 60:
		_vola(b, DT_PROVA)
		if i % 60 == 0 and i > 120:
			var liberi: int = 0
			for a: Aereo in b.aerei:
				if a.vivo and a.squadra != b.giocatore.squadra and a.pilota != null and (a.pilota as PilotaIA).libero and (a.pilota as PilotaIA).vietato != b.giocatore.id:
					liberi += 1
			troppi = maxi(troppi, liberi)
	verifica(troppi <= 2, "mai più di due addosso a chi gioca, agenti compresi (%d)" % troppi)


func prova_da_lontano_ragionano_piu_di_rado_ma_volano_e_sono_ripetibili() -> void:
	var impronte: Array[int] = []
	for giro: int in 2:
		var b: Battaglia = _scena()
		for a: Aereo in b.aerei:
			if a != b.giocatore:
				a.agente = true
		b.giocatore.metti(Vector3(-12000.0, 4000.0, 8000.0), Vector3.FORWARD, 90.0)
		for i: int in 20 * 60:
			_vola(b, DT_PROVA)
		verifica(b.in_scena(&"amici").all(func(a: Aereo) -> bool: return a.pos.y > 500.0), "nessuno finisce in mare ragionando di rado")
		impronte.append(_impronta(b))
	uguale(impronte[0], impronte[1], "stessa battaglia due volte: identica")
