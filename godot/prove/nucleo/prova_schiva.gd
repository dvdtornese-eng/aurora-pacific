extends Prova
## «Nemici con un cervello proprio» (Davide, 18/12): chi va per il suo compito non vola diritto con un nemico in coda o
## sotto i colpi, e un caccia che rientra si difende. Nel tiro finale (siluro, picchiata) invece la rotta si tiene.


func _partita() -> Battaglia:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op2-m4"), 3)
	return b


func _nemico(b: Battaglia) -> Aereo:
	for a: Aereo in b.aerei:
		if a.vivo and a.squadra != b.giocatore.squadra and a.pilota != null:
			return a
	return null


## di quanti gradi al massimo si scosta dalla rotta, in tre secondi
func _scarto(b: Battaglia, a: Aereo) -> float:
	var massimo: float = 0.0
	for i: int in 180:
		b.passo_n += 1
		a.intento.dir = Vector3.FORWARD
		Compiti._schiva(b, a)
		massimo = maxf(massimo, rad_to_deg(a.intento.dir.angle_to(Vector3.FORWARD)))
	return massimo


func prova_sotto_tiro_si_scansa_e_da_solo_no() -> void:
	var b: Battaglia = _partita()
	var a: Aereo = _nemico(b)
	b.giocatore.pos = a.pos + Vector3(9000.0, 0.0, 0.0)
	verifica(_scarto(b, a) < 0.1, "senza nessuno intorno tiene la rotta")
	(a.pilota as PilotaIA).colpito(b.giocatore.id)
	var s: float = _scarto(b, a)
	verifica(s > 8.0 and s < 25.0, "colpito serpeggia: %.1f gradi" % s)


func prova_con_un_nemico_in_coda_si_scansa() -> void:
	var b: Battaglia = _partita()
	var a: Aereo = _nemico(b)
	a.vel = Vector3(0.0, 0.0, -90.0)
	b.giocatore.vel = a.vel
	b.giocatore.pos = a.pos + Vector3(0.0, 0.0, 200.0)
	verifica(Compiti._in_coda(b, a), "duecento metri dietro, e lo punta")
	verifica(_scarto(b, a) > 8.0, "con un nemico in coda serpeggia")


func prova_un_caccia_che_rientra_si_difende() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op3-g1"), 3)
	var g: GruppoMissione = null
	for x: GruppoMissione in b.elenco:
		if x.squadra != b.giocatore.squadra and x.ruolo == &"caccia" and x.in_volo:
			g = x
			break
	verifica(g != null, "serve un gruppo di caccia nemici in volo")
	if g == null:
		return
	var capo: Aereo = g.sq.capo
	capo.vel = Vector3(0.0, 0.0, -90.0)
	b.giocatore.vel = capo.vel
	b.giocatore.pos = capo.pos + Vector3(0.0, 0.0, 200.0)
	for i: int in 20:
		b.passo_n += 1
		Compiti._rientra(b, g, capo.pos + Vector3(0.0, 0.0, -20000.0))
	uguale(g.sq.libero[0], 1, "con qualcuno in coda lascia la formazione e decide da sé")
