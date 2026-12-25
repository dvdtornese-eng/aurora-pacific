extends "res://interfaccia/hud/pezzo.gd"
## La carta tonda, muso in su, col terreno sotto (isole, bassi fondali, monti, piste; Davide, 23/12). Gli stessi segni che in volo: rombo
## rosso agli avversari (più grande quello da colpire), quadrato blu agli amici, più grandi le navi; un anello chiaro chi non è ancora
## riconosciuto. I contatti più lontani stanno sul bordo.
## Attorno, come sul cruscotto, stanno attaccati i tre quadranti: toccandola si ingrandiscono tutti insieme (`HudVolo.ingrandisci`).

enum { NEMICO, AMICO, BERSAGLIO, IGNOTO }  ## di chi è un contatto; il genere (aereo, nave, a terra) sta in z / DI_CHI
const DI_CHI: int = 4
const A_COLPIRE: float = 1.45  ## quanto è più grande sulla carta il nemico che la missione dice di colpire
const PORTATA: float = 4000.0            ## metri dal centro al bordo, carta piccola
const PORTATA_GRANDE: float = 10000.0    ## ingrandita si vede più lontano: l'isola intera, non solo l'acqua sotto
const Rilievo := preload("res://interfaccia/hud/rilievo.gdshader")

var contatti: PackedVector3Array = PackedVector3Array()   ## x destra e y avanti in raggi, z = 0 nemico, 1 amico, 2 da colpire (più NAVE o TERRA), 3 non si sa ancora
var lettere: PackedVector3Array = PackedVector3Array()    ## gli obiettivi A-D: x e y come i contatti, z = lettera (0 = A), +8 nemico, +16 il più vicino al compito
var nord: float = 0.0                                     ## angolo del nord sulla carta, rad in senso orario dall'alto
var ago: float = -1.0       ## la bussola: secondi da quando si è rotta; < 0 = sana (lo schermo è `guasto`)
var portata: float = PORTATA
var terra: ColorRect = null                  ## il terreno sotto ai contatti; invisibile in mare aperto
var piste: Array[PackedVector2Array] = []    ## i due capi di ogni pista (x, z)
var _qui: Vector2 = Vector2.ZERO
var _avanti: Vector2 = Vector2(0, -1)
var _con_mappa: bool = false
var _segnato: Vector2 = Vector2.INF          ## dove eravamo quando le piste sono state disegnate


func _init() -> void:
	super()
	tondo = true
	tocco = true
	terra = ColorRect.new()
	terra.name = "Terra"
	terra.mouse_filter = Control.MOUSE_FILTER_IGNORE
	terra.show_behind_parent = true
	terra.visible = false
	var m: ShaderMaterial = ShaderMaterial.new()
	m.shader = Rilievo
	terra.material = m
	add_child(terra)


func _notification(cosa: int) -> void:
	if cosa == NOTIFICATION_RESIZED:
		_posa_terra()


## la mappa su cui si vola: `g` nullo = mare aperto, o quote non ancora arrivate. Metà dei punti per lato bastano alla carta
func metti_mappa(g: GrigliaQuote, mappa: Dictionary) -> void:
	_con_mappa = g != null
	piste.clear()
	var m: ShaderMaterial = terra.material as ShaderMaterial
	if g == null:
		m.set_shader_parameter(&"quote", null)
	else:
		m.set_shader_parameter(&"quote", g.texture(true))
		m.set_shader_parameter(&"area", g.rettangolo())
		m.set_shader_parameter(&"scala", Vector2(g.quota_min, g.quota_max - g.quota_min))
		for p: Dictionary in mappa.get("piste", []):
			var c: Vector2 = Vector2(p["centro"][0], p["centro"][1])
			var meta: Vector2 = Vector2(p["direzione"][0], p["direzione"][1]) * float(p["lunghezza"]) / 2.0
			piste.append(PackedVector2Array([c - meta, c + meta]))
	_segnato = Vector2.INF
	_posa_terra()
	_stato_terra()
	queue_redraw()


