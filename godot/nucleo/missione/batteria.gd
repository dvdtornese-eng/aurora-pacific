class_name Batteria
extends Installazione
## Una batteria contraerea, a terra o a bordo di una nave. Quella a terra è anche un bersaglio: si distrugge e tace. Il cannone da 76 mette scoppi attorno a dove sarà l'aereo; la
## mitragliera tira proiettili veri. Tace finché un innesco non la accende.

const VEL_GRANATA: float = 620.0    ## m/s, media lungo la traiettoria [DA VERIFICARE]
const RAGGIO_SCOPPIO: float = 26.0  ## m: entro qui le schegge fanno danno [scelta di gioco]
const VOLA_PER: float = 1.8         ## quante volte il tempo che ci metterebbe senza l'aria: così il proiettile arriva alla portata dichiarata
const SOPRA_M: float = 160.0         ## m sopra il bersaglio: dove tira chi fa solo scena («efficacia» zero)
const SALVA: float = 1.7            ## s fra una salva e la successiva della batteria [scelta di gioco]

## le batterie che tirano proiettili veri, con l'arma di dati/armi che le rappresenta; le altre sono cannoni a tempo
const MITRAGLIERE: Dictionary[StringName, StringName] = {&"mitragliere_127": &"m2_50", &"mitragliere_25": &"tipo99_2"}

## Davide, 24/12: «le navi nemiche o i nemici da terra si devono attivare per tempo a distanze predefinite e devono essere coerenti». Verso chi
## gioca le distanze sono due e valgono in ogni missione: da lì il pezzo nemico si accende da solo e gli spara, oltre no. Verso gli altri aerei
## restano la portata e gli inneschi della missione
const LEGGERE_M: float = 3600.0      ## m: mitragliere e cannoncini
const PESANTI_M: float = 5500.0      ## m: i pezzi grossi

var arma: StringName = &"flak_76"
var portata: float = 5000.0
var efficacia: float = 0.15         ## 0..1: quanto spesso lo scoppio arriva vicino
var a_tutti: bool = false           ## la contraerea nel panico: spara a chiunque voli
var a_bordo: Nave = null
var scarto: Vector3 = Vector3.ZERO  ## posto sulla nave
var accesa: bool = false
var fermata: bool = false           ## la missione le ha detto di tacere (cessato allarme): la distanza non la riaccende
var respiro: float = 1.0            ## quanto è lunga la pausa fra due raffiche (campo «respiro» nei dati): con molti pezzi, ognuno tira meno

var _attesa: float = 0.0
var _raffica: int = 0
## scoppi in viaggio: quando e dove
var _quando: PackedFloat64Array = PackedFloat64Array()
var _dove: PackedVector3Array = PackedVector3Array()


## da quanto lontano apre il fuoco su chi gioca
func distanza_fissa() -> float:
	return LEGGERE_M if MITRAGLIERE.has(arma) else PESANTI_M


func passo(dt: float, b: Battaglia) -> void:
	if a_bordo != null:
		pos = a_bordo.pos + a_bordo.assetto * scarto
		vel = a_bordo.vel
		vivo = vivo and a_bordo.vivo and not a_bordo.affonda
	# nemica di chi gioca: si accende da sola quando lui arriva a tiro
	var lui: Aereo = b.giocatore
	if not accesa and not fermata and vivo and not b.sorpresa and lui != null and lui.vivo and squadra != lui.squadra \
			and pos.distance_squared_to(lui.pos) < distanza_fissa() * distanza_fissa():
		accesa = true
	var t: float = b.secondi()
	var i: int = 0
	while i < _quando.size():
		if t >= _quando[i]:
			b.scoppio_flak(_dove[i], RAGGIO_SCOPPIO, squadra, a_tutti)
			_quando.remove_at(i)
			_dove.remove_at(i)
		else:
			i += 1
	if not accesa or not vivo:
		return
	_attesa -= dt
	if _attesa > 0.0:
		return
	var a: Aereo = _bersaglio(b.aerei)
	if a == null:
		_attesa = 0.25
		return
	if MITRAGLIERE.has(arma):
		_mitraglia(a, b)
	else:
		_cannone(a, b, t)


func _bersaglio(aerei: Array[Aereo]) -> Aereo:
	var meglio: Aereo = null
	var vicino: float = INF
	for a: Aereo in aerei:
		if not a.vivo or (a.squadra == squadra and not a_tutti) or (agente and a.riservato):
			continue
		var d: Vector3 = a.pos - pos
		var q: float = d.length_squared()
		var arriva: float = distanza_fissa() if a.giocatore and a.squadra != squadra else portata
		if q < arriva * arriva and q < vicino and d.y > (0.05 if a_bordo == null else -0.03) * sqrt(q):      # dalle navi si tira anche a chi vola a pelo d'acqua
			vicino = q
			meglio = a
	return meglio


func _cannone(a: Aereo, b: Battaglia, t: float) -> void:
	_attesa = SALVA * b.caso.tra(0.8, 1.25)
	var volo: float = (a.pos - pos).length() / VEL_GRANATA
	volo = (a.pos + a.vel * volo - pos).length() / VEL_GRANATA
	var punto: Vector3 = a.pos + a.vel * volo
	var buono: bool = b.caso.numero() < efficacia * 0.45
	var lontano: float = b.caso.tra(5.0, RAGGIO_SCOPPIO) if buono else b.caso.tra(45.0, 170.0)
	var v: Vector3 = Vector3(b.caso.tra(-1.0, 1.0), b.caso.tra(-0.7, 0.7), b.caso.tra(-1.0, 1.0))
	v = v.normalized() if v.length_squared() > 0.01 else Vector3.UP
	_quando.append(t + volo)
	_dove.append(punto + v * lontano)
	var e: Evento = b.evento(Evento.Tipo.SPARO, pos + Vector3(0.0, 2.0, 0.0), id)
	e.nome = arma
	e.verso = (punto - pos).normalized()
	e.forza = 0.0


func _mitraglia(a: Aereo, b: Battaglia) -> void:
	var w: Armi.Arma = b.armi.arma(MITRAGLIERE[arma])
	_raffica += 1
	_attesa = 0.075 if _raffica % 18 != 0 else b.caso.tra(1.0, 2.2) * respiro
	var bocca: Vector3 = pos + Vector3(0.0, 1.6, 0.0)
	# «efficacia» zero = fuoco di scena: le traccianti passano sopra al bersaglio. Se no, un colpo di fortuna decideva al posto di chi gioca
	var mira: Vector3 = a.pos + (Vector3.UP * SOPRA_M if efficacia <= 0.0 else Vector3.ZERO)
	var v: Vector3 = Armi.disperdi(Armi.versore_di_tiro(bocca, mira, a.vel, Vector3.ZERO, w), 0.012 + 0.03 * (1.0 - efficacia), b.caso)
	var traccia: bool = _raffica % 2 == 0
	var arriva: float = maxf(portata, distanza_fissa()) if a.giocatore and a.squadra != squadra else portata
	if b.colpi.lancia(bocca, v * w.velocita, w.indice, id, -1 if a_tutti else squadra, traccia, arriva / w.velocita * VOLA_PER):
		var e: Evento = b.evento(Evento.Tipo.SPARO, bocca, id)
		e.nome = w.chiave
		e.verso = v
		e.forza = 1.0 if traccia else 0.0
