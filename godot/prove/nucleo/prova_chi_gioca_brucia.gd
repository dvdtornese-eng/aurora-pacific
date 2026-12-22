extends "res://prove/nucleo/base_battaglia.gd"
## Il difetto (22/12, op9-g2): un colpo accende un serbatoio e otto secondi dopo si è morti, senza niente da fare: nel volo arcade i
## 145 m/s che soffocano la fiamma non si raggiungono. Chi gioca ha il tempo di accorgersene, e picchiando la spegne.
## E nessuna parte passa da sana a persa in una raffica sola.


func _accesa(quota: float, difficolta: String = "medio") -> Battaglia:
	var m: Dictionary = _missione([])
	m["giocatore"]["tipo"] = "a6m"
	m["giocatore"]["pos"] = [0, quota, 0]
	m["difficolta"] = difficolta
	var b: Battaglia = _apri(m)
	_accendi(b, b.giocatore)
	return b


func _accendi(b: Battaglia, a: Aereo) -> void:
	var d: Danni = a.danni as Danni
	d.colpi_presi = 1
	d._accendi(a, d.sagoma.trova(Sagome.Parte.SERBATOIO, 1), 0.3, b._ev)


## secondi prima che l'aereo sia perduto, volando dritto
func _regge(b: Battaglia, a: Aereo) -> float:
	while (a.danni as Danni).stato == Danni.Stato.VOLA and b.secondi() < 60.0:
		_vola(b, 0.5)
	return b.secondi()


func prova_c_e_il_tempo_di_accorgersene() -> void:
	var quanto: Dictionary[String, float] = {}
	for d: String in ["facile", "medio", "difficile"]:
		var b: Battaglia = _accesa(3000.0, d)
		quanto[d] = _regge(b, b.giocatore)
	nota("serbatoio acceso su uno Zero, volando dritto: perduto dopo %s s" % quanto)
	verifica(quanto["medio"] >= 14.0 and quanto["medio"] < 40.0, "medio: né un attimo né per sempre (%.1f s)" % quanto["medio"])
	verifica(quanto["facile"] > quanto["medio"] and quanto["medio"] > quanto["difficile"], "più è difficile, prima si cade")


func prova_picchiando_si_spegne_anche_da_trecento_metri() -> void:
	for quota: float in [2000.0, 300.0]:
		var b: Battaglia = _accesa(quota)
		var d: Danni = b.giocatore.danni as Danni
		var giu: ComandiVolo = ComandiVolo.new()
		var su: ComandiVolo = ComandiVolo.new()
		giu.beccheggio = -1.0
		su.beccheggio = 1.0
		var spenta: float = -1.0
		var basso: float = quota
		while b.secondi() < 14.0:
			b.eventi.clear()
			b.passo(giu if d.fuoco > 0.0 and b.giocatore.vel.y > -45.0 else (su if d.fuoco <= 0.0 and b.giocatore.vel.y < 0.0 else ComandiVolo.new()))
			b.passo_n += 1
			basso = minf(basso, b.giocatore.pos.y)
			if spenta < 0.0 and d.fuoco <= 0.0:
				spenta = b.secondi()
		nota("da %.0f m: spenta dopo %.1f s, il punto più basso a %.0f m" % [quota, spenta, basso])
		verifica(spenta > 0.0 and spenta < 6.0, "la picchiata spegne la fiamma (%.1f s)" % spenta)
		verifica(b.giocatore.vivo and d.stato == Danni.Stato.VOLA and basso > 40.0, "e ci si rialza (il punto più basso a %.0f m)" % basso)


func prova_il_nemico_brucia_come_prima() -> void:
	var b: Battaglia = _apri(_missione([_gruppo("lepre", "a6m", "giappone", 1, [4000, 3000, 4000], 0, {"tipo": "rotta", "punti": [[4000, 3000, -30000]]})]))
	var a: Aereo = b.primo_di(&"lepre")
	_accendi(b, a)
	var t: float = _regge(b, a)
	verifica(t < 9.5, "al nemico non si regala niente (%.1f s)" % t)


## una raffica addosso all'ala; vero se l'ala c'è ancora
func _raffica(b: Battaglia, a: Aereo) -> bool:
	var d: Danni = a.danni as Danni
	var i: int = d.sagoma.trova(Sagome.Parte.ALA_RADICE, 1)
	d.colpi_presi += 1
	for n: int in 30:
		d._ferisci_parte(a, i, 60.0, Vector3.FORWARD, Armi.new().arma(&"tipo99_1"), 1.0, 1.0, b._ev, b.caso)
	d.aggiorna(a, b._ev)
	return d.integ[i] > 0.0


func prova_un_ala_non_se_ne_va_senza_avviso() -> void:
	var b: Battaglia = _apri(_missione([_gruppo("lepre", "f4f", "usa", 1, [4000, 3000, 4000], 0, {"tipo": "rotta", "punti": [[4000, 3000, -30000]]})]))
	verifica(not _raffica(b, b.primo_di(&"lepre")), "al nemico una raffica così porta via l'ala")
	verifica(_raffica(b, b.giocatore), "chi gioca resta appeso a un filo")
	_vola(b, 1.0)
	verifica(_raffica(b, b.giocatore) and (b.giocatore.danni as Danni).stato == Danni.Stato.VOLA, "ha il tempo di schivare")
	var c: Battaglia = b.istantanea() as Battaglia
	verifica(c != null and (c.giocatore.danni as Danni)._respiro == (b.giocatore.danni as Danni)._respiro, "l'avviso passa dall'istantanea")
	_vola(b, 2.5)
	verifica(not _raffica(b, b.giocatore), "chi resta sotto tiro l'ala la perde")
	var m: Dictionary = _missione([])
	m["difficolta"] = "difficile"
	b = _apri(m)
	verifica(not _raffica(b, b.giocatore), "su difficile nessun avviso")
