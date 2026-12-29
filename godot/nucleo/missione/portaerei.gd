class_name Portaerei
extends RefCounted
## Le operazioni di ponte in una battaglia: chi comincia in fila sul ponte, le partenze dei gruppi uno alla volta, le ruote che toccano,
## l'ufficiale di segnalazione. Tutto statico: lo stato sta in Ponte (dove si sta), Rullaggio (chi ci sta) e GruppoMissione.partenza.
## Si parte di corsa, con la nave contro vento [DA VERIFICARE se nel 1942 su Hornet ed Enterprise i Dauntless usassero la catapulta]; dal
## 1944 anche dalla catapulta di prua. Chi gioca, dopo un appontaggio, ricomincia da poppa (in_cima) [scelta di gioco].

const POSTI: int = 7                   ## quanti ne stanno in fila; il posto 0 è il primo a partire e ha il ponte più corto davanti
const FILA: float = 14.0               ## m fra un aereo e l'altro: il più lungo, il TBF, è 12,5
const AVANTI: int = 9                  ## altri posti davanti allo 0, da -1 a -9 verso prua: solo per chi resta fermo («fermi»), lì non c'è corsa per partire
const DALLA_POPPA: float = 8.0         ## m dal bordo all'ultimo posto
const CATAPULTA: Vector2 = Vector2(-5.0, 2.5)   ## la catapulta: m a sinistra della corsia, e dalla fine della corsa al bordo di prua
const TOCCATO: float = 12.0            ## m fra due aerei sul ponte sotto cui si urtano

## PISTA di pista.js: che cosa è ancora un atterraggio
const ALLINEA: float = 0.8             ## coseno fra il muso e l'asse
const BANCATA: float = 0.34            ## seno dell'inclinazione
const MUSO: Vector2 = Vector2(-0.25, 0.36)
const DISCESA_DURA: float = 6.0        ## m/s rispetto al ponte che sale e scende
const DISCESA_MAX: float = 10.0
const DANNO_DURO: float = 0.3          ## quanto si rovinano le radici delle ali, dove sono attaccate le gambe
const SOTTO_IL_BORDO: float = 1.2      ## m: con le ruote più in basso di così si prende la poppa, non il ponte
const MARGINE_PISTA: Vector2 = Vector2(6.0, 12.0)   ## m di lato e oltre i capi, solo a terra

## l'ufficiale di segnalazione: le soglie di passoLso (volo.js)
const ALTO: float = 12.0               ## m
const BASSO: float = 8.0
const DI_LATO: float = 14.0
const BUONO: float = 5.0
const LENTO: float = 0.1               ## in meno della velocità col freno
const VELOCE: float = 0.2              ## in più [scelta di gioco: nel gioco web non c'è]
const VELOCITA_DA: float = 900.0       ## m: più lontano la velocità non conta
const IN_LINEA: float = 0.82           ## coseno fra la rotta e quella della nave

## la riunione di chi è partito [scelte di gioco]
const VEL_RIUNIONE: float = 1.25       ## volte la minima: chi è davanti va piano
const QUOTA_RIUNIONE: float = 200.0
const A_POSTO: float = 120.0           ## m dal proprio posto
const RIUNIONE_MAX: float = 75.0       ## s dall'ultimo decollo: poi si va comunque


static func prepara(b: Battaglia) -> void:
	for n: Nave in b.navi:
		if n.classe == &"portaerei":
			b.ponti.append(Ponte.di_nave(n))
	for m: Dictionary in b.mondo.mappa.get("piste", []):
		b.ponti.append(Ponte.di_pista(m))


## z del posto in fila
static func posto(p: Ponte, n: int) -> float:
	return p.poppa - DALLA_POPPA - FILA * (POSTI - 1 - n)


## mette sul ponte, a motore pronto, gli aerei di un gruppo (o il giocatore): «sul_ponte»: { "nave": …, "posto": …, "lato": metri a dritta, "fermi": resta parcheggiato },
## oppure un aereo solo agganciato alla catapulta di prua: { "nave": …, "catapulta": true } (formato 14)
static func imbarca(b: Battaglia, g: GruppoMissione, d: Dictionary) -> void:
	var p: Ponte = di(b, StringName(d["nave"]))
	if d.get("catapulta", false):
		aggancia(g.membri[0], p)
	else:
		for i: int in g.membri.size():
			posa(g.membri[i], p, int(d["posto"]) + i, float(d.get("lato", 0.0)))
	g.inizio = g.membri[0].pos
	g.partenza = GruppoMissione.Partenza.SUL_PONTE
	g.fermi = d.get("fermi", false)


static func posa(a: Aereo, p: Ponte, n: int, lato: float = 0.0) -> void:
	Rullaggio.su(a, p, a.modello as ModelloVolo, p.corsia + lato, posto(p, n))
	a.carrello = 1.0
	a.comandi.carrello = true


