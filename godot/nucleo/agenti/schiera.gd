class_name Schiera
extends RefCounted
## Gli agenti di una partita (docs/godot/agenti/AGENTI.md): le voci «agenti» della missione diventano mezzi veri che hanno un compito,
## vedono, scelgono, si muovono, sparano, cadono e rinascono. La missione dice solo dove andare; come va a finire lo decide la partita.
## Ha un suo caso: una missione senza agenti resta identica a prima.

const RELITTO: float = 40.0          ## s: quanto resta a terra un mezzo distrutto
const VISTA_DA_TERRA: float = 1200.0 ## m: più vicino di così, e davanti, un mezzo nuovo non compare
const VISTA_IN_ARIA: float = 3000.0
const ASCIUTTO: float = 0.6          ## m di quota: sotto è acqua
const IN_ACQUA: float = 0.15         ## un mezzo da sbarco balla sulle onde: quanto è più difficile da prendere di un carro
const CONTRO_CASE: float = 0.12      ## e quante cannonate su quelle «buone» fanno davvero danno a un edificio
const IN_COLONNA_M: float = 26.0     ## m fra un mezzo e il seguente in colonna: si vede che è una colonna, senza toccarsi
const SCHEDE: Dictionary[StringName, Dictionary] = {
	&"carro": {"velocita": 7.0, "portata": 900.0, "tenuta": 3, "raffiche": 3, "raggio": 10.0, "ogni": 3.5, "mira": 0.16},
	&"jeep": {"velocita": 14.0, "portata": 450.0, "tenuta": 1, "raffiche": 1, "raggio": 8.0, "ogni": 2.0, "mira": 0.06},
	&"contraerea": {"velocita": 0.0, "portata": 0.0, "tenuta": 2, "raffiche": 2, "raggio": 9.0, "ogni": 0.0, "mira": 0.0},
}
const ARMI: Dictionary[StringName, Array] = {&"jeep": ["mitragliere_25", "mitragliere_127"]}   ## la mitragliera montata

var voci: Array = []                                ## le voci della missione: un dato, si condivide
var veicoli: Array[Veicolo] = []
var _compiti: Dictionary[StringName, Dictionary] = {}   ## id → voce com'è adesso (compito, punto e quanti cambiano in volo)
var _nascite: Dictionary[StringName, int] = {}          ## id → quanti ne sono nati, per i nomi
var _attese: Dictionary[StringName, PackedFloat64Array] = {}   ## id → quando può rinascere ciascuno dei caduti
var _squadra_aerea: Dictionary[StringName, StringName] = {}    ## id → il gruppo di aerei che vola adesso
var flotta: Flotta = Flotta.new()                       ## le navi che si comandano da sole
var sbarchi: Sbarchi = Sbarchi.new()
var sommergibili: Sommergibili = Sommergibili.new()
var caso: Caso = Caso.new(1)


func prepara(b: Battaglia, dati: Array) -> void:
	voci = dati
	caso = Caso.new((b.seme * 131 + 5) & Numeri.M32)
	for v: Dictionary in voci:
		aggiungi(b, v)


## una squadra nuova, anche a partita cominciata
func aggiungi(b: Battaglia, voce: Dictionary) -> void:
	var id: StringName = StringName(voce["id"])
	var mia: Dictionary = voce.duplicate()
	if voce["cosa"] == "nave":
		flotta.aggiungi(b, mia)
		return
	if voce["cosa"] == "sommergibile":
		sommergibili.aggiungi(b, mia)
		return
	_compiti[id] = mia
	_nascite[id] = 0
	_attese[id] = PackedFloat64Array()
	if voce["cosa"] == "sbarco":
		sbarchi.aggiungi(b, mia)
		return
	if TipiAgenti.in_aria(mia):
		_squadriglia(b, id)
		return
	for i: int in int(mia.get("subito", mia["quanti"])):      # gli altri arrivano coi mezzi da sbarco
		_nasce(b, id)


## cambia compito, punto o quanti a una squadra
func ordina(id: StringName, nuovo: Dictionary) -> void:
	if flotta.voci.has(id):
		flotta.voci[id] = flotta.voci[id].merged(nuovo, true)
		return
	if not _compiti.has(id):
		return
	_compiti[id] = _compiti[id].duplicate()      # un ritratto della partita (Copia) può avere la stessa voce: non si cambia la sua
	for k: String in ["compito", "punto", "quanti", "raggio_m"]:
		if nuovo.has(k):
			_compiti[id][k] = nuovo[k]
	for x: Veicolo in veicoli:
		if x.squadra_agenti == id:
			x.meta = x.pos


