class_name Inquadratura
extends RefCounted
## La geometria della camera da dietro: solo conti, nessun nodo. Le formule sono quelle del gioco web (src/inquadratura.js e scena.js),
## già giudicate da Davide: l'aereo sta INTERO nel rettangolo sicuro dello schermo, su ogni forma di schermo.
## Riferimento dell'aereo: x destra, y alto, −z muso, origine nel baricentro.

const VICINA: float = 8.0                ## m dietro al baricentro che la camera vuole alla velocità di crociera (CHASE_ARENA del gioco web)
## 25/12, Davide: «i colpi finiscono esattamente all'altezza del timone di coda». Più alta sta la camera, più la strada dei colpi si stacca
## dalla deriva: con 2,8 m e il Corsair arrivavano allo stesso punto dello schermo
const SOPRA: float = 3.8
const MIRA: float = 30.0                 ## si guarda un punto a questi metri davanti al muso
## dove sta l'aereo, dall'alto dello schermo (frazione). Il gioco web lo teneva a 0,39 con l'orizzonte a un quarto: si vedeva
## soprattutto mare e a 15 fps non si abbatteva più (strumenti/collaudi/giocata.mjs). Dal 25/12 (Davide: «abbassa un po' l'aereo dentro la
## visuale», «gli spari al centro del quadro») sta a 0,62, era 0,55, e i colpi arrivano a metà schermo
const ALTEZZA: float = 0.62
const SEGUE: float = 10.5                ## quanto in fretta la camera raggiunge il suo punto, 1/s
const SEGUE_SU: float = 6.0
const LARGO_IN_PIEDI: float = 0.75       ## telefono in piedi: l'apertura alare non supera questa parte della larghezza
const CROCIERA: float = 82.0
const PIU_LONTANA: float = 19.5           ## m: più indietro, dentro una nuvola, spariscono i bombardieri e il loro pilota non li vede
## L'orizzonte che si inclina con la virata e il tremito allo sparo, uguali in ogni partita
const PIEGA_QUOTA: float = 0.25          ## quanta parte della bancata prende la camera
const PIEGA_MAX: float = 0.2618          ## rad (15 gradi)
const PIEGA_SEGUE: float = 3.5           ## 1/s: quanto in fretta ci arriva
const TREMOLIO_FUOCO: float = 0.002      ## frazione dell'altezza dello schermo
const STRETTA_SU: float = 0.15           ## vista vicina: di quanto la camera sale mentre arretra (esponente)

# rettangolo sicuro, in frazioni dello schermo (telefono di lato: pulsanti e minimappa occupano circa 190 punti per lato)
const LARG_ALTEZZE: float = 1.1
const LARG_MAX: float = 0.80
const LARG_MIN: float = 0.46
const ALTO: float = 0.46
const BORDO_ALTO: float = 0.10
const BORDO_BASSO: float = 0.76
const PUNTI_TELEFONO: float = 500.0      ## sotto questa altezza (in punti, non in pixel) è un telefono di lato
const PUNTI_LATI: float = 209.0


## di quante volte arretrare (meno di 1: avvicinare) la camera quando il campo passa da `da` a `a` gradi. Si recupera solo metà
## dell'allargamento: tutto lo ingrandirebbe la coda, a due passi dalla camera, fin sotto i pulsanti; niente lo farebbe piccolo
static func arretra(da: float, a: float) -> float:
	return sqrt(tan(deg_to_rad(da) * 0.5) / tan(deg_to_rad(a) * 0.5))


## la stessa cosa per la vista vicina, dal campo `prima` a uno più stretto `a`: il proprio aereo resta grande come col campo `prima`
## (la camera arretra di tutto quello che il campo stringe) e sale solo un filo, così i colpi restano al centro e sopra la coda.
## Largo quanto `prima` o di più è la camera di `arretra`. Ritorna (volte la distanza, volte l'altezza)
static func stretta(misura: float, prima: float, a: float) -> Vector2:
	var volte: float = tan(deg_to_rad(prima) * 0.5) / tan(deg_to_rad(a) * 0.5)
	if volte <= 1.0:
		return Vector2.ONE * arretra(misura, a)
	var k: float = arretra(misura, prima)
	return Vector2(k * volte, k * pow(volte, STRETTA_SU))


