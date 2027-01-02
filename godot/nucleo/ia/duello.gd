class_name DuelloVicino
extends RefCounted
## Il duello da vicino con chi gioca: il pezzo base del combattimento aereo, uguale in ogni battaglia che accende «duello_vivo».
## Ha l'ultima parola: dopo che gruppi e piloti hanno deciso, guida i caccia che stanno con chi gioca (Inseguimento dice chi sono) e fa
## scartare tutti gli altri aerei nemici che si trovano sotto tiro, qualunque compito abbiano.
##
## Vola con le leggi dell'aereo di chi gioca (VoloAcrobatico.legge): stessa crociera, stessa virata, stesse perdite di velocità. Col TURBO e
## col FRENO di chi gioca la sua velocità non cambia. Le manovre vengono dai manuali americani del Pacifico
## (docs/godot/g1/volo-ia/MANOVRE-PACIFICO.md). Un caccia passa da una fase all'altra guardando dove si trova rispetto a chi gioca:
##   VIENE     è lontano: arriva
##   INCROCIA  gli viene incontro sparando. Il primo si rovescia in tempo per ritrovarsi davanti a lui; gli altri rompono di lato
##   FINESTRA  gli sta davanti e serpeggia, così lo si segue. Quando sente il mirino addosso cambia direzione, prima se è bravo
##   MANOVRA   il cambio di direzione più vistoso: una figura, o uno strappo rapido come quelli di chi gioca (due per duello)
##   ALLARGA   chi gioca lo ha perso di vista e gira a cercarlo: va dove il suo muso sta per arrivare
##   ATTACCA   gli va in coda, spara e rompe prima di urtarlo
##   ATTESA    il duello è di un altro: resta in vista, finché non tocca a lui (uno fa da esca, l'altro arriva: è il Thach Weave)
## Figure, tempi e distanze stanno in dati/volo/manovre.json. Vola con VoloAcrobatico finché è nel duello, poi torna a VoloLontano.

enum Fase { VIENE, INCROCIA, FINESTRA, MANOVRA, ATTACCA, ALLARGA, ATTESA }
const CORREGGE: float = 1.2          ## 1/s
const INDIETRO: float = 0.28         ## s: di tanto il muso di VoloAcrobatico resta indietro su una direzione che gira
const FILE: String = "res://dati/volo/manovre.json"
const NOTE: Array[StringName] = [&"arrivo", &"gli vado incontro", &"davanti a lui", &"manovro", &"gli sto in coda", &"mi allargo", &"aspetto il turno"]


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
	var di_traverso: bool = false          ## appena arrivato davanti: deve ancora girarsi dalla parte di chi gioca
	var sotto: int = 0                  ## passi di fila col mirino di chi gioca addosso
	var corretto: Vector3 = Vector3.ZERO ## mirando: quanto punta più in là perché il muso arrivi dove vuole
	var voluta: Vector3 = Vector3.ZERO
	var tasso: Vector3 = Vector3.ZERO
	var turno_a: int = 0                ## passo dell'ultimo attacco
	var rapide: int = 0                 ## strappi rapidi già fatti in questo duello…
	var rapida_a: int = -100000         ## …e passo dell'ultimo
	var fianco: Vector3 = Vector3.RIGHT ## rompendo: da che parte
	var curva: float = 0.0              ## davanti a chi gioca: gradi di questa curva, 0 = tratto dritto
	var alto: float = 0.0               ## …e quanto sale o scende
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
var corsa: Vector3 = Vector3.FORWARD   ## la rotta di chi gioca all'ultima misura…
var girato_a: int = -1000              ## …quando è stata presa…
var gira: float = 0.0                  ## …e quanto stava girando (rad/s)
var primo: int = -1                    ## il caccia con cui chi gioca sta duellando adesso


