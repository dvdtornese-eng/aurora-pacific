class_name Balistica
extends RefCounted
## I proiettili in volo: tabelle a capienza fissa (nessun oggetto per colpo), gravità, resistenza quadratica con la densità
## dell'aria, vita limitata, e l'urto continuo col tratto percorso nel passo, in moto relativo rispetto al bersaglio.
## Ordine di un passo: prima si muovono gli aerei, poi Balistica.passo, poi si spara (Armi.spara / difesa).

const CAPIENZA: int = 2048
const CELLA: float = 128.0
const SECCHI: int = 1024          ## tabella di dispersione della griglia (potenza di 2)
const MAX_AEREI: int = 128
const MAX_VOCI: int = MAX_AEREI * 9

var quanti: int = 0
var pos: PackedVector3Array = PackedVector3Array()
var vel: PackedVector3Array = PackedVector3Array()
var vita: PackedFloat32Array = PackedFloat32Array()
var krho: PackedFloat32Array = PackedFloat32Array()     ## resistenza × densità alla quota di sparo
var peso: PackedFloat32Array = PackedFloat32Array()     ## 1 = scende, 0 = va dritto (`teso`: i colpi di chi gioca)
var arma: PackedInt32Array = PackedInt32Array()
var padrone: PackedInt32Array = PackedInt32Array()
var squadra: PackedInt32Array = PackedInt32Array()
var traccia: PackedInt32Array = PackedInt32Array()      ## 1 = tracciante: la grafica lo disegna

var armi: Armi = null
var gravita: float = Numeri.G
var con_resistenza: bool = true
var fuoco_amico: bool = false
var letalita: float = 1.0
var fattori: Dictionary[int, float] = {}                 ## per chi spara: quanto fanno male i suoi colpi; chi non c'è vale 1
var chi_gioca: int = -1                                  ## id del giocatore quando ha la presa: solo per i suoi colpi vale `duri`
var da_terra: Dictionary[int, bool] = {}                 ## chi tira da una nave o da terra: su chi gioca i suoi colpi fanno solo il segno
var segni_da_terra: int = 0                              ## quanti ne ha presi chi gioca in questo passo (Battaglia._da_terra)
var duri: Dictionary[int, float] = {}                    ## per chi è colpito da lui: quanto gli fanno; chi non c'è vale 1
var duri_caccia: Dictionary[int, float] = {}             ## lo stesso per i caccia nemici: a parte, così di muso valgono le regole di prima
## Davide, 24/12: «conta ciò che si vede»: un colpo di chi gioca che passa «appena accanto» a un aereo, entro tanti metri dalla sua sagoma, è a
## segno (tiro.json «giocatore.margine_m»). Il colpo resta dritto dov'era. La distanza si misura di traverso alla strada del
## colpo, che è quello che si vede sullo schermo quando il colpo arriva lì: non dipende dalla telecamera, e il replay resta identico
var margine: float = 0.0
## Un bimotore è «duro» da dietro e di fianco, dove i colpi trovano solo lamiera. Di muso no: ci sono i vetri, i piloti e i motori, e muso contro
## muso si spara per due secondi e mezzo [scelta di gioco, op5-s1]. Chi ha un motore solo davanti ha quello: resta com'è (op10-m4)
const DI_MUSO: float = 1.25
const QUASI_DI_MUSO: float = 0.88                        ## coseno: fino a 28 gradi dal suo muso
var urti: int = 0
var persi: int = 0               ## colpi non lanciati per tabella piena
## le pallottole finite su una nave in questo passo: che nave (indice nella lista), chi le ha sparate, dove, da che parte
var nave_quale: PackedInt32Array = PackedInt32Array()
var nave_da: PackedInt32Array = PackedInt32Array()
var nave_dove: PackedVector3Array = PackedVector3Array()
var nave_verso: PackedVector3Array = PackedVector3Array()

