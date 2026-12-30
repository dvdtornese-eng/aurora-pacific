class_name DuelloVicino
extends RefCounted
## Il duello da vicino con chi gioca: il pezzo base del combattimento aereo, uguale in ogni battaglia che accende «duello_vivo».
## Ha l'ultima parola: dopo che gruppi e piloti hanno deciso, guida i caccia che stanno con chi gioca (Inseguimento dice chi sono) e fa
## scartare tutti gli altri aerei nemici che si trovano sotto tiro, qualunque compito abbiano.
##
## Un caccia nel duello passa da una fase all'altra guardando dove si trova rispetto a chi gioca:
##   VIENE     è lontano: arriva di corsa
##   INCROCIA  gli viene incontro sparando, poi si rovescia (Immelmann, split-S) e resta lì davanti
##   FINESTRA  gli sta davanti e vola quasi pulito: è il momento di sparargli
##   MANOVRA   una figura intera, scelta per distanza, quota, bravura e carattere; colpito, ne comincia subito una secca
##   ALLARGA   chi gioca gli è passato accanto: si allontana dalla parte opposta, poi torna
##   ATTACCA   gli è finito dietro: gli si mette in coda e spara
## Figure, tempi e distanze stanno in dati/volo/manovre.json. Vola con VoloAcrobatico finché è nel duello, poi torna a VoloLontano.

enum Fase { VIENE, INCROCIA, FINESTRA, MANOVRA, ATTACCA, ALLARGA }
const FILE: String = "res://dati/volo/manovre.json"
const NOTE: Array[StringName] = [&"arrivo", &"gli vado incontro", &"davanti a lui", &"manovro", &"gli sto in coda", &"mi allargo"]


class Duellante extends RefCounted:
	var fase: int = Fase.VIENE
	var da: int = 0                     ## passo in cui è cominciata la fase
	var mossa: String = ""
	var tratto: int = 0
	var tratto_da: int = 0
	var girato: float = 0.0             ## gradi fatti dal muso in questo tratto
	var rollato: float = 0.0            ## gradi fatti dalle ali
	var lato: float = 1.0
	var prima: String = ""              ## le ultime due figure: non si ripetono
	var prima_ancora: String = ""
	var scarto_a: int = -100000         ## passo dell'ultimo scarto per un colpo
	var colpito_a: float = -100.0
	var posto: int = 0
	var sotto: int = 0                  ## passi di fila col fuoco di chi gioca addosso
	var via: Vector3 = Vector3.FORWARD  ## da che parte si allarga
	var dentro: bool = false            ## è già arrivato vicino: da qui in poi va alla velocità di chi è ingaggiato
	var largo_a: int = 0                ## fino a questo passo non si allarga di nuovo
	var quota: float = 0.0              ## a che quota è cominciato il duello
	var caso: Caso


class Scarto extends RefCounted:
	var fino: int = 0
	var da: int = 0
	var lato: float = 1.0
	var guardato: int = 0
	var colpito_a: float = -100.0


var dati: Dictionary
var duellanti: Dictionary[int, Duellante] = {}
var scarti: Dictionary[int, Scarto] = {}
var primo: int = -1                    ## il caccia con cui chi gioca sta duellando adesso


func prepara() -> void:
	dati = DatiAerei.leggi_json(FILE)


func passo(b: Battaglia) -> void:
	if not b.duello_vivo:
		return
	var io: Aereo = b.inseguimento._attivo(b)
	_arruola(b, io)
	for id: int in duellanti:
		_conduci(b, io, b.aereo_di(id), duellanti[id])
	if io != null:
		_sotto_tiro(b, io)


# ---------------------------------------------------------------- chi c'è dentro

