class_name Compiti
extends RefCounted
## Come vola ogni gruppo secondo il compito che la missione gli ha dato (FORMATO-MISSIONI.md, capitolo 7). Una volta per passo e per
## gruppo: si guida il capo, si dice chi combatte da solo (PilotaIA) e chi resta in formazione (Squadriglia), poi la separazione.
## Qui si scrivono solo intenti: a muovere gli aerei è il modello di volo.

const GUARDA: int = 20                 ## ogni quanti passi si riguarda chi attaccare e chi coprire
const FUORI_VISTA: float = 7000.0      ## m dal giocatore oltre i quali chi se ne va esce di scena
const SPARISCE_DOPO: float = 90.0      ## s: chi se ne va e il giocatore non lo segue da vicino, esce comunque
const POSTI: Array[Vector3] = [Vector3(-60, 40, 0), Vector3(-60, -45, 4), Vector3(-115, 85, 8), Vector3(-115, -90, 12)]   ## avanti, destra, su
const POSTI_SEZIONE: Array[Vector3] = [Vector3.ZERO, Vector3(-24, -21, 2), Vector3(-24, 21, 2), Vector3(-48, 0, 4), Vector3(-48, -42, 6), Vector3(-48, 42, 6)]
const CORREGGE_QUOTA: float = 7.0      ## m/s: quanto il puntatore di quota può correggere una bomba
const CORREGGE_PICCHIATA: float = 14.0

enum Fase { ARRIVA, GIU, FUORI }


static func passo(b: Battaglia, g: GruppoMissione, dt: float) -> void:
	var sq: Squadriglia = g.sq
	if sq == null or not g.in_volo:
		return
	sq._togli_caduti()
	if sq.capo == null:
		return
	match g.compito.get("tipo", ""):
		"rotta": _rotta(b, g)
		"segui": _segui(b, g, dt)
		"scorta": _scorta(b, g, dt)
		"attacca": _attacca(b, g)
		"fuggi": _fuggi(b, g)
		"bombarda": _bombarda(b, g, dt)
		"picchiata": _picchiata(b, g)
		"rientra": _rientra(b, g, b.luogo(StringName(g.compito["verso"])))
		_: _pattuglia_libera(b, g)
	if sq.capo == null:
		return
	sq.aggiorna(dt, b.aerei)
	sq.eventi.clear()
	for i: int in sq.membri.size():
		var a: Aereo = sq.membri[i]
		var p: PilotaIA = a.pilota as PilotaIA
		if sq.ordine == Squadriglia.Ordine.FORM_UP and sq.libero[i] == 0:
			p.tempo += dt                 # bombardieri e scorta stretta: niente da decidere
		elif sq.comandato[i] == 0:
			p.decidi(a, b.sit, dt)
	for a: Aereo in sq.membri:
		Formazione.evita(a, b.aerei, sq.apertura)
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
	var h: Vector3 = _verso(d, _verso(a.vel, Vector3.FORWARD))
	it.dir = Vector3(h.x, clampf(d.y / 700.0, -0.18, 0.15), h.z).normalized()
	it.vel = vel
	it.virata_max = virata_max
	it.bancata = NAN
	it.ali_livellate = livellate
	it.fuoco = false
	it.bersaglio = -1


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
	if g.tappa >= punti.size() and g.compito["poi"] != "gira":
		sq.meta = c.pos + _verso(c.vel, Vector3.FORWARD) * 6000.0
		if g.compito["poi"] == "esci":
			g.via = true
			_esce(b, g)


## chi fa strada al giocatore non lo semina e non gli finisce sotto: tiene il distacco della partenza
static func _passo_col_giocatore(b: Battaglia, g: GruppoMissione, c: Aereo) -> float:
	var io: Aereo = b.giocatore
	if g.squadra != io.squadra or not io.vivo or (io.pos - c.pos).length_squared() > 3000.0 * 3000.0:
		return g.velocita
	var f: Vector3 = _verso(c.vel, Vector3.FORWARD)
	var voluto: float = (g.inizio - b.inizio_giocatore).dot(b.verso_iniziale)
	var avanti: float = (c.pos - io.pos).dot(f)
	return clampf(io.vel.dot(f) + clampf((voluto - avanti) * 0.15, -18.0, 22.0), g.velocita * 0.7, g.sq.vel_max)


static func _rientra(b: Battaglia, g: GruppoMissione, dove: Vector3) -> void:
	g.via = true
	g.sq.ordine = Squadriglia.Ordine.FORM_UP
	for i: int in g.sq.membri.size():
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


# ---- stare con qualcuno ----

