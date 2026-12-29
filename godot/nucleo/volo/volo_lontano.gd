class_name VoloLontano
extends ModelloVolo
## Volo leggero (cinematico) per gli aerei del computer lontani. È il porto di gira() e della legge della velocità del gioco
## di oggi (src/sim/nemici.js), con gli scalari a 64 bit: con la scheda «oggi» dà gli stessi numeri bit per bit.
## Una istanza per aereo: tiene il suo stato a 64 bit e lo ricopia in Aereo dopo ogni passo.
##
## Le schede per tipo NON sono dati storici: sono numeri di gioco, scelti per i rapporti fra gli aerei (lo Zero gira più
## stretto e si indurisce in velocità, i caccia americani picchiano meglio). Tutti [DA VERIFICARE].

const G: float = Numeri.G
const MIRA_K: float = 3.0
const BANCA_LIVELLATA: float = 0.12
const CADE_IL_MUSO: float = 0.9        ## rad/s: chi ha finito la velocità in salita butta giù il muso [scelta di gioco]
const SALITA_IA: float = 1.25          ## come l'emergenza del giocatore (VoloArcade.SALITA_EMERGENZA)
const PASSO_ACC: float = 10.0          ## m/s²: quanto in fretta chi è inseguito si mette al passo di chi lo insegue

## colonne: virata sostenibile rad/s, massimo multiplo istantaneo, rollio rad/s, vel. di crociera, vel. massima in piano,
## vel. minima, vel. limite in picchiata, accelerazione massima m/s², costo dei g, vel. da cui i comandi si induriscono,
## bancata massima rad, pedaliera rad/s. [DA VERIFICARE]
const SCHEDE: Dictionary = {
	&"a6m": [0.62, 1.45, 1.6, 90.0, 112.0, 45.0, 140.0, 3.0, 0.70, 105.0, 3.141592653589793, 0.3],
	&"a5m": [0.68, 1.45, 1.8, 82.0, 106.0, 38.0, 135.0, 2.8, 0.65, 105.0, 3.141592653589793, 0.3],
	&"ki43": [0.63, 1.45, 1.8, 92.0, 116.0, 44.0, 145.0, 3.1, 0.70, 110.0, 3.141592653589793, 0.3],
	&"j2m": [0.45, 1.40, 2.0, 105.0, 138.0, 52.0, 175.0, 3.5, 0.85, 155.0, 3.141592653589793, 0.3],
	&"j7w": [0.40, 1.40, 1.7, 118.0, 165.0, 58.0, 190.0, 3.6, 0.85, 170.0, 3.141592653589793, 0.3],
	&"f4u": [0.47, 1.40, 2.1, 105.0, 138.0, 50.0, 175.0, 3.2, 0.85, 160.0, 3.141592653589793, 0.3],
	&"f6f": [0.52, 1.40, 1.8, 100.0, 128.0, 48.0, 168.0, 3.1, 0.85, 155.0, 3.141592653589793, 0.3],
	&"t28": [0.42, 1.40, 1.8, 96.0, 128.0, 42.0, 170.0, 2.8, 0.85, 150.0, 3.141592653589793, 0.3],
	&"f4f": [0.50, 1.40, 1.5, 86.0, 108.0, 46.0, 162.0, 2.6, 0.85, 145.0, 3.141592653589793, 0.3],
	&"p40": [0.45, 1.40, 1.8, 95.0, 122.0, 48.0, 172.0, 2.6, 0.85, 155.0, 3.141592653589793, 0.3],
	&"p47": [0.40, 1.40, 1.9, 105.0, 140.0, 55.0, 180.0, 2.8, 0.95, 165.0, 3.141592653589793, 0.3],
	&"p38": [0.45, 1.40, 1.5, 105.0, 138.0, 52.0, 165.0, 3.4, 0.90, 150.0, 3.141592653589793, 0.3],
	&"p51": [0.47, 1.40, 1.9, 108.0, 145.0, 52.0, 180.0, 3.0, 0.85, 165.0, 3.141592653589793, 0.3],
	&"sbd": [0.38, 1.40, 1.3, 75.0, 100.0, 40.0, 130.0, 2.0, 0.90, 125.0, 3.141592653589793, 0.2],
	&"d3a": [0.48, 1.40, 1.4, 75.0, 100.0, 40.0, 128.0, 2.0, 0.80, 115.0, 3.141592653589793, 0.2],
	&"d4y": [0.42, 1.40, 1.6, 105.0, 138.0, 48.0, 145.0, 2.6, 0.85, 135.0, 3.141592653589793, 0.2],
	&"tbf": [0.32, 1.30, 1.0, 75.0, 105.0, 45.0, 130.0, 1.8, 1.00, 120.0, 1.2, 0.12],
	&"tbd": [0.32, 1.30, 1.0, 60.0, 82.0, 38.0, 115.0, 1.3, 1.00, 105.0, 1.2, 0.12],
	&"b5n": [0.40, 1.30, 1.1, 75.0, 100.0, 40.0, 125.0, 1.8, 0.90, 115.0, 1.2, 0.12],
	&"b6n": [0.36, 1.30, 1.1, 92.0, 124.0, 46.0, 135.0, 2.0, 0.95, 120.0, 1.2, 0.12],
	&"b25": [0.15, 1.20, 0.45, 80.0, 110.0, 50.0, 140.0, 1.5, 1.10, 130.0, 0.55, 0.04],
	&"b26": [0.15, 1.20, 0.45, 95.0, 122.0, 56.0, 150.0, 1.6, 1.10, 135.0, 0.55, 0.04],
	&"b17": [0.13, 1.20, 0.38, 80.0, 115.0, 52.0, 120.0, 1.4, 1.10, 125.0, 0.55, 0.04],
	&"pb4y": [0.12, 1.20, 0.35, 78.0, 112.0, 52.0, 118.0, 1.3, 1.10, 120.0, 0.55, 0.04],
	&"b29": [0.12, 1.20, 0.34, 95.0, 132.0, 56.0, 150.0, 1.3, 1.10, 135.0, 0.50, 0.035],
	&"c47": [0.17, 1.20, 0.50, 70.0, 95.0, 42.0, 114.0, 1.4, 1.10, 110.0, 0.60, 0.05],
	&"pby": [0.15, 1.20, 0.35, 55.0, 75.0, 38.0, 105.0, 1.0, 1.10, 95.0, 0.55, 0.05],
	&"g3m": [0.14, 1.20, 0.45, 72.0, 98.0, 45.0, 130.0, 1.4, 1.10, 115.0, 0.55, 0.04],
	&"ki21": [0.14, 1.20, 0.45, 82.0, 112.0, 48.0, 140.0, 1.5, 1.10, 120.0, 0.55, 0.04],
	&"g4m": [0.14, 1.20, 0.45, 78.0, 108.0, 50.0, 140.0, 1.5, 1.10, 120.0, 0.55, 0.04],
}