func _arruola(b: Battaglia, io: Aereo) -> void:
	var n: Dictionary = dati["duello"]
	for id: int in duellanti.keys():
		var a: Aereo = b.aereo_di(id)
		if a == null or not a.vivo or io == null or not b.inseguimento.suoi.has(id) or a.pos.distance_to(io.pos) > float(n["esce_m"]) \
				or rimasto_indietro(io, a, float(n["dietro_m"]) * 1.5):
			duellanti.erase(id)
			_lascia(a)
	if io == null:
		return
	for a: Aereo in b.aerei:
		if duellanti.has(a.id) or not b.inseguimento.suoi.has(a.id) or not a.vivo or a.a_terra or a.modello is Rullaggio \
				or a.pos.distance_to(io.pos) > float(n["entra_m"]) or rimasto_indietro(io, a, float(n["dietro_m"])):
			continue
		var q: Duellante = Duellante.new()
		q.caso = Caso.new((a.id * 7331 + b.passo_n * 17 + 5) & Numeri.M32)
		q.da = b.passo_n
		q.quota = io.pos.y
		q.colpito_a = (a.pilota as PilotaIA).colpito_a
		q.lato = 1.0 if q.caso.numero() < 0.5 else -1.0
		duellanti[a.id] = q
		scarti.erase(a.id)
		_vola(a, float(dati["volo"]["virata"][_liv(a)]), float(dati["volo"]["rollio"][_liv(a)]), 4.0)
		# si accorge di chi gioca: la prima cosa che si vede è uno scarto secco
		_comincia(b, io, a, q, _scegli(b, io, a, q, true))
	if b.passo_n % 15 == 0 or not duellanti.has(primo):
		_posti(b, io)


## il primo è quello che chi gioca ha più vicino al muso; gli altri gli stanno attorno
func _posti(b: Battaglia, io: Aereo) -> void:
	var fila: Array[Aereo] = []
	for id: int in duellanti:
		fila.append(b.aereo_di(id))
	var voto: Callable = func(a: Aereo) -> float:
		var r: Vector3 = a.pos - io.pos
		var d: float = maxf(r.length(), 1.0)
		return d * (1.6 - r.dot(io.avanti()) / d) - (250.0 if a.id == primo else 0.0) + 0.001 * a.id
	fila.sort_custom(func(x: Aereo, y: Aereo) -> bool: return voto.call(x) < voto.call(y))
	primo = fila[0].id if not fila.is_empty() else -1
	for i: int in fila.size():
		duellanti[fila[i].id].posto = mini(i, (dati["duello"]["posti"] as Array).size() - 1)


static func _liv(a: Aereo) -> int:
	return (a.pilota as PilotaIA).profilo.esperienza


static func _vola(a: Aereo, virata: float, rollio: float, bancata: float) -> void:
	var m: VoloAcrobatico = a.modello as VoloAcrobatico
	if m == null:
		m = VoloAcrobatico.new()
		m.carica(a)
		a.modello = m
	m.virata = virata
	m.rollio = rollio
	m.bancata_max = bancata


static func _lascia(a: Aereo) -> void:
	if a != null:
		a.intento.barra = false
		if a.modello is VoloAcrobatico:
			a.modello = VoloLontano.new()


## come si chiama il carattere di questo pilota: non cambia mai
func carattere(a: Aereo) -> String:
	var nomi: Array = (dati["caratteri"] as Dictionary).keys().filter(func(x: String) -> bool: return x != "nota")
	return nomi[Numeri.hash2(a.id, 77, 5) * nomi.size()]


## chi gioca se n'è andato dritto e l'ha lasciato alle spalle: il duello è finito, tocca a chi ha davanti
static func rimasto_indietro(io: Aereo, a: Aereo, oltre: float) -> bool:
	var r: Vector3 = a.pos - io.pos
	return r.dot(io.avanti()) < 0.0 and r.length() > oltre


# ---------------------------------------------------------------- un caccia nel duello

