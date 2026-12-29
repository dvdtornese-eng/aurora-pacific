class_name Manovre
extends RefCounted
## La libreria delle manovre. Ognuna ha un inizio (avvia), uno svolgimento a fasi (passo), una fine e un motivo (chiudi),
## e un tempo massimo. Lo stato sta nel PilotaIA: qui non si crea niente.

enum Tipo { NESSUNA, ANTICIPO, PURO, RITARDO, YOYO_ALTO, YOYO_BASSO, BOOM_ZOOM, FRONTALE, ROTTURA, FORBICI, SPLIT_S, SPIRALE, PICCHIATA, SOLE, RIFUGIO, SALITA, ESTENSIONE, PATTUGLIA, RICONGIUNGI, RIENTRO, PICCHIATA_BOMBA, SILURO, BOMBARDAMENTO, PASSAGGI, FIANCO, DANZA, TAGLIO }

const NOMI: Array[StringName] = [&"", &"inseguo d'anticipo", &"inseguo puro", &"inseguo in ritardo", &"yo-yo alto", &"yo-yo basso", &"picchio e risalgo", &"passaggio frontale", &"virata di rottura", &"forbici", &"mezzo rovesciamento e giù", &"spirale in discesa", &"scappo in picchiata", &"verso il sole", &"vado dagli amici", &"prendo quota", &"mi allontano", &"pattuglio", &"raggiungo il capo", &"rientro", &"picchiata sul bersaglio", &"corsa di siluro", &"bombardamento in quota", &"colpisco e scappo", &"passaggio di fianco dall'alto", &"serpeggio", &"gli taglio la strada"]
const T_MAX: Array[float] = [0.0, 12.0, 8.0, 6.0, 5.0, 5.0, 25.0, 12.0, 5.0, 9.0, 8.0, 8.0, 12.0, 8.0, 10.0, 14.0, 15.0, 20.0, 30.0, 60.0, 90.0, 90.0, 120.0, 60.0, 90.0, 13.0, 11.0]
const SPARA: Array[bool] = [false, true, true, true, true, true, true, true, false, false, false, false, false, false, false, false, false, false, false, false, false, false, false, true, true, false, false]


static func avvia(p: PilotaIA, a: Aereo, tipo: int) -> void:
	if p.manovra == tipo:
		return
	p.manovra = tipo
	p.fase = 0
	p.manovra_da = p.tempo
	p.fase_da = p.tempo
	p._mira_prima = Vector3.ZERO
	p._tasso = Vector3.ZERO
	var f: Vector3 = a.avanti()
	var h: Vector3 = Vector3(f.x, 0.0, f.z)
	p.rotta = h.normalized() if h.length_squared() > 0.01 else Vector3.FORWARD
	var o: Aereo = p.minac if p.minac != null else p.bers
	if o != null:
		p.lato = 1.0 if (o.pos - a.pos).dot(a.destra()) >= 0.0 else -1.0


static func chiudi(p: PilotaIA, motivo: StringName) -> void:
	if p.manovra == Tipo.NESSUNA:
		return
	p.manovra = Tipo.NESSUNA
	p.motivo_fine = motivo


## dopo ogni decisione: se non c'è una manovra in corso (o quella in corso non serve più) se ne sceglie una
static func scegli(p: PilotaIA, a: Aereo, s: Situazione) -> void:
	# contro chi ha un mitragliere in coda non ci si mette dietro: solo il novellino ci casca
	if (p.profilo.esperienza > 0 or p.stile == PilotaIA.Stile.PASSATA) and p.bers != null and p.obiettivo in [PilotaIA.Obiettivo.ATTACCA, PilotaIA.Obiettivo.AIUTO, PilotaIA.Obiettivo.ENERGIA] and ProfiliIA.difesa_dietro(p.bers.tipo) > 0:
		avvia(p, a, Tipo.FIANCO)
		return
	# chi combatte di energia contro chi vira ha un solo modo di combattere, attacco e difesa insieme
	if (p.contro_virata or p.stile == PilotaIA.Stile.PASSATA and p.obiettivo != PilotaIA.Obiettivo.DIFESA) and p.obiettivo in [PilotaIA.Obiettivo.ATTACCA, PilotaIA.Obiettivo.AIUTO, PilotaIA.Obiettivo.DIFESA, PilotaIA.Obiettivo.ENERGIA]:
		avvia(p, a, Tipo.PASSAGGI)
		return
	match p.obiettivo:
		PilotaIA.Obiettivo.ATTACCA, PilotaIA.Obiettivo.AIUTO:
			_scegli_attacco(p, a, s)
		PilotaIA.Obiettivo.DIFESA:
			if p.manovra != Tipo.DANZA and (p.dietro != null or p.manovra < Tipo.ROTTURA or p.manovra > Tipo.RIFUGIO):
				_scegli_difesa(p, a, s)
		PilotaIA.Obiettivo.ENERGIA:
			avvia(p, a, Tipo.SALITA)
		PilotaIA.Obiettivo.DISIMPEGNO:
			avvia(p, a, Tipo.ESTENSIONE)
		PilotaIA.Obiettivo.RIENTRO:
			avvia(p, a, Tipo.RIENTRO)
		PilotaIA.Obiettivo.RICONGIUNGI:
			avvia(p, a, Tipo.RICONGIUNGI)
		PilotaIA.Obiettivo.MISSIONE:
			if p.profilo.dottrina == ProfiliIA.Dottrina.ATTACCO:
				avvia(p, a, Tipo.PICCHIATA_BOMBA)
			elif p.profilo.dottrina == ProfiliIA.Dottrina.SILURO:
				avvia(p, a, Tipo.SILURO)
			else:
				avvia(p, a, Tipo.BOMBARDAMENTO)
		_:
			avvia(p, a, Tipo.PATTUGLIA)