## che cos'è il mezzo colpito, per chi conta i punti: «» se non è un agente di terra
func cosa(id: int) -> StringName:
	for x: Veicolo in veicoli:
		if x.id == id:
			return x.cosa
	return &""


## una squadra di terra o di mezzi da sbarco: condizioni («vivi») e segni sullo schermo la chiamano col suo id, come un gruppo della missione
func conosce(id: StringName) -> bool:
	return _compiti.has(id)


func in_piedi(id: StringName) -> Array[Mezzo]:
	var r: Array[Mezzo] = []
	for x: Veicolo in veicoli:
		if x.squadra_agenti == id and x.vivo:
			r.append(x)
	return r


func vivi(b: Battaglia, id: StringName) -> int:
	if flotta.voci.has(id):
		return flotta.vive(b, id)
	if _squadra_aerea.has(id):
		return (b.gruppi[_squadra_aerea[id]] as GruppoMissione).vivi()
	var n: int = 0
	for x: Veicolo in veicoli:
		if x.squadra_agenti == id and x.vivo:
			n += 1
	return n


func passo(b: Battaglia, dt: float) -> void:
	flotta.passo(b)
	sommergibili.passo(b)
	if _compiti.is_empty():
		return
	var t: float = b.secondi()
	# chi precede chi nelle colonne, in un giro solo: cercarlo mezzo per mezzo costava 0,5 ms a fotogramma sopra i campi nemici
	var precede: Dictionary[Veicolo, Veicolo] = {}
	var ultimo: Dictionary[StringName, Veicolo] = {}
	for o: Veicolo in veicoli:
		if o.vivo and _compiti.get(o.squadra_agenti, {}).get("colonna", false):
			precede[o] = ultimo.get(o.squadra_agenti)
			ultimo[o.squadra_agenti] = o
	var i: int = veicoli.size() - 1
	while i >= 0:
		var x: Veicolo = veicoli[i]
		if not x.vivo:
			if x.morto_a < 0.0:
				_caduto(b, x, t)
			elif t - x.morto_a > RELITTO:
				_sgombera(b, x)
			elif x.cosa == &"sbarco":
				x.pos.y -= 0.15 * dt              # va a fondo
		else:
			if x.cosa == &"sbarco":
				sbarchi.muovi(b, x, dt, t)
			elif x.velocita > 0.0:
				var avanti: Veicolo = precede.get(x)
				if avanti != null and not avanti.vivo:          # caduto in questo stesso passo
					avanti = _davanti(_compiti[x.squadra_agenti], x.squadra_agenti, x)
				_muovi(b, x, dt, avanti)
			if x.batteria != null:
				x.batteria.pos = x.pos
				x.batteria.vel = x.vel
			if x.portata > 0.0 and t >= x.prossimo_tiro:
				_tira(b, x, t)
		i -= 1
	if b.passo_n % 60 == 0:
		sbarchi.passo(b, t)
		_rinascite(b, t)


func punto(b: Battaglia, v: Variant) -> Vector3:
	if v is Array:
		var a: Array = v
		return Vector3(a[0], 0.0, a[1])
	var p: Vector3 = b.luogo(StringName(v as String))
	return Vector3.ZERO if is_inf(p.x) else p


## un posto all'asciutto entro `raggio` da `centro`; `centro` se non se ne trova
func _asciutto(b: Battaglia, centro: Vector3, raggio: float) -> Vector3:
	for k: int in 24:
		var p: Vector3 = centro + Vector3(caso.tra(-1.0, 1.0), 0.0, caso.tra(-1.0, 1.0)) * raggio
		var q: float = b.mondo.quota_suolo(p.x, p.z)
		if q > ASCIUTTO:
			return Vector3(p.x, q, p.z)
	return Vector3(centro.x, b.mondo.quota_suolo(centro.x, centro.z), centro.z)


func _fuori_vista(b: Battaglia, p: Vector3, quanto: float) -> bool:
	var d: Vector3 = p - b.giocatore.pos
	return d.length() > quanto or b.giocatore.avanti().dot(d.normalized()) < 0.2


## ne manca qualcuno di quella squadra? Lo chiede chi sbarca, per sapere chi far scendere
func mancano(b: Battaglia, id: StringName) -> bool:
	return _compiti.has(id) and vivi(b, id) < int(_compiti[id]["quanti"])