func _conduci(b: Battaglia, io: Aereo, a: Aereo, q: Duellante) -> void:
	var n: Dictionary = dati["duello"]
	var p: PilotaIA = a.pilota as PilotaIA
	var liv: int = p.profilo.esperienza
	var it: Intento = a.intento
	var r: Vector3 = a.pos - io.pos
	var d: float = maxf(r.length(), 1.0)
	var muso: Vector3 = io.vel.normalized()
	var avanti: float = r.dot(muso)
	var stessa: float = a.avanti().dot(muso)
	var tempo: float = (b.passo_n - q.da) * Battaglia.DT
	it.barra = false
	it.bancata = NAN
	it.segno = false
	it.ali_livellate = false
	it.si_posa = false
	it.fuoco = false
	it.bersaglio = io.id
	it.nota = NOTE[q.fase]
	# la velocità di riferimento è la crociera di chi gioca (meno, se sta salendo): col TURBO il nemico non accelera, e lo si raggiunge prima
	var passo_suo: float = _passo_suo(io)
	# colpito: scarta subito, qualunque cosa stia facendo, e poi per un poco no (se no non lo si abbatte mai)
	if p.colpito_da == io.id and p.colpito_a > q.colpito_a:
		q.colpito_a = p.colpito_a
		if (b.passo_n - q.scarto_a) * Battaglia.DT > float(n["scarta_ogni_s"][liv]) and q.fase != Fase.MANOVRA:
			q.scarto_a = b.passo_n
			_comincia(b, io, a, q, _scegli(b, io, a, q, true))
	# gli sta sparando addosso, anche se manca: un attimo per mirarlo, poi scarta
	q.sotto = q.sotto + 1 if io.comandi.fuoco and avanti > float(dati["scarti"]["spara_cos"]) * d and d < float(dati["scarti"]["spara_m"]) else 0
	if q.fase == Fase.FINESTRA and q.sotto * Battaglia.DT > float(n["sotto_tiro_s"][liv]):
		q.sotto = 0
		_comincia(b, io, a, q, _scegli(b, io, a, q, true))
	q.dentro = q.dentro or d < float(n["viene_m"])      # arrivato nel duello ci resta, a quella velocità, finché il duello non finisce
	var quota: float = float(n["ingaggiato"] if q.dentro else b.duello["velocita"]["normale"])
	# troppo addosso: smette di girare in tondo con lui, tira via di lato quanto basta per avere spazio e poi ricomincia
	if d < float(n["allarga_m"]) and q.fase != Fase.ALLARGA and b.passo_n > q.largo_a:
		_fase(b, q, Fase.ALLARGA)
		q.via = (_via_da_lui(io, a) + Vector3.UP * clampf((q.quota - a.pos.y) / 200.0, -0.4, 0.4)).normalized()
	match q.fase:
		Fase.VIENE:
			# taglia la strada: punta dove chi gioca sarà fra poco
			_verso(it, a, io.pos + io.vel * clampf(d / 260.0, 0.0, 3.0) + muso * 60.0, passo_suo * quota)
			if d < float(n["viene_m"]):
				_dopo(b, a, q, avanti, stessa)
		Fase.INCROCIA:
			var fianco: Vector3 = muso.cross(Vector3.UP).normalized() * q.lato * float(n["incrocia_largo_m"])
			_verso(it, a, io.pos + io.vel * minf(d / 200.0, 2.0) + fianco, passo_suo * float(n["ingaggiato"]))
			it.fuoco = _raffica(b, a, q, io, d)
			# il primo si rovescia davanti a chi gioca e gli resta in vista; gli altri gli passano accanto
			if d < float(n["rovescia_a_m"]) and q.posto == 0 or avanti < 25.0 or stessa > 0.2 or tempo > 9.0:
				if stessa > 0.2:
					_dopo(b, a, q, avanti, stessa)
				else:
					_comincia(b, io, a, q, _rovescio(b, a, q))
		Fase.FINESTRA:
			var posto: Array = n["posti"][q.posto]
			var t: float = b.secondi() + a.id
			var onda: float = float(n["ondeggia_m"])
			var lento: float = passo_suo * float(n["ingaggiato"])
			_al_posto(it, a, io, muso, Vector3(float(posto[1]) + onda * Numeri.sen(t * 1.9), float(posto[2]) + onda * 0.7 * Numeri.sen(t * 1.3) - clampf((a.pos.y - q.quota) * 0.25, -30.0, 30.0), avanti), float(n["molla"]), lento)
			if avanti < 5.0:
				_dopo(b, a, q, avanti, stessa)
			elif d > float(n["viene_m"]) * 1.3:
				_fase(b, q, Fase.VIENE)
			elif tempo > float(n["finestra_s"][liv]) * (1.0 if q.posto == 0 else 0.6) or d < float(n["addosso_m"]) and tempo > 0.3:
				_comincia(b, io, a, q, _scegli(b, io, a, q, false))
		Fase.MANOVRA:
			_esegui(b, io, a, q)
			if q.mossa == "":
				_dopo(b, a, q, avanti, stessa)
		Fase.ATTACCA:
			_verso(it, a, io.pos + io.vel * (d / 850.0), clampf(io.tas + (d - float(n["coda_m"])) * 0.5, 45.0, io.tas))
			it.fuoco = _raffica(b, a, q, io, d)
			if avanti > 0.0:
				_dopo(b, a, q, avanti, stessa)
			elif tempo > float(n["attacca_s"][liv]) or d < 70.0:
				_comincia(b, io, a, q, _scegli(b, io, a, q, false))
		Fase.ALLARGA:
			var di_lato: Vector3 = q.via.cross(Vector3.UP).normalized()
			_verso(it, a, a.pos + q.via + di_lato * 0.35 * Numeri.sen(tempo * 5.0) + Vector3.UP * 0.3 * Numeri.coseno(tempo * 5.0), passo_suo * quota)
			if tempo > float(n["allarga_s"]) or d > float(n["allarga_fino_m"]):
				q.largo_a = b.passo_n + int(1.5 / Battaglia.DT)
				_dopo(b, a, q, avanti, stessa)
	# la regola di tutto il duello: mai più di `ingaggiato`, qualunque cosa faccia. Chi sta ancora arrivando va come i nemici vicini
	it.vel = minf(it.vel, passo_suo * quota)
	a.passo_coda = it.vel             # l'aereo di chi gioca non rallenta da solo per stargli dietro (Battaglia._passo_di_chi_e_davanti)
	_non_urtare(b, io, a, float(n["urto_m"]))


