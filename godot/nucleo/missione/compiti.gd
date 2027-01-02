class_name Compiti
extends RefCounted
## Come vola ogni gruppo secondo il compito che la missione gli ha dato (FORMATO-MISSIONI.md, capitolo 7). Una volta per passo e per
## gruppo: si guida il capo, si dice chi combatte da solo (PilotaIA) e chi resta in formazione (Squadriglia), poi la separazione.
## Qui si scrivono solo intenti: a muovere gli aerei è il modello di volo.

const GUARDA: int = 20                 ## ogni quanti passi si riguarda chi attaccare e chi coprire
const FUORI_VISTA: float = 7000.0      ## m dal giocatore oltre i quali chi se ne va esce di scena
const SPARISCE_DOPO: float = 90.0      ## s: chi se ne va e il giocatore non lo segue da vicino, esce comunque
const ASPETTA_FINO: float = 9000.0     ## m: fin qui i gruppi da scortare rallentano per farsi riprendere
const POSTI: Array[Vector3] = [Vector3(-60, 40, 0), Vector3(-60, -45, 4), Vector3(-115, 85, 8), Vector3(-115, -90, 12)]   ## avanti, destra, su
const POSTI_SEZIONE: Array[Vector3] = [Vector3.ZERO, Vector3(-24, -21, 2), Vector3(-24, 21, 2), Vector3(-48, 0, 4), Vector3(-48, -42, 6), Vector3(-48, 42, 6)]
const DISCESA: float = 0.12              ## quanto ripida è la discesa di una formazione in rotta, se il compito non dice altro (seno dell'angolo)
const CORREGGE_QUOTA: float = 7.0      ## m/s: quanto il puntatore di quota può correggere una bomba
const CORREGGE_PICCHIATA: float = 14.0
const QUOTA_SILURO: float = 28.0       ## m sull'acqua: più in alto un siluro del 1942 si rompe
const VEL_SILURO: float = 68.0         ## m/s al lancio, al massimo
const CADUTA_SILURO: float = 2.4       ## s da QUOTA_SILURO all'acqua
const LANCIO: float = 950.0            ## m dalla nave
const ERRORE_SILURO: float = 3.5 * Numeri.GRADI
const RASO: float = 34.0               ## m sull'acqua per chi fa rimbalzare le bombe: sopra gli alberi di una nave da carico
const LANCIO_RASO: float = 400.0       ## m dalla nave (Rodman: giù all'altezza degli alberi fra le 400 e le 600 iarde)
const AFFONDA: float = 1.5             ## m sotto la pista: dove si mira per posarsi a mezzo metro al secondo
const IN_ASSE: float = 600.0             ## m di lato: chi ha passato l'ultimo punto più in là di così non è in finale, ci deve ancora andare
const TOCCA_A: float = 110.0           ## m dal capo della pista: dove posa le ruote chi atterra da solo
const RALLENTA_DA: float = 2000.0      ## m prima: motori al minimo e carrello fuori
const CODA_M: float = 350.0            ## m: un nemico in coda entro qui si fa sentire
const SCHIVA_DURA: float = 2.5         ## s: quanto si scansa ancora dopo l'ultimo colpo o l'ultima minaccia
const SCHIVA_GRADI: float = 18.0       ## di quanto serpeggia attorno alla sua rotta (la metà in «facile»)
const DIFENDE_PER: float = 5.0         ## s: un caccia che rientra resta libero di difendersi
const VEL_TOCCO: float = 1.1           ## volte la minima del suo volo
const SCENDE: float = 0.09             ## metri di quota per ogni metro che manca al finale
const VIRA_VERSO_CASA: float = 1.25    ## quanto stringe chi lascia il giro per scendere
const PARCHEGGIA: float = 11.0         ## m/s: il passo a cui si rulla fino al posto
const RAFFICA_DA: float = 750.0        ## m: da qui chi mitraglia a terra apre il fuoco
const PUNTO_IN_CIELO: float = 300.0     ## m sul terreno: un punto più alto è una quota voluta, non un posto a terra

enum Fase { ARRIVA, GIU, FUORI }


## lontano da chi gioca un agente ragiona un passo ogni AGENTE_OGNI: a quella distanza non si nota, e il telefono respira
const AGENTE_LONTANO: float = 3000.0
const AGENTE_OGNI: int = 3


static func _di_rado(b: Battaglia, a: Aereo) -> bool:
	return a.agente and (b.passo_n + a.id) % AGENTE_OGNI != 0 and (a.pos - b.giocatore.pos).length_squared() > AGENTE_LONTANO * AGENTE_LONTANO


static func passo(b: Battaglia, g: GruppoMissione, dt: float) -> void:
	var sq: Squadriglia = g.sq
	if sq == null or not g.in_volo:
		return
	sq._togli_caduti()
	if sq.capo == null or (g.partenza != GruppoMissione.Partenza.IN_VOLO and Portaerei.partenza(b, g, dt)):
		return
	var tesse: bool = g.compito.get("tesse", false) and Insieme.tesse(b, g, dt)
	match g.compito.get("tipo", "") if not tesse else "tesse":
		"tesse": pass
		"rotta": _rotta(b, g)
		"segui": _segui(b, g, dt)
		"scorta": _scorta(b, g, dt)
		"attacca": _attacca(b, g, dt)
		"fuggi": _fuggi(b, g)
		"bombarda": _bombarda(b, g, dt)
		"picchiata": _picchiata(b, g)
		"rientra": _rientra(b, g, b.luogo(StringName(g.compito["verso"])))
		"pattuglia": _pattuglia(b, g)
		"silura": _silura(b, g)
		"guida": _guida(b, g)
		"mitraglia": _mitraglia(b, g)
		"atterra": _atterra(b, g)
		_: _pattuglia_libera(b, g)
	if sq.capo == null:
		return
	if not tesse:
		b.inseguimento.rompe(b, g)
	sq.aggiorna(dt, b.aerei)
	sq.eventi.clear()
	var stile: int = PilotaIA.STILI.get(g.compito.get("stile", ""), PilotaIA.Stile.LIBERO)
	for i: int in sq.membri.size():
		var a: Aereo = sq.membri[i]
		var p: PilotaIA = a.pilota as PilotaIA
		p.stile = stile
		if sq.ordine == Squadriglia.Ordine.FORM_UP and sq.libero[i] == 0:
			p.tempo += dt                 # bombardieri e scorta stretta: niente da decidere
		elif sq.comandato[i] == 0:
			if _di_rado(b, a):
				p.tempo += dt             # agente lontano: tiene la rotta che aveva
			else:
				p.decidi(a, b.sit, dt)
		elif tesse:
			p.tempo += dt
	for a: Aereo in sq.membri:
		# in finale non si scansa: chi gli volava accanto per coprirlo lo spingeva fuori dalla pista (op5-m2, 22/12)
		if g.compito["tipo"] == "atterra" and g.fase.get(a.id, Fase.ARRIVA) == Fase.GIU:
			continue
		if not _di_rado(b, a):
			Formazione.evita(a, b.aerei, sq.apertura)
		if sq.quota_massima < INF:
			sq.resta_basso(a, b.giocatore)
		if g.fase.get(a.id, Fase.ARRIVA) != Fase.GIU:
			sq._suolo(a)