func nasce_a(b: Battaglia, id: StringName, dove: Vector3) -> void:
	_nasce(b, id, dove)


func togli(b: Battaglia, x: Veicolo) -> void:
	b.congeda(x)
	veicoli.erase(x)


func _nasce(b: Battaglia, id: StringName, dove: Vector3 = Vector3.INF) -> void:
	var v: Dictionary = _compiti[id]
	var cosa: StringName = StringName(v["cosa"])
	var s: Dictionary = SCHEDE[cosa]
	var x: Veicolo = Veicolo.new()
	_nascite[id] += 1
	x.nome = StringName("%s#%d" % [id, _nascite[id]])
	x.cosa = cosa
	x.agente = true
	x.squadra_agenti = id
	x.squadra = Mezzo.USA if v["parte"] == "usa" else Mezzo.GIAPPONE
	x.tipo = TipiAgenti.di(v)
	x.grandezza = b.scala_terra()
	if x.tipo in TipiAgenti.LEGGERI and x.grandezza > 1.0:
		x.grandezza = Battaglia.CARRI_GRANDI
	x.raggio = float(s["raggio"]) * x.grandezza
	x.bombe_per_cadere = 1
	x.raffiche_per_cadere = s["raffiche"]
	x.brucia = &"piccolo"
	x.velocita = (s["velocita"] as float) * caso.tra(0.85, 1.15)
	x.portata = s["portata"]
	x.tenuta = s["tenuta"]
	var nascita: Vector3 = punto(b, v.get("da", v["punto"]))
	x.pos = _asciutto(b, nascita, v.get("sparsi_m", 160.0)) if dove == Vector3.INF else _asciutto(b, dove, 14.0)
	var davanti: Veicolo = _davanti(v, id, null)
	if davanti != null and dove == Vector3.INF:            # in colonna: si nasce dietro all'ultimo
		x.pos = _asciutto(b, davanti.pos - davanti.verso * IN_COLONNA_M, 3.0)
	x.meta = x.pos
	var rotta: Vector3 = punto(b, v["punto"]) - x.pos
	rotta.y = 0.0
	x.verso = rotta.normalized() if rotta.length_squared() > 1.0 else Vector3.FORWARD
	gira(x)
	x.prossimo_tiro = b.secondi() + caso.tra(1.0, 4.0)
	b.arruola(x)
	veicoli.append(x)
	var arma: String = String(x.tipo) if cosa == &"contraerea" else (String(ARMI[cosa][x.squadra]) if ARMI.has(cosa) else "")
	if arma != "" and not v.get("senza_arma", false):
		var g: Batteria = Batteria.new()
		g.id = x.id
		g.agente = true
		g.nome = x.nome
		g.squadra = x.squadra
		g.tipo = StringName(arma)
		g.arma = g.tipo
		g.portata = 1600.0 if cosa == &"contraerea" else 700.0
		g.efficacia = v.get("efficacia", 0.06 if cosa == &"contraerea" else 0.02)
		g.pos = x.pos
		g.accesa = true
		x.batteria = g
		b.batterie.append(g)


static func gira(x: Veicolo) -> void:
	# solo imbardata: l'arco più corto da «avanti» alla rotta; dietro è il caso in cui l'arco non è uno solo
	x.assetto = Quaternion(Vector3.UP, Numeri.PIG) if x.verso.z > 0.999 else Quaternion(Vector3.FORWARD, x.verso)


func _nuova_meta(b: Battaglia, x: Veicolo) -> void:
	var v: Dictionary = _compiti[x.squadra_agenti]
	var centro: Vector3 = punto(b, v["punto"])
	var raggio: float = v.get("raggio_m", 300.0)
	if v["compito"] == "attacca" and Compiti.piano(x.pos, centro) > raggio:
		# avanza a balzi, ognuno per la sua strada
		var avanti: Vector3 = (centro - x.pos).normalized()
		x.meta = _asciutto(b, x.pos + avanti * 180.0, 90.0)
		return
	x.meta = _asciutto(b, centro, raggio)


## il mezzo che precede `x` nella sua colonna (voce con «colonna»): il primo va dove vuole, gli altri gli vanno dietro
func _davanti(v: Dictionary, id: StringName, x: Veicolo) -> Veicolo:
	if not v.get("colonna", false):
		return null
	var prima: Veicolo = null
	for o: Veicolo in veicoli:
		if o == x:
			break
		if o.squadra_agenti == id and o.vivo:
			prima = o
	return prima