static func _scegli_attacco(p: PilotaIA, a: Aereo, s: Situazione) -> void:
	if p.bers == null:
		avvia(p, a, Tipo.PATTUGLIA)
		return
	var d: Vector3 = p.bers.pos - a.pos
	var dist: float = d.length() + 0.001
	var u: Vector3 = d / dist
	var ata: float = a.avanti().dot(u)          # coseni: 1 = davanti
	var asp: float = p.bers.avanti().dot(u)     # 1 = gli sto in coda, -1 = di fronte
	var chiude: float = -(p.bers.vel - a.vel).dot(u)
	var liv: int = p.profilo.esperienza
	var corrente: int = p.manovra
	var eta: float = p.tempo - p.manovra_da
	# le manovre lunghe si finiscono
	if corrente == Tipo.BOOM_ZOOM or corrente == Tipo.FRONTALE or corrente == Tipo.YOYO_ALTO or corrente == Tipo.YOYO_BASSO:
		return
	if corrente >= Tipo.ANTICIPO and corrente <= Tipo.RITARDO and eta < 1.2:
		return
	if asp < -0.6 and ata > 0.7 and dist < 1200.0 and dist > 250.0 and p.stile != PilotaIA.Stile.CODA:
		avvia(p, a, Tipo.FRONTALE)
		return
	if liv > 0 and dist < 350.0 and chiude > 30.0 and ata > 0.3 and asp > 0.2:
		avvia(p, a, Tipo.YOYO_ALTO)      # sto per passargli davanti
		return
	if p.profilo.dottrina == ProfiliIA.Dottrina.ENERGIA and p.stile <= PilotaIA.Stile.PASSATA:
		if liv > 0 and s.d_energia > 300.0 and dist > 500.0 and a.pos.y > p.bers.pos.y + 150.0 and asp > -0.3:
			avvia(p, a, Tipo.BOOM_ZOOM)
			return
	elif liv > 0 and dist > 300.0 and dist < 800.0 and asp > 0.3 and ata > 0.5 and chiude < 5.0 and s.quota_libera > 500.0:
		avvia(p, a, Tipo.YOYO_BASSO)     # non lo raggiungo in virata: scambio quota con velocità
		return
	if liv == 0:
		avvia(p, a, Tipo.PURO if dist > 400.0 or asp < 0.3 else Tipo.ANTICIPO)
	elif dist < 220.0 and asp < 0.3 and chiude > 15.0:
		avvia(p, a, Tipo.RITARDO)        # vicino e di traverso: resto dietro la sua coda
	elif dist > 900.0 and asp > 0.0:
		avvia(p, a, Tipo.PURO)
	else:
		avvia(p, a, Tipo.ANTICIPO)


## con chi gioca che lo minaccia ma non lo insegue ancora (Inseguimento): quante volte su cento danza invece di una rottura secca
const DANZA_QUANTO: Array[float] = [1.0, 0.8, 0.55, 0.35]
## chi è inseguito fa una figura dopo l'altra, e fra l'una e l'altra vola quasi dritto: lì si spara. Le figure sono in quest'ordine;
## ognuno comincia da un punto diverso, così due nemici vicini non fanno la stessa
enum Figura { FINESTRA, SU, BOTTE, ROTTURA, PICCHIA, CERCHIO }
const FIGURE: Array[int] = [Figura.FINESTRA, Figura.SU, Figura.FINESTRA, Figura.BOTTE, Figura.FINESTRA, Figura.ROTTURA,
	Figura.FINESTRA, Figura.PICCHIA, Figura.FINESTRA, Figura.CERCHIO]
const FIGURA_DURA: Array[float] = [0.0, 2.6, 3.0, 3.0, 2.8, 4.0]     ## s; la finestra dipende da chi vola
const FINESTRA_DURA: Array[float] = [3.0, 2.4, 2.0, 1.6]             ## s, per esperienza (chi è prudente un po' di più)
const DANZA_VIRA: float = 0.75         ## della virata che regge, nelle finestre: una mano la segue
const DANZA_STRETTA: float = 1.1      ## nelle rotture: lì chi insegue deve tirare
const DANZA_ADDOSSO: float = 130.0     ## m: con chi gioca così vicino la finestra si chiude subito
const DANZA_BOTTE: float = 2.9         ## s per un giro intero d'ali
const DANZA_FASCIA: float = 130.0      ## m sopra e sotto la quota da cui cominciano le figure
const TAGLIO_DAVANTI: float = 150.0    ## m davanti al muso di chi gioca: passa grande sullo schermo e non lo tocca
const TAGLIO_SCARTO: float = 24.0      ## m più in alto o più in basso di lui
const TAGLIO_LATO: float = 45.0        ## m di fianco, quando non arriva di traverso ma muso contro muso o da dietro
const TAGLIO_ESCE: float = 2.6         ## s: poi torna a combattere
const TAGLIO_RIPOSA: float = 7.0       ## s prima che tocchi di nuovo allo stesso
const RESTA_ENTRO: float = 1000.0      ## m da chi gioca: più in là, chi manovra piega verso di lui
const RESTA_PIEGA: float = 1100.0      ## m oltre i quali la piega è tutta
const RESTA_FINO_A: float = 4000.0     ## m: chi combatte più lontano di così fa la sua battaglia

static func _scegli_difesa(p: PilotaIA, a: Aereo, s: Situazione) -> void:
	if p.minac == null:
		return
	var liv: int = p.profilo.esperienza
	if p.dietro != null or p.inseguibile and p.minac.giocatore and p.caso.numero() < DANZA_QUANTO[liv]:
		avvia(p, a, Tipo.DANZA)
		return
	var alto: float = s.quota_libera
	var dist: float = (p.minac.pos - a.pos).length()
	var energia: bool = p.profilo.dottrina == ProfiliIA.Dottrina.ENERGIA
	var zero: bool = ProfiliIA.dottrina_di(p.minac.tipo) == ProfiliIA.Dottrina.VIRATA
	var sole: Vector3 = s.mondo.sole
	# pesi delle mosse possibili (zero = non si può o il pilota non la conosce)
	var rottura: float = 1.0
	var forbici: float = 0.0
	var split: float = 0.0
	var spirale: float = 0.25 if alto > 600.0 else 0.0
	var picchiata: float = 0.0
	var verso_sole: float = 0.0
	var amici: float = 0.0
	if liv >= 1:
		if s.minaccia_chiusura > 15.0 and dist < 300.0:
			forbici = 0.5 if energia else 1.3
		if alto > 900.0 and a.tas < 120.0:
			split = 0.4
		if energia and zero and alto > 900.0:
			picchiata = 1.4
		elif energia and alto > 900.0:
			picchiata = 0.5
		if s.amico_vicino != null:
			amici = 0.5 * p.profilo.disciplina
	if liv >= 2 and sole.y > 0.2 and sole.dot(a.avanti()) > -0.2 and alto > 250.0 and dist > 250.0:
		verso_sole = 0.5
	if liv == 0:
		spirale *= 2.0
	var x: float = p.caso.numero() * (rottura + forbici + split + spirale + picchiata + verso_sole + amici)
	var scelta: int = Tipo.ROTTURA
	x -= rottura
	if x > 0.0:
		x -= forbici
		scelta = Tipo.FORBICI
	if x > 0.0:
		x -= split
		scelta = Tipo.SPLIT_S
	if x > 0.0:
		x -= spirale
		scelta = Tipo.SPIRALE
	if x > 0.0:
		x -= picchiata
		scelta = Tipo.PICCHIATA
	if x > 0.0:
		x -= verso_sole
		scelta = Tipo.SOLE
	if x > 0.0:
		scelta = Tipo.RIFUGIO
	avvia(p, a, scelta)


