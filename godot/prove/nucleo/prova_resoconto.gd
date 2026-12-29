extends Prova
## Il debriefing mostrava solo il tempo: la partita vera non diceva stelle, abbattuti e colpi. Qui si controlla che li dica giusti.


func prova_una_missione_giocata_ha_il_suo_resoconto() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op3-m1"), 1)
	var pilota: PilotaFinto = PilotaFinto.new()
	var miei: int = 0
	var bombe: int = 0
	var a_segno: int = 0
	var persi: int = 0
	var loro: int = 0
	var visti: Dictionary[int, Mezzo] = {}          # chi cade in mare può sparire nello stesso passo in cui è dato per abbattuto
	while not b.finita and b.passo_n < 60 * 600:
		b.eventi.clear()
		for a: Aereo in b.aerei:
			visti[a.id] = a
		b.passo(pilota.decidi(b))
		b.passo_n += 1
		for e: Evento in b.eventi:
			var m: Mezzo = b.mezzo(e.chi)
			if m == null:
				m = visti.get(e.chi)
			if e.tipo == Evento.Tipo.ABBATTUTO and m.squadra == Mezzo.USA and e.chi != b.giocatore.id:
				persi += 1
			if e.tipo == Evento.Tipo.ABBATTUTO and m.squadra != Mezzo.USA and e.da >= 0 and e.da != b.giocatore.id:
				loro += int(b.mezzo(e.da).squadra == Mezzo.USA and b.mezzo(e.da) is Aereo)
			if e.da != b.giocatore.id or m == null or m.squadra == Mezzo.USA:
				continue
			match e.tipo:
				Evento.Tipo.ABBATTUTO:
					miei += 1
					bombe += int(m.tipo in [&"b5n", &"d3a"])
				Evento.Tipo.COLPO_AEREO:
					a_segno += 1
	var r: Dictionary = b.resoconto()
	nota("%s, %s" % [b.esito, r])
	var amici: Array = r["compagni"]
	uguale(amici.size(), 3, "gli altri tre Wildcat")
	uguale(amici.filter(func(v: Dictionary) -> bool: return not v["vivo"]).size(), persi, "chi di loro non c'è più")
	uguale(amici.reduce(func(n: int, v: Dictionary) -> int: return n + v["abbattuti"], 0), loro, "quanti ne hanno abbattuti loro")
	uguale(b.esito, &"vittoria", "missione vinta")
	verifica(miei > 0 and a_segno > 0, "il pilota di prova ha combattuto")
	uguale(r["abbattuti"], miei, "abbattuti dal giocatore")
	uguale(r["bombardieri"], bombe, "di cui bombardieri")
	uguale(r["colpi_a_segno"], a_segno, "colpi a segno")
	uguale(r["gregari_persi"], persi, "gregari persi")
	uguale(r["stelle"], [true, bombe >= 4, b.salute(&"giocatore") >= 0.5], "stelle come dice la missione")


func prova_le_navi_sono_di_chi_le_affonda() -> void:
	uguale([_affonda(true)["navi"], _affonda(true)["portaerei"]], [1, 1], "una portaerei affondata dal giocatore")
	uguale([_affonda(false)["navi"], _affonda(false)["portaerei"]], [0, 0], "quella affondata dagli altri non è sua")


func _affonda(io: bool) -> Dictionary:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op3-m3"), 1)
	b.per_nave[&"kaga"].resiste = 2
	for i: int in 8:                                  # quanti colpi servono lo dicono le regole in vigore
		if not b.per_nave[&"kaga"].affonda:
			b.colpisci(&"kaga", b.giocatore.id if io else -1)
	verifica(b.per_nave[&"kaga"].affonda, "la Kaga affonda")
	b.passo(ComandiVolo.new())
	return b.resoconto()


func prova_il_volo_libero_non_ha_stelle() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara({}, 1)
	b.passo(ComandiVolo.new())
	verifica(not b.resoconto().has("stelle"), "niente stelle senza missione")
	uguale(b.resoconto()["abbattuti"], 0, "ancora nessuno")


## in picchiata il debriefing diceva «0 abbattuti, 0 colpi»: di una missione con le bombe si contano quelle, partite e arrivate
func prova_le_bombe_partite_e_arrivate() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Campagna.missione(&"op3-m3"), 1)
	var pilota: PilotaFinto = PilotaFinto.new()
	pilota.nave = &"kaga"
	pilota.poi = &"casa"
	var partite: int = 0
	var arrivate: int = 0
	while not b.finita and b.passo_n < 60 * 600:
		b.eventi.clear()
		b.passo(pilota.decidi(b))
		b.passo_n += 1
		for e: Evento in b.eventi:
			partite += int(e.tipo == Evento.Tipo.SGANCIO and e.chi == b.giocatore.id)
			arrivate += int(e.tipo == Evento.Tipo.NAVE_COLPITA and e.da == b.giocatore.id)
	var r: Dictionary = b.resoconto()
	nota("%s, %s" % [b.esito, r])
	verifica(partite > 0 and arrivate > 0, "il pilota di prova ha sganciato e colpito")
	uguale([r["sganciate"], r["a_bersaglio"]], [partite, arrivate], "partite e arrivate")


## atterraggi, appontaggi e schianti non si contavano mai: la Navy Commendation non si poteva prendere
func prova_atterraggi_appontaggi_e_schianti() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara({}, 1)
	var io: int = b.giocatore.id
	var c: Resoconto = Resoconto.new()
	var mandi: Callable = func(tipo: Evento.Tipo, chi: int, nome: StringName) -> void:
		var e: Evento = Evento.new(tipo, Vector3.ZERO)
		e.chi = chi
		e.nome = nome
		c.ascolta(e, b)
	for e: Array in [[Evento.Tipo.DECOLLO, &""], [Evento.Tipo.TOCCO, &"mancato"], [Evento.Tipo.TOCCO, &"ponte"], [Evento.Tipo.AGGANCIO, &"ponte"],
			[Evento.Tipo.DECOLLO, &""], [Evento.Tipo.TOCCO, &"pista"], [Evento.Tipo.TOCCO, &"pista"], [Evento.Tipo.DECOLLO, &""],
			[Evento.Tipo.SCHIANTO_MARE, &""], [Evento.Tipo.ABBATTUTO, &""]]:
		mandi.call(e[0], io, e[1])
	mandi.call(Evento.Tipo.TOCCO, io + 1, &"pista")       # di un gregario
	var d: Dictionary = c.dati(b)
	uguale([d["appontaggi"], d["atterraggi"], d["schianti"]], [1, 1, 1], "un cavo, una pista (il rimbalzo no), uno schianto")
	b.giocatore.pos.y = -5.0                              # e nella battaglia vera: chi finisce in mare si è schiantato
	for i: int in 5:
		b.passo(ComandiVolo.new())
	uguale(b.resoconto()["schianti"], 1, "l'aereo finito in mare")