static func aggancia(a: Aereo, p: Ponte) -> void:
	var r: Rullaggio = Rullaggio.su(a, p, a.modello as ModelloVolo, p.corsia + CATAPULTA.x, p.prua + CATAPULTA.y + Rullaggio.CAT_CORSA)
	r.catapulta = Rullaggio.CAT_CORSA
	a.carrello = 1.0
	a.comandi.carrello = true


static func di(b: Battaglia, nome: StringName) -> Ponte:
	for p: Ponte in b.ponti:
		if p.nome == nome:
			return p
	return null


# ---- un passo, dopo che tutti si sono mossi ----

static func passo(b: Battaglia) -> void:
	if b.ponti.is_empty():
		return
	for a: Aereo in b.aerei:
		var r: Rullaggio = a.modello as Rullaggio
		if r != null:
			_a_bordo(b, a, r)
		elif a.vivo and a.comandi.carrello and a.carrello >= 1.0:
			_tocca(b, a, a.modello as ModelloVolo)
		elif a.a_terra and not a.vivo:
			(a.danni as Danni).esplodi(a, b._ev)      # colpito mentre era sul ponte: non resta lì, sospeso, mentre la nave va


static func _evento(b: Battaglia, tipo: Evento.Tipo, a: Aereo, p: Ponte, forza: float, nome: StringName = &"") -> void:
	var e: Evento = b.evento(tipo, a.pos, a.id, p.nave.id if p.nave != null else -1)
	e.nome = nome if nome != &"" else (&"ponte" if p.nave != null else &"pista")
	e.vel = a.vel
	e.forza = forza


static func _a_bordo(b: Battaglia, a: Aereo, r: Rullaggio) -> void:
	match r.successo:
		&"vola":
			r.riprende_il_volo(a)
			_evento(b, Evento.Tipo.DECOLLO, a, r.ponte, a.tas)
			return
		&"cavo":
			_evento(b, Evento.Tipo.AGGANCIO, a, r.ponte, r.cavo)
		&"mancato":
			_evento(b, Evento.Tipo.TOCCO, a, r.ponte, 0.0, &"mancato")
	if r.in_aria:
		if a.vivo:
			_tocca(b, a, r.volo)                      # un rimbalzo lungo su una pista
		return
	a.carrello = 1.0
	_urta_un_altro(b, a, r)
	if r.successo == &"urto":
		_perde(b, a, r.ponte)
	elif a.pos.y <= 1.2:
		a.a_terra = false                             # la nave è affondata sotto di lui: ci pensa Danni


static func _urta_un_altro(b: Battaglia, a: Aereo, r: Rullaggio) -> void:
	if r.v < 0.5:
		return
	for o: Aereo in b.aerei:
		var altro: Rullaggio = o.modello as Rullaggio
		if altro == null or altro == r or altro.ponte != r.ponte or altro.in_aria:
			continue
		var d: Vector2 = Vector2(altro.x - r.x, altro.z - r.z)
		if d.length() < TOCCATO and d.dot(Vector2(Numeri.sen(r.muso), -Numeri.coseno(r.muso))) > 0.0:
			r.urta(r.x, r.z)
			if r.successo == &"urto":
				(o.danni as Danni).esplodi(o, b._ev)
			return


## su una nave si esplode lì, sul ponte; a terra è uno schianto come gli altri
static func _perde(b: Battaglia, a: Aereo, p: Ponte) -> void:
	if p.nave != null:
		(a.danni as Danni).esplodi(a, b._ev)
	else:
		(a.danni as Danni).schianta(a, b._ev, b.mondo)