## colpisco e scappo: soglie di gioco, tarate sui duelli di prova [DA VERIFICARE]
const TE_VANTAGGIO: float = 150.0   ## m di energia in più per attaccare
const TE_VEL_ATTACCO: float = 100.0 ## m/s sotto i quali non si attacca
const TE_VELOCE: float = 140.0      ## m/s di velocità massima sotto i quali le soglie scendono in proporzione
const TE_STACCO: float = 130.0      ## m: fine del passaggio
const TE_ROMPI: float = 0.87        ## nel frontale si scarta a questa frazione della distanza degli altri
const TE_TIRATA: float = 1.4        ## quanto si tira nel passaggio (multiplo della virata sostenibile)
const TE_USCITA: float = 800.0      ## m: fine dell'uscita
const TE_TROPPO_SOPRA: float = 1000.0 ## m: più in alto di così non si sale ancora. In op8-g1 due Hellcat, 2900 m sopra, non attaccavano mai (22/12)
const TE_SPAZIO: float = 1000.0     ## m: sotto, e con lui di lato o dietro, non ci si gira


static func _fase(p: PilotaIA, n: int) -> void:
	p.fase = n
	p.fase_da = p.tempo


static func _piano(v: Vector3, scorta: Vector3) -> Vector3:
	var h: Vector3 = Vector3(v.x, 0.0, v.z)
	return h.normalized() if h.length_squared() > 1e-4 else scorta


## velocità per stare dietro a un bersaglio senza passargli davanti (il novellino va a tutta)
static func _vel_inseguo(p: PilotaIA, a: Aereo, dist: float) -> float:
	var massima: float = VoloLontano.vel_limite(a.tipo)
	if p.profilo.esperienza == 0 or p.bers == null:
		return massima
	var dietro: float = p.bers.avanti().dot(p.bers.pos - a.pos) / maxf(dist, 1.0)
	if dietro < 0.3 or dist > 700.0:
		return massima
	return clampf(p.bers.tas + (dist - 180.0) * 0.12, VoloLontano.vel_crociera(a.tipo) * 0.75, massima)