var _cima: float = INF                  ## m: la quota dove combatte questa battaglia, più su il duello riscende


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
	# dove la battaglia sta sotto le nuvole il duello ci torna: di cabrata in cabrata restava in alto per minuti
	_cima = b.infinita.dati.get("quota_massima_m", INF) if b.infinita != null else INF
	for q: Duellante in duellanti.values():
		q.quota = minf(q.quota, _cima)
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
		# combattendo si perde quota, e la battaglia torna giù verso le navi: mai sotto `quota_min_m` dal suolo, se non ci è già chi gioca
		q.quota = maxf(io.pos.y - float(n["scende_m"]), minf(io.pos.y, b.mondo.quota_suolo(io.pos.x, io.pos.z) + float(n["quota_min_m"])))
		q.turno_a = b.passo_n
		q.colpito_a = (a.pilota as PilotaIA).colpito_a
		q.lato = 1.0 if q.caso.numero() < 0.5 else -1.0
		duellanti[a.id] = q
		scarti.erase(a.id)
		_vola(a, 1.2, float(dati["volo"]["rollio"][_liv(a)]), 4.0)
		var m: VoloAcrobatico = a.modello as VoloAcrobatico
		m.parte = float(dati["volo"]["parte"][_liv(a)])
		m.perde_in_curva = float(dati["volo"]["perde_in_curva"])
		# si accorge di chi gioca: la prima cosa che si vede è uno scarto secco, non una botte che lo lascia sulla stessa rotta
		q.prima = "botte"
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
		var mirino: float = r.dot(io.avanti()) / d
		return d * (1.6 - mirino) - (120.0 if a.id == primo else 0.0) + 0.001 * a.id
	fila.sort_custom(func(x: Aereo, y: Aereo) -> bool: return voto.call(x) < voto.call(y))
	primo = fila[0].id if not fila.is_empty() else -1
	for i: int in fila.size():
		duellanti[fila[i].id].posto = i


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
	m.legge = null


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
	(a.modello as VoloAcrobatico).libera = false
	(a.modello as VoloAcrobatico).legge = io.modello as VoloArcade
	it.bancata = NAN
	it.segno = false
	it.ali_livellate = false
	it.si_posa = false
	it.fuoco = false
	it.bersaglio = io.id
	it.nota = NOTE[q.fase]
	# la sua velocità è la crociera di chi gioca, sempre: con TURBO e FRENO chi gioca lo raggiunge o lo lascia passare
	var vel: float = Inseguimento._crociera(io)
	# in coda ma fuori tiro spinge un poco, come in una leggera discesa: se no chi vola dritto non lo raggiunge mai nessuno
	if avanti < 0.0 and stessa > 0.5 and d > float(n["tiro_m"]) * 0.8:
		vel *= float(n["coda_fretta"])
	# colpito: scarta subito, qualunque cosa stia facendo, e poi per un poco no (se no non lo si abbatte mai)
	if p.colpito_da == io.id and p.colpito_a > q.colpito_a:
		q.colpito_a = p.colpito_a
		if (b.passo_n - q.scarto_a) * Battaglia.DT > float(n["scarta_ogni_s"][liv]) and q.fase != Fase.MANOVRA:
			q.scarto_a = b.passo_n
			if not _rapida(b, io, a, q):
				_comincia(b, io, a, q, _scegli(b, io, a, q, true))
	# il mirino addosso: se ne accorge dopo un poco, meno se è bravo, meno ancora se gli stanno già sparando; e cambia direzione
	var mirino: float = r.dot(io.avanti()) / d
	if mirino > float(n["mirino_cos"]) and d < float(n["mirino_m"]):
		q.sotto += 2 if io.comandi.fuoco else 1
	else:
		q.sotto = 0
	if (q.fase == Fase.FINESTRA or q.fase == Fase.ALLARGA) and q.sotto * Battaglia.DT > float(n["accorge_s"][liv]) and tempo > float(n["tratto_min_s"]):
		_cambia(b, io, a, q)
	# chi gioca gli arriva addosso da dietro: uno strappo, se ne ha ancora, se no rompe di lato
	if d < float(n["rompe_da_m"]) and avanti > 0.0 and stessa > 0.0 and q.fase != Fase.ALLARGA and q.fase != Fase.MANOVRA:
		if not _rapida(b, io, a, q):
			_allarga(b, io, a, q)
	match q.fase:
		Fase.VIENE:
			# taglia la strada: punta dove chi gioca sarà fra poco
			_verso(it, a, io.pos + io.vel * clampf(d / 260.0, 0.0, 3.0) + muso * 60.0, vel)
			if d < float(n["viene_m"]):
				_dopo(b, io, a, q, avanti, stessa)
		Fase.INCROCIA:
			var destra: Vector3 = muso.cross(Vector3.UP).normalized()
			var fianco: Vector3 = destra * (1.0 if r.dot(destra) > 0.0 else -1.0) * float(n["incrocia_largo_m"])
			_verso(it, a, io.pos + io.vel * minf(d / 200.0, 2.0) + fianco, vel)
			it.fuoco = _raffica(b, a, q, io, d)
			# quanto gli serve per girarsi, mentre chi gioca arriva: finita la curva gli è davanti, alla distanza giusta
			var gira_da: float = float(n["gira_m"]) + io.vel.length() * PI / (a.modello as VoloAcrobatico).virata_ora()
			if stessa > 0.2:
				_dopo(b, io, a, q, avanti, stessa)
			elif d < (gira_da if q.posto == 0 else float(n["rompe_m"])) or avanti < 25.0 or tempo > 12.0:
				_comincia(b, io, a, q, _rovescio(b, a, q) if q.posto == 0 else "rovesciata")
		Fase.FINESTRA:
			# una curva vera, da una parte, poi un tratto quasi dritto in cui chi gioca lo rimette al centro; e da capo appena ce l'ha.
			# Se nella curva lo sta perdendo la finisce prima: a velocità uguale chi segue resta indietro di mezzo giro
			var f: Vector3 = a.avanti()
			var piano: Vector3 = Vector3(f.x, 0.0, f.z)
			piano = piano.normalized() if piano.length_squared() > 0.04 else muso
			q.girato += rad_to_deg(sqrt(a.omega.x * a.omega.x + a.omega.y * a.omega.y)) * Battaglia.DT
			if q.curva > 0.0 and (q.girato >= q.curva or mirino < float(n["perso_cos"]) and q.girato > 25.0):
				q.curva = 0.0
				q.tratto_da = b.passo_n
			var su: float = -clampf((a.pos.y - _quota_giusta(io, q)) / 200.0, -0.4, 0.4)
			q.di_traverso = q.di_traverso and stessa < float(n["allinea_cos"])
			if q.di_traverso:
				# finisce di girarsi: finché gli attraversa la strada chi gioca gli arriva addosso
				_verso(it, a, a.pos + Vector3(muso.x, 0.0, muso.z).normalized() + Vector3.UP * su, vel)
			elif q.curva > 0.0:
				_verso(it, a, a.pos + _ruota(piano, -q.lato * 1.3) + Vector3.UP * (q.alto + su), vel)
			else:
				_verso(it, a, a.pos + piano + Vector3.UP * su, vel)
			if avanti < 5.0:
				_dopo(b, io, a, q, avanti, stessa)
			elif d > float(n["viene_m"]) * 1.3:
				_fase(b, q, Fase.VIENE)
			elif q.curva <= 0.0 and (b.passo_n - q.tratto_da) * Battaglia.DT > float(n["dritto_max_s"][liv]) and mirino > float(n["ripreso_cos"]):
				_cambia(b, io, a, q)
		Fase.MANOVRA:
			_esegui(b, io, a, q)
			if q.mossa == "":
				_dopo(b, io, a, q, avanti, stessa)
		Fase.ATTACCA:
			_verso(it, a, _punto_mirato(b, a, io, q, liv), vel)
			it.fuoco = _raffica(b, a, q, io, d)
			if d > float(n["tiro_m"]):
				q.da = b.passo_n             # sta ancora arrivando: il suo attacco comincia da quando è a tiro
			if d < float(n["attacca_fino_m"]) or d > float(n["coda_max_m"]) and avanti < 0.0 and q.posto == 0 or tempo > float(n["attacca_s"][liv]):
				q.turno_a = b.passo_n
				if q.posto > 0:
					_fase(b, q, Fase.ATTESA)
				else:
					_allarga(b, io, a, q)
			elif q.posto == 0 and mirino > float(n["ripreso_cos"]) and stessa > 0.0:
				_dopo(b, io, a, q, avanti, stessa)
		Fase.ALLARGA:
			var meta: Vector3 = _ritrovo(b, io, a, float(n["davanti_m"]), vel, _quota_giusta(io, q))
			if meta == Vector3.ZERO and avanti < 0.0 and (tempo >= 0.7 or stessa < 0.0):
				meta = io.pos + io.vel * clampf(d / 260.0, 0.0, 3.0)      # davanti non ci arriva più: si gira e lo insegue, invece di andarsene dritto
				if io.pos.y > _cima:
					meta.y = _quota_giusta(io, q)
			elif tempo < 0.7 or meta == Vector3.ZERO:
				meta = a.pos + (q.fianco + Vector3.UP * clampf(((_quota_giusta(io, q) if io.pos.y > _cima else io.pos.y) - a.pos.y) / 200.0, -0.4, 0.4)) * 300.0
			_verso(it, a, meta, vel)
			if tempo > 0.7 and mirino > float(n["ripreso_cos"]) and d > float(n["rompe_da_m"]) or tempo > float(n["allarga_s"]):
				_dopo(b, io, a, q, avanti, stessa)
		Fase.ATTESA:
			var meta: Vector3 = Vector3.ZERO
			p.bersaglio_corrente = -1          # aspetta: non è uno di quelli che lo attaccano
			if d < float(n["attesa_m"]) * 0.6:
				meta = a.pos + (r / d + a.avanti()) * 200.0       # gira al largo: il posto è di chi combatte
			elif mirino < 0.7:
				meta = _ritrovo(b, io, a, float(n["attesa_m"]), vel, _quota_giusta(io, q))
				if meta == Vector3.ZERO:
					meta = io.pos          # non ce la fa a farsi trovare davanti: intanto si avvicina
			else:
				meta = a.pos + _ruota(Vector3(muso.x, 0.0, muso.z).normalized(), q.lato * 0.35) * 300.0
			meta.y = _quota_giusta(io, q) + 25.0 * q.posto
			_verso(it, a, meta, vel)
			if q.posto == 0:
				_dopo(b, io, a, q, avanti, stessa)
			elif d > float(n["viene_m"]) * 1.3:
				_fase(b, q, Fase.VIENE)
			elif (b.passo_n - q.turno_a) * Battaglia.DT > float(n["turno_ogni_s"][liv]) and _libero(q, liv):
				_fase(b, q, Fase.ATTACCA)
	# e ogni tanto una S secca, invece di seguirlo dritto
	if (q.fase == Fase.ALLARGA or q.fase == Fase.ATTACCA) and avanti < 0.0 and stessa > float(n["allinea_cos"]) \
			and d > float(n["tiro_m" if q.fase == Fase.ATTACCA else "rompe_da_m"]):
		var s: float = ((b.passo_n + a.id * 97) % 300) * Battaglia.DT / float(n["esse_s"])
		if s < 2.0:
			it.dir = _ruota(muso, float(n["esse"]) * (1.0 if s < 1.0 else -1.0))
	# a velocità uguale chi insegue si avvicina tagliando le curve: sotto `largo_m` il nemico le apre un poco verso il largo, e la distanza torna
	if (q.fase == Fase.FINESTRA or q.fase == Fase.ALLARGA) and avanti > 0.0 and stessa > 0.0 and d < float(n["largo_m"]):
		it.dir = (it.dir + r / d * float(n["apre"]) * minf((float(n["largo_m"]) - d) / 40.0, 1.0)).normalized()
	# in discesa si prende velocità: allora toglie motore, se no a chi gioca scappa via
	if a.tas > vel:
		it.vel = maxf(vel - (a.tas - vel) * 2.0, 40.0)
	elif d < float(n["largo_m"]) and avanti > 0.0 and stessa > 0.0:
		it.vel = vel + (vel - a.tas) * float(n["riprende"])      # dopo una curva torna subito alla crociera, mai oltre
	a.passo_coda = it.vel
	# anche in mezzo a uno strappo rapido, se no gli finisce addosso: lì però basta schivarlo di poco
	_non_urtare(b, io, a, float(n["urto_m"]) * (0.6 if (a.modello as VoloAcrobatico).libera else 1.0))