func con_mappa() -> bool:
	return _con_mappa


## le isole attorno alla mappa, sopra il terreno di `metti_mappa` (null = nessuna)
func metti_contorno(g: GrigliaQuote) -> void:
	var m: ShaderMaterial = terra.material as ShaderMaterial
	m.set_shader_parameter(&"quote2", g.texture(true) if g != null else null)
	m.set_shader_parameter(&"area2", g.rettangolo() if g != null else Vector4.ZERO)
	m.set_shader_parameter(&"scala2", Vector2(g.quota_min, g.quota_max - g.quota_min) if g != null else Vector2.ZERO)


## dove si è e dove si ha il muso (x, z): il terreno gira e scorre sotto
func metti_posizione(qui: Vector2, avanti: Vector2) -> void:
	if guasto >= 0.0:
		return
	_qui = qui
	_avanti = avanti
	if not _con_mappa:
		return
	var m: ShaderMaterial = terra.material as ShaderMaterial
	m.set_shader_parameter(&"qui", qui)
	m.set_shader_parameter(&"avanti", avanti)
	m.set_shader_parameter(&"raggio", portata)
	if not piste.is_empty() and (_segnato.distance_squared_to(qui) > pow(portata / 80.0, 2.0)):
		_segnato = qui
		queue_redraw()


func metti_portata(p: float) -> void:
	if p != portata:
		portata = p
		_segnato = Vector2.INF
		metti_posizione(_qui, _avanti)
		queue_redraw()


func _posa_terra() -> void:
	var r: float = _raggio() * k
	terra.position = size / 2.0 - Vector2(r, r)
	terra.size = Vector2(r, r) * 2.0


## lo schermo rotto spegne anche il terreno
func _stato_terra() -> void:
	terra.visible = _con_mappa and (guasto < 0.0 or lampo())


func rompi(si: bool) -> void:
	super(si)
	_stato_terra()


func rompi_bussola(si: bool) -> void:
	if si != (ago >= 0.0):
		ago = 0.0 if si else -1.0
		queue_redraw()


func invecchia(delta: float) -> void:
	super(delta)
	_stato_terra()
	if ago >= 0.0 and ago < SFARFALLIO:
		ago += delta
		queue_redraw()


func metti(c: PackedVector3Array, n: float) -> void:
	n = nord if ago >= 0.0 else snappedf(n, 0.02)
	if guasto >= 0.0:
		c = contatti
	if c != contatti or n != nord:
		contatti = c.duplicate()
		nord = n
		queue_redraw()


## le lettere degli obiettivi, le stesse che si vedono in volo (Davide, 23/12: sulla mappa gli stessi segni)
func metti_lettere(l: PackedVector3Array) -> void:
	if guasto < 0.0 and l != lettere:
		lettere = l.duplicate()
		queue_redraw()


func _raggio() -> float:
	return dim().x / 2.0 - 4.0


func _misura_segni() -> float:
	return clampf(_raggio() * 0.075, 3.5, 5.5)


## la carta vuota: accesa, o lo schermo spento. Col terreno sotto restano solo la ghiera e i cerchi
func _fondo(r: float, spenta: bool, sopra_la_terra: bool = false) -> TelaHud.Figura:
	return figura("carta|%.2f|%d|%d" % [r, int(spenta), int(sopra_la_terra)], Rect2(-r - 4.0, -r - 4.0, r * 2.0 + 8.0, r * 2.0 + 10.0), func(p: Control) -> void:
		var c: Vector2 = Vector2.ZERO
		if sopra_la_terra:
			p.call(&"anello", c, r + 1.5, Color(OTTONE, 0.9), 3.0)
			for q: float in [0.33, 0.66]:
				p.call(&"anello", c, r * q, Color(CARTA, 0.14), 1.0)
			return
		p.call(&"disco", c + Vector2(0, 2), r + 3.0, Color(0, 0, 0, 0.25))
		p.call(&"disco", c, r + 3.0, Color(OTTONE, 0.9))
		if spenta:
			p.call(&"disco", c, r, Color(0.015, 0.02, 0.025, 0.96))
			p.call(&"arco", c, r * 0.82, PI * 1.08, PI * 1.42, Color(1, 1, 1, 0.08), r * 0.14)
			return
		p.call(&"disco", c, r, Color(0.07, 0.17, 0.22, 0.82))
		for q: float in [0.33, 0.66]:
			p.call(&"anello", c, r * q, Color(CARTA, 0.14), 1.0)
		p.call(&"linea", c + Vector2(-r, 0), c + Vector2(r, 0), Color(CARTA, 0.09), 1.0)
		p.call(&"linea", c + Vector2(0, -r), c + Vector2(0, r), Color(CARTA, 0.09), 1.0))


