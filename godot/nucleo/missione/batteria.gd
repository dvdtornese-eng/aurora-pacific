class_name Batteria
extends Installazione
## Una batteria contraerea, a terra o a bordo di una nave. Quella a terra è anche un bersaglio: si distrugge e tace. Il cannone da 76 mette scoppi attorno a dove sarà l'aereo; la
## mitragliera tira proiettili veri. Tace finché un innesco non la accende.

const VEL_GRANATA: float = 620.0    ## m/s, media lungo la traiettoria [DA VERIFICARE]
const RAGGIO_SCOPPIO: float = 26.0  ## m: entro qui le schegge fanno danno [scelta di gioco]
const VOLA_PER: float = 1.8         ## quante volte il tempo che ci metterebbe senza l'aria: così il proiettile arriva alla portata dichiarata
const SOPRA_M: float = 160.0         ## m sopra il bersaglio: dove tira chi fa solo scena («efficacia» zero)
const CONO_MINIMO: float = 0.05      ## sotto questa parte del fuoco pieno i pezzi grossi lasciano stare chi gioca
const SALVA: float = 1.7            ## s fra una salva e la successiva della batteria [scelta di gioco]

## Davide, 24/12: «le navi nemiche o i nemici da terra si devono attivare per tempo a distanze predefinite e devono essere coerenti». Le distanze
## sono due e valgono in ogni missione. Le usa il fuoco che si vede (FuocoDiBordo); chi fa danno resta quello della missione (accesa, portata)
const LEGGERE_M: float = 3600.0      ## m: mitragliere e cannoncini
const PESANTI_M: float = 5500.0      ## m: i pezzi grossi

## Davide, 25/12: «il tiro verso l'aereo un po' più impreciso, più umano, non computerizzato». Chi mira a chi gioca sbaglia anticipo e alzo a
## ogni raffica, poi correggendo si avvicina, e tiene un ritmo irregolare. Vale qui e nel fuoco che si vede (FuocoDiBordo)
const SBAGLIO_ANTICIPO: float = 0.35      ## quanto sbaglia la velocità di chi vola, al più (frazione)
const SBAGLIO_MIRA: float = 0.04          ## rad, di lato e in alto
const SBAGLIO_GRANATA: float = 0.25       ## quota dell'errore di anticipo per i cannoni a tempo

## le batterie che tirano proiettili veri, con l'arma di dati/armi che le rappresenta; le altre sono cannoni a tempo
const MITRAGLIERE: Dictionary[StringName, StringName] = {&"mitragliere_127": &"m2_50", &"mitragliere_25": &"tipo99_2"}

var arma: StringName = &"flak_76"
var portata: float = 5000.0
var efficacia: float = 0.15         ## 0..1: quanto spesso lo scoppio arriva vicino
var a_tutti: bool = false           ## la contraerea nel panico: spara a chiunque voli
var a_bordo: Nave = null
var scarto: Vector3 = Vector3.ZERO  ## posto sulla nave
var accesa: bool = false
var fermata: bool = false           ## la missione le ha detto di tacere (cessato allarme): non si vede più sparare
var respiro: float = 1.0            ## quanto è lunga la pausa fra due raffiche (campo «respiro» nei dati): con molti pezzi, ognuno tira meno

var _mano: Caso = null             ## l'errore umano verso chi gioca ha il suo caso: chi mira agli altri aerei tira come prima
var _sbaglio: Vector3 = Vector3.ZERO
var _attesa: float = 0.0
var _raffica: int = 0
## scoppi in viaggio: quando e dove
var _quando: PackedFloat64Array = PackedFloat64Array()
var _dove: PackedVector3Array = PackedVector3Array()


func passo(dt: float, b: Battaglia) -> void:
	if a_bordo != null:
		pos = a_bordo.pos + a_bordo.assetto * scarto
		vel = a_bordo.vel
		vivo = vivo and a_bordo.vivo and not a_bordo.affonda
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
	var a: Aereo = _bersaglio(b.aerei, b if b.quota_scoppi > 0.0 and not MITRAGLIERE.has(arma) else null)
	if a == null:
		_attesa = 0.25
		return
	if a == b.giocatore:
		b.esposizione.tira(b.secondi())
	if MITRAGLIERE.has(arma):
		_mitraglia(a, b)
	else:
		_cannone(a, b, t)


## un errore nuovo: x sull'anticipo, y e z di lato e in alto
static func sbaglia(caso: Caso) -> Vector3:
	return Vector3(caso.tra(-SBAGLIO_ANTICIPO, SBAGLIO_ANTICIPO), caso.tra(-SBAGLIO_MIRA, SBAGLIO_MIRA), caso.tra(-SBAGLIO_MIRA, SBAGLIO_MIRA))


## la direzione `verso` spostata di quanto dice l'errore `e`, di lato e in alto
static func storta(verso: Vector3, e: Vector3) -> Vector3:
	var lato: Vector3 = verso.cross(Vector3.UP)
	lato = lato.normalized() if lato.length_squared() > 0.001 else Vector3.RIGHT
	return (verso + lato * e.y + lato.cross(verso) * e.z).normalized()