static func piano(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


static func _verso(d: Vector3, riserva: Vector3) -> Vector3:
	var h: Vector3 = Vector3(d.x, 0.0, d.z)
	return h.normalized() if h.length_squared() > 1e-4 else riserva


## virata di un aereo in rad/s, + = a destra
static func virata(a: Aereo) -> float:
	return -(a.assetto * a.omega).y


## un aereo da solo verso un punto, in piano o quasi
static func _vai(a: Aereo, meta: Vector3, vel: float, livellate: bool = false, virata_max: float = 1.0) -> void:
	var it: Intento = a.intento
	var d: Vector3 = meta - a.pos
	var ora: Vector3 = _verso(a.vel, Vector3.FORWARD)
	var h: Vector3 = _verso(d, ora)
	# un punto alle spalle: la via più corta passerebbe dalla verticale, e in basso finisce a terra. Si vira in piano, dalla parte più vicina
	if h.dot(ora) < -0.2:
		var destra: Vector3 = ora.cross(Vector3.UP)
		h = destra if h.dot(destra) >= 0.0 else -destra
	it.dir = Vector3(h.x, clampf(d.y / 700.0, -0.18, 0.15), h.z).normalized()
	it.vel = vel
	it.virata_max = virata_max
	it.bancata = NAN
	it.ali_livellate = livellate
	it.fuoco = false
	it.bersaglio = -1
	it.si_posa = false


# ---- andare e tornare ----

static func _rotta(b: Battaglia, g: GruppoMissione) -> void:
	var sq: Squadriglia = g.sq
	var c: Aereo = sq.capo
	var punti: Array = g.compito["punti"]
	if g.tappa < punti.size() and piano(c.pos, Campagna.punto(punti[g.tappa])) < 400.0:
		g.tappa += 1
	sq.meta = Campagna.punto(punti[mini(g.tappa, punti.size() - 1)])
	sq.ha_meta = true
	sq.vel_crociera = _passo_col_giocatore(b, g, c)
	sq.discesa = g.compito.get("discesa", DISCESA)
	if _un_motore_solo(c) or g.compito.get("docile", false):
		sq.ordine = Squadriglia.Ordine.FORM_UP      # tira dritto: se no il pilota ferito picchia e se ne va per conto suo
	if g.tappa >= punti.size() and g.compito["poi"] != "gira":
		sq.meta = c.pos + _verso(c.vel, Vector3.FORWARD) * 6000.0
		if g.compito["poi"] == "esci":
			g.via = true
			_esce(b, g)


static func _un_motore_solo(a: Aereo) -> bool:
	return a.danni is Danni and (a.danni as Danni).motore_fermo != 0


## chi fa strada al giocatore non lo semina e non gli finisce sotto: tiene il distacco della partenza. Con un motore fermo no: va come
## può, ed è chi lo accompagna che rallenta
static func _passo_col_giocatore(b: Battaglia, g: GruppoMissione, c: Aereo) -> float:
	var io: Aereo = b.giocatore
	if _un_motore_solo(c) or g.compito.get("passo_suo", false):      # chi è solo di passaggio non aspetta nessuno
		return g.velocita
	if g.squadra != io.squadra or not io.vivo:
		return g.velocita
	var f: Vector3 = _verso(c.vel, Vector3.FORWARD)
	var voluto: float = (g.inizio - b.inizio_giocatore).dot(b.verso_iniziale)
	var avanti: float = (c.pos - io.pos).dot(f)
	var lontano: float = (io.pos - c.pos).length()
	if lontano > 3000.0:
		# chi si scorta aspetta anche da più lontano: finito il primo duello non li si riprendeva più, e cadevano senza nessuno
		# accanto (op2-g2, op3-g1, 22/12)
		return g.velocita * 0.7 if lontano < ASPETTA_FINO and avanti > 0.0 and g.nome in b.si_scortano else g.velocita
	return clampf(io.vel.dot(f) + clampf((voluto - avanti) * 0.15, -18.0, 22.0), g.velocita * 0.7, g.sq.vel_max)


static func _rientra(b: Battaglia, g: GruppoMissione, dove: Vector3) -> void:
	g.via = true
	g.sq.ordine = Squadriglia.Ordine.FORM_UP
	for i: int in g.sq.membri.size():
		var a: Aereo = g.sq.membri[i]
		var p: PilotaIA = a.pilota as PilotaIA
		if a.ruolo == &"caccia" and not a.giocatore and p != null:
			if (b.passo_n + a.id) % 10 == 0 and _in_coda(b, a):
				p.schiva_fino = p.tempo + DIFENDE_PER
			g.libera(i, 1 if p.tempo < p.schiva_fino else 0)
		else:
			g.libera(i, 0)
	g.sq.meta = dove
	g.sq.ha_meta = true
	g.sq.vel_crociera = VoloLontano.vel_massima(g.sq.capo.tipo) * 0.92
	_esce(b, g)


## toglie dalla scena chi se n'è andato davvero
static func _esce(b: Battaglia, g: GruppoMissione) -> void:
	if b.passo_n % 30 != 0:
		return
	var tempo: float = (b.passo_n - g.da) * Partita.DT
	for a: Aereo in g.sq.membri.duplicate():
		var d: float = (a.pos - b.giocatore.pos).length()
		if tempo > 12.0 and (d > FUORI_VISTA or (tempo > SPARISCE_DOPO and d > FUORI_VISTA * 0.6)):
			b.esce(a, g)


static func _pattuglia_libera(b: Battaglia, g: GruppoMissione) -> void:
	for i: int in g.sq.membri.size():
		g.libera(i, 1)
		(g.sq.membri[i].pilota as PilotaIA).casa = b.giocatore.pos + Vector3(0.0, 300.0, 0.0)


## quota di una pattuglia: quella del centro quando è un punto in cielo; se è una nave, un campo o un punto a terra, quella della
## partenza
static func quota_pattuglia(b: Battaglia, g: GruppoMissione, centro: Vector3) -> float:
	if b.punto_di_missione(StringName(g.compito["centro"])) and centro.y - b.mondo.quota_suolo(centro.x, centro.z) >= PUNTO_IN_CIELO:
		return centro.y
	return g.inizio.y


## gira in tondo, in senso orario, alla sua quota; attacca chi entra nella distanza d'ingaggio e poi torna a girare
static func _pattuglia(b: Battaglia, g: GruppoMissione) -> void:
	var sq: Squadriglia = g.sq
	sq.ordine = Squadriglia.Ordine.COVER
	var centro: Vector3 = b.luogo(StringName(g.compito["centro"]))
	if is_inf(centro.x):
		centro = g.inizio
	var raggio: float = g.compito["raggio_m"]
	var entro: float = g.compito["ingaggia_m"]
	if entro > 0.0 and b.passo_n % GUARDA == sq.capo.id % GUARDA:
		var minacce: Array[Aereo] = []
		for o: Aereo in b.nemici_di(g.squadra):
			if piano(o.pos, centro) < entro:
				minacce.append(o)
		if not minacce.is_empty():
			_prede(b, g, minacce)
		else:
			for i: int in sq.membri.size():
				if sq.libero[i] == 0:
					continue
				var preda: Aereo = b.aereo_di(sq.bersaglio[i])
				if preda == null or not preda.vivo or piano(preda.pos, centro) > entro * 1.3:
					g.libera(i, 0)
	elif entro <= 0.0 and sq.libero[0] == 1:
		g.libera(0, 0)
	if sq.libero[0] == 1:
		return
	g.libera(0, 2)
	var c: Aereo = sq.capo
	var d: Vector3 = _verso(c.pos - centro, Vector3.FORWARD)
	var avanti: float = clampf(g.velocita * 6.0 / raggio, 0.15, 0.8)
	var dove: Vector3 = d * Numeri.coseno(avanti) + d.cross(Vector3.UP) * -Numeri.sen(avanti)
	_vai(c, Vector3(centro.x, quota_pattuglia(b, g, centro), centro.z) + dove * raggio, g.velocita, false, 0.6)
	c.intento.nota = &"in pattuglia"


## fa strada lungo i punti, sempre davanti a chi lo segue: se resta indietro rallenta, se si perde gli gira attorno
static func _guida(b: Battaglia, g: GruppoMissione) -> void:
	var sq: Squadriglia = g.sq
	var c: Aereo = sq.capo
	var punti: Array = g.compito["punti"]
	var segue: Aereo = b.primo_di(StringName(g.compito["chi"]))
	sq.ordine = Squadriglia.Ordine.FORM_UP
	g.libera(0, 2)
	if g.tappa < punti.size() - 1 and piano(c.pos, Campagna.punto(punti[g.tappa])) < 500.0:
		g.tappa += 1
	var meta: Vector3 = Campagna.punto(punti[g.tappa])
	var v: float = g.velocita
	if segue != null:
		var davanti: float = g.compito["davanti_m"]
		var f: Vector3 = _verso(meta - c.pos, _verso(c.vel, Vector3.FORWARD))
		var d: Vector3 = c.pos - segue.pos
		var stacco: float = d.dot(f)
		if d.length() > davanti * 3.0 + 400.0 and stacco > 0.0:
			meta = segue.pos + f * davanti                  # torna a prenderlo
			v = sq.vel_max
		else:
			v = segue.vel.dot(f) + (davanti - stacco) * 0.12
	_vai(c, meta, clampf(v, maxf(sq.vel_min, g.velocita * 0.75), sq.vel_max), false, 0.8)
	c.intento.nota = &"faccio strada"


# ---- stare con qualcuno ----

static func _segui(b: Battaglia, g: GruppoMissione, dt: float) -> void:
	var nome: StringName = StringName(g.compito["capo"])
	if b.per_nave.has(nome):
		_su_una_nave(b, g, b.per_nave[nome])
		return
	var rif: Aereo = b.primo_di(nome)
	if rif == null and b.giocatore.vivo and b.giocatore.squadra == g.squadra:
		nome = &"giocatore"
		rif = b.giocatore
	if rif == null:
		_pattuglia_libera(b, g)
		return
	var sq: Squadriglia = g.sq
	sq.ordine = Squadriglia.Ordine.COVER
	# un nemico in coda a chi si segue: prima quello, se si è caccia. Chi segue un nemico invece gli sta dietro e basta: è lui che ce l'ha in coda
	if rif.squadra == g.squadra and Gregario.combatte(g) and b.passo_n % GUARDA == g.sq.capo.id % GUARDA:
		var minaccia: int = -1
		# il gregario che la caccia ha portato lontano prima torna: da là sceglie i nemici che ha vicino lui, e se ne va sempre di più
		var lontano: bool = Ordini.resta_in_vista(b, g) and Mischia.troppo_lontano(rif, sq.capo)
		for o: Aereo in b.aerei:
			if not lontano and o.vivo and o.squadra != g.squadra and Squadriglia.in_coda(o, rif, 900.0):
				minaccia = o.id
				break
		if minaccia < 0 and rif.giocatore:
			minaccia = b.mischia.preda_del_compagno(b, g.sq.capo)
		for i: int in sq.membri.size():
			if minaccia >= 0:
				g.libera(i, 1, minaccia)
			elif sq.libero[i] == 1:
				var preda: Mezzo = b.aereo_di(sq.bersaglio[i])
				if preda == null or not preda.vivo or (preda.pos - rif.pos).length_squared() > 2000.0 * 2000.0 or Mischia.troppo_lontano(rif, sq.membri[i]):
					g.libera(i, 0)
	if sq.libero[0] == 1:
		return
	g.libera(0, 2)
	var davanti: bool = g.gregario and rif.giocatore and not Gregario.in_lotta(b)
	var s: Vector3 = Campagna.punto(g.compito["scarto"]) if g.compito.has("scarto") and not davanti else _posto(b, g, nome)
	var in_lotta: bool = rif.giocatore or (rif.pilota != null and (rif.pilota as PilotaIA).libero)
	_tieni(b, g, sq.capo, rif, s * (1.6 if in_lotta else 1.0), dt)
	_spara_se_capita(b, sq.capo)


## «segui» una nave: va dritto su quel punto della nave, anche il ponte. Con scarto 0 è chi ci si butta contro
static func _su_una_nave(b: Battaglia, g: GruppoMissione, n: Nave) -> void:
	g.libera(0, 2)
	var s: Vector3 = Campagna.punto(g.compito.get("scarto", [0, 0, 60]))
	var dove: Vector3 = n.pos + n.avanti() * s.x + n.destra() * s.y + Vector3(0.0, s.z, 0.0)
	var lontano: float = piano(dove, g.sq.capo.pos)
	if s.z < 0.0:                                        # sotto il ponte: ci si butta contro, e il mare non lo ferma
		g.sq.quota_minima = s.z
	# troppo vicino e fuori dal muso: a girarle intorno stretto non ci arriva mai. Si allontana dritto e poi torna, più basso
	var ora: Vector3 = _verso(g.sq.capo.vel, Vector3.FORWARD)
	g.tappa = 1 if lontano < (3000.0 if g.tappa == 1 else 2200.0) and (g.tappa == 1 or _verso(dove - g.sq.capo.pos, ora).dot(ora) < 0.7) else 0
	if g.tappa == 1:
		_vai(g.sq.capo, g.sq.capo.pos + ora * 2000.0 + Vector3(0.0, dove.y + 200.0 - g.sq.capo.pos.y, 0.0), g.velocita)
		g.sq.capo.intento.nota = &"mi allargo e torno"
		return
	dove += n.vel * (lontano / maxf(g.velocita, 30.0))
	var sotto: Vector3 = dove - g.sq.capo.pos            # in linea retta fino al ponte
	dove.y += maxf(lontano - 250.0, 0.0) * 0.15          # si scende arrivando: chi scende mentre vira finisce in mare
	_vai(g.sq.capo, dove, g.velocita, false, 0.7)        # a tirare tutto un bimotore si impenna, e poi è troppo alto per scendere
	if _verso(sotto, ora).dot(ora) > 0.95 and sotto.y < -0.15 * lontano:
		g.sq.capo.intento.dir = Vector3(sotto.x, maxf(sotto.y, -0.4 * lontano), sotto.z).normalized()   # è alto e ce l'ha davanti: si butta
	g.sq.capo.intento.nota = &"sulla nave"


## il posto accanto a chi si segue: lo stesso della partenza se si era già vicini, se no uno dei soliti, senza due sullo stesso
static func _posto(b: Battaglia, g: GruppoMissione, nome: StringName) -> Vector3:
	if g.gregario and nome == &"giocatore":
		return Gregario.IN_LOTTA if Gregario.in_lotta(b) else Gregario.POSTO
	var suo: Vector3 = b.inizio_giocatore if nome == &"giocatore" else (b.gruppi[nome] as GruppoMissione).inizio
	var d: Vector3 = g.inizio - suo
	if d.length() < 250.0 and d.length() > 15.0:
		var f: Vector3 = b.verso_iniziale
		return Vector3(d.dot(f), d.dot(f.cross(Vector3.UP)), d.y)
	var n: int = 0
	for altro: GruppoMissione in b.elenco:
		if altro == g:
			break
		if altro.compito.get("tipo", "") == "segui" and StringName(altro.compito["capo"]) == nome:
			n += 1
	return POSTI[n % POSTI.size()]


## tiene un aereo in un posto (avanti, destra, su) rispetto a un altro
static func _tieni(b: Battaglia, g: GruppoMissione, a: Aereo, rif: Aereo, s: Vector3, dt: float) -> void:
	var sq: Squadriglia = g.sq
	var t: Formazione.Tenuta = g.tenuta
	if t.avanti == 0.0 and t.destra == 0.0 and t.su == 0.0:
		t.metti(s.x, s.y, s.z)
	t.verso(s.x, s.y, s.z, dt)
	var f: Vector3 = _verso(rif.vel, Vector3.FORWARD)
	var dove: Vector3 = rif.pos + f * t.avanti + f.cross(Vector3.UP) * t.destra + Vector3(0.0, t.su, 0.0)
	a.intento.fuoco = false
	a.intento.bersaglio = -1
	if (dove - a.pos).length_squared() > 350.0 * 350.0:
		sq._intercetta(a, rif.pos, rif.vel, t)
	else:
		Formazione.guida(a, rif.pos, rif.vel, virata(rif), t, 0.0, b.secondi(), sq.vel_min, sq.vel_max, false)
		a.intento.nota = &"formazione"


## chi segue non cerca il combattimento, ma se un nemico gli passa davanti al muso spara
static func _spara_se_capita(b: Battaglia, a: Aereo) -> void:
	for o: Aereo in b.aerei:
		if not o.vivo or o.squadra == a.squadra:
			continue
		var d: Vector3 = o.pos - a.pos
		var l: float = d.length()
		if l < 420.0 and l > 1.0 and a.avanti().dot(d) > 0.996 * l:
			a.intento.bersaglio = o.id
			a.intento.fuoco = true
			return


static func _scorta(b: Battaglia, g: GruppoMissione, dt: float) -> void:
	var rif: Aereo = b.primo_di(StringName(g.compito["gruppo"]))
	var sq: Squadriglia = g.sq
	if rif == null:                          # non c'è più nessuno da scortare: si combatte
		sq.ordine = Squadriglia.Ordine.COVER
		if b.passo_n % GUARDA == sq.capo.id % GUARDA:
			_prede(b, g, b.nemici_di(g.squadra))
		return
	var entro: float = g.compito["ingaggia_m"]
	if entro > 0.0:
		sq.ordine = Squadriglia.Ordine.COVER
		if b.passo_n % GUARDA == sq.capo.id % GUARDA:
			_difendi(b, g, StringName(g.compito["gruppo"]), entro)
	else:
		sq.ordine = Squadriglia.Ordine.FORM_UP      # non lascia mai il posto
	if sq.libero[0] == 1:
		return
	g.libera(0, 2)
	_tieni(b, g, sq.capo, rif, Campagna.punto(g.compito["scarto"]), dt)


## la scorta che si muove: chi si avvicina troppo ai protetti se la vede con noi, chi si allontana si lascia andare
static func _difendi(b: Battaglia, g: GruppoMissione, chi: StringName, entro: float) -> void:
	var protetti: GruppoMissione = b.gruppi[chi]
	var minacce: Array[Aereo] = []
	for o: Aereo in b.nemici_di(g.squadra):
		var suo: GruppoMissione = b.gruppi.get(b.gruppo_di(o.id))
		if suo != null and suo.compito.get("osserva", false):      # un ricognitore solo passa e guarda: non minaccia chi si protegge
			continue
		for a: Aereo in protetti.membri:
			if a.vivo and not protetti.tolto.has(a.id) and (o.pos - a.pos).length_squared() < entro * entro:
				minacce.append(o)
				break
	if not minacce.is_empty():
		_prede(b, g, minacce)
		return
	for i: int in g.sq.membri.size():
		if g.sq.libero[i] == 0:
			continue
		var preda: Aereo = b.aereo_di(g.sq.bersaglio[i])
		if preda == null or not preda.vivo or (preda.pos - g.sq.membri[i].pos).length() > 1200.0:
			g.libera(i, 0)


# ---- combattere ----

static func _attacca(b: Battaglia, g: GruppoMissione, dt: float) -> void:
	g.sq.ordine = Squadriglia.Ordine.COVER
	if not g.sciolti and Insieme.attacca(b, g, _prede_di(b, g), dt):
		return
	var fermo: bool = b.passo_n % GUARDA != g.sq.capo.id % GUARDA
	for i: int in g.sq.membri.size():
		var o: Aereo = b.aereo_di(g.sq.bersaglio[i])
		if o == null or not o.vivo:
			fermo = false
	if fermo:
		return
	var prede: Array[Aereo] = _prede_di(b, g)
	# anche se la preda è rimasta vicina: è lui che non si vede più
	if prede.is_empty() or g.ordinato == Ordini.Ordine.ATTACCA and Ordini.resta_in_vista(b, g) and not Ordini.a_portata(b, g.sq.capo):
		_attacco_finito(b, g)
		return
	_prede(b, g, prede)


static func _prede_di(b: Battaglia, g: GruppoMissione) -> Array[Aereo]:
	var prede: Array[Aereo] = []
	for nome: String in g.compito["gruppi"]:
		prede.append_array(b.in_scena(StringName(nome)))
	if g.ordinato == Ordini.Ordine.ATTACCA and Ordini.resta_in_vista(b, g):
		prede = prede.filter(func(o: Aereo) -> bool: return Ordini.a_portata(b, o))
	return prede


static func _attacco_finito(b: Battaglia, g: GruppoMissione) -> void:
	if g.squadra == b.giocatore.squadra:
		g.assegna({"tipo": "segui", "capo": "giocatore"}, b.passo_n)
	elif g.prima.get("tipo", "") == "scorta":
		g.assegna(g.prima, b.passo_n)
	else:
		_pattuglia_libera(b, g)


## chi va su chi: ognuno sul suo, il più vicino, senza ammassarsi; chi ha già una preda la tiene se non ce n'è una molto migliore
static func _prede(b: Battaglia, g: GruppoMissione, prede: Array[Aereo]) -> void:
	var sq: Squadriglia = g.sq
	var presi: Dictionary[int, int] = {}
	for i: int in sq.membri.size():
		var a: Aereo = sq.membri[i]
		var p: PilotaIA = a.pilota as PilotaIA
		var meglio: Aereo = null
		var costo: float = INF
		for o: Aereo in prede:
			if o.id == p.vietato or (o.riservato and a.agente):
				continue
			var c: float = (o.pos - a.pos).length() + 900.0 * float(presi.get(o.id, 0))
			if p.centro != null:             # a parità, chi è più vicino a chi gioca: la mischia sta dove la si vede
				c += Mischia.PREDA_LONTANA * (clampf((o.pos - p.centro.pos).length(), Mischia.VICINO, Mischia.LONTANO) - Mischia.VICINO)
			if sq.bersaglio[i] == o.id:
				c -= 20000.0 if p.stile == PilotaIA.Stile.CODA else 700.0      # in coda si resta finché non cade
			if Squadriglia.in_coda(o, a, 700.0):
				c -= 600.0
			if c < costo:
				costo = c
				meglio = o
		p.casa = b.giocatore.pos + Vector3(0.0, 700.0, 0.0)      # chi aspetta il suo turno gira in quota, lì sopra
		g.libera(i, 1, meglio.id if meglio != null else -1)
		if meglio != null:
			presi[meglio.id] = presi.get(meglio.id, 0) + 1


## scappa a zig zag verso un posto amico; se nessuno lo insegue più torna con il giocatore
static func _fuggi(b: Battaglia, g: GruppoMissione) -> void:
	var caccia: Array[Aereo] = b.in_scena(StringName(g.compito["da"]))
	var dove: Vector3 = b.luogo(StringName(g.compito["verso"]))
	for i: int in g.sq.membri.size():
		var a: Aereo = g.sq.membri[i]
		g.libera(i, 2)
		var vicino: float = INF
		for o: Aereo in caccia:
			vicino = minf(vicino, (o.pos - a.pos).length())
		var d: Vector3 = dove - a.pos
		var h: Vector3 = _verso(d, _verso(a.vel, Vector3.FORWARD))
		if piano(dove, a.pos) < 1800.0:
			h = _verso(h * 0.25 + h.cross(Vector3.UP), h)      # arrivato: ci gira attorno
		var t: float = b.secondi() * 0.55 + float(a.id)
		var lato: float = Numeri.sen(t) if vicino < 1500.0 else 0.0
		var libera: float = a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z)
		a.intento.dir = (h + h.cross(Vector3.UP) * lato * 0.7 + Vector3(0.0, clampf((1100.0 - libera) / 1500.0, -0.22, 0.15), 0.0)).normalized()
		# non è più veloce di chi lo insegue: se si allontana troppo rallenta, la scena è che non se lo scrolla di dosso
		a.intento.vel = VoloLontano.vel_crociera(a.tipo) * (1.12 if vicino < 350.0 else (1.0 if vicino < 700.0 else 0.86))
		a.intento.virata_max = 1.15
		a.intento.bancata = NAN
		a.intento.ali_livellate = false
		a.intento.fuoco = false
		a.intento.bersaglio = -1
		a.intento.nota = &"scappo"