static func _segui(b: Battaglia, g: GruppoMissione, dt: float) -> void:
	var nome: StringName = StringName(g.compito["capo"])
	var rif: Aereo = b.primo_di(nome)
	if rif == null and b.giocatore.vivo and b.giocatore.squadra == g.squadra:
		nome = &"giocatore"
		rif = b.giocatore
	if rif == null:
		_pattuglia_libera(b, g)
		return
	var sq: Squadriglia = g.sq
	sq.ordine = Squadriglia.Ordine.COVER
	# un nemico in coda a chi si segue: prima quello
	if b.passo_n % GUARDA == g.sq.capo.id % GUARDA:
		var minaccia: int = -1
		for o: Aereo in b.aerei:
			if o.vivo and o.squadra != g.squadra and Squadriglia.in_coda(o, rif, 900.0):
				minaccia = o.id
				break
		for i: int in sq.membri.size():
			if minaccia >= 0:
				g.libera(i, 1, minaccia)
			elif sq.libero[i] == 1:
				var preda: Mezzo = b.aereo_di(sq.bersaglio[i])
				if preda == null or not preda.vivo or (preda.pos - rif.pos).length_squared() > 2000.0 * 2000.0:
					g.libera(i, 0)
	if sq.libero[0] == 1:
		return
	g.libera(0, 2)
	var s: Vector3 = Campagna.punto(g.compito["scarto"]) if g.compito.has("scarto") else _posto(b, g, nome)
	var in_lotta: bool = rif.giocatore or (rif.pilota != null and (rif.pilota as PilotaIA).libero)
	_tieni(b, g, sq.capo, rif, s * (1.6 if in_lotta else 1.0), dt)
	_spara_se_capita(b, sq.capo)


## il posto accanto a chi si segue: lo stesso della partenza se si era già vicini, se no uno dei soliti, senza due sullo stesso
static func _posto(b: Battaglia, g: GruppoMissione, nome: StringName) -> Vector3:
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

static func _attacca(b: Battaglia, g: GruppoMissione) -> void:
	g.sq.ordine = Squadriglia.Ordine.COVER
	var fermo: bool = b.passo_n % GUARDA != g.sq.capo.id % GUARDA
	for i: int in g.sq.membri.size():
		var o: Aereo = b.aereo_di(g.sq.bersaglio[i])
		if o == null or not o.vivo:
			fermo = false
	if fermo:
		return
	var prede: Array[Aereo] = []
	for nome: String in g.compito["gruppi"]:
		prede.append_array(b.in_scena(StringName(nome)))
	if prede.is_empty():
		_attacco_finito(b, g)
		return
	_prede(b, g, prede)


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
			if o.id == p.vietato:
				continue
			var c: float = (o.pos - a.pos).length() + 900.0 * float(presi.get(o.id, 0))
			if sq.bersaglio[i] == o.id:
				c -= 700.0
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
	sq.meta = Vector3(centro.x, g.inizio.y, centro.z)
	sq.ha_meta = true
	g.separati = piano(sq.capo.pos, centro) < float(g.compito["separa_a_m"])
	return not g.separati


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
		g.libera(i, 2)
		var k: int = quanti.get(s, 0)
		quanti[s] = k + 1
		if k == 0:
			capi[s] = a
			if g.finito.has(a.id):
				_vai(a, Vector3(uscita.x, g.inizio.y, uscita.z), g.velocita * 1.12)
				continue
			var meta: Vector3 = b.luogo(StringName(bersagli[s]))
			var oriz: float = piano(meta, a.pos)
			_vai(a, Vector3(meta.x, g.inizio.y, meta.z), g.velocita, oriz < 3500.0)
			a.intento.nota = &"corsa di bombardamento"
			var volo: float = Ordigno.tempo_di_caduta(a.pos.y - meta.y, a.vel.y)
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
		if d.length_squared() < 500.0 * 500.0:
			b.sgancia(a, g.nome, bersaglio, meta + Vector3(d.x, 0.0, d.z) * 0.6, g.compito["errore_m"], CORREGGE_QUOTA)
		g.finito[a.id] = true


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
		var meta: Vector3 = b.luogo(StringName(bersagli[s]))
		var alto: float = a.pos.y - meta.y
		var oriz: float = piano(meta, a.pos)
		match g.fase.get(a.id, Fase.ARRIVA):
			Fase.ARRIVA:
				# chi viene dopo resta un po' indietro: scenderà quando tocca a lui
				_vai(a, Vector3(meta.x, g.inizio.y, meta.z), g.velocita - 5.0 * k)
				a.intento.nota = &"verso il bersaglio"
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
				if alto < float(g.compito["sgancio_quota_m"]):
					b.sgancia(a, g.nome, b.bersaglio(StringName(bersagli[s])), meta, g.compito["errore_m"], CORREGGE_PICCHIATA)
					g.finito[a.id] = true
					g.fase[a.id] = Fase.FUORI
			_:
				_scappa_basso(b, a, uscita)
	_controlla_finito(b, g)


## dopo lo sgancio: si richiama, poi via rasente al mare
static func _scappa_basso(b: Battaglia, a: Aereo, uscita: Vector3) -> void:
	var libera: float = a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z)
	_vai(a, Vector3(uscita.x, 70.0, uscita.z), VoloLontano.vel_massima(a.tipo), false, 1.2)
	if a.vel.y < -12.0 or libera < 60.0:
		var h: Vector3 = _verso(a.vel, Vector3.FORWARD)
		a.intento.dir = Vector3(h.x, 0.35, h.z).normalized()
		a.intento.virata_max = 2.0
	a.intento.nota = &"via, bassi sul mare"