## di quanto si inclina la camera, rad (+ = come l'ala destra giù). `ala` è l'altezza del vettore dell'ala destra: continua
## anche a testa in giù, dove la camera torna dritta invece di saltare da un lato all'altro
static func piega(ala_y: float) -> float:
	return clampf(asin(clampf(-ala_y, -1.0, 1.0)) * PIEGA_QUOTA, -PIEGA_MAX, PIEGA_MAX)


## quanto sta indietro la camera in volo dritto a una certa velocità, m: quella voluta (cresce un poco con la velocità) più quanto
## la molla resta indietro. In turbo l'aereo si allontana e frenando viene incontro, come nel gioco web (lontanaChase), ma non
## oltre PIU_LONTANA
static func distanza(vel: float) -> float:
	return clampf(maxf(6.0, VICINA + (vel - CROCIERA) * 0.035) + vel / SEGUE, 10.0, PIU_LONTANA)     # sotto i 10 m finisce sopra i tasti


static func larghezza_sicura(schermo: Vector2) -> float:
	var l: float = minf(LARG_MAX, LARG_ALTEZZE * schermo.y / maxf(1.0, schermo.x))
	if schermo.y < PUNTI_TELEFONO:
		l = minf(l, maxf(LARG_MIN, 1.0 - 2.0 * PUNTI_LATI / maxf(1.0, schermo.x)))
	return l


## la sagoma dell'aereo ridotta a pochi punti: ali, fusoliera, piani di coda e deriva. La scatola intera lo farebbe sembrare
## più grande di com'è (l'angolo alto della deriva finirebbe sul muso)
## centro: dove sta il mezzo della scatola rispetto allo zero del modello (lo zero è il baricentro, non la metà della lunghezza)
static func sagoma(misure: Vector3, centro: Vector3 = Vector3.ZERO) -> PackedVector3Array:
	var p: PackedVector3Array = PackedVector3Array()
	var l: float = misure.z
	for pezzo: Array in [
		[misure.x * 0.5, -0.12, 0.10, -0.24, 0.02],        # ali: semilarghezza, y sotto e sopra (parti dell'altezza), z da e a (parti della lunghezza)
		[misure.x * 0.055, -0.30, 0.30, -0.50, 0.30],      # fusoliera
		[misure.x * 0.19, -0.02, 0.10, 0.36, 0.50],        # piani di coda
		[0.1, 0.0, 0.52, 0.34, 0.50],                      # deriva
	]:
		for x: float in [-1.0, 1.0]:
			for y: int in [1, 2]:
				for z: int in [3, 4]:
					p.append(centro + Vector3(x * float(pezzo[0]), float(pezzo[y]) * misure.y, float(pezzo[z]) * l))
	return p


## di quanto la camera guarda in basso perché l'aereo stia a ALTEZZA sullo schermo
static func giu(lontana: float, su: float, mezzo_campo: float) -> float:
	return atan2(su, lontana) + atan((1.0 - 2.0 * ALTEZZA) * mezzo_campo)


## dove cade la sagoma sullo schermo: Rect2 in frazioni (0,0 in alto a sinistra). Larghezza 0 = un punto è dietro la camera
static func proietta(punti: PackedVector3Array, lontana: float, su: float, mezzo_campo: float, aspetto: float) -> Rect2:
	var g: float = giu(lontana, su, mezzo_campo)
	var c: float = cos(g)
	var s: float = sin(g)
	var a: Vector2 = Vector2(INF, INF)
	var b: Vector2 = -a
	for p: Vector3 in punti:
		var ry: float = p.y - su
		var rf: float = lontana - p.z
		var prof: float = rf * c - ry * s
		if prof <= 0.05:
			return Rect2()
		var q: Vector2 = Vector2(0.5 + p.x / (prof * mezzo_campo * aspetto) * 0.5, 0.5 - (rf * s + ry * c) / (prof * mezzo_campo) * 0.5)
		a = a.min(q)
		b = b.max(q)
	return Rect2(a, b - a)


