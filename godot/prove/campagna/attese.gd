extends RefCounted
## Quanto si aspetta in una missione, giocata dal pilota di prova (bravura 0,5, seme 1) col filmato d'apertura: quando arriva il primo
## nemico entro 2500 m, il tratto più lungo senza, quando scattano gli inneschi e quando finisce. Il pilota non ha la «strada» del telefono:
## i secondi sono suoi, si confrontano fra loro; la mano da telefono si misura con strumenti/collaudi/giro.sh.


static func misura(id: StringName) -> Dictionary:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(id).duplicate(true), 1)
	var chi: PilotaFinto = PilotaMissione.per(id, 1)
	chi.bravura = 0.5
	var apertura: float = Campagna.missione(id).get("apertura_s", 0.0)
	var primo: float = INF
	var da: float = -1.0
	var vuoto: float = 0.0
	var quando: Dictionary = {}                   # innesco -> secondo in cui è scattato
	while not b.finita and b.secondi() < 600.0:
		b.eventi.clear()
		var c: ComandiVolo = ComandiVolo.new()
		if b.secondi() < apertura:                   # durante il filmato l'aereo va dritto
			b.tieni_dritto(c)
		else:
			c = chi.decidi(b)
		b.passo(c)
		b.passo_n += 1
		var nemici: Array = (b.aerei as Array) + (b.navi as Array)
		if nemici.any(func(x: Mezzo) -> bool: return x.vivo and x.squadra != b.giocatore.squadra and x.pos.distance_to(b.giocatore.pos) <= 2500.0):
			primo = minf(primo, b.secondi())
			da = -1.0
		elif b.secondi() >= apertura:
			if da < 0.0:
				da = b.secondi()
			vuoto = maxf(vuoto, b.secondi() - da)
		for k: StringName in b.storia.scattati:
			if not quando.has(k):
				quando[k] = b.secondi()
	return {"primo": primo, "vuoto": vuoto, "quando": quando, "fine": b.secondi(), "esito": b.esito}
