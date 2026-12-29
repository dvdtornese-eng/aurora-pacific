extends "res://prove/nucleo/base_battaglia.gd"
## Il serbatoio e il rifornimento a terra (Davide, 16 e 17/12): consumo per difficoltà, riserva, a secco, sosta sul ponte, mai nel duello.


func _cv() -> Dictionary:
	return {"id": "cv", "tipo": "hornet", "classe": "portaerei", "parte": "usa", "pos": [0, 0, 0], "rotta": 90, "nodi": 25.0,
		"compito": {"tipo": "naviga", "schiva_m": 0}}


func _con_nave(altro: Dictionary = {}) -> Battaglia:
	var m: Dictionary = {"navi": [_cv()]}
	m.merge(altro, true)
	return _apri(_missione([], m))


func _sul_ponte(difficolta: String, altro: Dictionary = {}) -> Battaglia:
	var m: Dictionary = {"navi": [_cv()], "difficolta": difficolta,
		"giocatore": {"tipo": "sbd", "parte": "usa", "ruolo": "picchiatore", "carico": "bomba_500", "sul_ponte": {"nave": "cv", "posto": 0}}}
	m.merge(altro, true)
	return _apri(_missione([], m))


func _dito(b: Battaglia, secondi: float) -> Array[Evento]:
	var tutti: Array[Evento] = []
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = true
	for i: int in int(secondi * 60.0):
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1
		tutti.append_array(b.eventi)
	return tutti


func prova_mai_nel_duello_ne_senza_casa() -> void:
	verifica(_con_nave().benzina.attiva, "con la portaerei dei nostri il serbatoio c'è")
	verifica(not _apri(_missione([])).benzina.attiva, "senza un posto dove scendere non c'è serbatoio")
	# lo dicono le regole che la partita vera si porta dietro, non il suo nome: con quelle il serbatoio non c'è nemmeno vicino a una nave nostra
	for id: StringName in [&"dogfight", &"scuola"]:
		var sue: Dictionary = Modi.missione(id, {"aereo": "f6f", "seme": 1})["regole"]
		verifica(not _con_nave({"id": String(id), "regole": sue}).benzina.attiva, "mai in «%s»" % id)
	for seme: int in [1, 7, 23]:
		var d: Battaglia = _apri(Modi.missione(&"dogfight", {"aereo": "f4u", "seme": seme}), seme)
		verifica(not d.benzina.attiva and d.benzina.da_mostrare() < 0.0, "il duello vero, seme %d: niente benzina" % seme)


func prova_il_pieno_dura_secondo_la_difficolta() -> void:
	var rimasto: Array[float] = []
	for d: String in ["facile", "medio", "difficile"]:
		var b: Battaglia = _con_nave({"difficolta": d})
		_vola(b, 60.0)
		quasi(b.benzina.livello, 1.0 - 1.0 / float(Benzina.MINUTI[d]), 0.002, "un minuto di crociera in " + d)
		rimasto.append(b.benzina.livello)
	verifica(rimasto[0] > rimasto[1] and rimasto[1] > rimasto[2], "più è difficile più si consuma")
	var grande: Dictionary = _missione([], {"navi": [_cv()]})
	grande["giocatore"]["serbatoio"] = 1.5
	var g: Battaglia = _apri(grande)
	_vola(g, 60.0)
	quasi(g.benzina.livello, 1.0 - 1.0 / (14.0 * 1.5), 0.002, "col serbatoio dell'officina dura una volta e mezza")


func prova_riserva_e_a_secco() -> void:
	var b: Battaglia = _con_nave()
	_vola(b, 1.0)
	b.benzina.livello = Benzina.RISERVA + 0.002
	var e: Array[Evento] = _vola(b, 5.0)
	uguale(_quanti(e, Evento.Tipo.RADIO, &"comune.radio.riserva"), 1, "la radio avvisa della riserva una volta")
	var prima: float = b.giocatore.tas
	b.benzina.livello = 0.001
	var turbo: ComandiVolo = ComandiVolo.new()
	turbo.emergenza = true
	var tutti: Array[Evento] = []
	for i: int in 20 * 60:
		b.eventi.clear()
		b.passo(turbo)
		b.passo_n += 1
		tutti.append_array(b.eventi)
	uguale(_quanti(tutti, Evento.Tipo.RADIO, &"comune.radio.secco"), 1, "a secco si sente una volta")
	verifica(not b.giocatore.comandi.emergenza, "a secco niente TURBO")
	verifica(b.giocatore.vivo and b.giocatore.tas < prima * 0.8, "a secco si va piano ma si vola ancora: %.0f m/s, prima %.0f" % [b.giocatore.tas, prima])