## stato a 64 bit (stesse grandezze di gira): posizione, muso (versore), velocità scalare, bancata nella misura del gioco
## di oggi (angolo vero = banc × 1,25, + = ala destra giù) e fattore di carico
var x: float = 0.0
var y: float = 0.0
var z: float = 0.0
var fx: float = 0.0
var fy: float = 0.0
var fz: float = -1.0
var v: float = 90.0
var banc: float = 0.0
var carico: float = 1.0

var _scritta_pos: Vector3 = Vector3(INF, INF, INF)
var _scritta_vel: Vector3 = Vector3(INF, INF, INF)
var _tipo: StringName = &""
var _s: Array = []


static var _freni: Dictionary[StringName, float] = {}
static var _salite: Dictionary[StringName, Vector2] = {}


static func scheda(tipo: StringName) -> Array:
	return SCHEDE.get(tipo, SCHEDE[&"f6f"])


static func vel_crociera(tipo: StringName) -> float:
	return scheda(tipo)[3]


static func vel_massima(tipo: StringName) -> float:
	return scheda(tipo)[4]


static func vel_limite(tipo: StringName) -> float:
	return scheda(tipo)[6]


## m/s a cui si ferma una picchiata ripida coi freni aperti; 0 = quel tipo non li ha
static func picchiata_freni(tipo: StringName) -> float:
	if not _freni.has(tipo):
		_freni[tipo] = float(DatiAerei.parte(tipo, "volo").get("picchiata_freni_ms", 0.0))
	return _freni[tipo]


## la salita che il motore regge a quella quota, m/s (gli stessi dati del volo del giocatore)
static func salita(tipo: StringName, quota: float) -> float:
	if not _salite.has(tipo):
		var cima: Dictionary = DatiAerei.parte(tipo, "storico").get("tangenza_m", {})
		_salite[tipo] = Vector2(DatiAerei.parte(tipo, "volo").get("salita_iniziale_ms", 12.0), cima["v"] if cima.get("v") != null else 10000.0)
	var s: Vector2 = _salite[tipo]
	return s.x * maxf(0.0, 1.0 - quota / s.y)