## finita una fase, la prossima la dice la geometria. Fuori dalla vista di chi gioca: gli va in coda (più spesso a difficoltà alta) o torna davanti
func _dopo(b: Battaglia, io: Aereo, a: Aereo, q: Duellante, avanti: float, stessa: float) -> void:
	q.curva = 0.0
	if q.posto > 0:
		_fase(b, q, Fase.ATTESA)
	elif avanti > 0.0:
		_fase(b, q, Fase.FINESTRA if stessa > -0.2 else Fase.INCROCIA)
		q.di_traverso = (a.pos - io.pos).length() < float(dati["duello"]["davanti_m"])      # da più lontano invece deve lasciarsi riprendere
	elif _libero(q, _liv(a)) and q.caso.numero() < float(dati["duello"]["in_coda_p"][_liv(a)]):
		_fase(b, q, Fase.ATTACCA)
	else:
		_allarga(b, io, a, q)


## può attaccare: gli altri non lo stanno già facendo
func _libero(q: Duellante, liv: int) -> bool:
	var altri: int = 0
	for id: int in duellanti:
		altri += int(duellanti[id] != q and duellanti[id].fase == Fase.ATTACCA)
	return altri < int(dati["duello"]["attaccano_insieme"][liv])


## cambia direzione: di solito una curva dall'altra parte, che si segue; a volte una figura intera
func _cambia(b: Battaglia, io: Aereo, a: Aereo, q: Duellante) -> void:
	q.sotto = 0
	var n: Dictionary = dati["duello"]
	# in coppia, l'incrocio di Thach: chi ha il nemico in coda gira verso il compagno, che intanto gli viene incontro e spara a chi insegue
	var compagno: Aereo = _compagno(b, a, float(n["thach_m"])) if q.caso.numero() < float(n["thach_p"][_liv(a)]) else null
	if compagno == null and q.caso.numero() < float(n["figura_p"][_liv(a)]):
		_comincia(b, io, a, q, _scegli(b, io, a, q, false))
		return
	_fase(b, q, Fase.FINESTRA)
	# se stava curvando, dall'altra parte; se no da una parte qualsiasi, di solito attraverso lo schermo di chi gioca
	if q.curva > 0.0:
		q.lato = -q.lato
	else:
		q.lato = (-1.0 if (a.pos - io.pos).dot(io.destra()) > 0.0 else 1.0) * (1.0 if q.caso.numero() < 0.65 else -1.0)
	if compagno != null:
		q.lato = 1.0 if (compagno.pos - a.pos).dot(a.destra()) > 0.0 else -1.0
		_fase(b, duellanti[compagno.id], Fase.ATTACCA)
	var c: Array = dati["duello"]["curva_gradi"]
	q.curva = lerpf(float(c[0]), float(c[1]), q.caso.numero())
	q.girato = 0.0
	q.alto = (q.caso.numero() * 2.0 - 1.0) * float(dati["duello"]["sale_scende"])