var _testa: PackedInt32Array = PackedInt32Array()
var _seguente: PackedInt32Array = PackedInt32Array()
var _voce: PackedInt32Array = PackedInt32Array()
var _visto: PackedInt32Array = PackedInt32Array()
var _inversi: Array[Quaternion] = []
var _prima: PackedVector3Array = PackedVector3Array()
var _giro: int = 0
var _centro: PackedVector3Array = PackedVector3Array()      ## le navi scremate (`_screma`): dove sono,
var _portata: PackedFloat64Array = PackedFloat64Array()     ## fin dove in pianta
var _cima: PackedFloat64Array = PackedFloat64Array()        ## e fin dove in alto


func _init(le_armi: Armi = null) -> void:
	armi = le_armi
	pos.resize(CAPIENZA)
	vel.resize(CAPIENZA)
	vita.resize(CAPIENZA)
	krho.resize(CAPIENZA)
	peso.resize(CAPIENZA)
	arma.resize(CAPIENZA)
	padrone.resize(CAPIENZA)
	squadra.resize(CAPIENZA)
	traccia.resize(CAPIENZA)
	_testa.resize(SECCHI)
	_seguente.resize(MAX_VOCI)
	_voce.resize(MAX_VOCI)
	_visto.resize(MAX_AEREI)
	_visto.fill(0)
	_inversi.resize(MAX_AEREI)
	_prima.resize(MAX_AEREI)


## `dura` = secondi di volo, per chi tira più lontano di un aereo (la contraerea). Squadra -1 = colpisce chiunque.
## `teso` = non scende e frena meno (Davide, 23/12: il tracciante non è un cono che ricade, e si colpisce da lontano)
func lancia(p: Vector3, v: Vector3, id_arma: int, id_padrone: int, la_squadra: int, tracciante: bool, dura: float = 0.0, teso: bool = false) -> bool:
	if quanti >= CAPIENZA:
		persi += 1
		return false
	var w: Armi.Arma = armi.elenco[id_arma]
	var i: int = quanti
	pos[i] = p
	vel[i] = v
	vita[i] = maxf(w.vita, dura)
	krho[i] = (w.resistenza_tesa if teso else w.resistenza) * MondoSim.densita_relativa(p.y) if con_resistenza else 0.0
	peso[i] = 0.0 if teso else 1.0
	arma[i] = id_arma
	padrone[i] = id_padrone
	squadra[i] = la_squadra
	traccia[i] = 1 if tracciante else 0
	quanti += 1
	return true


func svuota() -> void:
	quanti = 0


func _secchio(cx: int, cz: int) -> int:
	return ((cx * 73856093) ^ (cz * 19349663)) & (SECCHI - 1)


func _griglia(dt: float, aerei: Array[Aereo]) -> void:
	_testa.fill(-1)
	var voci: int = 0
	for j: int in mini(aerei.size(), MAX_AEREI):
		var a: Aereo = aerei[j]
		var d: Danni = a.danni as Danni
		if d == null or not d.presente():
			continue
		var prima: Vector3 = a.pos - a.vel * dt
		_prima[j] = prima
		_inversi[j] = a.assetto.inverse()
		var raggio: float = d.sagoma.raggio + margine
		var x0: int = int(floorf((minf(prima.x, a.pos.x) - raggio) / CELLA))
		var x1: int = int(floorf((maxf(prima.x, a.pos.x) + raggio) / CELLA))
		var z0: int = int(floorf((minf(prima.z, a.pos.z) - raggio) / CELLA))
		var z1: int = int(floorf((maxf(prima.z, a.pos.z) + raggio) / CELLA))
		for cx: int in range(x0, x1 + 1):
			for cz: int in range(z0, z1 + 1):
				if voci >= MAX_VOCI:
					return
				var s: int = _secchio(cx, cz)
				_voce[voci] = j
				_seguente[voci] = _testa[s]
				_testa[s] = voci
				voci += 1