static func passo(p: PilotaIA, a: Aereo, mondo: MondoSim, dt: float) -> void:
	var it: Intento = a.intento
	var m: int = p.manovra
	var f: Vector3 = a.avanti()
	if m == Tipo.NESSUNA:
		it.dir = _piano(f, p.rotta)
		it.nota = &"guardo intorno"
		return
	it.nota = NOMI[m]
	var t: float = p.tempo - p.manovra_da
	var tf: float = p.tempo - p.fase_da
	if t > T_MAX[m]:
		chiudi(p, &"tempo finito")
		it.dir = _piano(f, p.rotta)
		return
	var vmax: float = VoloLontano.vel_massima(a.tipo)
	var vne: float = VoloLontano.vel_limite(a.tipo)
	var vcr: float = VoloLontano.vel_crociera(a.tipo)
	var alto: float = a.pos.y - mondo.quota_suolo(a.pos.x, a.pos.z)
	var o: Aereo = p.bers
	var mi: Aereo = p.minac
	if m >= Tipo.ANTICIPO and m <= Tipo.FRONTALE and o == null:
		chiudi(p, &"bersaglio perso")
		it.dir = _piano(f, p.rotta)
		return
	var d: Vector3 = Vector3.ZERO
	var dist: float = 0.0
	if o != null:
		d = o.pos - a.pos
		dist = d.length() + 0.001
	var destra: Vector3 = _piano(a.destra(), Vector3.RIGHT)

	match m:
		Tipo.ANTICIPO, Tipo.PURO, Tipo.RITARDO:
			var u: Vector3
			if m == Tipo.PURO:
				u = d / dist
			elif m == Tipo.RITARDO:
				u = (d - o.avanti() * minf(dist * 0.4, 120.0)).normalized()
			elif dist < 800.0:
				u = p.mira(a, o, true)
			else:
				u = (d + o.vel * (dist / 250.0)).normalized()
			it.dir = p.insegui(u, dt)
			it.vel = _vel_inseguo(p, a, dist)
			it.virata_max = 1.35 if p.profilo.dottrina == ProfiliIA.Dottrina.VIRATA or dist < 500.0 else 1.1
			if dist < 70.0 and f.dot(d) > 0.4 * dist:
				it.dir = (it.dir + Vector3(0.0, 0.5, 0.0)).normalized()    # non si sperona
		Tipo.YOYO_ALTO:
			if p.fase == 0:
				it.dir = (d / dist + Vector3(0.0, 0.8, 0.0)).normalized()
				it.vel = vcr * 0.9
				if tf > 1.4:
					_fase(p, 1)
			else:
				it.dir = p.insegui(p.mira(a, o, true), dt)
				it.vel = _vel_inseguo(p, a, dist)
				it.virata_max = 1.35
				if tf > 2.0:
					chiudi(p, &"fatto")
		Tipo.YOYO_BASSO:
			var taglio: Vector3 = (d + o.vel * 1.2).normalized()
			it.vel = vne
			it.virata_max = 1.25
			if p.fase == 0:
				it.dir = (taglio + Vector3(0.0, -0.35, 0.0)).normalized()
				if tf > 2.2 or alto < 400.0:
					_fase(p, 1)
			else:
				it.dir = p.insegui(p.mira(a, o, true), dt)
				if tf > 2.0:
					chiudi(p, &"fatto")
		Tipo.BOOM_ZOOM:
			if p.fase == 0:
				it.dir = p.insegui(p.mira(a, o, true) if dist < 700.0 else (d + o.vel * (dist / 250.0)).normalized(), dt)
				it.vel = vne
				it.virata_max = 1.0
				# si tira via se si è arrivati addosso, se è sfilato di lato o se si è scesi sotto di lui
				if dist < 150.0 or (tf > 1.0 and f.dot(d) < 0.55 * dist and dist < 500.0) or a.pos.y < o.pos.y - 120.0:
					_fase(p, 1)
					p.rotta = _piano(f, p.rotta)
			else:
				it.dir = Vector3(p.rotta.x, 0.55, p.rotta.z).normalized()
				it.vel = vmax
				if tf > 5.0 or a.tas < vcr * 0.8:
					chiudi(p, &"risalito")
		Tipo.PASSAGGI:
			_passaggi(p, a, alto, dt)
		Tipo.FIANCO:
			_fianco(p, a, alto, dt)
		Tipo.FRONTALE:
			if p.fase == 0:
				it.dir = p.insegui(p.mira(a, o, true), dt)
				it.vel = vmax
				# il novellino scarta tardi, chi è prudente prima
				if dist < 110.0 + 160.0 * p.profilo.prudenza or f.dot(d) < 0.0:
					_fase(p, 1)
					p.rotta = _piano(f, p.rotta)
			else:
				# uscita: il novellino tira dritto; gli altri si rigirano subito in salita (chi ha energia più ripido)
				var su: float = 0.45 if p.profilo.dottrina == ProfiliIA.Dottrina.ENERGIA else 0.2
				if p.profilo.esperienza == 0:
					it.dir = (p.rotta + Vector3(0.0, su, 0.0)).normalized()
				elif tf < 0.8:
					it.dir = (p.rotta * 0.3 + destra * p.lato + Vector3(0.0, su, 0.0)).normalized()
					it.virata_max = 1.6
				else:
					it.dir = (d / dist + Vector3(0.0, su, 0.0)).normalized()
					it.virata_max = 1.6
				it.vel = vcr
				if tf > 4.0 or (tf > 1.0 and f.dot(d) > 0.8 * dist):
					chiudi(p, &"fatto")
		Tipo.ROTTURA:
			if mi == null:
				chiudi(p, &"non è più in coda")
				it.dir = _piano(f, p.rotta)
				return
			# si vira verso di lui, stretto
			it.dir = (_piano(f, p.rotta) * 0.15 + destra * p.lato + Vector3(0.0, -0.08, 0.0)).normalized()
			it.virata_max = 2.0
			it.vel = vcr
		Tipo.FORBICI:
			var lato: float = p.lato if int(floorf(t / 1.5)) % 2 == 0 else -p.lato
			it.dir = (p.rotta * 0.25 + p.rotta.cross(Vector3.UP) * lato + Vector3(0.0, 0.05, 0.0)).normalized()
			it.virata_max = 1.8
			it.vel = vcr * 0.7
			if mi == null and t > 2.0:
				chiudi(p, &"non è più in coda")
		Tipo.SPLIT_S:
			if p.fase == 0:
				it.dir = (-p.rotta * 0.25 + Vector3.DOWN).normalized()
				it.virata_max = 1.8
				if f.y < -0.6 or alto < 650.0:
					_fase(p, 1)
			else:
				it.dir = -p.rotta
				it.virata_max = 1.8
				it.vel = vmax
				if (f.dot(-p.rotta) > 0.85) or tf > 4.0:
					chiudi(p, &"uscito in senso opposto")
		Tipo.SPIRALE:
			it.dir = (_piano(f, p.rotta) * 0.45 + destra * p.lato * 0.7 + Vector3(0.0, -0.4, 0.0)).normalized()
			it.virata_max = 1.4
			it.vel = vmax
			if alto < 450.0 or (mi == null and t > 3.0):
				chiudi(p, &"abbastanza giù")
		Tipo.PICCHIATA:
			var via: Vector3 = p.rotta if mi == null else _piano(a.pos - mi.pos, p.rotta)
			var pendenza: float = 0.0 if alto < 700.0 else -0.6
			it.dir = (via + Vector3(0.0, pendenza, 0.0)).normalized()
			it.vel = vne
			if (mi == null and t > 4.0) or (alto < 500.0 and t > 3.0):
				chiudi(p, &"seminato" if mi == null else &"quota finita")
		Tipo.SOLE:
			var s: Vector3 = mondo.sole
			var h: Vector3 = _piano(s, p.rotta)
			it.dir = Vector3(h.x, clampf(s.y, 0.2, 0.6), h.z).normalized()
			it.vel = vmax
			it.virata_max = 1.6
			if mi == null and t > 3.0:
				chiudi(p, &"non è più in coda")
		Tipo.DANZA:
			_danza(p, a, t, alto, vcr)
			if mi == null and t > 3.0:
				chiudi(p, &"non è più in coda")
		Tipo.TAGLIO:
			_taglio(p, a, alto)
		Tipo.RIFUGIO:
			var r: Aereo = p.rifugio
			if r == null or not r.vivo:
				chiudi(p, &"amico perso")
				it.dir = _piano(f, p.rotta)
				return
			var verso: Vector3 = (r.pos - a.pos).normalized()
			it.dir = (verso + destra * Numeri.sen(t * 2.6) * 0.45).normalized()    # serpeggia: non si lascia mirare
			it.virata_max = 1.5
			it.vel = vmax
			if mi == null and t > 3.0:
				chiudi(p, &"non è più in coda")
		Tipo.SALITA:
			var h: Vector3 = _piano(f, p.rotta)
			if o != null:
				var verso: Vector3 = _piano(d, h)
				# vicino al nemico prima ci si allontana dritti, con lo spazio si sale, da lontano si torna su di lui
				var k: float = clampf((dist - 1200.0) / 400.0, -1.0, 1.0)
				h = _piano(verso * k + verso.cross(Vector3.UP) * p.lato * 0.6 * (1.0 - absf(k)), verso)
			var ripida: float = 0.22 if a.tas > vcr and (o == null or dist > 450.0) else 0.02
			it.dir = Vector3(h.x, ripida, h.z).normalized()
			it.vel = vmax
			if o != null and a.energia() - o.energia() > 260.0:
				chiudi(p, &"ho il vantaggio")
				p.obiettivo_da = -10.0
		Tipo.ESTENSIONE:
			var via: Vector3 = p.rotta
			if mi != null:
				via = _piano(a.pos - mi.pos, via)
			elif o != null:
				via = _piano(a.pos - o.pos, via)
			else:
				via = _piano(p.casa - a.pos, via)
			it.dir = Vector3(via.x, -0.15 if alto > 600.0 else 0.0, via.z).normalized()
			if mi != null:
				it.dir = (it.dir + destra * Numeri.sen(t * 1.9) * 0.3).normalized()
			it.vel = vne
		Tipo.PATTUGLIA:
			var h: Vector3 = _piano(f, p.rotta)
			var verso_casa: Vector3 = p.casa - a.pos
			if verso_casa.x * verso_casa.x + verso_casa.z * verso_casa.z > 5000.0 * 5000.0:
				h = _piano(verso_casa, h)
			else:
				h = _piano(h + h.cross(Vector3.UP) * p.lato * 0.25, h)
			it.dir = Vector3(h.x, clampf((900.0 - alto) / 800.0, -0.15, 0.2), h.z).normalized()
		Tipo.RICONGIUNGI:
			var k: Aereo = p.chi_guida
			if k == null or not k.vivo:
				chiudi(p, &"capo non in vista")
				it.dir = _piano(f, p.rotta)
				return
			var verso: Vector3 = k.pos - k.avanti() * 80.0 - a.pos
			it.dir = verso.normalized()
			it.vel = vmax if verso.length() > 300.0 else k.tas + verso.length() * 0.05
		Tipo.RIENTRO:
			var verso: Vector3 = p.casa - a.pos
			var h: Vector3 = _piano(verso, p.rotta)
			var oriz: float = sqrt(verso.x * verso.x + verso.z * verso.z)
			if oriz < 600.0:
				h = _piano(_piano(f, h) + _piano(f, h).cross(Vector3.UP) * 0.6, h)
			it.dir = Vector3(h.x, clampf((p.casa.y - a.pos.y) / 1500.0, -0.2, 0.15), h.z).normalized()
			if mi != null:
				it.dir = (it.dir + destra * Numeri.sen(t * 2.2) * 0.4).normalized()
			it.vel = vcr if mi == null else vmax
		Tipo.PICCHIATA_BOMBA:
			var verso: Vector3 = p.bersaglio_a_terra - a.pos
			var h: Vector3 = _piano(verso, p.rotta)
			var oriz: float = sqrt(verso.x * verso.x + verso.z * verso.z)
			var h_sopra: float = -verso.y
			if p.fase == 0:    # avvicinamento in quota
				var quota: float = p.bersaglio_a_terra.y + 1700.0
				it.dir = Vector3(h.x, clampf((quota - a.pos.y) / 700.0, -0.1, 0.25), h.z).normalized()
				it.vel = vcr
				p.manovra_da = maxf(p.manovra_da, p.tempo - 60.0)    # l'avvicinamento può essere lungo
				# 70° di picchiata: si punta il muso giù quando la distanza è 0,36 volte l'altezza (più lo spazio per girarsi)
				if h_sopra > 700.0 and oriz < h_sopra * 0.36 + a.tas * 1.6:
					_fase(p, 1)
			elif p.fase == 1:  # giù a 70°
				var t_cad: float = h_sopra / maxf(a.tas, 60.0)
				var punto: Vector3 = verso + p.bersaglio_vel * t_cad
				var ph: Vector3 = _piano(punto, h)
				it.dir = Vector3(ph.x * 0.342, -0.94, ph.z * 0.342)
				var freni: float = VoloLontano.picchiata_freni(a.tipo)
				it.quota_minima = 60.0
				it.vel = freni if freni > 0.0 else vcr + 30.0
				it.freni_picchiata = freni > 0.0
				it.virata_max = 1.4
				if h_sopra < 550.0 or tf > 25.0:
					p.sgancio = true
					p.ha_carico = false
					_fase(p, 2)
					p.rotta = _piano(f, h)
			else:              # richiamata e via
				it.dir = Vector3(p.rotta.x, 0.3, p.rotta.z).normalized()
				it.virata_max = 2.0
				it.vel = vmax
				if tf > 8.0:
					chiudi(p, &"bombe sganciate")
		Tipo.SILURO:
			it.quota_minima = 20.0
			var verso: Vector3 = p.bersaglio_a_terra - a.pos
			var oriz: float = sqrt(verso.x * verso.x + verso.z * verso.z)
			if p.fase == 0:
				var t_sil: float = oriz / 22.0    # siluro a 22 m/s, come nel gioco di oggi
				var punto: Vector3 = verso + p.bersaglio_vel * t_sil if oriz < 1400.0 else verso
				var h: Vector3 = _piano(punto, p.rotta)
				it.dir = Vector3(h.x, clampf((p.bersaglio_a_terra.y + 30.0 - a.pos.y) / 250.0, -0.2, 0.15), h.z).normalized()
				it.vel = vcr
				it.ali_livellate = oriz < 1500.0
				if oriz > 1500.0:
					p.manovra_da = maxf(p.manovra_da, p.tempo - 30.0)
				if oriz < 950.0 and f.dot(h) > 0.97 and alto < 60.0:
					p.sgancio = true
					p.ha_carico = false
					_fase(p, 1)
					p.rotta = _piano(f, h)
				elif oriz < 250.0:
					_fase(p, 1)     # troppo vicino: si passa oltre col siluro
					p.rotta = _piano(f, h)
			else:
				var fuori: Vector3 = p.rotta + p.rotta.cross(Vector3.UP) * p.lato * 0.8 if tf > 2.0 else p.rotta
				var h: Vector3 = _piano(fuori, p.rotta)
				it.dir = Vector3(h.x, clampf((60.0 - alto) / 200.0, -0.05, 0.15), h.z).normalized()
				it.vel = vmax
				if tf > 9.0:
					chiudi(p, &"siluro lanciato" if not p.ha_carico else &"rifaccio il passaggio")
		Tipo.BOMBARDAMENTO:
			var verso: Vector3 = p.bersaglio_a_terra - a.pos
			var oriz: float = sqrt(verso.x * verso.x + verso.z * verso.z)
			var h: Vector3 = _piano(verso, p.rotta) if oriz > 300.0 else _piano(f, p.rotta)
			it.dir = Vector3(h.x, 0.0, h.z)
			it.vel = vcr
			it.ali_livellate = oriz < 2000.0
			if oriz > 2500.0:
				p.manovra_da = maxf(p.manovra_da, p.tempo - 30.0)
			var caduta: float = a.tas * sqrt(maxf(0.0, -verso.y) * 2.0 / Numeri.G)
			if p.ha_carico and oriz < caduta + 20.0 and f.dot(h) > 0.95:
				p.sgancio = true
				p.ha_carico = false
				chiudi(p, &"bombe sganciate")