## chi aspetta il turno, abbastanza vicino da incrociarlo
func _compagno(b: Battaglia, a: Aereo, entro: float) -> Aereo:
	for id: int in duellanti:
		if id != a.id and duellanti[id].fase == Fase.ATTESA and _libero(duellanti[id], _liv(b.aereo_di(id))) and b.aereo_di(id).pos.distance_to(a.pos) < entro:
			return b.aereo_di(id)
	return null


## uno strappo rapido, uguale ai due di chi gioca e con la sua ricarica: al massimo `rapide_max` per duello
func _rapida(b: Battaglia, io: Aereo, a: Aereo, q: Duellante) -> bool:
	var n: Dictionary = dati["duello"]
	if q.rapide >= int(n["rapide_max"]) or b.passo_n - q.rapida_a < VoloArcade.RICARICA:
		return false
	q.rapide += 1
	q.rapida_a = b.passo_n
	var gira: bool = _era_dritta(q) or a.pos.distance_to(io.pos) > float(dati["manovre"]["botte"]["a_m"])
	_comincia(b, io, a, q, "scarto_rapido" if gira or q.caso.numero() < 0.4 else "tonneau")
	return true


## una botte gira le ali ma non la rotta: da lontano sembra che tiri dritto. Perciò solo da vicino, e mai due di fila
func _era_dritta(q: Duellante) -> bool:
	return q.prima != "" and (dati["manovre"][q.prima] as Dictionary).get("dritta", false)