## finita una fase, la prossima la dice la geometria
func _dopo(b: Battaglia, a: Aereo, q: Duellante, avanti: float, stessa: float) -> void:
	if avanti > 0.0:
		_fase(b, q, Fase.FINESTRA if stessa > -0.2 else Fase.INCROCIA)
		return
	# gli è rimasto dietro: gli si mette in coda e spara, uno per volta; gli altri, e chi non ne ha voglia, girano per ritagliargli la strada
	var altri: int = 0
	for id: int in duellanti:
		altri += int(duellanti[id] != q and duellanti[id].fase == Fase.ATTACCA)
	var voglia: float = float((dati["caratteri"][carattere(a)] as Dictionary).get("attacca", 0.5))
	if altri < int(dati["duello"]["attaccano_insieme"]) and q.caso.numero() < voglia:
		_fase(b, q, Fase.ATTACCA)
	else:
		_comincia(b, b.giocatore, a, q, _scegli(b, b.giocatore, a, q, false))


static func _fase(b: Battaglia, q: Duellante, quale: int) -> void:
	q.fase = quale
	q.da = b.passo_n
	q.mossa = ""


static func _passo_suo(io: Aereo) -> float:
	return clampf(io.tas, Inseguimento._crociera(io) * 0.85, Inseguimento._crociera(io))


## vola verso un punto
static func _verso(it: Intento, a: Aereo, meta: Vector3, vel: float) -> void:
	it.dir = (meta - a.pos).normalized()
	it.vel = vel


## tiene un posto rispetto a chi gioca (di fianco, sopra, avanti) e va come lui: una molla sola dà direzione e velocità
static func _al_posto(it: Intento, a: Aereo, io: Aereo, muso: Vector3, posto: Vector3, molla: float, corsa: float) -> void:
	var destra: Vector3 = muso.cross(Vector3.UP).normalized()
	var meta: Vector3 = io.pos + muso * posto.z + destra * posto.x + destra.cross(muso) * posto.y
	var piano: Vector3 = Vector3(muso.x, muso.y * 0.45, muso.z)     # non sale all'infinito dietro al muso di chi lo insegue
	var corre: Vector3 = (piano.normalized() if piano.length_squared() > 0.04 else muso) * corsa
	var w: Vector3 = corre + ((meta - a.pos) * molla).limit_length(corre.length() * 0.95)
	it.vel = clampf(w.length(), 42.0, maxf(corsa * 1.12, 45.0))
	it.dir = w.normalized() if w.length_squared() > 100.0 else muso