## davanti a chi gioca non si scappa e basta: si serpeggia, ci si butta giù e si risale, si gira attorno alla rotta, si rompe da
## una parte e poi dall'altra. Una figura dopo l'altra, ognuna di due tempi, a velocità e virate che una mano può seguire
static func _danza(p: PilotaIA, a: Aereo, t: float, alto: float, vcr: float) -> void:
	var it: Intento = a.intento
	var liv: int = p.profilo.esperienza
	if p.figura < 0:
		p.figura = 2 * (a.id % 5)
	if p.fase == 0:
		_fase(p, 1)
		p.quota_figure = a.pos.y
	var quale: int = FIGURE[p.figura % FIGURE.size()]
	var dura: float = (FIGURA_DURA[quale] if quale != Figura.FINESTRA else FINESTRA_DURA[liv] + 0.4 * p.profilo.prudenza) * p.figure_durata
	var tf: float = p.tempo - p.fase_da
	var addosso: bool = quale == Figura.FINESTRA and tf > 0.6 and p.dietro != null and p.dietro.pos.distance_squared_to(a.pos) < p.addosso_m * p.addosso_m
	if tf >= dura or addosso or quale == Figura.BOTTE and alto < 300.0:
		p.figura += 1
		_fase(p, 1)
		quale = FIGURE[p.figura % FIGURE.size()]
		dura = (FIGURA_DURA[quale] if quale != Figura.FINESTRA else FINESTRA_DURA[liv] + 0.4 * p.profilo.prudenza) * p.figure_durata
		tf = 0.0
	var lato: float = p.lato if (p.figura / 2) % 2 == 0 else -p.lato
	var f: Vector3 = _piano(a.avanti(), p.rotta)
	var destra: Vector3 = _piano(a.destra(), Vector3.RIGHT)
	var avanti: float = 1.0
	var fianco: float = 0.0
	var su: float = 0.0
	it.vel = vcr
	it.virata_max = DANZA_VIRA
	match quale:
		Figura.FINESTRA:     # un filo di serpeggio, e verso la quota di chi insegue: sta nel mirino
			fianco = 0.2 * lato * Numeri.sen(t * 1.7)
			if p.dietro != null:
				su = clampf((p.dietro.pos.y - a.pos.y) / 500.0, -0.15, 0.15)
		Figura.SU:           # cabrata in virata
			avanti = 0.55
			fianco = 0.5 * lato
			su = 0.6
			it.virata_max = 1.15
		Figura.BOTTE:        # un giro intero d'ali: la piroetta
			it.segno = true
			it.bancata = wrapf(lato * TAU * tf / DANZA_BOTTE, -PI, PI)
			su = 0.35 * Numeri.sen(TAU * tf / DANZA_BOTTE)      # si avvita salendo e scendendo, come una botte vera
			it.virata_max = 1.5
		Figura.ROTTURA:      # secca da una parte e salendo, poi di colpo dall'altra e giù
			var prima: bool = tf < dura * 0.5
			avanti = 0.35
			fianco = (0.75 if prima else -0.75) * lato
			su = 0.28 if prima else -0.28
			it.virata_max = DANZA_STRETTA
		Figura.PICCHIA:      # giù il muso, e con quella velocità di nuovo su
			avanti = 0.75
			fianco = 0.3 * lato
			su = -0.75 if tf < dura * 0.55 else 0.65
			it.virata_max = 1.4
		Figura.CERCHIO:      # una virata piena, da prendere all'interno
			avanti = 0.35
			fianco = 0.75 * lato
			su = 0.2
			it.virata_max = 0.85
	if liv >= 3:
		it.virata_max *= 1.1
	it.virata_max *= p.figure_virata
	# il duello resta dov'è cominciato: chi insegue non si ritrova in cima al cielo, né le missioni con una quota loro cambiano
	if a.pos.y > p.quota_figure + DANZA_FASCIA:
		su = minf(su, -0.1)
	elif a.pos.y < p.quota_figure - DANZA_FASCIA:
		su = maxf(su, 0.1)
	if alto < 350.0:
		su = maxf(su, 0.12)
	elif alto < 650.0:
		su = maxf(su, -0.15)
	elif alto > 3500.0:
		su = minf(su, 0.0)
	if p.figure_basse:
		su *= 0.3
	it.dir = (f * avanti + destra * fianco + Vector3(0.0, su, 0.0)).normalized()