## raggio di virata sostenibile a una velocità, m (serve alle prove e a chi decide)
static func raggio_virata(tipo: StringName, velocita: float) -> float:
	var s: Array = scheda(tipo)
	var w: float = s[0]
	var dura: float = s[9]
	w *= clampf(velocita / 85.0, 0.5, 1.0) * (1.0 - 0.45 * clampf((velocita - dura) / 35.0, 0.0, 1.0))
	return velocita / w


static func _avvolgi(a: float) -> float:
	return a - Numeri.DUE_PI * floorf((a + Numeri.PIG) / Numeri.DUE_PI)


## porto di gira() di nemici.js, stesso ordine delle operazioni. banca_imposta = NAN nel gioco di oggi
func gira(dx: float, dy: float, dz: float, virata: float, dt: float, rollio: float, banca_max: float, timone: float, banca_imposta: float = NAN, segno: bool = false) -> void:
	var vv: float = v if v > 30.0 else 30.0
	var rx: float = -fz
	var rz: float = fx
	var cos_b: float = sqrt(rx * rx + rz * rz)
	if cos_b < 1e-4:
		rx = 1.0
		rz = 0.0
	else:
		rx /= cos_b
		rz /= cos_b
	var ux: float = -rz * fy
	var uy: float = rz * fx - rx * fz
	var uz: float = rx * fy
	var c: float = fx * dx + fy * dy + fz * dz
	var px: float = dx - fx * c
	var py: float = dy - fy * c
	var pz: float = dz - fz * c
	var lp: float = sqrt(px * px + py * py + pz * pz)
	var om: float = 0.0
	if lp < 1e-6:
		px = ux
		py = uy
		pz = uz
		lp = 1.0
		om = 0.0 if c > 0.0 else virata
	else:
		var ang: float = Numeri.arcotan2(lp, c)
		om = ang * MIRA_K if ang * MIRA_K < virata else virata
	px /= lp
	py /= lp
	pz /= lp
	var ax: float = px * vv * om + ux * G * cos_b
	var ay: float = py * vv * om + uy * G * cos_b
	var az: float = pz * vv * om + uz * G * cos_b
	var a_lat: float = ax * rx + az * rz
	var a_su: float = ax * ux + ay * uy + az * uz
	var voluta: float = Numeri.arcotan2(a_lat, a_su)
	var imposta: bool = not is_nan(banca_imposta)
	if imposta:
		voluta = banca_imposta
	if voluta > banca_max:
		voluta = banca_max
	elif voluta < -banca_max:
		voluta = -banca_max
	var phi: float = _avvolgi(banc * 1.25)
	var d_phi: float = _avvolgi(voluta - phi)
	var max_r: float = rollio * dt
	phi = _avvolgi(phi + (max_r if d_phi > max_r else (-max_r if d_phi < -max_r else d_phi)))
	banc = phi / 1.25
	var sp: float = Numeri.sen(phi)
	var cp: float = Numeri.coseno(phi)
	var lx: float = rx * sp + ux * cp
	var ly: float = uy * cp
	var lz: float = rz * sp + uz * cp
	var tiro: float = ax * lx + ay * ly + az * lz
	if imposta:
		tiro = G * cos_b / maxf(cp, 0.35)
	if segno:
		tiro = G * cos_b * cp     # si inclina e basta: la strada resta quella, anche a testa in giù
	var tiro_max: float = vv * virata + G
	if tiro > tiro_max:
		tiro = tiro_max
	elif tiro < -0.5 * G and not segno:
		tiro = -0.5 * G
	carico = tiro / G
	var k: float = dt / vv
	fx += (lx * tiro - ux * G * cos_b) * k
	fy += (ly * tiro - uy * G * cos_b) * k
	fz += (lz * tiro - uz * G * cos_b) * k
	var l: float = sqrt(fx * fx + fy * fy + fz * fz)
	fx /= l
	fy /= l
	fz /= l
	var c2: float = fx * dx + fy * dy + fz * dz
	if c2 > 0.97:
		var qx: float = dx - fx * c2
		var qy: float = dy - fy * c2
		var qz: float = dz - fz * c2
		var lq: float = sqrt(qx * qx + qy * qy + qz * qz)
		if lq > 1e-6:
			var passo_t: float = timone * dt if timone * dt < lq else lq
			fx += qx / lq * passo_t
			fy += qy / lq * passo_t
			fz += qz / lq * passo_t
			l = sqrt(fx * fx + fy * fy + fz * fz)
			fx /= l
			fy /= l
			fz /= l