# ---- bombe ----

## il bersaglio di un aereo e il suo posto nella sezione: i primi aerei sul primo bersaglio, i secondi sul secondo…
static func _sezione(g: GruppoMissione, a: Aereo) -> int:
	return mini(g.membri.find(a) / int(g.compito["aerei_per_bersaglio"]), (g.compito["bersagli"] as Array).size() - 1)


static func _insieme(b: Battaglia, g: GruppoMissione) -> bool:
	if g.separati:
		return false
	var sq: Squadriglia = g.sq
	var bersagli: Array = g.compito["bersagli"]
	sq.ordine = Squadriglia.Ordine.FORM_UP
	sq.vel_crociera = g.velocita
	var centro: Vector3 = b.luogo(StringName(bersagli[mini(1, bersagli.size() - 1)]))
	sq.meta = Vector3(centro.x, _quota_di_corsa(g), centro.z)
	sq.ha_meta = true
	# la corsa dritta sul bersaglio comincia comunque qualche secondo prima del punto di sgancio, anche se non c'è da dividersi
	var corsa: float = g.velocita * (Ordigno.tempo_di_caduta(_quota_di_corsa(g), 0.0) + 15.0) if g.compito["tipo"] == "bombarda" else 0.0
	g.separati = piano(sq.capo.pos, centro) < maxf(g.compito["separa_a_m"], corsa)
	return not g.separati