func _mira_umana(b: Battaglia) -> Caso:
	if _mano == null:
		_mano = Caso.new(b.seme * 31 + id * 977 + 5)
	return _mano


## la quota sopra ciò che c'è sotto, terra o mare
static func sopra_il_suolo(mondo: MondoSim, p: Vector3) -> float:
	return p.y - maxf(mondo.quota_suolo(p.x, p.z), 0.0)


## il punto dove scoppia una granata, mai più in basso di `quota_scoppi` né più in alto di `tetto_scoppi`
static func in_quota(b: Battaglia, p: Vector3) -> Vector3:
	if b.quota_scoppi <= 0.0:
		return p
	var q: float = sopra_il_suolo(b.mondo, p)
	return p + Vector3.UP * (clampf(q, b.quota_scoppi, b.tetto_scoppi if b.tetto_scoppi > 0.0 else INF) - q)


## chi vola a questa quota può trovarsi degli scoppi attorno?
static func ci_arriva(b: Battaglia, p: Vector3) -> bool:
	var q: float = sopra_il_suolo(b.mondo, p)
	return q >= b.quota_scoppi and (b.tetto_scoppi <= 0.0 or q <= b.tetto_scoppi)


## `b`: per i pezzi grossi, che lasciano stare chi vola troppo basso o troppo alto, e chi gioca se è fuori dal loro cono (FuocoDiBordo.cono)
func _bersaglio(aerei: Array[Aereo], b: Battaglia = null) -> Aereo:
	var meglio: Aereo = null
	var vicino: float = portata * portata
	for a: Aereo in aerei:
		if not a.vivo or (a.squadra == squadra and not a_tutti) or (agente and a.riservato):
			continue
		var d: Vector3 = a.pos - pos
		var q: float = d.length_squared()
		if q < vicino and d.y > (0.05 if a_bordo == null else -0.03) * sqrt(q):      # dalle navi si tira anche a chi vola a pelo d'acqua
			if b != null and (not ci_arriva(b, a.pos) or (a == b.giocatore and b.tetto_scoppi > 0.0 and FuocoDiBordo.cono(pos, a.pos) < CONO_MINIMO)):
				continue
			vicino = q
			meglio = a
	return meglio


func _cannone(a: Aereo, b: Battaglia, t: float) -> void:
	_attesa = SALVA * b.caso.tra(0.8, 1.25)
	var va: Vector3 = a.vel
	if a == b.giocatore:      # ogni salva un anticipo sbagliato a modo suo e un ritmo irregolare
		var mano: Caso = _mira_umana(b)
		va *= 1.0 + sbaglia(mano).x * SBAGLIO_GRANATA      # il volo è lungo: lo stesso errore porterebbe lo scoppio a centinaia di metri
		_attesa *= mano.tra(0.8, 1.45)
		if b.tetto_scoppi > 0.0:      # più rado lontano dal pezzo; e lo scoppio è uno di quelli che il cono prevede, non uno in più
			_attesa /= FuocoDiBordo.cono(pos, a.pos)
			b.fuoco_bordo.carica -= 1.0
	var volo: float = (a.pos - pos).length() / VEL_GRANATA
	volo = (a.pos + va * volo - pos).length() / VEL_GRANATA
	var punto: Vector3 = a.pos + va * volo
	var buono: bool = b.caso.numero() < efficacia * 0.45
	var lontano: float = b.caso.tra(5.0, RAGGIO_SCOPPIO) if buono else b.caso.tra(45.0, 170.0)
	var v: Vector3 = Vector3(b.caso.tra(-1.0, 1.0), b.caso.tra(-0.7, 0.7), b.caso.tra(-1.0, 1.0))
	v = v.normalized() if v.length_squared() > 0.01 else Vector3.UP
	_quando.append(t + volo)
	_dove.append(in_quota(b, punto + v * lontano))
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
	var va: Vector3 = a.vel
	var errore: Vector3 = Vector3.ZERO
	if a == b.giocatore:
		var mano: Caso = _mira_umana(b)
		var colpo: int = (_raffica - 1) % 18
		if colpo == 0:
			_sbaglio = sbaglia(mano)
		errore = _sbaglio * maxf(0.0, 1.0 - float(colpo) / 12.0)      # i primi colpi della raffica vanno larghi, poi corregge
		va *= 1.0 + errore.x
		if _raffica % 18 == 0:
			_attesa *= mano.tra(0.7, 1.5)
	var tiro: Vector3 = Armi.versore_di_tiro(bocca, mira, va, Vector3.ZERO, w)
	if errore != Vector3.ZERO:
		tiro = storta(tiro, errore)
	var v: Vector3 = Armi.disperdi(tiro, 0.012 + 0.03 * (1.0 - efficacia), b.caso)
	var traccia: bool = _raffica % 2 == 0
	b.colpi.da_terra[id] = true
	if b.colpi.lancia(bocca, v * w.velocita, w.indice, id, -1 if a_tutti else squadra, traccia, portata / w.velocita * VOLA_PER):
		var e: Evento = b.evento(Evento.Tipo.SPARO, bocca, id)
		e.nome = w.chiave
		e.verso = v
		e.forza = 1.0 if traccia else 0.0