## dove passa chi taglia la strada, se arriva fra t secondi
static func punto_del_taglio(c: Aereo, t: float) -> Vector3:
	return c.pos + c.vel * t + c.avanti() * TAGLIO_DAVANTI


## fra quanti secondi: chi taglia va a tutta forza
static func arrivo_al_taglio(a: Aereo, c: Aereo) -> float:
	var v: float = maxf(a.tas, VoloLontano.vel_massima(a.tipo) * 0.95)
	var t: float = (c.pos - a.pos).length() / v
	for i: int in 3:
		t = (punto_del_taglio(c, t) - a.pos).length() / v
	return t


## passa di traverso davanti a chi gioca, poi si butta giù o tira su e torna nella mischia
static func _taglio(p: PilotaIA, a: Aereo, alto: float) -> void:
	var it: Intento = a.intento
	var c: Aereo = p.centro
	var tf: float = p.tempo - p.fase_da
	it.vel = VoloLontano.vel_massima(a.tipo)
	it.virata_max = 1.5
	if c == null or not c.vivo:
		chiudi(p, &"non c'è più nessuno da incrociare")
		it.dir = _piano(a.avanti(), p.rotta)
		return
	if p.fase == 0:
		var verso: Vector3 = punto_del_taglio(c, arrivo_al_taglio(a, c)) + Vector3(0.0, TAGLIO_SCARTO * p.lato, 0.0) - a.pos
		var fianco: Vector3 = _piano(c.avanti(), p.rotta).cross(Vector3.UP)
		var lungo: float = absf(verso.normalized().dot(c.avanti()))
		verso += fianco * (TAGLIO_LATO * lungo * (1.0 if (a.pos - c.pos).dot(fianco) > 0.0 else -1.0))
		var dist: float = maxf(verso.length(), 1.0)
		it.dir = verso / dist
		if dist < 110.0 or (tf > 1.5 and dist < 400.0 and a.avanti().dot(verso) < 0.0):
			_fase(p, 1)
			p.rotta = _piano(a.avanti(), p.rotta)
			p.taglio_dopo = p.tempo + TAGLIO_RIPOSA
		return
	var su: float = 0.5 if (p.lato > 0.0 or alto < 600.0) and alto < 3500.0 else -0.45
	it.dir = (p.rotta + Vector3(0.0, su, 0.0) + p.rotta.cross(Vector3.UP) * (0.3 * p.lato)).normalized()
	if tf > TAGLIO_ESCE:
		chiudi(p, &"passato")


