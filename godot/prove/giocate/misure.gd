extends RefCounted
## Quello che decide se il gioco è divertente, in numeri: quanti colpi vanno a segno, quanto ci vuole ad abbattere il primo, quanto si resta
## in coda a chi si insegue, quante cose da toccare ci sono sullo schermo. Le raccoglie gioca.gd mentre la mano finta gioca; con
## `--pretendi=` diventano soglie, e chi non ci sta fa uscire la prova con 1.
##   --pretendi=segno:20,primo:60,sorpassi:40,tasti:6
##     segno     colpi a segno ogni 100, almeno                 primo   secondi dal primo sparo al primo abbattimento, al massimo
##     sorpassi  inseguimenti finiti col nemico alle spalle, al massimo su 100
##     coda      secondi in coda a un nemico, almeno             tasti   cose da toccare insieme sullo schermo, al massimo
##     vuoto     secondi di fila senza un nemico entro 2,5 km, al massimo
##     cade      secondi a segno per buttare giù un caccia, la metà delle volte: almeno       dura      …e al massimo
##     muto      secondi di fila senza un segno che dica dove andare o a chi sparare, al massimo

const CODA_M: float = 350.0            ## «in coda»: più vicino di così,
const CODA_COS: float = 0.8            ## con lui davanti al muso (37 gradi)
const STESSA_VIA: float = 0.3          ## e che va più o meno dalla stessa parte
const PERSO_S: float = 5.0             ## dopo tanto l'inseguimento è finito
const MINIMO_COLPI: int = 60           ## con meno colpi, o meno inseguimenti, la percentuale non dice niente
const MINIMO_CODE: int = 4
const RAFFICA_S: float = 0.3           ## fra due colpi a segno più vicini di così il nemico è rimasto sotto tiro
const UN_COLPO_S: float = 0.1          ## quanto vale un colpo a segno isolato
const SENZA_GUIDA: Array[StringName] = [&"niente", &"niente_mirino", &"tira_su"]     ## la mano non ha trovato niente da seguire

var sparati: int = 0
var a_segno: int = 0
var primo_sparo: float = -1.0
var primo_abbattuto: float = -1.0
var agganci: int = 0
var sorpassi: int = 0
var in_coda_s: float = 0.0
var tasti: int = 0                     ## il massimo visto insieme
var quali: String = ""
var vuoto: float = 0.0                 ## il tratto più lungo senza niente da combattere (lo scrive gioca.gd)
var muto: float = 0.0                  ## il tratto più lungo in cui lo schermo non dice che cosa fare
var muto_a: float = 0.0                ## e quando comincia

var caduti: Dictionary[bool, Array] = {true: [], false: []}     ## caccia sì/no → secondi a segno di chi gioca che è costato ognuno

var _sotto: Dictionary[int, Vector2] = {}   ## id → (secondi sotto i colpi di chi gioca, ultimo colpo)
var _muto_da: float = -1.0
var _visti: Dictionary[int, Vector2] = {}   ## id → (inizio, ultima volta in coda)


func evento(e: Evento, b: Battaglia) -> void:
	var io: int = b.giocatore.id
	match e.tipo:
		Evento.Tipo.SPARO:
			if e.chi == io:
				sparati += 1
				if primo_sparo < 0.0:
					primo_sparo = b.secondi()
		Evento.Tipo.COLPO_AEREO, Evento.Tipo.COLPO_NAVE:
			if e.da == io and e.chi != io:
				a_segno += 1
				if e.tipo == Evento.Tipo.COLPO_AEREO:
					_colpito(e.chi, b.secondi())
		Evento.Tipo.ABBATTUTO:
			if e.da == io and e.chi != io and primo_abbattuto < 0.0:
				primo_abbattuto = b.secondi()
			if e.da == io and _sotto.has(e.chi):
				var a: Aereo = b.mezzo(e.chi) as Aereo
				if a != null and a.squadra != b.giocatore.squadra:
					caduti[a.ruolo == &"caccia"].append(_sotto[e.chi].x)
				_sotto.erase(e.chi)


## i secondi che un nemico passa sotto i colpi di chi gioca: una raffica continua conta tutta, un colpo isolato un decimo
func _colpito(chi: int, ora: float) -> void:
	var v: Vector2 = _sotto.get(chi, Vector2(0.0, -INF))
	_sotto[chi] = Vector2(v.x + (ora - v.y if ora - v.y < RAFFICA_S else UN_COLPO_S), ora)


## la metà di quelli caduti è costata meno di così; -1 = nessuno
func regge(caccia: bool) -> float:
	var v: Array = caduti[caccia].duplicate()
	v.sort()
	return -1.0 if v.is_empty() else float(v[v.size() / 2])