func _muovi(b: Battaglia, x: Veicolo, dt: float, davanti_a: Veicolo) -> void:
	var passo_m: float = x.velocita
	if davanti_a != null:
		x.meta = davanti_a.pos - davanti_a.verso * IN_COLONNA_M
		if Compiti.piano(x.pos, x.meta) < 6.0:
			x.vel = Vector3.ZERO
			return
		passo_m = davanti_a.velocita * clampf(Compiti.piano(x.pos, x.meta) / 20.0, 0.6, 1.5)    # chi è rimasto indietro allunga
	var d: Vector3 = x.meta - x.pos
	d.y = 0.0
	if davanti_a == null and d.length_squared() < 225.0:
		_nuova_meta(b, x)
		x.vel = Vector3.ZERO
		return
	x.verso = x.verso.lerp(d.normalized(), minf(1.6 * dt, 1.0)).normalized()
	var poi: Vector3 = x.pos + x.verso * passo_m * dt
	var davanti: Vector3 = x.pos + x.verso * 14.0
	if b.mondo.quota_suolo(davanti.x, davanti.z) <= ASCIUTTO:
		x.verso = -x.verso
		x.meta = _asciutto(b, punto(b, _compiti[x.squadra_agenti]["punto"]), 200.0)
		x.vel = Vector3.ZERO
		gira(x)
		return
	poi.y = b.mondo.quota_suolo(poi.x, poi.z)
	x.vel = x.verso * passo_m
	x.pos = poi
	gira(x)


## tira al mezzo di terra nemico più vicino: il colpo si vede partire e arrivare
func _tira(b: Battaglia, x: Veicolo, t: float) -> void:
	var s: Dictionary = SCHEDE[x.cosa]
	x.prossimo_tiro = t + (s["ogni"] as float) * caso.tra(0.7, 1.3)
	var meglio: Veicolo = null
	var vicino: float = INF
	for o: Veicolo in veicoli:
		if o.squadra == x.squadra or not o.vivo:
			continue
		var q: float = x.pos.distance_squared_to(o.pos)
		if q >= x.portata * x.portata:
			continue
		if o.tenuta <= 1 and o.cosa != &"sbarco" and not b.bot_puo_finire(o):
			q += x.portata * x.portata       # già conciato e non lo si può finire: gli si tira solo se non c'è altro
		if q < vicino:
			vicino = q
			meglio = o
	if meglio == null:
		_contro_le_case(b, x)
		return
	var e: Evento = b.evento(Evento.Tipo.SPARO, x.pos + Vector3(0.0, 2.5, 0.0), x.id)
	e.nome = &"flak_76" if x.cosa == &"carro" else &"tipo99_2"
	e.verso = (meglio.pos - x.pos).normalized()
	e.forza = 1.0
	var in_acqua: bool = meglio.cosa == &"sbarco"
	if caso.numero() < (s["mira"] as float) * (IN_ACQUA if in_acqua else 1.0) and (not in_acqua or sbarchi.puo_affondare()):
		if meglio.tenuta > 1 or in_acqua or b.bot_puo_finire(meglio):     # in acqua decide già il conto qui sopra
			meglio.tenuta -= 1
		if meglio.tenuta <= 0:
			meglio.vivo = false
			b.bot_ha_finito(meglio)
			var boom: Evento = b.evento(Evento.Tipo.ESPLOSIONE, meglio.pos, meglio.id, x.id)
			boom.nome = meglio.tipo
			boom.forza = 1.2
			var fuoco: Evento = b.evento(Evento.Tipo.INCENDIO, meglio.pos, meglio.id)
			fuoco.nome = meglio.brucia
			fuoco.forza = 1.0
			return
	if x.cosa == &"carro":
		var qui: Vector3 = meglio.pos + Vector3(caso.tra(-14.0, 14.0), 1.0, caso.tra(-14.0, 14.0))
		if in_acqua:
			var acqua: Evento = b.evento(Evento.Tipo.SCOPPIO_BOMBA, Vector3(qui.x, 0.0, qui.z), -1, x.id)
			acqua.nome = &"mare"
			acqua.forza = 0.3
		else:
			# terra che schizza, non uno scoppio di contraerea: visto dall'alto sembrerebbe una vampa
			b.evento(Evento.Tipo.COLPO_TERRA, qui, -1, x.id).nome = &"granata"


