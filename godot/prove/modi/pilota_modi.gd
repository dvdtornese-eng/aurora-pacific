class_name PilotaModi
extends PilotaFinto
## Chi gioca un volo libero nelle prove: guarda i segni come farebbe una persona. Prima chi porta bombe o siluri, poi gli altri che hanno
## ancora qualcosa da fare; chi scappa lo lascia andare, e quando si allontana troppo torna indietro.

const TROPPO_LONTANO: float = 4000.0      ## m dal bordo dell'area

var _torna: bool = false


func decidi(b: Battaglia) -> ComandiVolo:
	if nave == &"" and b.giocatore.carico_rimasto > 0 and b.per_nave.has(ModoLibera.LORO):
		nave = StringName(ModoLibera.LORO)
	var centro: Vector3 = b._centro
	var lontano: float = b._raggio - Compiti.piano(b.giocatore.pos, centro)
	_torna = lontano < TROPPO_LONTANO + (1500.0 if _torna else 0.0)
	if _torna and b.giocatore.vivo and bravura > 0.0:
		comandi.azzera()
		return _in_piano(b, b.giocatore, comandi, centro, maxf(b.giocatore.pos.y, 600.0))
	return super.decidi(b)


func _scegli(b: Battaglia) -> Aereo:
	var io: Aereo = b.giocatore
	var scelto: Aereo = null
	var meglio: float = INF
	for g: GruppoMissione in b.elenco:
		if g.squadra == io.squadra or not g.in_volo or g.attivi() == 0:
			continue
		for a: Aereo in b.in_scena(g.nome):
			var d: float = (a.pos - io.pos).length() * (0.45 if g.ruolo != &"caccia" else 1.0)
			if d < meglio:
				meglio = d
				scelto = a
	return scelto