## a ogni passo della simulazione
func passo(b: Battaglia) -> void:
	var io: Aereo = b.giocatore
	var ora: float = b.secondi()
	for a: Aereo in b.aerei:
		if a == io or a.squadra == io.squadra:
			continue
		var d: Vector3 = a.pos - io.pos
		var c: float = d.normalized().dot(io.avanti())
		if a.vivo and d.length() < CODA_M and c > CODA_COS and a.avanti().dot(io.avanti()) > STESSA_VIA:
			if not _visti.has(a.id):
				agganci += 1
				_visti[a.id] = Vector2(ora, ora)
			_visti[a.id].y = ora
			in_coda_s += 1.0 / Engine.physics_ticks_per_second
		elif _visti.has(a.id):
			var dietro: bool = a.vivo and c < 0.0 and d.length() < CODA_M + 50.0
			if dietro:
				sorpassi += 1
			if dietro or not a.vivo or ora - _visti[a.id].y > PERSO_S:
				_visti.erase(a.id)


## a ogni fotogramma, coi comandi in mano a chi gioca
func schermo(hud: HudVolo) -> void:
	var ora: PackedStringArray = []
	for nome: StringName in hud.pulsanti:
		if hud.pulsanti[nome].is_visible_in_tree():
			ora.append(nome)
	if ora.size() > tasti:
		tasti = ora.size()
		quali = " ".join(ora)


## a ogni fotogramma, che cosa guida la mano: op8-m1 e op2-s2 lasciavano volare un minuto o due verso il niente (22/12)
func guida(quale: StringName, ora: float) -> void:
	if not SENZA_GUIDA.has(quale):
		_muto_da = -1.0
		return
	if _muto_da < 0.0:
		_muto_da = ora
	if ora - _muto_da > muto:
		muto = ora - _muto_da
		muto_a = _muto_da


func percento() -> float:
	return 100.0 * a_segno / maxi(1, sparati)


func racconta() -> Dictionary[String, String]:
	return {
		"TIRO": "sparati %d · a segno %d (%.1f%%) · dal primo sparo al primo abbattimento %s" % [sparati, a_segno, percento(),
			"%.0f s" % (primo_abbattuto - primo_sparo) if primo_abbattuto >= 0.0 else "mai"],
		"CODA": "agganci %d · sorpassi %d · in coda %.0f s" % [agganci, sorpassi, in_coda_s],
		"REGGONO": "caccia %d caduti, metà in meno di %.1f s a segno %s · altri %d, %.1f s %s" % [caduti[true].size(), regge(true), _in_fila(true), caduti[false].size(), regge(false), _in_fila(false)],
		"TASTI": "%d insieme: %s" % [tasti, quali],
		"MUTO": "%.0f s senza un segno da seguire, dal secondo %.0f" % [muto, muto_a],
	}


func _in_fila(caccia: bool) -> String:
	return "[%s]" % " ".join(caduti[caccia].map(func(x: float) -> String: return "%.1f" % x))


## le soglie non rispettate, una riga per una. Una misura che non si è potuta prendere è un difetto anche lei: chi non spara non passa
func mancate(pretese: String, fine: float) -> PackedStringArray:
	var male: PackedStringArray = []
	for p: String in pretese.split(",", false):
		var v: float = p.get_slice(":", 1).to_float()
		match p.get_slice(":", 0):
			"segno":
				if sparati < MINIMO_COLPI:
					male.append("solo %d colpi sparati: chi gioca non arriva a tiro" % sparati)
				elif percento() < v:
					male.append("a segno %.1f colpi su 100, almeno %.0f" % [percento(), v])
			"primo":
				var quanto: float = (primo_abbattuto if primo_abbattuto >= 0.0 else fine) - primo_sparo
				if primo_sparo < 0.0 or quanto > v:
					male.append("primo abbattimento %s, entro %.0f s" % ["dopo %.0f s" % quanto if primo_abbattuto >= 0.0 else "mai", v])
			"sorpassi":
				if agganci >= MINIMO_CODE and 100.0 * sorpassi / agganci > v:
					male.append("sorpassi %d su %d inseguimenti, al massimo %.0f su 100" % [sorpassi, agganci, v])
			"coda":
				if in_coda_s < v:
					male.append("in coda %.0f s, almeno %.0f" % [in_coda_s, v])
			"cade":
				if caduti[true].size() >= MINIMO_CODE and regge(true) < v:
					male.append("metà dei caccia cade in meno di %.1f s a segno, almeno %.1f" % [regge(true), v])
			"dura":
				if caduti[true].size() >= MINIMO_CODE and regge(true) > v:
					male.append("metà dei caccia vuole più di %.1f s a segno, al massimo %.1f" % [regge(true), v])
			"tasti":
				if tasti == 0 or tasti > v:
					male.append("%d cose da toccare insieme, al massimo %.0f: %s" % [tasti, v, quali])
			"vuoto":
				if vuoto > v:
					male.append("%.0f s di fila senza un nemico vicino, al massimo %.0f" % [vuoto, v])
			"muto":
				if muto > v:
					male.append("%.0f s di fila senza un segno da seguire (dal secondo %.0f), al massimo %.0f" % [muto, muto_a, v])
			_:
				male.append("soglia sconosciuta: %s" % p)
	return male