## a che quota si vola la corsa di bombardamento: quella della partenza, o quella che dice il compito a chi prima è sceso
static func _quota_di_corsa(g: GruppoMissione) -> float:
	return g.compito.get("quota_m", g.inizio.y)


## il compito è finito quando tutti quelli rimasti hanno sganciato
static func _controlla_finito(b: Battaglia, g: GruppoMissione) -> void:
	if g.via:
		_esce(b, g)
		return
	for a: Aereo in g.sq.membri:
		if not g.finito.has(a.id):
			return
	g.via = true
	g.da = b.passo_n


static func _bombarda(b: Battaglia, g: GruppoMissione, dt: float) -> void:
	if _insieme(b, g):
		return
	var sq: Squadriglia = g.sq
	var uscita: Vector3 = b.luogo(StringName(g.compito["uscita"]))
	var bersagli: Array = g.compito["bersagli"]
	var capi: Dictionary[int, Aereo] = {}
	var quanti: Dictionary[int, int] = {}
	for a: Aereo in g.membri:                       # nell'ordine di partenza: il primo ancora vivo della sezione la guida
		if not a.vivo or g.tolto.has(a.id):
			continue
		var s: int = _sezione(g, a)
		var i: int = sq.membri.find(a)
		if bersagli.size() == 1 and a != sq.capo:      # un bersaglio solo: la formazione resta quella che era, la guida il capo
			g.libera(i, 0)
			continue
		g.libera(i, 2)
		var k: int = quanti.get(s, 0)
		quanti[s] = k + 1
		if k == 0:
			capi[s] = a
			if g.finito.has(a.id):
				_vai(a, Vector3(uscita.x, _quota_di_corsa(g), uscita.z), g.velocita * 1.12)
				continue
			var volo: float = Ordigno.tempo_di_caduta(a.pos.y, a.vel.y)
			var meta: Vector3 = b.anticipo(StringName(bersagli[s]), volo)
			meta -= _verso(meta - a.pos, Vector3.FORWARD) * float(g.compito.get("corte_m", 0.0))      # tutta la rosa cade prima del bersaglio
			volo = Ordigno.tempo_di_caduta(a.pos.y - meta.y, a.vel.y)
			var oriz: float = piano(meta, a.pos)
			_vai(a, Vector3(meta.x, _quota_di_corsa(g), meta.z), g.velocita, oriz < 3500.0)
			a.intento.nota = &"corsa di bombardamento"
			if oriz < 2500.0:
				a.vano_s = 1.0
			if a.frenate:                                # la calotta le ferma subito: si lasciano quasi sopra
				volo = Ordigno.APRE + Ordigno.FRENA
			if oriz <= Vector2(a.vel.x, a.vel.z).length() * (volo + dt):
				_sgancia_sezione(b, g, s, a, meta)
		else:
			var c: Aereo = capi[s]
			var t: Formazione.Tenuta = sq.tenute[i]
			var p: Vector3 = POSTI_SEZIONE[mini(k, POSTI_SEZIONE.size() - 1)]
			if not g.fase.has(a.id):                 # da qui il riferimento è il capo della sezione, non più quello del gruppo
				g.fase[a.id] = Fase.ARRIVA
				var f: Vector3 = _verso(c.vel, Vector3.FORWARD)
				var d: Vector3 = a.pos - c.pos
				t.metti(d.dot(f), d.dot(f.cross(Vector3.UP)), d.y)
			t.verso(p.x, p.y, p.z, dt)
			Formazione.guida(a, c.pos, c.vel, virata(c), t, c.bancata, b.secondi(), sq.vel_min, sq.vel_max, true)
			a.vano_s = maxf(a.vano_s, minf(c.vano_s, 1.0))            # i gregari aprono col capo della sezione
			a.intento.fuoco = false
			a.intento.bersaglio = -1
	_controlla_finito(b, g)