## la legge della velocità di oggi: con guadagno 0,8, gravità 0,6, costo 0,9, limiti 55-150 e spinta senza tetto
## (acc e dec infinite) è quella di pilotaZero. Muove anche la posizione
func avanza(v_voluta: float, dt: float, costo_g: float, gravita: float, acc: float, dec: float, v_min: float, v_max: float, attrito: float) -> void:
	var costo: float = (carico - 1.5) * costo_g if carico > 1.5 else 0.0
	v += (clampf((v_voluta - v) * 0.8, -dec, acc) - 9.8 * fy * gravita - costo - attrito) * dt
	v = clampf(v, v_min, v_max)
	x += fx * v * dt
	y += fy * v * dt
	z += fz * v * dt


## rilegge lo stato dall'aereo (dopo Aereo.metti o se qualcun altro lo ha spostato)
func carica(a: Aereo) -> void:
	x = a.pos.x
	y = a.pos.y
	z = a.pos.z
	var lv: float = sqrt(a.vel.x * a.vel.x + a.vel.y * a.vel.y + a.vel.z * a.vel.z)
	var f: Vector3 = a.vel / lv if lv > 1.0 else a.avanti()
	fx = f.x
	fy = f.y
	fz = f.z
	v = lv
	banc = a.bancata / 1.25
	carico = a.carico


func passo(a: Aereo, dt: float, mondo: MondoSim) -> void:
	if not a.vivo or a.a_terra:
		return
	if a.pos != _scritta_pos or a.vel != _scritta_vel:
		carica(a)
	if a.tipo != _tipo:
		_tipo = a.tipo
		_s = scheda(a.tipo)
	var m: Menomazioni = a.menomazioni
	var it: Intento = a.intento
	var d: Vector3 = it.dir
	var v_voluta: float = it.vel
	if m.pilota <= 0.0:
		d = Vector3(fx, -0.7, fz).normalized()
	var vdura: float = _s[9]
	var dura: float = 1.0 - 0.45 * clampf((v - vdura) / 35.0, 0.0, 1.0)
	var ist: float = _s[1]
	var portanza: float = minf(m.portanza_sx, m.portanza_dx)
	var piena: float = float(_s[0]) * (1.0 if a.agile else clampf(v / 85.0, 0.5, 1.0)) * dura * m.beccheggio * (0.3 + 0.7 * portanza)
	var virata: float = piena * clampf(it.virata_max, 0.1, ist)
	var rollio: float = float(_s[2]) * m.rollio * (0.5 + 0.5 * dura)
	if it.virata_max >= ist:
		rollio *= 1.35    # manovra d'emergenza: si sbatte la barra
	var banca_max: float = BANCA_LIVELLATA if it.ali_livellate else float(_s[10])
	if banca_max < 1.5 and not it.ali_livellate:
		# chi non si inclina oltre un tanto (bombardieri) gira quanto quella bancata permette: tirando di più salirebbe a spirale
		virata = minf(virata, G * Numeri.sen(banca_max) / Numeri.coseno(banca_max) / maxf(v, 30.0))
	if fy < 0.0 and m.pilota > 0.0 and not it.si_posa and _tocca(mondo, mondo.quota_suolo(x, z), piena * ist):
		# chi pilota non si pianta da solo: richiama con tutto quello che l'aereo ha ancora, dritto davanti a sé. Chi si sta
		# posando invece scende apposta: su una pista in piano restava sospeso a sei metri e non la toccava mai (23/12)
		var piano: float = maxf(sqrt(fx * fx + fz * fz), 1e-3)
		d = Vector3(fx / piano, 0.25, fz / piano).normalized()
		virata = piena * ist
		rollio *= 1.35
		it.bancata = NAN
	if m.pilota > 0.0 and not it.si_posa:
		# un vulcano non si scavalca tirando: gli si gira attorno (solo dove ci sono le isole attorno alla mappa)
		var via: Vector2 = mondo.aggira(x, y, z, fx, fz, v)
		if via != Vector2.ZERO:
			d = Vector3(via.x, clampf(d.y, 0.1, 0.35), via.y).normalized()
			virata = piena * ist
			rollio *= 1.35
			banca_max = float(_s[10])
			it.bancata = NAN
	var f_prima: Vector3 = Vector3(fx, fy, fz)
	var phi_prima: float = banc * 1.25
	gira(d.x, d.y, d.z, virata, dt, rollio, banca_max, float(_s[11]) * m.imbardata, it.bancata, it.segno)
	var vmax: float = float(_s[4]) * (0.55 + 0.45 * m.spinta)
	if fy < -0.1:
		vmax = float(_s[6])
	var limite: float = _s[6]
	if it.freni_picchiata and fy < -0.6 and picchiata_freni(a.tipo) > 0.0:
		limite = maxf(picchiata_freni(a.tipo), v - 25.0 * dt)    # chi arriva più veloce rallenta, non salta
	var acc: float = float(_s[7]) * m.spinta
	if fy > 0.0:
		# in salita la spinta che avanza è solo quella: lo slancio si spende, poi si sale quanto regge il motore
		acc = lerpf(acc, minf(acc, G * SALITA_IA * salita(a.tipo, y) / v), minf(fy * 8.0, 1.0))
	var dec: float = 4.0 if v_voluta < v - 15.0 else 1.2
	# oltre la velocità a cui si indurisce, un aereo fatto per virare frena molto (lo Zero in picchiata non tiene dietro)
	var attrito: float = (m.resistenza - 1.0) * 1.5 + maxf(0.0, v - vdura) * 0.07
	if a.passo_coda > 0.0:
		# inseguito: motore colpito, lamiere aperte e virate strette non lo fermano in faccia a chi gli sta dietro (23/12)
		v_voluta = a.passo_coda
		vmax = maxf(vmax, a.passo_coda)
		acc = maxf(acc, PASSO_ACC)
		dec = PASSO_ACC
	avanza(minf(v_voluta, vmax), dt, float(_s[8]), 1.0, acc, dec, float(_s[5]), limite, attrito)
	if a.passo_coda > 0.0:
		v += clampf((a.passo_coda - v) * 2.0, -PASSO_ACC, PASSO_ACC) * dt
	var regge: float = maxf(acc / G, 0.0)
	if v <= float(_s[5]) and fy > regge:
		# finita la velocità non si resta appesi a salire: il muso cade fino alla salita che il motore regge
		fy = maxf(regge, fy - CADE_IL_MUSO * dt)
		var piatta: float = sqrt((1.0 - fy * fy) / maxf(fx * fx + fz * fz, 1e-9))
		fx *= piatta
		fz *= piatta
	y = maxf(y, mondo.quota_suolo(x, z) + 1.0)            # chi tocca in volo si schianta, e lo decide Danni nello stesso passo
	_scrivi(a, f_prima, phi_prima, dt, clampf(0.6 + (v_voluta - v) * 0.05, 0.2, 1.0))