## le ruote sono arrivate al piano? Se ci arrivano bene da qui l'aereo rulla, se no è perduto
static func _tocca(b: Battaglia, a: Aereo, volo: ModelloVolo) -> void:
	for p: Ponte in b.ponti:
		var q: Vector3 = p.dentro(a.pos)
		var largo: Vector2 = MARGINE_PISTA if p.nave == null else Vector2.ZERO
		if absf(q.y) > 20.0 or not p.sopra(q.x, q.z, largo.y, largo.x):
			continue
		var alto: float = q.y - Rullaggio.ruote(a.tipo)
		if alto > 0.0:
			return
		var muso: Vector3 = a.avanti()
		var piatto: float = sqrt(muso.x * muso.x + muso.z * muso.z)
		var rotta: float = Numeri.arcotan2(muso.x, -muso.z)
		var storto: float = Navigazione._giro(rotta - p.rotta)
		var dritto: float = Numeri.coseno(storto)
		if p.nave == null:
			dritto = absf(dritto)                     # una pista si prende da tutti e due i capi
		var via: Vector3 = a.vel - p.velocita(q.x, q.z)
		if alto < -SOTTO_IL_BORDO or piatto < 0.5 or dritto < ALLINEA or absf(Numeri.sen(a.bancata)) > BANCATA \
				or muso.y < MUSO.x or muso.y > MUSO.y or -via.y > DISCESA_MAX:
			_perde(b, a, p)
			return
		var aria: float = a.tas
		var r: Rullaggio = Rullaggio.su(a, p, volo, q.x, q.z, storto)
		r.v = maxf(0.0, (via.x * muso.x + via.z * muso.z) / piatto)
		r.sale = minf(via.y, 0.0)
		r.sopra = maxf(alto, -Rullaggio.CORSA_GAMBA)
		r.assetto = Numeri.arcotan2(muso.y, piatto)
		r.atterra = true
		r.sceso = true
		r._scrivi(a, aria)
		_evento(b, Evento.Tipo.TOCCO, a, p, -r.sale)
		if -via.y >= DISCESA_DURA:
			_tocco_duro(b, a)
		return


static func _tocco_duro(b: Battaglia, a: Aereo) -> void:
	var d: Danni = a.danni as Danni
	for i: int in d.sagoma.quante:
		if d.sagoma.parte[i] == Sagome.Parte.ALA_RADICE:
			d._botta(a, i, DANNO_DURO * d.pieni[i], b._ev)


# ---- chi gioca, appontato, ricomincia da poppa ----

## Appena è quasi fermo, o il ponte che resta non gli basta più per ripartire (Rullaggio.ce_la_fa). Solo dopo un appontaggio: chi aspetta o
## sta partendo non si tocca, e gli altri aerei mai. Prima la scena si fa nera (SALTO «ponte», forza 0), poi è in cima al ponte, in
## mezzeria, a motore acceso (forza 1). L'annuncio viene subito dopo che la storia ha guardato, così ha visto che era fermo a bordo; il
## rifornimento cominciato continua lassù, da fermo
static func in_cima(b: Battaglia) -> void:
	var a: Aereo = b.giocatore
	var r: Rullaggio = a.modello as Rullaggio
	var si: bool = r != null and r.sceso and r.cavo == 0 and a.vivo and a.a_terra and r.ponte.nave != null and r.ponte.nave.vivo \
			and b.storia.esito == &""
	if b.cima_al < 0:
		if not si or b.passo_n % MotoreMissione.OGNI != 0 or (r.v >= MotoreMissione.FERMO and r.ce_la_fa(a)) or _posto_libero(b, a, r.ponte) < 0:
			return
		b.cima_al = b.passo_n + Battaglia.PRIMA_DEL_SALTO
		_velo(b, 0.0)
	if si:
		r.v = 0.0                                  # nel tempo del nero non rotola via
	if b.passo_n < b.cima_al:
		return
	b.cima_al = -1
	var n: int = _posto_libero(b, a, r.ponte) if si else -1
	if n >= 0:
		a.modello = r.volo                         # posa() ne fa un Rullaggio nuovo, con il modello di volo di prima
		posa(a, r.ponte, n)
		b.secondo.dalla_cima(b.secondi())
	_velo(b, 1.0)                                  # sempre, anche se intanto non c'è più niente da spostare: la scena si riapre


## il posto in fila più a poppa dove non c'è nessuno; -1 = sono tutti presi
static func _posto_libero(b: Battaglia, io: Aereo, p: Ponte) -> int:
	for n: int in range(POSTI - 1, -1, -1):
		var qui: Vector2 = Vector2(p.corsia, posto(p, n))
		var preso: bool = false
		for a: Aereo in b.aerei:
			var r: Rullaggio = a.modello as Rullaggio
			preso = preso or (a != io and a.vivo and r != null and r.ponte == p and not r.in_aria and Vector2(r.x, r.z).distance_to(qui) < TOCCATO)
		if not preso:
			return n
	return -1


static func _velo(b: Battaglia, forza: float) -> void:
	var e: Evento = b.evento(Evento.Tipo.SALTO, b.giocatore.pos, b.giocatore.id)
	e.nome = &"ponte"
	e.forza = forza


# ---- le partenze dei gruppi ----