func passo(dt: float, aerei: Array[Aereo], mondo: MondoSim, eventi: Eventi, caso: Caso, navi: Array[Nave] = []) -> void:
	nave_quale.clear()
	nave_da.clear()
	nave_dove.clear()
	nave_verso.clear()
	segni_da_terra = 0
	if quanti == 0:
		return
	_griglia(dt, aerei)
	_screma(navi)
	var caduta: Vector3 = Vector3(0.0, -gravita * dt, 0.0)
	var i: int = 0
	while i < quanti:
		var p0: Vector3 = pos[i]
		var v0: Vector3 = vel[i]
		var v: Vector3 = v0 + caduta * peso[i]
		var k: float = krho[i]
		if k > 0.0:
			v /= 1.0 + k * v.length() * dt
		var p1: Vector3 = p0 + (v0 + v) * (0.5 * dt)

		# --- chi c'è vicino: celle toccate dal tratto ---
		var meglio: float = 2.0
		var chi: int = -1
		var quale: int = -1
		var entra: Vector3 = Vector3.ZERO
		var verso: Vector3 = Vector3.ZERO
		var largo: float = margine if peso[i] == 0.0 else 0.0      # solo i colpi di chi gioca (tesi) hanno il margine
		var accanto: float = INF          # a che distanza dalla sagoma passa il più vicino dei colpi «appena accanto»
		var chi_accanto: int = -1
		var cx0: int = int(floorf(minf(p0.x, p1.x) / CELLA))
		var cx1: int = int(floorf(maxf(p0.x, p1.x) / CELLA))
		var cz0: int = int(floorf(minf(p0.z, p1.z) / CELLA))
		var cz1: int = int(floorf(maxf(p0.z, p1.z) / CELLA))
		_giro += 1
		for cx: int in range(cx0, cx1 + 1):
			for cz: int in range(cz0, cz1 + 1):
				var e: int = _testa[_secchio(cx, cz)]
				while e >= 0:
					var j: int = _voce[e]
					e = _seguente[e]
					if _visto[j] == _giro:
						continue
					_visto[j] = _giro
					var a: Aereo = aerei[j]
					if a.id == padrone[i] or (not fuoco_amico and a.squadra == squadra[i]):
						continue
					# sfera larga in moto relativo
					var r0: Vector3 = p0 - _prima[j]
					var rd: Vector3 = p1 - a.pos - r0
					var ll: float = rd.length_squared()
					var u: float = clampf(-r0.dot(rd) / ll, 0.0, 1.0) if ll > 0.0 else 0.0
					var d: Danni = a.danni as Danni
					var sag: Sagome.Sagoma = d.sagoma
					var sfera: float = sag.raggio + largo
					if (r0 + rd * u).length_squared() > sfera * sfera:
						continue
					var q0: Vector3 = _inversi[j] * r0
					var q1: Vector3 = _inversi[j] * (r0 + rd)
					var t: float = sag.primo(q0, q1, d.parti_mancanti)
					if t >= 0.0 and t < meglio:
						meglio = t
						chi = j
						quale = sag.ultima
						entra = q0 + (q1 - q0) * t
						verso = (q1 - q0).normalized()
					elif t < 0.0 and largo > 0.0 and chi < 0 and sag.accanto(q0, q1, largo, d.parti_mancanti) and sag.distanza_accanto < accanto:
						accanto = sag.distanza_accanto
						chi_accanto = j

		# nessun centro pieno in questo passo: vale il colpo «appena accanto»
		if chi < 0 and chi_accanto >= 0:
			chi = chi_accanto
			var a2: Aereo = aerei[chi]
			var d2: Danni = a2.danni as Danni
			var r2: Vector3 = p0 - _prima[chi]
			var q: Vector3 = _inversi[chi] * r2
			var lungo: Vector3 = _inversi[chi] * (p1 - a2.pos - r2)
			d2.sagoma.accanto(q, q + lungo, largo, d2.parti_mancanti)
			quale = d2.sagoma.ultima
			entra = d2.sagoma.entrata
			verso = lungo.normalized()

		var togli: bool = false
		if chi >= 0:
			var colpito: Aereo = aerei[chi]
			var dn: Danni = colpito.danni as Danni
			var w: Armi.Arma = armi.elenco[arma[i]]
			var relativa: float = (v - colpito.vel).length()
			var segno: bool = colpito.giocatore and da_terra.has(padrone[i])
			segni_da_terra += int(segno)
			dn.colpo(colpito, quale, entra, verso, w, relativa, letalita * fattori.get(padrone[i], 1.0) * (_quanto_regge(colpito, verso) * duri_caccia.get(colpito.id, 1.0) if padrone[i] == chi_gioca else 1.0), padrone[i], eventi, caso, segno)
			urti += 1
			togli = true
		else:
			vita[i] -= dt
			if vita[i] <= 0.0:
				togli = true
			elif p1.y < 90.0 and not navi.is_empty() and _su_nave(i, p0, p1, navi):
				togli = true
			elif p1.y < 1500.0:
				var suolo: float = mondo.quota_suolo(p1.x, p1.z)
				if p1.y <= suolo:
					var f: float = clampf((p0.y - suolo) / maxf(p0.y - p1.y, 0.001), 0.0, 1.0)
					var dove: Vector3 = p0.lerp(p1, f)
					var mare: bool = suolo <= 0.3
					eventi.aggiungi(Eventi.Tipo.SPLASH if mare else Eventi.Tipo.IMPATTO_TERRA, dove, v.normalized(), Vector3.ZERO, -1,
							armi.elenco[arma[i]].energia / 45000.0, -1, 0, Eventi.Materiale.ACQUA if mare else Eventi.Materiale.TERRA, padrone[i], Vector3.UP)
					togli = true
		if togli:
			# l'ultimo prende il posto di quello tolto (e si elabora subito)
			quanti -= 1
			pos[i] = pos[quanti]
			vel[i] = vel[quanti]
			vita[i] = vita[quanti]
			krho[i] = krho[quanti]
			peso[i] = peso[quanti]
			arma[i] = arma[quanti]
			padrone[i] = padrone[quanti]
			squadra[i] = squadra[quanti]
			traccia[i] = traccia[quanti]
		else:
			pos[i] = p1
			vel[i] = v
			i += 1