## vero se, richiamando adesso con `giro` rad/s, si passerebbe a meno di 6 m dal suolo (quello sotto e quello fra due secondi)
func _tocca(mondo: MondoSim, suolo: float, giro: float) -> bool:
	if y - suolo > v * 6.0:
		return false
	var perde: float = v / maxf(giro, 0.05) * (1.0 - sqrt(maxf(0.0, 1.0 - fy * fy))) - fy * v * 0.6
	return y - perde < maxf(suolo, mondo.quota_suolo(x + fx * v * 2.0, z + fz * v * 2.0)) + 6.0


func _scrivi(a: Aereo, f_prima: Vector3, phi_prima: float, dt: float, manetta: float) -> void:
	var f: Vector3 = Vector3(fx, fy, fz)
	var r: Vector3 = Vector3(-fz, 0.0, fx)
	r = Vector3.RIGHT if r.length_squared() < 1e-8 else r.normalized()
	var u: Vector3 = r.cross(f).normalized()
	var phi: float = banc * 1.25
	var sp: float = Numeri.sen(phi)
	var cp: float = Numeri.coseno(phi)
	var sopra: Vector3 = u * cp + r * sp
	var destra: Vector3 = r * cp - u * sp
	# orthonormalized: in verticale piena gli assi a 32 bit non sono abbastanza precisi per il quaternione
	a.assetto = Basis(destra, sopra, -f).orthonormalized().get_rotation_quaternion()
	a.pos = Vector3(x, y, z)
	a.vel = Vector3(fx * v, fy * v, fz * v)
	_scritta_pos = a.pos
	_scritta_vel = a.vel
	a.tas = v
	a.bancata = phi
	a.carico = carico
	a.giri = manetta
	var giro: Vector3 = f_prima.cross(f) / dt
	a.omega = Vector3(giro.dot(destra), giro.dot(sopra), -_avvolgi(phi - phi_prima) / dt)


func sposta(a: Aereo, di: Vector3) -> void:
	if a.pos != _scritta_pos:                # non ha ancora volato con questo modello: rileggerà lui la posizione
		a.pos += di
		return
	x += di.x
	y += di.y
	z += di.z
	a.pos = Vector3(x, y, z)
	_scritta_pos = a.pos