static func sta_dentro(r: Rect2, larghezza: float) -> bool:
	return r.size.x > 0.0 and r.size.x <= larghezza and r.size.y <= ALTO and r.position.y >= BORDO_ALTO and r.end.y <= BORDO_BASSO


## di quante volte allontanare la camera (≥ 1) perché l'aereo stia nel rettangolo sicuro. schermo in punti
static func allontana(misure: Vector3, vel: float, fov_gradi: float, schermo: Vector2, centro: Vector3 = Vector3.ZERO) -> float:
	var mezzo_campo: float = tan(deg_to_rad(fov_gradi) * 0.5)
	var aspetto: float = schermo.x / maxf(1.0, schermo.y)
	var d: float = distanza(vel)
	var k: float = maxf(1.0, misure.x / (LARGO_IN_PIEDI * 2.0 * mezzo_campo * aspetto * d))
	if aspetto < 1.0:
		return k
	var punti: PackedVector3Array = sagoma(misure, centro)
	var largo: float = larghezza_sicura(schermo)
	if sta_dentro(proietta(punti, d * k, SOPRA * k, mezzo_campo, aspetto), largo):
		return k
	var basso: float = k
	var alto: float = k * 1.5
	while alto < 40.0 and not sta_dentro(proietta(punti, d * alto, SOPRA * alto, mezzo_campo, aspetto), largo):
		basso = alto
		alto *= 1.5
	for i: int in 12:
		var m: float = (basso + alto) * 0.5
		if sta_dentro(proietta(punti, d * m, SOPRA * m, mezzo_campo, aspetto), largo):
			alto = m
		else:
			basso = m
	return alto


const LENTO: float = 35.0                ## m/s: sotto, la camera non si avvicina più
const PASSI_LENTO: int = 8

## più l'aereo è lento più la camera gli sta sotto: quanto allontanarla lo si calcola a ogni velocità da LENTO alla crociera, una
## volta sola, e in volo si legge con quanto_a(). Coi soli conti della crociera, al decollo il TBF copriva mezzi pulsanti
static func per_velocita(misure: Vector3, fov_gradi: float, schermo: Vector2, centro: Vector3 = Vector3.ZERO) -> PackedFloat32Array:
	var t: PackedFloat32Array = PackedFloat32Array()
	for i: int in PASSI_LENTO + 1:
		t.append(allontana(misure, lerpf(LENTO, CROCIERA, float(i) / PASSI_LENTO), fov_gradi, schermo, centro))
	return t


static func quanto_a(t: PackedFloat32Array, vel: float) -> float:
	var x: float = clampf((vel - LENTO) / (CROCIERA - LENTO), 0.0, 1.0) * PASSI_LENTO
	var i: int = mini(int(x), PASSI_LENTO - 1)
	return lerpf(t[i], t[i + 1], x - i)


## la molla esatta: x insegue un bersaglio che in dt va in linea retta da `prima` a `ora`. Stesso risultato a 30 o a 120 fps
static func insegui(x: Vector3, prima: Vector3, ora: Vector3, k: float, dt: float) -> Vector3:
	if dt <= 0.0:
		return x
	var resto: Vector3 = (ora - prima) / (dt * k)
	return ora - resto + (x - prima + resto) * exp(-k * dt)


## il «sopra» del volo ricavato dal solo assetto (volo realistico, dove la bancata è vera): si trasporta quello di prima lungo
## la rotta e lo si riporta verso l'orizzonte. In virata resta dritto, nel giro della morte gira con l'aereo
static func sopra_del_volo(prima: Vector3, avanti: Vector3, sopra_aereo: Vector3, dt: float) -> Vector3:
	var su: Vector3 = prima - avanti * prima.dot(avanti)
	su = su.normalized() if su.length_squared() > 1e-6 else sopra_aereo
	var orizzonte: Vector3 = Vector3.UP - avanti * avanti.y
	var piano: float = orizzonte.length()
	if piano < 0.05:
		return su
	var dritto: bool = su.dot(orizzonte) >= 0.0 or sopra_aereo.y > 0.25
	var meta: Vector3 = orizzonte / piano if dritto else sopra_aereo
	var angolo: float = su.signed_angle_to(meta, avanti)
	return su.rotated(avanti, angolo * (1.0 - exp(-2.5 * piano * dt))).normalized()
