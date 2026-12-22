class_name Autopilota
extends RefCounted
## Il «braccio» degli aerei del computer: legge a.intento e muove a.comandi sullo stesso VoloFisico del giocatore
## (profilo AiutiVolo.pilota_ia: stick = velocità di rollio e fattore di carico). Uno per aereo (ha memoria).

var profilo: AiutiVolo
var _integrale: float = 0.0
var _gas: float = 0.0       ## memoria della manetta
var _rovescio: bool = false
var _verso: float = 0.0     ## verso scelto per le inversioni di 180°


func _init(p: AiutiVolo = null) -> void:
	profilo = p if p != null else AiutiVolo.pilota_ia()


## va chiamato prima di a.modello.passo
func comanda(a: Aereo, dt: float, suolo: float = 0.0) -> void:
	var m: VoloFisico = a.modello as VoloFisico
	if m == null:
		return
	if m.aiuti != profilo:
		m.aiuti = profilo
	var it: Intento = a.intento
	var c: ComandiVolo = a.comandi
	var v: float = maxf(a.vel.length(), 20.0)
	var vv: Vector3 = a.vel / v
	var d: Vector3 = it.dir.normalized() if it.dir.length_squared() > 0.0001 else vv

	# ---- errori separati: di prua (virata in piano) e di pendenza ----
	var oriz: float = sqrt(vv.x * vv.x + vv.z * vv.z)
	var avanti: Vector3 = a.assetto * Vector3.FORWARD
	var sopra: Vector3 = a.assetto * Vector3.UP
	var destra: Vector3 = a.assetto * Vector3.RIGHT
	var prua: Vector3 = Vector3(vv.x, 0.0, vv.z) / oriz if oriz > 0.15 else _piatto(sopra * (-1.0 if vv.y > 0.0 else 1.0), avanti)
	var lato: Vector3 = prua.cross(Vector3.UP)          # orizzontale, a destra della prua
	var d_oriz: float = sqrt(d.x * d.x + d.z * d.z)
	var e_prua: float = 0.0
	if d_oriz > 0.05:
		e_prua = Numeri.arcotan2(d.dot(lato), d.dot(prua))
	if absf(e_prua) > 2.6:
		if _verso == 0.0:
			_verso = 1.0 if e_prua + 0.3 * a.bancata >= 0.0 else -1.0
		e_prua = absf(e_prua) * _verso
	else:
		_verso = 0.0
	var g_ora: float = Numeri.arcotan2(vv.y, oriz)
	var g_voluta: float = Numeri.arcotan2(d.y, d_oriz)

	# ---- il suolo prima di tutto ----
	var alto: float = a.pos.y - suolo - it.quota_minima
	var n_disp: float = clampf(m.carico_aerodinamico * 0.75, 1.4, 3.5)
	# picchiando la velocità cresce ancora: si conta quella che ci sarà
	var v_poi: float = v + maxf(0.0, -vv.y) * 35.0
	var richiamata: float = v_poi * v_poi / (Numeri.G * (n_disp - 1.0)) * (1.0 - oriz) if vv.y < 0.0 else 0.0
	# il tempo per raddrizzare le ali prima di poter tirare
	var raddrizza: float = 1.0 + 1.2 * absf(a.bancata) / maxf(m.rollio_massimo, 0.3)
	var pericolo: bool = a.vel.y < -2.0 and alto < richiamata + (-a.vel.y) * raddrizza + minf(20.0, it.quota_minima * 0.25)
	# quanto ripido si può chiedere: quello da cui con un richiamo normale si esce ancora
	var cos_min: float = clampf(1.0 - maxf(alto, 0.0) * Numeri.G * 0.9 / (v_poi * v_poi), 0.05, 1.0)
	var g_min: float = -Numeri.arcotan2(sqrt(1.0 - cos_min * cos_min), cos_min) if alto > 0.0 else 0.12
	g_voluta = maxf(g_voluta, g_min)
	var e_pend: float = g_voluta - g_ora

	# ---- l'accelerazione voluta, di traverso alla traiettoria ----
	var tetto_n: float = _carico_massimo(m, it, v)
	# scendendo la gravità paga la virata: si può tirare di più senza perdere velocità
	if vv.y < -0.15:
		tetto_n = maxf(tetto_n, minf(1.0 - vv.y * 3.5, clampf(m.carico_aerodinamico * 0.9, 1.05, profilo.g_max * 0.9)))
	var a_max: float = Numeri.G * sqrt(maxf(tetto_n * tetto_n - 1.0, 0.1))
	# chi rolla piano deve cominciare prima a raddrizzarsi
	var guadagno: float = clampf(m.rollio_massimo * 0.7, 0.3, 0.85)
	var ritmo_prua: float = clampf(e_prua * guadagno, -a_max / v, a_max / v)
	# smorzamento sulla pendenza: chi ha il beccheggio pesante risponde in ritardo e altrimenti ondeggia
	var passo_pend: float = clampf(m.scheda.wn_beccheggio * 0.35, 0.55, 1.1)
	var sale: float = (a.carico * sopra.dot(lato.cross(vv).normalized()) - oriz) * Numeri.G / v
	var ritmo_pend: float = clampf(e_pend * passo_pend - sale * 0.45 * clampf(1.0 - absf(e_pend) * 4.0, 0.0, 1.0), -a_max / v, a_max / v)
	_integrale = clampf(_integrale + e_pend * dt * passo_pend * 0.3, -0.05, 0.05) if absf(e_pend) < 0.1 else 0.0
	var su_via: Vector3 = lato.cross(vv).normalized()
	var lat_v: Vector3 = lato * (ritmo_prua * v * oriz)
	var vert_v: Vector3 = su_via * ((ritmo_pend + _integrale) * v)
	var peso: Vector3 = (Vector3.UP - vv * vv.y) * Numeri.G
	var l_oriz: float = lat_v.length()
	# in su e in giù: se c'è anche da virare si scende virando oltre i 90°, non spingendo dalla parte sbagliata
	var vert: Vector3 = vert_v + peso
	var su_quanto: float = vert.dot(su_via)
	var spingere: bool = l_oriz < Numeri.G * 0.5
	var fondo: float = -Numeri.G if spingere else -minf(Numeri.G, l_oriz * 0.5)
	# basso o lento di rollio: niente virate oltre la verticale, ci si mette troppo a tornare dritti
	var prudente: bool = alto < 600.0 or m.rollio_massimo < 0.7
	if prudente and not spingere:
		fondo = Numeri.G * 0.25
	if su_quanto < fondo:
		vert += su_via * (fondo - su_quanto)
	var l: Vector3 = lat_v + vert
	if l.length() > tetto_n * Numeri.G:
		# prima la quota: si riduce la virata, non il sostegno
		var resto: float = tetto_n * tetto_n * Numeri.G * Numeri.G - vert.length_squared()
		if resto > 0.0 and l_oriz > 0.01:
			l = vert + lat_v * (sqrt(resto) / l_oriz)
		else:
			l = l.normalized() * (tetto_n * Numeri.G)

	# ---- dove mettere la portanza ----
	var su_port: Vector3 = destra.cross(vv)
	su_port = su_port.normalized() if su_port.length_squared() > 0.0025 else sopra
	var bersaglio: Vector3 = l
	var mondo_su: Vector3 = su_via if oriz > 0.15 else su_port
	# molto in basso: si rovescia e si tira; poco in basso: si spinge restando dritti
	if not _rovescio and not prudente and e_pend < -0.7 and alto > richiamata + 300.0:
		_rovescio = true
	elif _rovescio and (e_pend > -0.3 or pericolo):
		_rovescio = false
	var spinge: bool = false
	if not _rovescio and spingere and l.dot(mondo_su) < 0.0:
		bersaglio = -l
		spinge = true
	if it.ali_livellate:
		bersaglio = mondo_su * Numeri.G + lat_v.limit_length(Numeri.G * 0.27)
	if not is_nan(it.bancata):
		bersaglio = mondo_su * Numeri.coseno(it.bancata) + lato * Numeri.sen(it.bancata)
	if pericolo:
		# quasi in verticale ogni lato va bene per uscirne: si tira dove si è
		bersaglio = su_via if oriz > 0.3 else su_port
		spinge = false
	bersaglio -= vv * bersaglio.dot(vv)
	var e_roll: float = 0.0
	if bersaglio.length_squared() > 0.04:
		var b: Vector3 = bersaglio.normalized()
		e_roll = Numeri.arcotan2(su_port.cross(b).dot(vv), su_port.dot(b))
	var p_max: float = maxf(m.rollio_massimo, 0.2)
	var p_ora: float = -a.omega.z
	c.rollio = clampf((e_roll * 3.0 - p_ora * 0.35) / p_max - 0.25 * m.rollio_spurio / p_max, -1.0, 1.0)

	# ---- quanto tirare ----
	var n: float = l.dot(su_port) / Numeri.G
	if not is_nan(it.bancata) or it.ali_livellate:
		# la virata viene dalla bancata: il carico tiene la pendenza
		n = (vert_v + peso).dot(mondo_su) / Numeri.G / maxf(su_port.dot(mondo_su), 0.45)
	if absf(e_roll) > 1.5 and not pericolo:
		n = clampf(n, 0.0, 1.0)
	if spinge:
		n = maxf(n, -1.0)
	if pericolo:
		# per uscire si usa tutta l'ala, non solo quello che si sostiene
		tetto_n = clampf(m.carico_aerodinamico * 0.92, 1.05, profilo.g_max * 0.95)
		# si tira subito, a meno che la portanza punti in giù
		n = tetto_n if (su_port.y > 0.1 or oriz < 0.3) else 0.0
	n = clampf(n, -1.5, tetto_n)
	var n0: float = m.n_centro
	if n >= n0:
		c.beccheggio = clampf((n - n0) / maxf(m.n_su - n0, 0.2), 0.0, 1.0)
	else:
		c.beccheggio = -clampf((n0 - n) / maxf(n0 - m.n_giu, 0.2), 0.0, 1.0)
	c.imbardata = 0.0

	# ---- velocità ----
	var dv: float = it.vel - v
	_gas = clampf(_gas + dv * dt * 0.02, -0.7, 0.4)
	c.manetta = clampf(0.7 + _gas + dv * 0.07, 0.0, 1.0)
	c.emergenza = dv > 12.0 or (dv > 3.0 and c.manetta >= 1.0)
	# in virata stretta serve tutto il motore, se non si sta già andando troppo forte
	if n > 1.6 and dv > -10.0:
		c.manetta = 1.0
	c.freno = dv < -18.0 or (pericolo and vv.y < -0.4)
	if c.freno and pericolo:
		c.manetta = 0.0
	c.freni_picchiata = it.freni_picchiata
	c.flap = 0.0
	c.carrello = false
	c.fuoco = it.fuoco
	c.fuoco_cannone = it.fuoco


func _carico_massimo(m: VoloFisico, it: Intento, v: float) -> float:
	var aero: float = maxf(m.carico_aerodinamico * 0.93, 1.05)
	var sost: float = maxf(m.carico_sostenibile(), 1.15)
	# anche chi ha poco motore vira almeno a 40° di bancata
	sost = maxf(sost, 1.3)
	var voglia: float = 1.0 + (sost - 1.0) * clampf(it.virata_max, 0.1, 4.0)
	# chi ha poca energia non la brucia tutta
	if v < it.vel * 0.7:
		voglia = minf(voglia, sost)
	return clampf(minf(voglia, aero), 1.05, profilo.g_max * 0.95)


func _piatto(x: Vector3, riserva: Vector3) -> Vector3:
	var p: Vector3 = Vector3(x.x, 0.0, x.z)
	if p.length_squared() < 0.001:
		p = Vector3(riserva.x, 0.0, riserva.z)
	return p.normalized() if p.length_squared() > 0.000001 else Vector3.FORWARD