## la sezione sgancia al segnale di chi la guida: le bombe cadono con lo stesso disegno della formazione
static func _sgancia_sezione(b: Battaglia, g: GruppoMissione, s: int, guida: Aereo, meta: Vector3) -> void:
	var bersaglio: Mezzo = b.bersaglio(StringName((g.compito["bersagli"] as Array)[s]))
	for a: Aereo in g.membri:
		if not a.vivo or g.finito.has(a.id) or _sezione(g, a) != s:
			continue
		var d: Vector3 = a.pos - guida.pos
		if d.length_squared() < 500.0 * 500.0 and a.frenate:
			b.semina(a, g.nome, a.carico_rimasto, bersaglio, g.compito["errore_m"])      # ognuno la sua fila, lungo la sua strada
		elif d.length_squared() < 500.0 * 500.0:
			for k: int in a.carico_rimasto:              # tutto il carico, una bomba dietro l'altra
				b.sgancia(a, g.nome, bersaglio, meta + Vector3(d.x, 0.0, d.z) * 0.6 + _verso(a.vel, Vector3.FORWARD) * (45.0 * k),
						g.compito["errore_m"], CORREGGE_QUOTA)
		g.finito[a.id] = true


## siluranti: scendono a pelo d'acqua ancora insieme, poi ognuno punta davanti alla sua nave e lancia
static func _silura(b: Battaglia, g: GruppoMissione) -> void:
	var sq: Squadriglia = g.sq
	var bersagli: Array = g.compito["bersagli"]
	if not g.separati:
		var centro: Vector3 = b.luogo(StringName(bersagli[mini(1, bersagli.size() - 1)]))
		var d: float = piano(sq.capo.pos, centro)
		var separa: float = g.compito["separa_a_m"]
		sq.ordine = Squadriglia.Ordine.FORM_UP
		sq.vel_crociera = g.velocita
		sq.meta = Vector3(centro.x, clampf(QUOTA_SILURO + (d - separa - 900.0) * 0.12, QUOTA_SILURO + 12.0, g.inizio.y), centro.z)
		sq.ha_meta = true
		g.separati = d < separa
		return
	var uscita: Vector3 = b.luogo(StringName(g.compito["uscita"]))
	var quanti: Dictionary[int, int] = {}
	for a: Aereo in g.membri:
		if not a.vivo or g.tolto.has(a.id):
			continue
		g.libera(sq.membri.find(a), 2)
		if g.finito.has(a.id):
			_vai(a, Vector3(uscita.x, 62.0, uscita.z), VoloLontano.vel_massima(a.tipo), false, 1.0)      # sopra i ponti, sotto la contraerea
			a.intento.nota = &"via, bassi sul mare"
			_schiva(b, a)
			continue
		var s: int = _sezione(g, a)
		var k: int = quanti.get(s, 0)
		quanti[s] = k + 1
		var nome: StringName = StringName(bersagli[s])
		var lontano: float = piano(b.luogo(nome), a.pos)
		if a.ritardate:
			_a_rimbalzo(b, g, a, nome, k)
			continue
		# si punta dove la nave sarà quando il siluro arriva; chi vola accanto lancia un po' più a lato
		var siluro: StringName = a.appeso if Ordigno.SILURI.has(a.appeso) else &"siluro_mk13"
		var meta: Vector3 = _incontro(b, nome, a.pos, float(Ordigno.SILURI[siluro][0]), g.velocita)
		var f: Vector3 = _verso(meta - a.pos, _verso(a.vel, Vector3.FORWARD))
		meta += f.cross(Vector3.UP) * (45.0 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
		var dritto: float = _verso(a.vel, f).dot(_verso(meta - a.pos, f))
		_vai(a, Vector3(meta.x, QUOTA_SILURO, meta.z), minf(g.velocita, VEL_SILURO if lontano < LANCIO * 2.0 else 200.0), lontano < LANCIO * 1.4 and dritto > 0.995)
		a.intento.nota = &"corsa di lancio"
		if lontano > LANCIO * 2.0:      # nel tratto finale tiene la mira: lì non si scansa
			_schiva(b, a)
		if lontano < LANCIO and ((dritto > 0.997 and a.pos.y < 45.0) or lontano < LANCIO * 0.55):
			b.lancia_siluro(a, g.nome, b.bersaglio(nome), ERRORE_SILURO)
			g.finito[a.id] = true
	_controlla_finito(b, g)


## basso e veloce contro la fiancata: due bombe a LANCIO_RASO metri, poi dritto sopra gli alberi. Chi vola accanto ne prende un altro tratto
static func _a_rimbalzo(b: Battaglia, g: GruppoMissione, a: Aereo, nome: StringName, k: int) -> void:
	var lontano: float = piano(b.luogo(nome), a.pos)
	var meta: Vector3 = b.anticipo(nome, lontano / maxf(a.vel.length(), 40.0))
	var f: Vector3 = _verso(meta - a.pos, _verso(a.vel, Vector3.FORWARD))
	meta += f.cross(Vector3.UP) * (22.0 * float((k + 1) / 2) * (1.0 if k % 2 == 0 else -1.0))
	var dritto: float = _verso(a.vel, f).dot(_verso(meta - a.pos, f))
	_vai(a, Vector3(meta.x, RASO, meta.z), g.velocita, lontano < LANCIO_RASO * 3.0 and dritto > 0.995)
	a.intento.nota = &"corsa di lancio"
	if lontano < LANCIO_RASO and dritto > 0.97:
		b.lancia_siluro(a, g.nome, b.bersaglio(nome), ERRORE_SILURO * 0.5)
		g.finito[a.id] = true


## dove un siluro lanciato a LANCIO metri incontra la nave: finché l'aereo si avvicina va veloce l'aereo, poi il siluro cade per
## CADUTA_SILURO secondi con la velocità dell'aereo e corre con la sua. Il punto si sposta con la nave: tre giri bastano
static func _incontro(b: Battaglia, nave: StringName, da: Vector3, corre: float, vola: float) -> Vector3:
	var in_volo: float = maxf(piano(b.luogo(nave), da) - LANCIO, 0.0)
	var meta: Vector3 = b.luogo(nave)
	for i: int in 3:
		var in_acqua: float = maxf(piano(meta, da) - in_volo - CADUTA_SILURO * VEL_SILURO, 0.0)
		meta = b.anticipo(nave, in_volo / vola + CADUTA_SILURO + in_acqua / corre)
	return meta


## un aereo da solo che va a terra: segue i punti, poi l'asse della pista nel verso in cui arriva, posa le ruote e rulla fino al suo posto.
## «posto»: metri oltre il centro della pista nel verso dell'atterraggio, e metri a destra. Dal primo punto in poi non schiva nessuno: è
## il momento in cui ha bisogno di chi lo copre
static func _atterra(b: Battaglia, g: GruppoMissione) -> void:
	var sq: Squadriglia = g.sq
	var a: Aereo = sq.capo
	var pista: Ponte = Portaerei.di(b, StringName(g.compito["pista"]))
	var punti: Array = g.compito["punti"]
	var posto: Array = g.compito["posto"]
	var ultimo: Vector3 = Campagna.punto(punti[punti.size() - 1])
	var lungo: float = 1.0 if pista.dentro(ultimo).z > 0.0 else -1.0       # +1 = arriva da poppa, verso la prua della striscia
	g.libera(sq.membri.find(a), 2)
	var r: Rullaggio = a.modello as Rullaggio
	if r != null:
		_rulla(a, r, Vector2(posto[1], -float(posto[0])) * lungo)
		return
	var qui: Vector3 = pista.dentro(a.pos)
	if g.tappa < punti.size():
		var meta: Vector3 = Campagna.punto(punti[g.tappa])
		if piano(a.pos, meta) < 350.0 or (g.tappa == punti.size() - 1 and qui.z * lungo < pista.dentro(ultimo).z * lungo and absf(qui.x) < IN_ASSE):
			g.tappa += 1
		# si scende poco per volta: chi lasciava il giro voltato dall'altra parte arrivava basso sulle colline mentre ancora virava
		meta.y += maxf(piano(a.pos, meta) - 400.0, 0.0) * SCENDE
		if meta.y < a.pos.y and _verso(a.vel, Vector3.FORWARD).dot(_verso(meta - a.pos, Vector3.FORWARD)) < 0.5:
			meta.y = a.pos.y
		_vai(a, meta, g.velocita, false, VIRA_VERSO_CASA)
		a.intento.nota = &"verso la pista"
		return
	# il finale: una retta dall'ultimo punto a dove posa le ruote
	g.fase[a.id] = Fase.GIU
	var tocca: float = pista.poppa - TOCCA_A
	var manca: float = qui.z * lungo - tocca
	var piede: Vector3 = pista.punto(0.0, tocca * lungo, Rullaggio.ruote(a.tipo))
	var pende: float = (ultimo.y - piede.y) / maxf(piano(ultimo, piede), 1.0)
	var mira: float = clampf(manca * 0.4, 140.0, 500.0)
	var in_piano: bool = pista.pendenza == 0.0   # una pista in salita viene incontro alle ruote da sola
	var avanti: Vector3 = pista.punto(0.0, (tocca + manca - mira) * lungo)
	avanti.y = piede.y + maxf(manca - mira, 0.0) * pende
	if manca - mira > 200.0:                    # il fondovalle può essere più alto della retta
		avanti.y = maxf(avanti.y, b.mondo.quota_suolo(avanti.x, avanti.z) + 25.0)
	if in_piano and manca < mira:               # mirando giusto alla quota delle ruote ci si avvicina sempre e non si tocca mai
		avanti.y -= AFFONDA
	_vai(a, avanti, g.velocita if manca > RALLENTA_DA else VoloLontano.scheda(a.tipo)[5] * VEL_TOCCO, manca < 500.0)
	a.intento.dir = (avanti - a.pos).normalized()
	a.intento.nota = &"in finale"
	a.intento.si_posa = in_piano
	a.comandi.carrello = manca < RALLENTA_DA


## rulla fino al posto e si ferma. dove: x e z della striscia
static func _rulla(a: Aereo, r: Rullaggio, dove: Vector2) -> void:
	var c: ComandiVolo = a.comandi
	c.azzera()
	c.carrello = true
	var d: Vector2 = dove - Vector2(r.x, r.z)
	var davanti: float = d.dot(Vector2(Numeri.sen(r.muso), -Numeri.coseno(r.muso)))
	var destra: float = d.dot(Vector2(Numeri.coseno(r.muso), Numeri.sen(r.muso)))
	a.intento.nota = &"a terra"
	if davanti < 6.0:
		c.freno = true
		return
	# si va verso il posto con una curva larga: di lato si arriva negli ultimi cento metri
	c.rollio = clampf(Numeri.arcotan2(destra, maxf(davanti, 40.0)) * 3.0, -1.0, 1.0)
	var voluta: float = minf(PARCHEGGIA, sqrt(2.0 * 1.5 * davanti))
	c.emergenza = r.v < voluta
	c.freno = r.v > maxf(voluta + 1.0, sqrt(2.0 * 3.0 * davanti))


## in fila indiana intorno al campo: ognuno scende sulla rotta della missione, una raffica sul primo bersaglio in piedi, il giro
## sempre dalla stessa parte, e da capo. Un aereo ogni «ogni_s» diviso quanti sono
static func _mitraglia(b: Battaglia, g: GruppoMissione) -> void:
	var sq: Squadriglia = g.sq
	var rotta: Vector3 = Campagna.verso(g.compito["rotta"])
	var lato: float = 1.0 if g.compito["giro"] == "destra" else -1.0
	var fianco: Vector3 = rotta.cross(Vector3.UP) * lato
	var quota: float = g.compito["quota_m"]
	var ogni: float = g.compito["ogni_s"]
	var in_piedi: Array[Mezzo] = []
	for x: String in g.compito["bersagli"]:
		if b.in_piedi(StringName(x)):
			in_piedi.append(b.bersaglio(StringName(x)))
	var centro: Vector3 = b.luogo(StringName((g.compito["bersagli"] as Array)[0]))
	var mira: Vector3 = in_piedi[0].pos if not in_piedi.is_empty() else centro
	var ora: float = b.secondi()
	# il giro: metà del tempo a scendere e tirare, metà a tornare al punto di partenza
	var lungo: float = g.velocita * ogni * 0.28
	var largo: float = clampf(g.velocita * ogni * 0.13, 420.0, 900.0)
	for a: Aereo in g.membri:
		if not a.vivo or g.tolto.has(a.id):
			continue
		g.libera(sq.membri.find(a), 2)
		var suolo: float = b.mondo.quota_suolo(a.pos.x, a.pos.z)
		var da: Vector3 = a.pos - mira
		var avanti: float = da.dot(rotta)               # < 0 = il bersaglio è ancora davanti
		match g.fase.get(a.id, Fase.ARRIVA):
			Fase.ARRIVA:                                 # verso l'inizio della corsa, dalla parte del giro
				var attesa: float = g.quando.get(-1, -1000.0) + ogni / maxf(1.0, sq.membri.size())
				var via: Vector3 = mira - rotta * lungo
				_vai(a, Vector3(via.x, suolo + 190.0, via.z) + fianco * (120.0 if ora >= attesa else 380.0), g.velocita, false, 1.0)
				a.intento.nota = &"in fila"
				if ora >= attesa and piano(a.pos, via) < 520.0:
					g.fase[a.id] = Fase.GIU
					g.quando[-1] = ora
			Fase.GIU:
				# si allinea alla rotta passando per un punto poco avanti sulla linea del bersaglio
				var linea: Vector3 = mira + rotta * minf(avanti + 420.0, 0.0)
				_vai(a, Vector3(linea.x, b.mondo.quota_suolo(linea.x, linea.z) + quota, linea.z), g.velocita, false, 1.3)
				var d: Vector3 = mira - a.pos
				# punta il muso sul bersaglio finché ha spazio per richiamare: più giù si raddrizza, se no finisce a terra
				if not in_piedi.is_empty() and avanti < -170.0 and avanti > -RAFFICA_DA and a.pos.y - suolo > 9.0 - a.vel.y * 1.5:
					var dir: Vector3 = d.normalized()
					if a.avanti().dot(dir) > 0.985:
						a.intento.dir = dir
						a.intento.fuoco = a.avanti().dot(dir) > 0.9985
				a.intento.nota = &"mitraglio"
				if avanti > -120.0:
					g.fase[a.id] = Fase.FUORI
			_:                                          # il giro del campo; chi ha un nemico in coda stringe
				var stretto: bool = false
				for o: Aereo in b.nemici_di(a.squadra):
					stretto = stretto or Squadriglia.in_coda(o, a, 600.0)
				var tondo: float = largo * (0.55 if stretto else 1.0)
				var meta: Vector3 = mira + fianco * tondo * 2.0 + rotta * (lungo * 0.5 if da.dot(fianco) < tondo * 1.2 else -lungo * 1.3)
				_vai(a, Vector3(meta.x, suolo + 150.0, meta.z), g.velocita * (1.08 if stretto else 1.0), false, 1.3 if stretto else 0.9)
				a.intento.nota = &"giro del campo"
				if da.dot(rotta) < -lungo * 0.75:
					g.fase[a.id] = Fase.ARRIVA


static func _picchiata(b: Battaglia, g: GruppoMissione) -> void:
	if _insieme(b, g):
		return
	var sq: Squadriglia = g.sq
	var uscita: Vector3 = b.luogo(StringName(g.compito["uscita"]))
	var bersagli: Array = g.compito["bersagli"]
	var ora: float = b.secondi()
	var quanti: Dictionary[int, int] = {}
	for a: Aereo in g.membri:
		if not a.vivo or g.tolto.has(a.id):
			continue
		g.libera(sq.membri.find(a), 2)
		var s: int = _sezione(g, a)
		var k: int = quanti.get(s, 0)
		quanti[s] = k + 1
		# una nave si muove: si punta dove sarà quando la bomba arriva giù
		var sotto: float = float(g.compito["sgancio_quota_m"])
		var meta: Vector3 = b.anticipo(StringName(bersagli[s]), maxf(a.pos.y - sotto, 0.0) / 100.0 + sotto / 125.0)
		var alto: float = a.pos.y - meta.y
		var oriz: float = piano(meta, a.pos)
		match g.fase.get(a.id, Fase.ARRIVA):
			Fase.ARRIVA:
				# chi viene dopo resta un po' indietro: scenderà quando tocca a lui
				_vai(a, Vector3(meta.x, g.inizio.y, meta.z), g.velocita - 5.0 * k)
				a.intento.nota = &"verso il bersaglio"
				if oriz > (alto * 0.36 + a.tas * 1.6) * 1.5:      # vicino al punto di affondata tiene la rotta
					_schiva(b, a)
				if oriz < alto * 0.36 + a.tas * 1.6 and ora >= g.quando.get(-1 - s, -1000.0) + float(g.compito["intervallo_s"]):
					g.fase[a.id] = Fase.GIU
					g.quando[-1 - s] = ora
			Fase.GIU:
				var u: Vector3 = (meta - a.pos).normalized()
				var h: Vector3 = _verso(meta - a.pos, _verso(a.vel, Vector3.FORWARD))
				a.intento.dir = u if u.y < -0.85 else Vector3(h.x * 0.45, -0.89, h.z * 0.45).normalized()
				a.intento.vel = 118.0
				a.intento.virata_max = 1.5
				a.intento.bancata = NAN
				a.intento.ali_livellate = false
				a.intento.fuoco = false
				a.intento.bersaglio = -1
				a.intento.nota = &"in picchiata"
				if alto < sotto:
					meta = b.anticipo(StringName(bersagli[s]), Ordigno.tempo_di_caduta(alto, a.vel.y))
					b.sgancia(a, g.nome, b.bersaglio(StringName(bersagli[s])), meta, g.compito["errore_m"], CORREGGE_PICCHIATA)
					g.finito[a.id] = true
					g.fase[a.id] = Fase.FUORI
			_:
				_scappa_basso(b, a, uscita)
				_schiva(b, a)
	_controlla_finito(b, g)


## un nemico gli sta dietro, vicino, e lo punta
static func _in_coda(b: Battaglia, a: Aereo) -> bool:
	var avanti: Vector3 = _verso(a.vel, Vector3.FORWARD)
	for h: Aereo in b.aerei:
		if not h.vivo or h.squadra == a.squadra or h.a_terra:
			continue
		var d: Vector3 = a.pos - h.pos
		var q: float = d.length_squared()
		if q > CODA_M * CODA_M or q < 1.0:
			continue
		var u: Vector3 = d / sqrt(q)
		if _verso(h.vel, Vector3.FORWARD).dot(u) > 0.94 and avanti.dot(u) > 0.7:
			return true
	return false


## chi va per il suo compito non decide da sé, ma sotto tiro non vola diritto: serpeggia attorno alla rotta che aveva
static func _schiva(b: Battaglia, a: Aereo) -> void:
	var p: PilotaIA = a.pilota as PilotaIA
	if p == null or a.giocatore:
		return
	p.tempo += Partita.DT
	if (b.passo_n + a.id) % 10 == 0 and _in_coda(b, a):
		p.schiva_fino = p.tempo + SCHIVA_DURA
	if p.tempo - p.colpito_a < SCHIVA_DURA:
		p.schiva_fino = maxf(p.schiva_fino, p.colpito_a + SCHIVA_DURA)
	if p.tempo >= p.schiva_fino:
		return
	var g: float = deg_to_rad(SCHIVA_GRADI * (0.5 if b.difficolta == "facile" else 1.0)) * Numeri.sen(p.tempo * 1.7 + a.id * 1.3)
	var c: float = Numeri.coseno(g)
	var s: float = Numeri.sen(g)
	var d: Vector3 = a.intento.dir
	a.intento.dir = Vector3(d.x * c + d.z * s, d.y, d.z * c - d.x * s)


## dopo lo sgancio: si richiama, poi via rasente al mare
static func _scappa_basso(b: Battaglia, a: Aereo, uscita: Vector3) -> void:
	var libera: float = a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z)
	_vai(a, Vector3(uscita.x, 70.0, uscita.z), VoloLontano.vel_massima(a.tipo), false, 1.2)
	if a.vel.y < -12.0 or libera < 60.0:
		var h: Vector3 = _verso(a.vel, Vector3.FORWARD)
		a.intento.dir = Vector3(h.x, 0.35, h.z).normalized()
		a.intento.virata_max = 2.0
	a.intento.nota = &"via, bassi sul mare"