static func _fase(b: Battaglia, q: Duellante, quale: int) -> void:
	q.fase = quale
	q.da = b.passo_n
	q.tratto_da = b.passo_n
	q.mossa = ""


## chi gioca gli è addosso o l'ha perso di vista: da che parte rompe
static func _allarga(b: Battaglia, io: Aereo, a: Aereo, q: Duellante) -> void:
	_fase(b, q, Fase.ALLARGA)
	var destra: Vector3 = io.vel.cross(Vector3.UP).normalized()
	var r: Vector3 = a.pos - io.pos
	var lato: Vector3 = destra * (1.0 if r.dot(destra) + a.avanti().dot(destra) * 40.0 > 0.0 else -1.0)
	q.fianco = (lato + Vector3(io.vel.x, 0.0, io.vel.z).normalized() * 0.25).normalized()


## già sopra la quota della battaglia non si fanno le figure che salgono e basta (cabrata, Immelmann)
func _troppo_su(a: Aereo, m: Dictionary) -> bool:
	return a.pos.y > _cima and float(m.get("alto", 0.0)) >= 1.0


## la quota a cui portare il duello: quella del duello, ma mai fuori dal quadro di chi gioca
func _quota_giusta(io: Aereo, q: Duellante) -> float:
	var sotto: float = float(dati["duello"]["sotto_m"]) * (float(dati["duello"]["riporta_giu"]) if io.pos.y > _cima else 1.0)
	return io.pos.y + clampf(q.quota - io.pos.y, -sotto, float(dati["duello"]["sotto_m"]))