func _raffica(b: Battaglia, a: Aereo, q: Duellante, io: Aereo, d: float) -> bool:
	var n: Dictionary = dati["duello"]
	if (a.pilota as PilotaIA).munizioni <= 0.0 or d > 560.0 or a.avanti().dot((io.pos - a.pos) / d) < float(n["fuoco_cos"]):
		return false
	var giro: float = float(n["raffica_s"]) + float(n["pausa_s"])
	return fmod((b.passo_n - q.da) * Battaglia.DT, giro) < float(n["raffica_s"])


## sta per passargli troppo vicino: si sposta di lato
func _non_urtare(b: Battaglia, io: Aereo, a: Aereo, largo: float) -> void:
	for altro: Aereo in b.aerei:
		if altro == a or not altro.vivo or altro != io and not duellanti.has(altro.id):
			continue
		var r: Vector3 = a.pos - altro.pos
		if r.length_squared() > 260.0 * 260.0:
			continue
		var w: Vector3 = a.vel - altro.vel
		var t: float = clampf(-r.dot(w) / maxf(w.length_squared(), 1.0), 0.0, 1.8 if altro == io else 1.3)
		var passa: Vector3 = r + w * t
		if passa.length_squared() > largo * largo or t <= 0.0 and r.length_squared() > largo * largo:
			continue
		var via: Vector3 = passa if passa.length_squared() > 4.0 else a.destra() * (1.0 if (a.id & 1) == 0 else -1.0)
		a.intento.barra = false
		if altro == io:
			a.intento.dir = _via_da_lui(io, a)
			return
		a.intento.dir = (a.avanti() + via.normalized() * 0.9).normalized()
		return


## di lato e contro la sua corsa: chi gioca è più veloce, e chi gli scappa davanti se lo ritrova addosso
static func _via_da_lui(io: Aereo, a: Aereo) -> Vector3:
	var muso: Vector3 = io.vel.normalized()
	var r: Vector3 = a.pos - io.pos
	var lato: Vector3 = r - muso * r.dot(muso)
	if lato.length_squared() < 9.0:
		lato = a.destra() * (1.0 if (a.id & 1) == 0 else -1.0)
	return (lato.normalized() - muso * 0.6).normalized()


# ---------------------------------------------------------------- le figure

func _rovescio(b: Battaglia, a: Aereo, q: Duellante) -> String:
	var alto: float = a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z)
	var suo: Dictionary = dati["caratteri"][carattere(a)]
	var pesi: Dictionary = {}
	for nome: String in dati["rovesci"]:
		if alto >= float((dati["manovre"][nome] as Dictionary).get("quota_m", 0.0)):
			pesi[nome] = float(suo.get(nome, 1.0)) * maxf(0.1, 1.0 - clampf((a.pos.y - q.quota) / 90.0, -1.5, 1.5) * float((dati["manovre"][nome] as Dictionary).get("alto", 0.0)))
	return _a_sorte(q, pesi)


## quale figura: il peso di ognuna, per com'è messo adesso. `secca`: gli stanno arrivando addosso i colpi
func _scegli(b: Battaglia, io: Aereo, a: Aereo, q: Duellante, secca: bool) -> String:
	var alto: float = a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z)
	var d: float = a.pos.distance_to(io.pos)
	# chi è salito troppo da dove è cominciato il duello sceglie figure che scendono, e viceversa: si resta vicino al mare e alle navi
	var sopra: float = clampf((a.pos.y - io.pos.y) / 80.0 + (a.pos.y - q.quota) / 90.0, -1.8, 1.8)
	var suo: Dictionary = dati["caratteri"][carattere(a)]
	var pesi: Dictionary = {}
	for nome: String in dati["manovre"]:
		if nome == "nota":
			continue
		var m: Dictionary = dati["manovre"][nome]
		if secca and not m.get("secca", false) or _liv(a) < int(m.get("liv", 0)) or alto < float(m.get("quota_m", 0.0)) \
				or d < float(m.get("da_m", 0.0)) or d > float(m.get("a_m", INF)):
			continue
		var peso: float = float(m["peso"]) * float(suo.get(nome, 1.0)) * maxf(0.15, 1.0 - sopra * float(m.get("alto", 0.0)))
		if nome == q.prima or nome == q.prima_ancora:
			peso *= 0.1
		pesi[nome] = peso
	return _a_sorte(q, pesi)