## senza più nessuno davanti, un carro tira a ciò che è in piedi: solo se la voce lo dice (`distrugge_entro_m`)
func _contro_le_case(b: Battaglia, x: Veicolo) -> void:
	var entro: float = _compiti[x.squadra_agenti].get("distrugge_entro_m", 0.0)
	var meglio: Installazione = null
	for nome: StringName in b.installazioni:
		var o: Installazione = b.installazioni[nome]
		if o.vivo and o.squadra != x.squadra and not (o is Veicolo or o is Batteria) and Compiti.piano(o.pos, x.pos) < entro:
			entro = Compiti.piano(o.pos, x.pos)
			meglio = o
	if meglio == null:
		return
	var e: Evento = b.evento(Evento.Tipo.SPARO, x.pos + Vector3(0.0, 2.5, 0.0), x.id)
	e.nome = &"flak_76"
	e.verso = (meglio.pos - x.pos).normalized()
	e.forza = 1.0
	if caso.numero() < CONTRO_CASE:
		b.colpisci(meglio.nome, x.id)


func _caduto(b: Battaglia, x: Veicolo, t: float) -> void:
	x.morto_a = t
	x.vel = Vector3.ZERO
	if x.batteria != null:
		x.batteria.vivo = false
	var ogni: float = _compiti[x.squadra_agenti].get("rinasce_s", 0.0)
	if ogni > 0.0:
		_attese[x.squadra_agenti].append(t + ogni)


func _sgombera(b: Battaglia, x: Veicolo) -> void:
	var spento: Evento = b.evento(Evento.Tipo.INCENDIO, x.pos, x.id)
	spento.forza = 0.0
	togli(b, x)


func _rinascite(b: Battaglia, t: float) -> void:
	for id: StringName in _compiti:
		var v: Dictionary = _compiti[id]
		if TipiAgenti.in_aria(v):
			_rinasce_in_aria(b, id, t)
			continue
		var attese: PackedFloat64Array = _attese[id]
		if attese.is_empty() or t < attese[0]:
			continue
		if vivi(b, id) >= int(v["quanti"]):
			attese.remove_at(0)
		elif _fuori_vista(b, punto(b, v.get("da", v["punto"])), VISTA_DA_TERRA):
			attese.remove_at(0)
			_nasce(b, id)
		_attese[id] = attese


func _squadriglia(b: Battaglia, id: StringName) -> void:
	var v: Dictionary = _compiti[id]
	_nascite[id] += 1
	var nome: StringName = StringName("%s#%d" % [id, _nascite[id]])
	var centro: Vector3 = punto(b, v["punto"])
	# arriva da fuori: dal lato opposto a chi gioca
	var via: Vector3 = centro - b.giocatore.pos
	via.y = 0.0
	via = via.normalized() if via.length_squared() > 1.0 else Vector3.FORWARD
	var p: Vector3 = centro + via * 3200.0 + via.cross(Vector3.UP) * caso.tra(-900.0, 900.0)
	var quanti: int = v["quanti"]
	b.arruola_in_volo({"id": String(nome), "tipo": v["tipo"], "parte": v["parte"], "ruolo": v["cosa"] if v["cosa"] == "caccia" else "picchiatore",
		"quanti": quanti, "esperienza": v.get("esperienza", "normale"), "formazione": "sezione" if quanti <= 2 else "shotai",
		"pos": [p.x, v.get("quota_m", 900.0), p.z], "verso": -via,
		"compito": {"tipo": "pattuglia", "centro": v["punto"], "raggio_m": v.get("raggio_m", 1200.0), "ingaggia_m": v.get("ingaggia_m", 2000.0)}})
	_squadra_aerea[id] = nome


## una squadriglia finita (e senza più relitti in aria) lascia il posto alla seguente, dopo l'attesa e lontano dagli occhi
func _rinasce_in_aria(b: Battaglia, id: StringName, t: float) -> void:
	var v: Dictionary = _compiti[id]
	var attese: PackedFloat64Array = _attese[id]
	var ogni: float = v.get("rinasce_s", 0.0)
	if ogni <= 0.0 or (b.gruppi[_squadra_aerea[id]] as GruppoMissione).vivi() > 0:
		return
	if attese.is_empty():
		attese.append(t + ogni)
		_attese[id] = attese
		return
	if t < attese[0] or not _fuori_vista(b, punto(b, v["punto"]), VISTA_IN_ARIA) or not b.sciogli(_squadra_aerea[id]):
		return
	attese.clear()
	_attese[id] = attese
	_squadriglia(b, id)