## chi combatte attorno a chi gioca non se ne va per conto suo: mentre manovra senza sparare, da lontano piega verso di lui e verso
## la sua quota. Chi si allontana perché è ferito fa lo stesso, quando dietro non ha più nessuno
static func resta(p: PilotaIA, a: Aereo) -> void:
	var c: Aereo = p.centro
	if c == null:
		return
	var gira: bool = false
	match p.obiettivo:
		PilotaIA.Obiettivo.ATTACCA, PilotaIA.Obiettivo.AIUTO, PilotaIA.Obiettivo.ENERGIA:
			gira = p.bers != null and (p.manovra == Tipo.SALITA or p.manovra in [Tipo.FRONTALE, Tipo.BOOM_ZOOM] and p.fase == 1 or p.manovra == Tipo.PASSAGGI and p.tempo_e == 2)
		PilotaIA.Obiettivo.DISIMPEGNO:
			gira = p.manovra == Tipo.ESTENSIONE and (p.minac == null or p.minac.pos.distance_squared_to(a.pos) > RESTA_ENTRO * RESTA_ENTRO)
	if not gira:
		return
	var r: Vector3 = c.pos - a.pos
	var lontano: float = r.length()
	if lontano > RESTA_FINO_A:
		return
	var k: float = clampf((lontano - RESTA_ENTRO) / RESTA_PIEGA, 0.0, 1.0)
	if k > 0.0:
		var verso: Vector3 = _piano(r, a.avanti())
		verso.y = clampf(r.y / lontano, -0.35, 0.35)
		a.intento.dir = (a.intento.dir + verso * k).normalized()



const FI_LATO: Array[float] = [0.0, 430.0, 700.0]     ## m di fianco, secondo quanto è difeso dietro: fuori dal tiro utile di chi spara forte
const FI_SOPRA: float = 280.0    ## m sopra
const FI_AVANTI: Array[float] = [0.0, -420.0, 250.0]  ## m davanti: da lì la virata d'attacco finisce di quarto (1) o al suo traverso (2)
const FI_STACCO: float = 110.0   ## m: fine del passaggio
const FI_LONTANO: float = 900.0  ## m dietro: da qui in poi si resta alla sua quota, l'altezza che si ha serve tutta a correre
const FI_CODA: float = 650.0     ## m: chi ha l'ordine di stargli in coda da qui spara anche se non è riuscito ad affiancarsi
const FI_VIRA: float = 4.0       ## s per girare il muso dentro: prima non si rinuncia (se no attacco e uscita si alternano a ogni passo)


## Passaggio di fianco dall'alto, quello che si insegnava contro i bombardieri: ci si porta di lato, più in alto e un po'
## avanti, si vira dentro sparando d'anticipo da 520 a 110 m, si passa oltre in velocità e si ricomincia dall'altra parte.
## Fasi: 0 al posto, 1 dentro, 2 fuori. Le soglie sono di gioco [DA VERIFICARE].
static func _fianco(p: PilotaIA, a: Aereo, alto: float, dt: float) -> void:
	var it: Intento = a.intento
	var f: Vector3 = a.avanti()
	var o: Aereo = p.bers
	if o == null or ProfiliIA.difesa_dietro(o.tipo) == 0:
		chiudi(p, &"bersaglio cambiato")
		it.dir = _piano(f, p.rotta)
		return
	var fo: Vector3 = _piano(o.vel, Vector3.FORWARD)
	var ro: Vector3 = fo.cross(Vector3.UP)
	var r: Vector3 = a.pos - o.pos
	var lungo: float = r.dot(fo)
	var fianco: float = r.dot(ro)
	var dist: float = r.length() + 0.001
	var tf: float = p.tempo - p.fase_da
	var vne: float = VoloLontano.vel_limite(a.tipo)
	# chi ha l'ordine di stargli dietro accetta le sue canne: passaggi stretti, di quarto da dietro
	var difesa: int = 1 if p.stile == PilotaIA.Stile.CODA else ProfiliIA.difesa_dietro(o.tipo)
	it.vel = vne
	match p.fase:
		0:
			if tf < dt * 1.5 or absf(fianco) > 350.0:
				p.lato = 1.0 if fianco >= 0.0 else -1.0
			# fin che si è dietro si resta larghi: si sorpassa fuori tiro, non attraverso la sua coda
			var larghezza: float = FI_LATO[difesa] * (1.4 if difesa == 2 and lungo < -200.0 and absf(fianco) < 600.0 else 1.0)
			var arrivo: float = clampf(dist / 120.0, 0.0, 6.0)
			var punto: Vector3 = o.pos + o.vel * arrivo + fo * FI_AVANTI[difesa] + ro * (p.lato * larghezza) + Vector3(0.0, FI_SOPRA if lungo > -FI_LONTANO else 0.0, 0.0)
			var d: Vector3 = punto - a.pos
			it.dir = _piano(d, f)
			it.dir = Vector3(it.dir.x, clampf(d.y / 900.0, -0.25, 0.18), it.dir.z).normalized()
			it.virata_max = 1.2
			it.nota = &"mi porto di fianco"
			var pronto: bool = lungo > FI_AVANTI[difesa] - 400.0 - 30.0 * tf * (1.0 - p.profilo.disciplina) and absf(fianco) > FI_LATO[difesa] * 0.55 and dist < 1500.0
			if pronto and (r.y > 80.0 or tf > 14.0) or (p.stile == PilotaIA.Stile.CODA and dist < FI_CODA):
				_fase(p, 1)
				p._mira_prima = Vector3.ZERO
				p._tasso = Vector3.ZERO
		1:
			it.dir = p.insegui(p.mira(a, o, true) if dist < 800.0 else (-r + o.vel * (dist / 260.0)).normalized(), dt)
			it.virata_max = 1.6
			it.nota = NOMI[Tipo.FIANCO]
			var in_coda: bool = p.stile != PilotaIA.Stile.CODA and lungo < (-0.9 if difesa == 2 else -0.97) * dist and dist < 600.0
			if dist < FI_STACCO or in_coda or (tf > FI_VIRA and f.dot(-r) < 0.35 * dist and dist < 700.0) or tf > 16.0:
				_fase(p, 2)
				p.rotta = _piano(f, p.rotta)
		_:
			# si passa oltre, sotto se c'è spazio, tenendo la velocità; mai girarsi davanti alle sue canne
			it.dir = Vector3(p.rotta.x, -0.2 if alto > 700.0 and tf < 2.5 else (0.12 if a.tas > 115.0 else 0.0), p.rotta.z).normalized()
			it.virata_max = 1.0
			it.nota = &"passo oltre"
			if (dist > 600.0 and tf > 2.0) or tf > 6.0:
				_fase(p, 0)