static func _a_sorte(q: Duellante, pesi: Dictionary) -> String:
	var tutto: float = 0.0
	for x: float in pesi.values():
		tutto += x
	var giro: float = q.caso.numero() * tutto
	for nome: String in pesi:
		giro -= float(pesi[nome])
		if giro <= 0.0:
			return nome
	return "rottura"


func _comincia(b: Battaglia, io: Aereo, a: Aereo, q: Duellante, nome: String) -> void:
	_fase(b, q, Fase.MANOVRA)
	q.mossa = nome
	q.prima_ancora = q.prima
	q.prima = nome
	q.tratto = 0
	q.tratto_da = b.passo_n
	q.girato = 0.0
	q.rollato = 0.0
	# di solito verso la rotta di chi gioca: gli attraversa lo schermo invece di uscirne
	var da_che_parte: float = (a.pos - io.pos).dot(io.destra())
	q.lato = (-1.0 if da_che_parte > 0.0 else 1.0) * (1.0 if q.caso.numero() < 0.75 else -1.0)


func _esegui(b: Battaglia, io: Aereo, a: Aereo, q: Duellante) -> void:
	var tratti: Array = (dati["manovre"][q.mossa] as Dictionary)["tratti"]
	var it: Intento = a.intento
	var vola: VoloAcrobatico = a.modello as VoloAcrobatico
	q.girato += rad_to_deg(absf(a.omega.x)) * Battaglia.DT
	q.rollato += rad_to_deg(absf(a.omega.z)) * Battaglia.DT
	var s: Dictionary = tratti[q.tratto]
	if (b.passo_n - q.tratto_da) * Battaglia.DT > float(s.get("s", 3.0)) or s.has("gradi") and q.girato >= float(s["gradi"]) \
			or s.has("rolla") and q.rollato >= float(s["rolla"]):
		q.tratto += 1
		q.tratto_da = b.passo_n
		q.girato = 0.0
		q.rollato = 0.0
		if q.tratto >= tratti.size():
			q.mossa = ""
			it.dir = a.avanti()
			it.vel = a.tas
			return
		s = tratti[q.tratto]
	it.nota = StringName(q.mossa)
	it.barra = true
	it.vel = _passo_suo(io) * float(dati["duello"]["ingaggiato"]) * float(s.get("vel", 1.0))
	it.barra_tira = float(s.get("tira", 0.0)) * vola.virata
	it.barra_rollio = 0.0
	if s.has("rolla"):
		it.barra_rollio = q.lato * vola.rollio
	elif s.has("rolla_a"):
		var manca: float = wrapf(q.lato * deg_to_rad(float(s["rolla_a"])) - a.bancata, -PI, PI) if absf(a.avanti().y) < 0.8 else 0.0
		it.barra_rollio = clampf(manca * 8.0, -vola.rollio, vola.rollio)
		it.barra_tira *= clampf(1.25 - absf(manca), 0.15, 1.0)      # prima si inclina, poi tira: è quello che si vede secco


# ---------------------------------------------------------------- tutti gli altri