## dove farsi ritrovare: il primo punto davanti al muso di chi gioca, se continua a girare così, a cui si arriva in tempo. ZERO se non ce n'è
func _ritrovo(b: Battaglia, io: Aereo, a: Aereo, davanti: float, vel: float, quota: float) -> Vector3:
	var piano: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z)
	if piano.length_squared() < 400.0:
		return Vector3.ZERO
	if b.passo_n - girato_a >= 6:
		var nuovo: Vector3 = piano.normalized()
		gira = clampf(corsa.cross(nuovo).y / ((b.passo_n - girato_a) * Battaglia.DT), -1.4, 1.4) if b.passo_n - girato_a < 12 else 0.0
		corsa = nuovo
		girato_a = b.passo_n
	var virata: float = (a.modello as VoloAcrobatico).virata_ora()
	var p: Vector3 = io.pos
	var h: Vector3 = piano
	var f: Vector3 = a.avanti()
	for i: int in 12:
		p += h * 0.5
		h = _ruota(h, gira * 0.5)
		var meta: Vector3 = p + h.normalized() * davanti
		var verso: Vector3 = meta - a.pos
		verso.y = 0.0
		var lungo: float = maxf(verso.length(), 1.0)
		var angolo: float = Numeri.arcotan2(f.cross(verso).length(), f.dot(verso))
		if (lungo - 40.0) / vel + angolo / virata * 0.6 < (i + 1) * 0.5:
			meta.y = quota
			return meta
	return Vector3.ZERO