## Colpisco e scappo (rapporti USA 1943-45): si resta veloci, si attacca da sopra, si spara nel passaggio, si esce diritti
## e si torna solo con il vantaggio. Tre tempi (p.tempo_e): 0 mi preparo, 1 attacco, 2 esco.
static func _passaggi(p: PilotaIA, a: Aereo, alto: float, dt: float) -> void:
	var it: Intento = a.intento
	var f: Vector3 = a.avanti()
	var o: Aereo = p.bers if p.bers != null else p.minac
	if o == null:
		chiudi(p, &"bersaglio perso")
		it.dir = _piano(f, p.rotta)
		return
	var d: Vector3 = o.pos - a.pos
	var dist: float = d.length() + 0.001
	var u: Vector3 = d / dist
	var suo: float = -o.avanti().dot(u)         # 1 = mi punta
	var mio: float = f.dot(u)                    # 1 = lo punto
	var sopra: float = a.pos.y - o.pos.y
	var vantaggio: float = a.energia() - o.energia()
	var vmax: float = VoloLontano.vel_massima(a.tipo)
	var vne: float = VoloLontano.vel_limite(a.tipo)
	var inseguito: bool = suo > 0.8 and mio < -0.3 and dist < 800.0
	var frontale: bool = suo > 0.7 and mio > 0.85 and dist < 900.0
	var lento: float = minf(1.0, vmax / TE_VELOCE)     # le soglie di velocità sono per i caccia veloci
	var tf: float = p.tempo - p.tempo_e_da
	var nuovo: int = p.tempo_e
	# la pazienza finisce: dopo un po' di preparazione ci si accontenta di meno, i più aggressivi prima
	var serve: float = TE_VANTAGGIO - 250.0 * clampf((tf - 6.0) / (22.0 - 14.0 * p.profilo.aggressivita), 0.0, 1.0)
	# chi sta guardando un altro è il bersaglio migliore che ci sia
	var distratto: bool = suo < 0.3 and dist < 1600.0 and mio > 0.5 and o.pilota != null and o.intento.bersaglio != a.id
	if inseguito:
		nuovo = 2
	elif p.tempo_e == 0:
		if dist < 2200.0 and mio > 0.3 and vantaggio > serve and a.tas > TE_VEL_ATTACCO * lento and (suo < 0.7 or sopra > 250.0 or vantaggio > 500.0):
			nuovo = 1
		elif dist < 700.0 and mio > 0.9 and (suo < 0.3 or frontale) or distratto and vantaggio > -150.0:
			nuovo = 1
	elif p.tempo_e == 1:
		if dist < (TE_ROMPI * (110.0 + 160.0 * p.profilo.prudenza) if suo > 0.8 else TE_STACCO) or (mio < 0.75 and dist < 500.0 and tf > 1.0) or a.tas < 95.0 * lento or alto < 350.0 or sopra < -200.0 or tf > 20.0:
			nuovo = 2
	elif (dist > TE_USCITA and tf > 2.0) or tf > 25.0:
		nuovo = 0
	if nuovo != p.tempo_e:
		p.tempo_e = nuovo
		p.tempo_e_da = p.tempo
		tf = 0.0
		p._mira_prima = Vector3.ZERO
		p._tasso = Vector3.ZERO
		p.rotta = _piano(f, p.rotta)
	match p.tempo_e:
		1:
			it.dir = p.insegui(p.mira(a, o, true) if dist < 800.0 else (d + o.vel * (dist / 300.0)).normalized(), dt)
			it.vel = vne
			it.virata_max = TE_TIRATA
			it.nota = &"passo all'attacco"
		2:
			var via: Vector3 = p.rotta
			if inseguito:
				via = _piano(-d, via) if mio < -0.5 else via
				# in coda: velocità e quota buttata giù, mai una virata; si serpeggia appena per non farsi mirare
				var giu: float = -0.45 if alto > 900.0 else (-0.15 if alto > 450.0 else 0.0)
				it.dir = Vector3(via.x, giu, via.z).normalized()
				if dist < 500.0:
					var fianco: Vector3 = via.cross(Vector3.UP)
					it.dir = (it.dir + fianco * Numeri.sen(p.tempo * 2.4) * 0.15 + Vector3(0.0, Numeri.coseno(p.tempo * 1.7) * 0.15, 0.0)).normalized()
					it.virata_max = 1.4
				it.vel = vne
				it.nota = &"scappo in picchiata"
			else:
				var su: float = 0.5 if a.tas > 130.0 * lento else (0.25 if a.tas > 115.0 * lento else 0.0)
				it.dir = Vector3(via.x, su, via.z).normalized()
				it.vel = vne
				it.nota = &"risalgo diritto"
		_:
			var verso: Vector3 = _piano(d, _piano(f, p.rotta))
			var h: Vector3 = verso
			var su: float = 0.0
			if dist < TE_SPAZIO and mio < 0.3:
				h = _piano(f, p.rotta)          # prima lo spazio, diritti e veloci: girarsi davanti a lui è regalargli la coda
				su = 0.1 if a.tas > 130.0 * lento else 0.0
			elif mio < 0.7:
				var muso: Vector3 = _piano(f, p.rotta)
				var fianco: Vector3 = muso.cross(Vector3.UP)    # la sua destra
				h = _piano(muso * 0.5 + fianco * (1.0 if fianco.dot(verso) >= 0.0 else -1.0), verso)   # virata larga in piano, mai un gran volta
			elif sopra > TE_TROPPO_SOPRA:
				su = -clampf((sopra - TE_TROPPO_SOPRA * 0.6) / dist, 0.1, 0.7)       # la quota c'è già: si scende su di lui
			else:
				su = 0.25 if a.tas > 120.0 * lento else (0.1 if a.tas > 110.0 * lento else -0.1)
			if alto < 400.0:
				su = maxf(su, 0.05)
			it.dir = Vector3(h.x, su, h.z).normalized()
			it.vel = vmax if su >= 0.0 else vne
			it.virata_max = 1.05
			it.nota = &"prendo quota e velocità" if su >= 0.0 else &"scendo su di lui"