## bombardieri, siluranti, picchiatori, ricognitori e trasporti: sotto tiro nessuno tira dritto. Finito il pericolo riprendono il compito
func _sotto_tiro(b: Battaglia, io: Aereo) -> void:
	var n: Dictionary = dati["scarti"]
	var muso: Vector3 = io.avanti()
	for a: Aereo in b.aerei:
		if a.squadra == io.squadra or a.pilota == null or duellanti.has(a.id):
			continue
		var x: Scarto = scarti.get(a.id)
		if not a.vivo or a.a_terra or a.modello is Rullaggio or a.modello is VoloCaduta:
			if x != null:
				scarti.erase(a.id)
			continue
		var p: PilotaIA = a.pilota as PilotaIA
		var r: Vector3 = a.pos - io.pos
		var d: float = maxf(r.length(), 1.0)
		var preso: bool = p.colpito_da == io.id and (x == null and p.tempo - p.colpito_a < 0.2 or x != null and p.colpito_a > x.colpito_a)
		var guardato: bool = d < float(n["vicino_m"]) or d < float(n["guarda_m"]) and r.dot(muso) > float(n["guarda_cos"]) * d
		if io.comandi.fuoco and d < float(n["spara_m"]) and r.dot(muso) > float(n["spara_cos"]) * d:
			preso = true
		if x == null:
			if not preso and not guardato:
				continue
			x = Scarto.new()
			x.lato = 1.0 if ((a.id * 7 + b.passo_n / 60) & 1) == 0 else -1.0
			scarti[a.id] = x
		x.guardato = x.guardato + 1 if guardato else 0
		if preso or x.guardato * Battaglia.DT > float(n["guarda_s"]):
			if b.passo_n > x.fino:
				x.da = b.passo_n
				x.lato = -x.lato
			x.colpito_a = p.colpito_a
			x.fino = b.passo_n + int(float(n["dura_s"]) / Battaglia.DT)
		var g: GruppoMissione = b.gruppi.get(b.gruppo_di(a.id))
		var ferito: bool = p.colpito_da == io.id and p.tempo - p.colpito_a < 2.5
		var giu: bool = not ferito and g != null and g.fase.get(a.id, Compiti.Fase.ARRIVA) == Compiti.Fase.GIU    # in picchiata o in finale: già non va dritto
		if b.passo_n <= x.fino and giu:
			a.intento.vel = minf(a.intento.vel, Inseguimento._crociera(io) * float(dati["duello"]["ingaggiato"]))     # continua l'attacco, ma lo si raggiunge
			a.passo_coda = a.intento.vel
		elif b.passo_n <= x.fino:
			_scarta(b, a, x)
		elif a.modello is VoloAcrobatico:
			_lascia(a)
		if b.passo_n > x.fino and not guardato:
			scarti.erase(a.id)


## a destra e a sinistra, un po' giù e un po' su: il cavatappi dei bombardieri, lo scarto secco di chi ha un motore solo
func _scarta(b: Battaglia, a: Aereo, x: Scarto) -> void:
	var pesante: bool = float(VoloLontano.scheda(a.tipo)[10]) < 0.8
	var n: Dictionary = dati["scarti"]["pesanti" if pesante else "agili"]
	var bancata: float = deg_to_rad(float(n["bancata"]))
	_vola(a, float(n["virata"]), float(n["rollio"]), bancata if pesante else 4.0)
	(a.modello as VoloAcrobatico).suolo_m = float(n["suolo_m"])
	# il primo tratto è più corto: così ondeggia attorno alla sua rotta e non scappa tutto da una parte
	var giro: int = int((b.passo_n - x.da) * Battaglia.DT / float(n["tratto_s"]) + 0.3)
	var lato: float = x.lato if giro % 2 == 0 else -x.lato
	var alto: float = a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z)
	var f: Vector3 = a.avanti()
	var h: Vector3 = Vector3(f.x, 0.0, f.z).normalized() if absf(f.y) < 0.95 else Vector3.FORWARD
	var su: float = (-1.0 if giro % 4 < 2 else 1.0) * float(n["giu"])
	if alto < 160.0:
		su = maxf(su, 0.06)
	var it: Intento = a.intento
	it.barra = false
	it.dir = (h * 0.45 + h.cross(Vector3.UP) * lato + Vector3.UP * su).normalized()
	it.vel = minf(VoloLontano.vel_crociera(a.tipo), Inseguimento._crociera(b.giocatore) * float(dati["duello"]["ingaggiato"]))
	it.nota = &"scarto"
	a.passo_coda = it.vel             # chi gioca non rallenta con lui: anche a velocità normale gli arriva addosso