## vero finché il gruppo è sul ponte o si sta riunendo: il suo compito aspetta. Parte uno alla volta, prima chi è più avanti; chi è già in
## volo va dritto, piano e in salita dolce, e gli altri lo raggiungono
static func partenza(b: Battaglia, g: GruppoMissione, dt: float) -> bool:
	var sq: Squadriglia = g.sq
	if g.fermi:                                       # parcheggiati: il ponte se li porta dietro, e sono un ostacolo vero
		for a: Aereo in sq.membri:
			a.comandi.azzera()
			a.comandi.carrello = true
			a.comandi.freno = true
		return true
	if g.partenza == GruppoMissione.Partenza.FATTA:
		g.inizio.y = maxf(g.inizio.y, sq.capo.pos.y)  # la quota di chi attacca è quella a cui è salito, non quella del ponte
		return false
	var tutti: bool = true
	for a: Aereo in sq.membri:
		var r: Rullaggio = a.modello as Rullaggio
		if r == null:
			if a.comandi.carrello:                    # si è appena staccato
				a.comandi.azzera()
				g.staccato = b.secondi()
			continue
		tutti = false
		var parte: bool = r.in_aria or _davanti_libero(b, r)
		a.comandi.emergenza = parte
		a.comandi.freno = not parte
		a.comandi.beccheggio = 0.5
	var capo: Aereo = sq.capo
	if capo.modello is Rullaggio:
		return true
	var avanti: Vector3 = Compiti._verso(capo.vel, Vector3.FORWARD)
	sq.meta = capo.pos + avanti * 5000.0
	sq.meta.y = maxf(capo.pos.y, QUOTA_RIUNIONE)
	sq.ha_meta = true
	sq.vel_crociera = sq.vel_min * VEL_RIUNIONE
	b.inseguimento.rompe(b, g)                        # chi è già in volo e si ritrova chi gioca in coda non aspetta gli altri
	sq.aggiorna(dt, b.aerei)
	sq.eventi.clear()
	for i: int in sq.membri.size():
		var a: Aereo = sq.membri[i]
		if a.modello is Rullaggio:
			continue
		if sq.libero[i] == 1:
			(a.pilota as PilotaIA).decidi(a, b.sit, dt)
		Formazione.evita(a, b.aerei, sq.apertura)
		sq._suolo(a)
		tutti = tutti and (a == capo or sq.tenute[i].errore < A_POSTO)
	if tutti or (b.secondi() - g.staccato > RIUNIONE_MAX and not sq.membri.any(func(a: Aereo) -> bool: return a.modello is Rullaggio)):
		g.partenza = GruppoMissione.Partenza.FATTA
		sq.ha_meta = false
		sq.vel_crociera = g.velocita
	return true


static func _davanti_libero(b: Battaglia, r: Rullaggio) -> bool:
	for o: Aereo in b.aerei:
		var altro: Rullaggio = o.modello as Rullaggio
		if altro != null and altro != r and altro.ponte == r.ponte and not altro.in_aria and altro.z < r.z:
			return false
	return true


# ---- l'ufficiale di segnalazione ----

## l'errore più grave di chi arriva: alto, basso, destra, sinistra (da che parte sta l'aereo), lento, veloce; buono se non ne ha; «» se non c'è
## niente da dire: non sta arrivando, ha le ruote su, o è fra il buono e il troppo
static func errore(a: Aereo, p: Ponte) -> StringName:
	if not a.vivo or a.a_terra or a.carrello < 1.0:
		return &""
	var piano: float = sqrt(a.vel.x * a.vel.x + a.vel.z * a.vel.z)
	if a.vel.x * Numeri.sen(p.rotta) - a.vel.z * Numeri.coseno(p.rotta) < IN_LINEA * piano:
		return &""
	var s: Vector3 = p.sentiero(a.pos - Vector3(0.0, Rullaggio.ruote(a.tipo), 0.0))
	var giusta: float = VoloArcade.VEL_FRENO * float(VoloArcade.AEREI.get(String(a.tipo), VoloArcade.AEREI["p51"])[0])
	var troppo: float = a.tas / giusta - 1.0 if s.z < VELOCITA_DA else 0.0
	# ognuno in volte la sua soglia: così si confrontano metri e velocità
	var quanto: Dictionary[StringName, float] = {&"alto": s.y / ALTO, &"basso": -s.y / BASSO, &"destra": s.x / DI_LATO, &"sinistra": -s.x / DI_LATO,
		&"lento": -troppo / LENTO, &"veloce": troppo / VELOCE}
	var peggio: StringName = &"alto"
	for k: StringName in quanto:
		if quanto[k] > quanto[peggio]:
			peggio = k
	if quanto[peggio] > 1.0:
		return peggio
	return &"buono" if absf(s.y) < BUONO else &""


## la condizione «sentiero» della missione, in questo momento
static func sul_sentiero(b: Battaglia, c: Dictionary) -> bool:
	var a: Aereo = b.primo_di(StringName(c["chi"]))
	var p: Ponte = di(b, StringName(c["nave"]))
	if a == null or p == null or errore(a, p) != StringName(c["errore"]):
		return false
	var manca: float = p.sentiero(a.pos).z
	return manca <= float(c["da_m"]) and manca >= float(c["a_m"])