## w girato attorno alla verticale
static func _ruota(w: Vector3, g: float) -> Vector3:
	var c: float = Numeri.coseno(g)
	var s: float = Numeri.sen(g)
	return Vector3(w.x * c + w.z * s, w.y, w.z * c - w.x * s)


## vola verso un punto
static func _verso(it: Intento, a: Aereo, meta: Vector3, vel: float) -> void:
	it.dir = (meta - a.pos).normalized()
	it.vel = vel


## dove punta chi spara: l'anticipo giusto (PilotaIA.mira) più l'errore della sua mano, che gira attorno piano (si vedono i traccianti
## cercare chi gioca). Il muso resta indietro su un bersaglio che si sposta: quello che manca lo corregge guardandolo
func _punto_mirato(b: Battaglia, a: Aereo, io: Aereo, q: Duellante, liv: int) -> Vector3:
	var t: float = b.secondi() + a.id * 1.7
	var sbaglia: float = float(dati["duello"]["errore_mira"][liv])
	var voluta: Vector3 = (a.pilota as PilotaIA).mira(a, io, false) + a.destra() * sbaglia * Numeri.sen(t * 1.1) + a.sopra() * sbaglia * 0.6 * Numeri.sen(t * 1.7 + q.lato)
	var tasso: Vector3 = (voluta - q.voluta) / Battaglia.DT
	q.voluta = voluta
	if tasso.length_squared() < 2.0:
		q.tasso += (tasso - q.tasso) * 0.15
	var manca: Vector3 = voluta - a.avanti()
	if manca.length_squared() < 0.01:
		q.corretto = (q.corretto + manca * (CORREGGE * Battaglia.DT)).limit_length(0.15)
	else:
		q.corretto = q.corretto * 0.97
	return a.pos + (voluta + q.tasso * INDIETRO + q.corretto) * 300.0


func _raffica(b: Battaglia, a: Aereo, q: Duellante, io: Aereo, d: float) -> bool:
	var n: Dictionary = dati["duello"]
	if (a.pilota as PilotaIA).munizioni <= 0.0 or d > 420.0 or a.avanti().dot((a.pilota as PilotaIA).mira(a, io, false)) < float(n["fuoco_cos"]):
		return false
	var giro: float = float(n["raffica_s"]) + float(n["pausa_s"])
	return fmod((b.passo_n - q.da) * Battaglia.DT, giro) < float(n["raffica_s"])


## sta per passargli troppo vicino: si sposta di lato
func _non_urtare(b: Battaglia, io: Aereo, a: Aereo, largo: float) -> void:
	for altro: Aereo in b.aerei:
		if altro == a or not altro.vivo or altro != io and not duellanti.has(altro.id):
			continue
		# fra compagni si sposta uno solo, chi aspetta il turno: chi sta scartando davanti a chi gioca finisce la sua virata
		if altro != io and Vector2i(duellanti[a.id].posto, a.id) < Vector2i(duellanti[altro.id].posto, altro.id):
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


## di lato: chi gioca, più veloce, gli passa accanto, e girandosi se lo ritrova davanti
static func _via_da_lui(io: Aereo, a: Aereo) -> Vector3:
	var muso: Vector3 = io.vel.normalized()
	var r: Vector3 = a.pos - io.pos
	var lato: Vector3 = r - muso * r.dot(muso)
	# dov'è già inclinato arriva prima
	lato = lato.limit_length(12.0) / 12.0 + a.sopra() - muso * a.sopra().dot(muso)
	return (lato.normalized() + muso * 0.1).normalized()


# ---------------------------------------------------------------- le figure

