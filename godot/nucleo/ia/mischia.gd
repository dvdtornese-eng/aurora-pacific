class_name Mischia
extends RefCounted
## La battaglia sta attorno a chi gioca. 22/12, Davide: «più caos, più movimento». Nel duello in media c'erano due aerei entro un
## chilometro e mezzo, e quattro secondi su dieci nessuno. Non ne aggiunge: porta vicino quelli che ci sono già.
##  - chi combatte sa dove sta chi gioca (PilotaIA.centro): sceglie le prede da quelle parti e, quando manovra, non se ne va lontano;
##  - il compagno d'ala, con un caccia nemico lì attorno, non gli resta incollato: ne prende un altro e poi torna in ala;
##  - ogni pochi secondi uno che non è impegnato gli taglia la strada davanti al muso (Manovre.TAGLIO) e se ne va in alto o in basso.
## Vale solo col volo semplice: chi ha scelto il «Realistico» ha davanti la battaglia di prima.

const OGNI: int = 10                   ## passi fra uno sguardo e l'altro
const PRIMO: float = 4.0               ## s dall'inizio: prima ci si guarda attorno
const PAUSA_MIN: float = 1.6           ## s fra un taglio e il successivo
const PAUSA_MAX: float = 3.6
const DA: float = 320.0                ## m: più vicino di così non ha lo spazio per mettersi di traverso
const FINO_A: float = 2000.0
const ARRIVA_IN: float = 7.5           ## s: chi ci mette di più non parte
const GIRATO: float = 0.1              ## coseno fra il suo muso e quel punto: chi dovrebbe voltarsi del tutto passa dopo che non c'è più nessuno
const COMPAGNO_ENTRO: float = 1300.0   ## m da chi gioca: con un caccia nemico lì, il compagno lascia l'ala e combatte
const COMPAGNO_TORNA: float = 1600.0   ## m: se la caccia l'ha portato più in là, torna
const PREDA_LONTANA: float = 0.7       ## m di costo per ogni metro oltre VICINO fra la preda e chi gioca
const VICINO: float = 700.0
const LONTANO: float = 2500.0          ## m: oltre, una preda vale l'altra

var accesa: bool = true                ## spenta: ognuno combatte dove capita (serve alle prove, per misurare la differenza)
var caso: Caso = Caso.new(1)
var prossimo: float = PRIMO


func _init(seme: int = 1) -> void:
	caso = Caso.new((seme * 6151 + 13) & Numeri.M32)


## chi conta come centro in questo momento: nessuno, se chi gioca è a terra, sta atterrando o vola col modello fisico
func _centro(b: Battaglia) -> Aereo:
	var io: Aereo = b.giocatore
	return io if accesa and b.volo_fisico == null and io.vivo and not io.a_terra and not io.comandi.carrello else null


func passo(b: Battaglia) -> void:
	if b.passo_n % OGNI != 0:
		return
	var c: Aereo = _centro(b)
	for a: Aereo in b.aerei:
		if a.pilota != null and a.ruolo == &"caccia":
			(a.pilota as PilotaIA).centro = c
	if c == null or b.secondi() < prossimo:
		return
	var chi: Aereo = _chi_taglia(b, c)
	if chi == null:
		return                          # si riprova al prossimo sguardo
	prossimo = b.secondi() + caso.tra(PAUSA_MIN, PAUSA_MAX)
	var p: PilotaIA = chi.pilota as PilotaIA
	Manovre.chiudi(p, &"gli taglio la strada")
	Manovre.avvia(p, chi, Manovre.Tipo.TAGLIO)


## chi combatte lì attorno, non è quello che si sta inseguendo né uno che si difende, e arriva presto
func _chi_taglia(b: Battaglia, c: Aereo) -> Aereo:
	var meglio: Aereo = null
	var voto: float = ARRIVA_IN
	for a: Aereo in b.aerei:
		if a == c or not a.vivo or a.pilota == null or a.ruolo != &"caccia" or a.id == b.presa.chi:
			continue
		var p: PilotaIA = a.pilota as PilotaIA
		if p.colpito_da == c.id and p.tempo - p.colpito_a < Inseguimento.COLPITO_S:
			continue                    # quello che chi gioca sta lavorando non gli si butta davanti
		if not p.libero or p.obiettivo in [PilotaIA.Obiettivo.DIFESA, PilotaIA.Obiettivo.RIENTRO, PilotaIA.Obiettivo.DISIMPEGNO, PilotaIA.Obiettivo.MISSIONE]:
			continue
		if p.manovra == Manovre.Tipo.TAGLIO or p.stile == PilotaIA.Stile.CODA or p.tempo < p.taglio_dopo:
			continue
		var d2: float = a.pos.distance_squared_to(c.pos)
		if d2 < DA * DA or d2 > FINO_A * FINO_A:
			continue
		var t: float = Manovre.arrivo_al_taglio(a, c)
		var verso: Vector3 = Manovre.punto_del_taglio(c, t) - a.pos
		var muso: float = a.avanti().dot(verso.normalized())
		if muso < GIRATO:
			continue
		# chi ha già il muso da quella parte arriva prima; di traverso si vede meglio che muso contro muso o da dietro
		var v: float = t + 1.5 * (1.0 - muso) + 1.5 * absf(verso.normalized().dot(c.avanti()))
		if v < voto:
			voto = v
			meglio = a
	return meglio


## il caccia nemico che si prende chi sta in ala a chi gioca: vicino, e non quello che sta già inseguendo lui (se ce n'è un altro)
func preda_del_compagno(b: Battaglia, a: Aereo) -> int:
	var c: Aereo = _centro(b)
	if c == null or troppo_lontano(c, a):
		return -1
	var chi: int = -1
	var costo: float = INF
	for o: Aereo in b.aerei:
		if not o.vivo or o.squadra == a.squadra or o.ruolo != &"caccia" or o.a_terra:
			continue
		var d: float = o.pos.distance_to(c.pos)
		if d > COMPAGNO_ENTRO:
			continue
		d += 0.5 * o.pos.distance_to(a.pos) + (1500.0 if o.id == b.presa.chi else 0.0)
		if d < costo:
			costo = d
			chi = o.id
	return chi


static func troppo_lontano(rif: Aereo, a: Aereo) -> bool:
	return rif.giocatore and rif.pos.distance_squared_to(a.pos) > COMPAGNO_TORNA * COMPAGNO_TORNA
