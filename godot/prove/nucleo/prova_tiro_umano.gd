extends Prova
## Davide, 25/12: «il tiro di navi e terra verso l'aereo un po' più impreciso, più umano»


func _partita() -> Battaglia:
	var m: Dictionary = Campagna.missione(&"op3-s1").duplicate(true)
	m["senza_danni"] = true
	var b: Battaglia = Battaglia.new()
	b.prepara(m, 3)
	return b


## scarto in radianti fra dove va il colpo e dove andrebbe un tiratore perfetto
func _scarto(b: Battaglia, e: Evento, a: Aereo) -> float:
	var w: Armi.Arma = b.armi.arma(e.nome)
	return e.verso.angle_to(FuocoDiBordo.mira_tesa(e.pos, a.pos, a.vel, w.velocita))


## il fuoco che si vede: i colpi non sono tutti sul punto giusto, e la raffica parte larga e si avvicina
func prova_di_scena_impreciso_e_corregge() -> void:
	var b: Battaglia = _partita()
	for x: Batteria in b.batterie:
		x.accesa = true
	var nave: Nave = null
	for n: Nave in b.navi:
		if n.squadra != b.giocatore.squadra and n.classe != &"trasporto" and (nave == null or n.pos.x > nave.pos.x):
			nave = n
	b.giocatore.vel = Vector3(0.0, 0.0, -110.0)
	var larghi: int = 0
	var tutti: int = 0
	for i: int in int(5.0 / Partita.DT):
		b.giocatore.pos = nave.pos + Vector3(600.0, 250.0, 0.0)
		b.eventi.clear()
		b.fuoco_bordo.passo(Partita.DT, b)
		b.passo_n += 1
		for e: Evento in b.eventi:
			if e.tipo == Evento.Tipo.SPARO and e.forza > 0.0:
				tutti += 1
				larghi += int(_scarto(b, e, b.giocatore) > 0.025)
	verifica(tutti > 100 and larghi * 100 >= tutti * 30, "molti colpi passano larghi (%d su %d)" % [larghi, tutti])
	verifica(larghi * 100 <= tutti * 85, "ma non tutti: ogni tanto ci va vicino (%d su %d)" % [larghi, tutti])


## la mitragliera vera: verso chi gioca sbaglia e poi corregge; verso gli altri tira come prima
func prova_mitragliera_vera() -> void:
	var b: Battaglia = _partita()
	var io: Aereo = b.giocatore
	var altro: Aereo = null
	for a: Aereo in b.aerei:
		if a != io and a.vivo:
			altro = a
	var x: Batteria = null
	for y: Batteria in b.batterie:
		if Batteria.MITRAGLIERE.has(y.arma) and y.squadra != io.squadra:
			x = y
	verifica(x != null and altro != null, "c'è una mitragliera nemica e un secondo aereo")
	for a: Aereo in [io, altro]:
		var primi: float = 0.0
		var ultimi: float = 0.0
		var peggio: float = 0.0
		var quanti: int = 0
		for raffica: int in 24:
			for colpo: int in 18:
				b.eventi.clear()
				a.pos = x.pos + Vector3(700.0, 400.0, 0.0)
				a.vel = Vector3(0.0, 0.0, -110.0)
				x._mitraglia(a, b)
				for e: Evento in b.eventi:
					if e.tipo != Evento.Tipo.SPARO:
						continue
					var w: Armi.Arma = b.armi.arma(e.nome)
					var s: float = e.verso.angle_to(Armi.versore_di_tiro(e.pos, a.pos, a.vel, Vector3.ZERO, w))
					peggio = maxf(peggio, s)
					quanti += 1
					if colpo < 4:
						primi += s
					elif colpo >= 14:
						ultimi += s
		if a == io:
			verifica(primi > ultimi * 1.15, "la raffica parte larga e si corregge (%.3f poi %.3f rad)" % [primi / 96.0, ultimi / 96.0])
		else:
			verifica(peggio <= 0.012 + 0.03 * (1.0 - x.efficacia) + 0.002, "agli altri aerei tira come prima (%.3f rad al più)" % peggio)
