class_name Strada
extends RefCounted
## I tratti vuoti passano in fretta. Il 22/12, giocando tutte le missioni col pollice finto, metà del tempo si volava dritti senza niente
## entro 2,5 km: in op1-m1 cento secondi verso un bombardiere solo. Quando non c'è niente da combattere né da temere, nessuno da scortare lì
## vicino, e il muso è su una meta lontana, chi gioca e i suoi gregari fanno più strada nello stesso tempo. L'aereo vola come prima (velocità,
## assetto e comandi non cambiano): si aggiunge solo lo spostamento, uguale per tutti, così la formazione resta com'è.

const PIU_SVELTO: float = 2.6          ## volte la strada normale
const CALMA: float = 3500.0            ## m: con un nemico più vicino di così si vola al passo di sempre
const META_DA: float = 3000.0          ## m: una meta più vicina non vale la corsa
const VERSO: float = 0.96              ## coseno, in pianta, fra il muso e la meta (16 gradi)
const DA_SOLI: float = 1800.0          ## m: un amico che non è un gregario, più vicino di così, sta volando con noi: non lo si lascia
const ALTI: float = 300.0              ## m sul terreno, sotto e davanti: chi tiene il muso fuori dalla collina guarda la velocità vera
const ALTI_SUL_MARE: float = 60.0
const PIU_AVANTI: Array[float] = [0.0, 600.0, 1400.0, 2400.0]    ## m, dove si guarda il terreno
const DOPO: float = 8.0                ## s dall'inizio: prima si guarda dove si è
const GIRA: float = 0.6                ## barra: chi sta virando forte non vuole correre
const GUARDA: int = 15                 ## passi fra un'occhiata e l'altra
const PRENDE: float = 0.4              ## volte al secondo, quando comincia
const LASCIA: float = 0.8              ## e quando finisce: 2 secondi, circa 500 m

var quanto: float = 1.0                ## quante volte più svelti, adesso
var spenta: bool = false               ## missioni che non la vogliono ("strada": false): a scuola porterebbe via chi sta imparando
var _vuole: bool = false
var _con_me: Array[Aereo] = []


## dopo che tutti si sono mossi
func passo(b: Battaglia, io: Aereo) -> void:
	if b.passo_n % GUARDA == 0:
		_vuole = _vuota(b, io)
	quanto = move_toward(quanto, PIU_SVELTO if _vuole else 1.0, (PRENDE if _vuole else LASCIA) * Partita.DT)
	if quanto <= 1.0:
		return
	var in_piu: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z) * (quanto - 1.0) * Partita.DT    # in quota si va come sempre: niente picchiate lampo
	(io.modello as ModelloVolo).sposta(io, in_piu)
	for a: Aereo in _con_me:
		if a.vivo:
			(a.modello as ModelloVolo).sposta(a, in_piu)


func _vuota(b: Battaglia, io: Aereo) -> bool:
	_con_me.clear()
	if spenta or not io.comandi.automatico or not io.vivo or io.a_terra or io.modello is Rullaggio or b.finita or b.secondi() < DOPO:
		return false
	if b.secondo.fase != Secondo.Fase.VOLO or b.secondo.pista != null or io.pos.y < ALTI_SUL_MARE:
		return false
	var muso: Vector3 = Vector3(io.vel.x, 0.0, io.vel.z).normalized()
	for m: float in PIU_AVANTI:
		var suolo: float = b.mondo.quota_suolo(io.pos.x + muso.x * m, io.pos.z + muso.z * m)
		if suolo > 0.0 and io.pos.y - suolo < ALTI:
			return false
	var meta: bool = false
	for a: Aereo in b.aerei:
		if a == io or not a.vivo:
			continue
		var d: float = Compiti.piano(a.pos, io.pos)
		if a.squadra != io.squadra:
			if d < CALMA:
				return false
			meta = meta or _davanti(a.pos, d, io, muso)
		elif d < DA_SOLI:
			if not _gregario(b, a):
				return false
			_con_me.append(a)
	for elenco: Array in [b.navi, b.altri]:
		for m: Mezzo in elenco:
			if not m.vivo:
				continue
			var d: float = Compiti.piano(m.pos, io.pos)
			if d < CALMA and m.squadra != io.squadra:
				return false
			meta = meta or _davanti(m.pos, d, io, muso)
	for p: Vector3 in b.posti:
		meta = meta or _davanti(p, Compiti.piano(p, io.pos), io, muso)
	return meta and not io.comandi.freno and absf(io.comandi.rollio) < GIRA


static func _davanti(dove: Vector3, d: float, io: Aereo, muso: Vector3) -> bool:
	return d > META_DA and Vector3(dove.x - io.pos.x, 0.0, dove.z - io.pos.z).dot(muso) > VERSO * d


static func _gregario(b: Battaglia, a: Aereo) -> bool:
	var g: GruppoMissione = b.gruppi.get(b.gruppo_di(a.id))
	return g != null and g.compito.get("tipo", "") == "segui" and g.compito.get("capo", "") == "giocatore"
