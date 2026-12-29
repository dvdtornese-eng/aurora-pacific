extends Prova
## Davide, 23/12: la contraerea arriva solo da armi vere (a terra, sulle navi), e distrutta l'arma il suo fuoco finisce.

var _ferma: ComandiVolo = ComandiVolo.new()


func _midway() -> Battaglia:
	var b := Battaglia.new()
	b.prepara(Modi.missione(&"atollo", {"seme": 7, "aereo": "f6f"}), 3)
	return b


## fa andare la battaglia e dice quanti scoppi di contraerea e quanti colpi di un cannone ci sono stati
func _conta(b: Battaglia, secondi: int) -> Array[int]:
	var scoppi: int = 0
	var colpi: int = 0
	for i: int in secondi * 60:
		b.eventi.clear()
		b.passo(_ferma)
		b.passo_n += 1
		var armi: Dictionary = {}
		for g: Batteria in b.batterie:
			armi[g.id] = true
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.SCOPPIO_FLAK:
				scoppi += 1
			elif e.tipo == Evento.Tipo.SPARO and armi.has(e.chi):
				colpi += 1
	return [scoppi, colpi]


func prova_a_midway_ogni_pezzo_a_terra_è_in_secca_e_si_può_colpire() -> void:
	var b: Battaglia = _midway()
	var a_terra: int = 0
	for g: Batteria in b.batterie:
		if g.a_bordo == null and not g.agente:
			a_terra += 1
			verifica(b.mondo.quota_suolo(g.pos.x, g.pos.z) > 0.5, "«%s» è in acqua" % g.nome)
			verifica(b.installazioni.get(g.nome) == g, "«%s» non si può distruggere" % g.nome)
		else:
			verifica(g.a_bordo != null or g.agente, "«%s» non ha né nave né mezzo" % g.nome)
	verifica(a_terra >= 14, "a terra ci sono %d pezzi" % a_terra)


func prova_distrutte_le_armi_il_cielo_tace() -> void:
	var b: Battaglia = _midway()
	var prima: Array[int] = _conta(b, 150)
	verifica(prima[0] > 0 and prima[1] > 0, "in due minuti e mezzo la contraerea non ha sparato (%d scoppi, %d colpi)" % [prima[0], prima[1]])
	_spegni(b)
	_conta(b, 12)                                  # le granate già in aria finiscono il loro volo
	var dopo: int = 0
	var spari: int = 0
	for i: int in 20:
		_spegni(b)                                 # chi rinasce nel frattempo è un'arma nuova: si distrugge anche quella
		var c: Array[int] = _conta(b, 1)
		dopo += c[0]
		spari += c[1]
	verifica(dopo == 0 and spari == 0, "senza più armi: ancora %d scoppi e %d colpi" % [dopo, spari])


func _spegni(b: Battaglia) -> void:
	for g: Batteria in b.batterie:
		g.vivo = false
	for x: Veicolo in b.schiera.veicoli:
		x.vivo = false


## Nessuno scoppio sotto QUOTA_SCOPPI, da qualunque fonte (pezzi a
## terra e di bordo, fuoco visto delle navi, carri), e chi ci vola sotto non se ne vede fare nessuno addosso
func prova_quasi_a_terra_nessuno_scoppio() -> void:
	for quota: float in [60.0, 500.0]:
		var b: Battaglia = _midway()
		b.sorpresa = false
		for x: Batteria in b.batterie:
			x.accesa = true
		var scoppi: int = 0
		var bassi: int = 0
		var suoi: int = 0
		for i: int in 60 * 60:
			b.eventi.clear()
			b.giocatore.pos = Vector3(-10300.0, quota, -9900.0) if i < 1800 else Vector3(-3000.0, quota, -300.0)     # sul campo nemico, poi sul proprio
			b.giocatore.vel = Vector3(110.0, 0.0, 0.0)
			b.passo(_ferma)
			b.passo_n += 1
			for e: Evento in b.eventi:
				if e.tipo == Evento.Tipo.SCOPPIO_FLAK:
					scoppi += 1
					bassi += int(Batteria.sopra_il_suolo(b.mondo, e.pos) < Batteria.QUOTA_SCOPPI - 0.5)
					suoi += int(e.pos.distance_to(b.giocatore.pos) < 90.0)
		uguale(bassi, 0, "a %d m di quota: nessuno scoppio vicino a terra (%d in tutto)" % [int(quota), scoppi])
		if quota < Batteria.QUOTA_SCOPPI:
			uguale(suoi, 0, "e nessuno addosso a chi vola basso")
		else:
			verifica(scoppi > 20, "più in alto la contraerea c'è (%d)" % scoppi)