## Fin dove arriva ogni nave, una volta a passo: sono i primi conti di `Nave.taglia`, che così non si chiama per le navi lontane
## (erano migliaia di chiamate a fotogramma, il pezzo più caro del passo). Una nave persa non si prende più: portata sotto zero
func _screma(navi: Array[Nave]) -> void:
	_centro.resize(navi.size())
	_portata.resize(navi.size())
	_cima.resize(navi.size())
	for k: int in navi.size():
		var n: Nave = navi[k]
		_centro[k] = n.pos
		_portata[k] = -1.0 if n.allagamento > 0.8 or n.immersa() else n.lunga() * 0.5 + 25.0
		_cima[k] = n.pos.y + n.alta() + 20.0


## se il tratto finisce contro una nave dell'altra parte
func _su_nave(i: int, p0: Vector3, p1: Vector3, navi: Array[Nave]) -> bool:
	if squadra[i] < 0:
		return false
	for k: int in _portata.size():
		var r: float = _portata[k]
		var c: Vector3 = _centro[k]
		if absf(p1.x - c.x) > r or absf(p1.z - c.z) > r or p1.y > _cima[k]:
			continue
		var n: Nave = navi[k]
		if n.squadra == squadra[i]:
			continue
		var t: float = n.taglia(p0, p1)
		if t >= 0.0:
			nave_quale.append(k)
			nave_da.append(padrone[i])
			nave_dove.append(p0.lerp(p1, t))
			nave_verso.append((p1 - p0).normalized())
			return true
	return false


func impronta(h: int = 2166136261) -> int:
	var v: PackedFloat64Array = PackedFloat64Array()
	v.append(float(quanti))
	v.append(float(urti))
	for i: int in quanti:
		v.append_array(PackedFloat64Array([pos[i].x, pos[i].y, pos[i].z, vel[i].x, vel[i].y, vel[i].z]))
	return Numeri.impronta(v, h)


## quanto gli fanno i colpi di chi gioca, secondo da dove arrivano; `verso` è nei suoi assi: +z va dal muso alla coda
func _quanto_regge(a: Aereo, verso: Vector3) -> float:
	var di_muso: bool = duri.has(a.id) and verso.z > QUASI_DI_MUSO and (a.danni as Danni).motori.size() > 1
	return DI_MUSO if di_muso else duri.get(a.id, 1.0)