func prova_sosta_sul_ponte_per_difficolta() -> void:
	for d: String in ["facile", "medio", "difficile"]:
		var b: Battaglia = _sul_ponte(d)
		var io: Aereo = b.giocatore
		var sosta: float = float(Benzina.SOSTA_S[d])
		var bombe: int = io.carico_rimasto
		b.benzina.livello = 0.1
		io.carico_rimasto = 0
		var e: Array[Evento] = _dito(b, sosta - 0.5)
		verifica(b.benzina.in_servizio() and io.a_terra and Rullaggio.velocita_a_terra(io) < 0.5, "%s: durante il servizio si sta fermi" % d)
		verifica(b.benzina.livello > 0.5 and b.benzina.livello < 1.0, "%s: il serbatoio sale a vista" % d)
		e.append_array(_dito(b, 1.0))
		quasi(b.benzina.livello, 1.0, 0.001, "%s: pieno dopo %.0f s" % [d, sosta])
		uguale(io.carico_rimasto, bombe, "%s: le bombe tornano sotto" % d)
		uguale(_quanti(e, Evento.Tipo.RADIO, &"comune.radio.rifornimento"), 1, d + ": la radio dice che si rifornisce")
		uguale(_quanti(e, Evento.Tipo.RADIO, &"comune.radio.rifornito"), 1, d + ": e che ha finito")
		_dito(b, 40.0)
		verifica(not io.a_terra, "%s: poi il secondo pilota riparte da solo" % d)


func prova_col_pieno_non_si_fa_la_sosta() -> void:
	var b: Battaglia = _sul_ponte("medio")
	var e: Array[Evento] = _dito(b, 2.0)
	verifica(not b.benzina.in_servizio() and _quanti(e, Evento.Tipo.RADIO, &"comune.radio.rifornimento") == 0, "pieno, intero e carico: niente sosta")


func prova_a_dito_si_torna_si_rifornisce_e_si_riparte() -> void:
	var b: Battaglia = _sul_ponte("difficile")
	_dito(b, 45.0)                      # parte e sale
	var io: Aereo = b.giocatore
	verifica(not io.a_terra, "è partito")
	b.benzina.livello = 0.15
	var atterrato: bool = false
	var pieno: bool = false
	var ripartito: bool = false
	var t: int = 0
	while t < 400 and not ripartito:
		if atterrato:
			_dito(b, 1.0)
		else:
			_verso_casa(b, 1.0)
		t += 1
		atterrato = atterrato or io.a_terra
		pieno = pieno or (atterrato and b.benzina.livello > 0.99)
		ripartito = pieno and not io.a_terra
	nota("giro completo in %d s: atterrato %s, pieno %s, ripartito %s" % [t, atterrato, pieno, ripartito])
	verifica(atterrato and pieno and ripartito and io.vivo, "in riserva il secondo pilota torna, rifornisce e riparte")


## il pollice segue la freccia: vira finché il muso guarda la nave, poi lascia fare
func _verso_casa(b: Battaglia, secondi: float) -> void:
	var c: ComandiVolo = ComandiVolo.new()
	c.automatico = true
	for i: int in int(secondi * 60.0):
		var io: Aereo = b.giocatore
		var casa: Vector3 = b.benzina.casa(b).punto(0.0, 0.0) - io.pos
		var storto: float = Vector3(io.vel.x, 0.0, io.vel.z).signed_angle_to(Vector3(casa.x, 0.0, casa.z), Vector3.UP)
		c.rollio = 0.0 if absf(storto) < 0.3 or b.secondo.fase != Secondo.Fase.VOLO else clampf(-storto * 2.0, -1.0, 1.0)
		b.eventi.clear()
		b.passo(c)
		b.passo_n += 1


func quasi(valore: float, atteso: float, scarto: float, messaggio: String) -> void:
	verifica(absf(valore - atteso) <= scarto, "%s: %f invece di %f" % [messaggio, valore, atteso])
