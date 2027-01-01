extends "res://prove/nucleo/base_battaglia.gd"
## Battaglia aperta: le grandi formazioni di bombardieri. La prima si vede entro il primo minuto, poi una ogni cinque minuti, una parte per
## volta; entrano da un bordo, attraversano tutta la zona ed escono dal bordo opposto; sono vere, sparano e si abbattono; non tolgono posto ai caccia.

const SI_VEDE_A: float = 2500.0        ## m
const MINUTO: float = 60.0


func _battaglia(aereo: String) -> Battaglia:
	var m: Dictionary = Modi.missione(&"atollo", {"aereo": aereo, "seme": 5})
	m["senza_danni"] = true
	return _apri(m, 5)


func _avanti(b: Battaglia) -> void:
	b.eventi.clear()
	b.passo(ComandiVolo.new())
	b.passo_n += 1


func prova_la_strada_va_da_bordo_a_bordo() -> void:
	var c: Vector3 = Vector3(-4300.0, 0.0, -5200.0)
	for chi: Vector3 in [c, c + Vector3(9000.0, 900.0, 4000.0), c + Vector3(-13000.0, 300.0, 0.0)]:
		for gradi: float in [95.0, 142.0, 265.0, 322.0]:
			var via: PackedVector3Array = Ondate.traversata(c, 14000.0, chi, Campagna.verso(gradi), 500.0)
			for k: int in [0, 2]:
				vicino(Compiti.piano(via[k], c), 14000.0 * Ondate.BORDO, 1.0, "comincia e finisce al bordo")
			verifica((via[2] - via[0]).normalized().dot(Campagna.verso(gradi)) > 0.999, "tutta dritta")
			verifica(Compiti.piano(via[0], via[2]) > 14000.0, "attraversa la zona (%.0f m)" % Compiti.piano(via[0], via[2]))


func prova_la_prima_si_vede_entro_un_minuto() -> void:
	for v: Array in [["f4u", &"grandi_giappone", Mezzo.GIAPPONE], ["a6m", &"grandi_usa", Mezzo.USA]]:
		var b: Battaglia = _battaglia(v[0])
		_avanti(b)
		var g: GruppoMissione = b.gruppi[v[1]]
		uguale(g.squadra, v[2], "la prima è dei nemici")
		verifica(g.vivi() >= 11 and g.vivi() <= 14, "metà delle grandi ondate di prima (%d)" % g.vivi())
		uguale(b.infinita.in_aria(b), b.aerei.filter(func(a: Aereo) -> bool: return a.vivo and not a.modello is Rullaggio).size() - g.vivi(), "non tolgono il posto ai caccia")
		var vicini: float = INF
		var larga: float = 0.0
		var spari: Dictionary[int, bool] = {}
		while b.secondi() < MINUTO:
			if b.secondi() > 40.0:                  # chi gioca si mette in coda alla formazione, a 500 m dall'ultimo
				var ultimo: Aereo = g.membri[g.membri.size() - 1]
				b.giocatore.metti(ultimo.pos - ultimo.avanti() * 500.0, ultimo.avanti(), ultimo.tas)
				(b.giocatore.modello as VoloArcade).inizia(b.giocatore)
			_avanti(b)
			for e: Evento in b.eventi:
				if e.tipo == Evento.Tipo.SPARO and b.gruppo_di(e.chi) == g.nome:
					spari[e.chi] = true
			var capo: Aereo = b.primo_di(g.nome)
			if b.secondi() < 40.0:
				vicini = minf(vicini, capo.pos.distance_to(b.giocatore.pos))
			var lontani: Array = g.membri.filter(func(a: Aereo) -> bool: return a.vivo).map(func(a: Aereo) -> float: return a.pos.distance_to(capo.pos))
			lontani.sort()
			larga = lontani[lontani.size() * 8 / 10]        # chi è stato colpito può restare indietro
		nota("%s: %d in volo, a %.0f m da chi gioca, quasi tutti entro %.0f m dal capo, %d hanno sparato" % [g.membri[0].tipo, g.vivi(), vicini, larga, spari.size()])
		verifica(vicini < SI_VEDE_A, "entro quaranta secondi ci passano davanti (%.0f m)" % vicini)
		verifica(spari.size() >= g.vivi() / 2, "a chi si avvicina spara tutta la formazione (%d aerei)" % spari.size())
		verifica(larga < 1500.0, "in formazione (%.0f m)" % larga)


func prova_poi_una_ogni_cinque_minuti() -> void:
	var b: Battaglia = _battaglia("f4u")
	_avanti(b)
	var o: Ondate = b.infinita.ondate
	vicino(o._traversata_a, 300.0, 2.0, "la seconda dopo cinque minuti")
	o._traversata_a = 3.0
	b.fatica = true                              # e se il dispositivo rallenta sono meno
	while b.secondi() < 6.0:
		_avanti(b)
	var g: GruppoMissione = b.gruppi[&"grandi_usa"]
	verifica(g.in_volo and g.vivi() >= 7 and g.vivi() <= 8, "ed è dell'altra parte, in otto se il dispositivo rallenta (%d)" % g.vivi())
	vicino(Compiti.piano(b.primo_di(g.nome).pos, b._centro), b._raggio * Ondate.BORDO, 500.0, "compare al bordo")
	verifica(Riserve.fuori_vista(b, b.primo_di(g.nome).pos, Riserve.LONTANO_ARIA), "dove chi gioca non la vede comparire")
	# arrivata in fondo sparisce tutta
	var fine: Array = g.compito["punti"][0]
	var dir: Vector3 = b.primo_di(g.nome).vel.normalized()
	Riserve.metti(b, g.nome, Vector3(fine[0], fine[1], fine[2]) - dir * 600.0, dir)
	var da: float = b.secondi()
	while b.secondi() < da + 60.0 and not Riserve.pronto(b, g.nome):
		_avanti(b)
	verifica(Riserve.pronto(b, g.nome), "e sparisce al bordo opposto (%d ancora in volo)" % g.attivi())