## rombo degli avversari e quadrato degli amici, da tingere
func _contatto(amico: bool, s: float) -> TelaHud.Figura:
	return figura("contatto|%d|%.2f" % [int(amico), s], Rect2(-s - 2.0, -s - 2.0, s * 2.0 + 4.0, s * 2.0 + 4.0), func(p: Control) -> void:
		var v: PackedVector2Array = PackedVector2Array([Vector2(0, -s), Vector2(s, 0), Vector2(0, s), Vector2(-s, 0)])
		if amico:
			var q: float = s * 0.72
			v = PackedVector2Array([Vector2(-q, -q), Vector2(q, -q), Vector2(q, q), Vector2(-q, q)])
		p.call(&"poli", v, Color.WHITE, Color(0, 0, 0, 0.8), 0.8))


## quanto è grande il segno di ogni genere: le navi di più, ciò che sta a terra un filo di meno
func _grande(genere: int) -> float:
	return _misura_segni() * [1.0, 1.3, 0.85][genere]


## un anello vuoto: qualcosa c'è, di chi sia non si sa. La forma lo distingue anche per chi vede male i colori
func _ignoto(s: float) -> TelaHud.Figura:
	return figura("ignoto|%.2f" % s, Rect2(-s - 2.0, -s - 2.0, s * 2.0 + 4.0, s * 2.0 + 4.0), func(p: Control) -> void:
		p.call(&"anello", Vector2.ZERO, s * 0.85, Color(0, 0, 0, 0.8), 3.2)
		p.call(&"anello", Vector2.ZERO, s * 0.85, Color.WHITE, 1.8))


## la punta che segna il proprio aereo
func _punta(s: float) -> TelaHud.Figura:
	return figura("punta|%.2f" % s, Rect2(-s, -s - 2.0, s * 2.0, s * 2.0 + 3.0), func(p: Control) -> void:
		p.call(&"poli", PackedVector2Array([Vector2(0, -s), Vector2(s * 0.75, s * 0.8), Vector2(0, s * 0.35), Vector2(-s * 0.75, s * 0.8)]),
				Color.WHITE, Color(0, 0, 0, 0.8), 0.8))


## l'ago della bussola rotta, da girare: fermo di traverso, dove si è bloccato
func _ago(r: float) -> TelaHud.Figura:
	return figura("bussola|%.2f" % r, Rect2(-r * 0.15 - 2.0, -r * 0.75, r * 0.3 + 4.0, r * 1.5), func(p: Control) -> void:
		var v: Vector2 = Vector2.UP * r * 0.72
		var lato: Vector2 = v.orthogonal().normalized() * r * 0.12
		p.call(&"poli", PackedVector2Array([v, lato, -lato]), Color(TemaUI.ROSSO, 0.75), Color(0, 0, 0, 0.8))
		p.call(&"poli", PackedVector2Array([-v, lato, -lato]), Color(CARTA, 0.6), Color(0, 0, 0, 0.8))
		p.call(&"disco", Vector2.ZERO, r * 0.07, OTTONE))


func _nome_del_nord() -> String:
	return "N" if Traduzioni.lingua != "ja" else "北"