func _rovescio(b: Battaglia, a: Aereo, q: Duellante) -> String:
	var alto: float = a.pos.y - b.mondo.quota_suolo(a.pos.x, a.pos.z)
	var suo: Dictionary = dati["caratteri"][carattere(a)]
	var pesi: Dictionary = {}
	for nome: String in dati["rovesci"]:
		if alto >= float((dati["manovre"][nome] as Dictionary).get("quota_m", 0.0)) and not _troppo_su(a, dati["manovre"][nome]):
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
		if nome.begins_with("nota"):
			continue
		var m: Dictionary = dati["manovre"][nome]
		if m.get("dritta", false) and _era_dritta(q) or secca and not m.get("secca", false) or _liv(a) < int(m.get("liv", 0)) or alto < float(m.get("quota_m", 0.0)) \
				or d < float(m.get("da_m", 0.0)) or d > float(m.get("a_m", INF)) or _troppo_su(a, m):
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
	if nome in dati["rovesci"]:
		q.lato = -1.0 if da_che_parte > 0.0 else 1.0       # la curva lo porta sulla linea di chi gioca, davanti a lui
	elif q.caso.numero() < float((dati["manovre"][nome] as Dictionary).get("sinistra", 0.0)):
		q.lato = -1.0


func _esegui(b: Battaglia, io: Aereo, a: Aereo, q: Duellante) -> void:
	var tratti: Array = (dati["manovre"][q.mossa] as Dictionary)["tratti"]
	var it: Intento = a.intento
	var vola: VoloAcrobatico = a.modello as VoloAcrobatico
	q.girato += rad_to_deg(absf(a.omega.x)) * Battaglia.DT
	q.rollato += rad_to_deg(absf(a.omega.z)) * Battaglia.DT
	var s: Dictionary = tratti[q.tratto]
	if (b.passo_n - q.tratto_da) * Battaglia.DT > float(s.get("s", 5.0)) or s.has("gradi") and q.girato >= float(s["gradi"]) \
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
	it.vel = Inseguimento._crociera(io)
	it.barra_tira = float(s.get("tira", 0.0)) * vola.virata_ora()
	it.barra_rollio = 0.0
	if s.has("muso"):                  # strappo rapido: rad/s, gli stessi di VoloArcade._passo_manovra
		vola.libera = true
		it.barra_tira = float(s["muso"])
		it.barra_rollio = q.lato * float(s["ali"])
		return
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
		# chi fa da guida o da occhio va guardato e seguito: scarta solo se gli si spara
		var guardato: bool = a.ruolo != &"ricognitore" and (d < float(n["vicino_m"]) or d < float(n["guarda_m"]) and r.dot(muso) > float(n["guarda_cos"]) * d)
		if io.comandi.fuoco and d < float(n["spara_m"]) and r.dot(muso) > float(n["spara_cos"]) * d:
			preso = true
		var g: GruppoMissione = b.gruppi.get(b.gruppo_di(a.id))
		if g != null and Inseguimento._ordine_di_buttarsi(b, g):      # va fino in fondo: si ferma solo abbattendolo
			continue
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
		var ferito: bool = p.colpito_da == io.id and p.tempo - p.colpito_a < 2.5
		var giu: bool = not ferito and g != null and g.fase.get(a.id, Compiti.Fase.ARRIVA) == Compiti.Fase.GIU    # in picchiata o in finale: già non va dritto
		if b.passo_n <= x.fino and giu:
			a.intento.vel = minf(a.intento.vel, Inseguimento._crociera(io))     # continua l'attacco, ma lo si raggiunge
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
	if not pesante:
		(a.modello as VoloAcrobatico).legge = b.giocatore.modello as VoloArcade      # la legge di chi gioca, ma non è un caccia: vira un po' meno
		(a.modello as VoloAcrobatico).parte = float(n["parte"])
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
	it.vel = minf(VoloLontano.vel_crociera(a.tipo), Inseguimento._crociera(b.giocatore))
	it.nota = &"scarto"
	a.passo_coda = it.vel             # chi gioca non rallenta con lui: anche a velocità normale gli arriva addosso