func cataloga() -> void:
	var r: float = _raggio()
	var s: float = _misura_segni()
	_fondo(r, false)
	_fondo(r, true)
	_fondo(r, false, true)
	for amico: bool in [false, true]:
		for genere: int in 3:
			_contatto(amico, _grande(genere))
	_ignoto(s)
	_punta(s * 1.5)
	_ago(r)
	crepe_figura(r)
	tela.parola(_nome_del_nord(), 11, TemaUI.titoli(), true)
	for l: String in ["A", "B", "C", "D"]:
		tela.parola(l, 10, TemaUI.titoli(), true)


func _draw() -> void:
	var c: Vector2 = dim() / 2.0
	var r: float = _raggio()
	if guasto >= 0.0 and not lampo():
		# schermo spento: resta il vetro, con l'ago della bussola se anche lei è ferma
		timbro(_fondo(r, true), c)
		if ago >= 0.0:
			girato(_ago(r), c, nord + 0.7)
		timbro(crepe_figura(r), c)
		return
	timbro(_fondo(r, false, _con_mappa), c)
	for capi: PackedVector2Array in piste:
		_pista(c, r, capi[0], capi[1])
	var s: float = _misura_segni()
	var colori: Array[Color] = [TemaUI.nemico(), TemaUI.amico(), TemaUI.nemico()]   # chi va colpito è rosso anche lui: lo dice la misura
	for v: Vector3 in contatti:
		var p: Vector2 = c + Vector2(v.x, -v.y).limit_length(0.92) * r
		var chi: int = int(v.z) % DI_CHI
		if chi == IGNOTO:
			timbro(_ignoto(s), p, CREMA)
		else:
			timbro(_contatto(chi == AMICO, _grande(int(v.z) / DI_CHI) * (A_COLPIRE if chi == BERSAGLIO else 1.0)), p, colori[chi])
	for v: Vector3 in lettere:
		var p: Vector2 = c + Vector2(v.x, -v.y).limit_length(0.8) * r     # fuori portata sta sul bordo, dalla parte sua
		var come: int = int(v.z)
		barra(Rect2(p - Vector2(6, 6), Vector2(12, 12)), Color(TemaUI.nemico() if come & 8 else TemaUI.amico(), 0.95 if come & 16 else 0.7))
		parola(char(65 + (come & 7)), p, 10, CREMA)
	timbro(_punta(s * 1.5), c)
	if ago >= 0.0:
		girato(_ago(r), c, nord + 0.7)
		timbro(crepe_figura(r), c)
	else:
		parola(_nome_del_nord(), c + Vector2(sin(nord), -cos(nord)) * (r - 9.0), 11, CREMA)


## dal mondo (x, z) alla carta, in punti: la destra del pilota a destra, il muso in alto
func sulla_carta(w: Vector2) -> Vector2:
	var v: Vector2 = (w - _qui) / portata
	return dim() / 2.0 + Vector2(v.dot(Vector2(-_avanti.y, _avanti.x)), -v.dot(_avanti)) * _raggio()


## una pista: il tratto che cade dentro il tondo
func _pista(c: Vector2, r: float, da: Vector2, a: Vector2) -> void:
	var p: Vector2 = sulla_carta(da) - c
	var lungo: Vector2 = sulla_carta(a) - c - p
	var qa: float = lungo.length_squared()
	var qb: float = 2.0 * p.dot(lungo)
	var qc: float = p.length_squared() - r * r * 0.92
	var radice: float = qb * qb - 4.0 * qa * qc
	if qa < 0.01 or radice <= 0.0:
		return
	var t0: float = maxf(0.0, (-qb - sqrt(radice)) / (2.0 * qa))
	var t1: float = minf(1.0, (-qb + sqrt(radice)) / (2.0 * qa))
	if t1 > t0:
		tratto(c + p + lungo * t0, c + p + lungo * t1, Color(0.90, 0.88, 0.80, 0.95), maxf(1.2, r * 0.028))
