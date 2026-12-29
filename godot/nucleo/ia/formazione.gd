class_name Formazione
extends RefCounted
## Una formazione come elenco di posti (avanti, destra, su in metri rispetto al capo, e chi segue chi), il modo di tenere un
## posto mentre il capo vira, e la separazione fra aerei. Nessun oggetto nuovo per passo: lo stato di ogni gregario sta in Tenuta.
##
## Fonti: docs/godot/g1/volo-ia/fonti-storiche.md (citata sotto come «fonti»). Dove la fonte dà solo la disposizione, le distanze sono
## scelte di gioco in multipli dell'apertura alare; di solito più larghe del vero, per vedere gli aerei e non toccarsi.

## Aperture alari in metri, valori di manuale [DA VERIFICARE]: servono solo a distanze e separazione.
const APERTURE: Dictionary[StringName, float] = {
	&"f4u": 12.5, &"f6f": 13.1, &"f4f": 11.6, &"p38": 15.85, &"p40": 11.4, &"p47": 12.4, &"p51": 11.3, &"sbd": 12.65,
	&"tbf": 16.5, &"tbd": 15.2, &"b17": 31.6, &"pb4y": 33.5, &"b29": 43.05, &"b25": 20.6, &"b26": 19.8, &"a6m": 12.0, &"a5m": 11.0, &"ki43": 10.8, &"ki61": 12.0, &"d3a": 14.4,
	&"b5n": 15.5, &"b6n": 14.9, &"d4y": 11.5, &"g4m": 25.0, &"g3m": 25.0, &"ki21": 22.5, &"j2m": 10.8, &"j7w": 11.1, &"t28": 12.2, &"h8k": 38.0, &"pby": 31.7,
}

## lo stato di chi tiene un posto: lo scarto voluto in questo istante (si sposta dolcemente verso quello della formazione)
class Tenuta:
	extends RefCounted
	var avanti: float = 0.0
	var destra: float = 0.0
	var su: float = 0.0
	var v_avanti: float = 0.0       ## di quanto si sta spostando il posto, m/s
	var v_destra: float = 0.0
	var v_su: float = 0.0
	var attesa: float = 0.0         ## secondi prima che cominci lo spostamento di lato (nel cambio di lato prima si scende)
	var fase1: float = 0.0          ## imperfezioni a seme
	var fase2: float = 0.0
	var ampiezza: float = 1.0       ## m: piccola nei veterani
	var errore: float = 0.0         ## distanza dal posto all'ultimo passo, m
	var w_prima: float = 0.0        ## virata del capo al passo prima, per anticipare la manetta
	var w_cambia: float = 0.0       ## rad/s², addolcito

	## esperienza 0..1: i veterani sbagliano di meno
	func semina(caso: Caso, esperienza: float) -> void:
		fase1 = caso.tra(0.0, Numeri.DUE_PI)
		fase2 = caso.tra(0.0, Numeri.DUE_PI)
		ampiezza = 0.6 + 4.0 * (1.0 - clampf(esperienza, 0.0, 1.0))

	func metti(av: float, de: float, alto: float) -> void:
		avanti = av
		destra = de
		su = alto
		v_avanti = 0.0
		v_destra = 0.0
		v_su = 0.0
		attesa = 0.0

	## muove lo scarto verso quello voluto, con velocità e accelerazione limitate (il posto non salta mai)
	func verso(av: float, de: float, alto: float, dt: float) -> void:
		v_avanti = _passo(avanti, v_avanti, av, dt)
		v_su = _passo(su, v_su, alto, dt)
		if attesa > 0.0:
			attesa -= dt
			v_destra = 0.0
		else:
			v_destra = _passo(destra, v_destra, de, dt)
		avanti += v_avanti * dt
		destra += v_destra * dt
		su += v_su * dt

	static func _passo(ora: float, v: float, meta: float, dt: float) -> float:
		var voluta: float = clampf((meta - ora) * 0.35, -11.0, 11.0)
		return v + clampf(voluta - v, -2.2 * dt, 2.2 * dt)


var nome: StringName = &""
var apertura: float = 12.0
var larga: bool = false        ## formazione larga: si tollera più errore
var incrocio: bool = false     ## in virata stretta i gregari cambiano lato (crossover)
var livellata: bool = false    ## bombardieri: ali piatte quando non si vira
var avanti: PackedFloat64Array = PackedFloat64Array()
var destra: PackedFloat64Array = PackedFloat64Array()
var su: PackedFloat64Array = PackedFloat64Array()
var segue: PackedInt32Array = PackedInt32Array()   ## indice del posto seguito, -1 per il capo


static func apertura_di(tipo: StringName) -> float:
	return APERTURE.get(tipo, 12.0)


## Crea la formazione `quale` per n aerei. Nomi: finger_four, sezione, vic, shotai, shotai_colonna, echelon_destro,
## echelon_sinistro, fronte, colonna, combat_box, chutai, siluranti_linea, picchiata_colonna, gregari_davanti.
static func crea(quale: StringName, n: int, apertura_m: float) -> Formazione:
	var f: Formazione = Formazione.new()
	f.nome = quale
	f.apertura = apertura_m
	f.larga = quale in [&"finger_four", &"shotai", &"shotai_colonna", &"fronte", &"gregari_davanti", &"siluranti_linea", &"picchiata_colonna"]
	f.incrocio = quale in [&"finger_four", &"fronte", &"echelon_destro", &"echelon_sinistro", &"shotai"]
	f.livellata = quale in [&"combat_box", &"chutai"]
	for i: int in n:
		f._posto(quale, i)
	return f


func _aggiungi(av: float, de: float, alto: float, chi: int) -> void:
	avanti.append(av * apertura)
	destra.append(de * apertura)
	su.append(alto * apertura)
	segue.append(chi)


# il posto i, in aperture alari (avanti, destra, su) rispetto al capo, e chi segue
func _posto(quale: StringName, i: int) -> void:
	match quale:
		&"finger_four":
			# quattro «dita»: capo, il suo gregario da un lato, il capo sezione dall'altro, il suo gregario più fuori.
			# Fonti: US Navy, sezioni di due e divisioni di quattro (Thach, USF-74 del 1942); V Fighter Command 1944:
			# ognuno circa 45° dietro il capo a 12-35 m (qui più largo), pattuglie scalate di 150-300 m.
			var g: int = i / 4
			var k: int = i % 4
			var av: float = -14.0 * g
			var de: float = 11.0 * g * (1.0 if g % 2 == 1 else -1.0)
			var alto: float = 12.0 * g
			var capo_g: int = g * 4
			match k:
				0: _aggiungi(av, de, alto, -1 if i == 0 else 0)
				1: _aggiungi(av - 3.0, de - 4.0, alto - 0.3, capo_g)
				2: _aggiungi(av - 4.0, de + 5.0, alto + 0.4, capo_g)
				_: _aggiungi(av - 7.0, de + 9.0, alto + 0.2, capo_g + 2)
		&"sezione":
			# sezione di due (fonti: US Navy 1942); le coppie successive in fila dall'altro lato. Distanze [DA VERIFICARE]
			var c: int = i / 2
			var lato: float = 1.0 if c % 2 == 0 else -1.0
			if i % 2 == 0:
				_aggiungi(-8.0 * c, -5.0 * c, 0.8 * c, -1 if i == 0 else 0)
			else:
				_aggiungi(-8.0 * c - 2.5, -5.0 * c + 3.0 * lato, 0.8 * c - 0.2, i - 1)
		&"vic":
			# V di tre stretta (fonti: sezione di tre della US Navy prima del 1942); le V successive dietro e sotto
			var v: int = i / 3
			var k: int = i % 3
			var lato: float = 0.0 if k == 0 else (1.0 if k == 1 else -1.0)
			_aggiungi(-7.0 * v - (2.0 if k else 0.0), 2.6 * lato, -0.8 * v - (0.25 if k else 0.0), -1 if i == 0 else v * 3 if k else 0)
		&"shotai":
			# shōtai giapponese a tre, V larga a quote diverse (fonti: rapporto USA 1943). Distanze [DA VERIFICARE]
			var v: int = i / 3
			var k: int = i % 3
			var lato: float = 0.0 if k == 0 else (1.0 if k == 1 else -1.0)
			var fianco: float = 0.0 if v == 0 else 12.0 * (1.0 if v % 2 == 1 else -1.0) * ((v + 1) / 2)
			_aggiungi(-9.0 * ((v + 1) / 2) - (3.5 if k else 0.0), fianco + 4.5 * lato, 1.0 * v + (0.8 if k else 0.0), -1 if i == 0 else v * 3 if k else 0)
		&"shotai_colonna":
			# shōtai «in fila» (fonti: rapporto USA 1943), sfalsata di poco. Distanze [DA VERIFICARE]
			var lato: float = 0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0)
			_aggiungi(-6.0 * i, 1.6 * lato, 0.6 * i, i - 1)
		&"echelon_destro":
			_aggiungi(-2.2 * i, 2.8 * i, -0.3 * i, i - 1)
		&"echelon_sinistro":
			_aggiungi(-2.2 * i, -2.8 * i, -0.3 * i, i - 1)
		&"fronte":
			var passo: float = float((i + 1) / 2) * (1.0 if i % 2 == 1 else -1.0)
			_aggiungi(0.0, 5.0 * passo, 0.0, -1 if i == 0 else maxi(0, i - 2))
		&"colonna":
			_aggiungi(-4.0 * i, 0.0, -0.6 * i, i - 1)
		&"combat_box":
			# «combat box» semplificato: V di tre con 15 m fra ali e fra coda e muso (B-17 Pilot Training Manual), V alta a
			# destra e bassa a sinistra di 45 m, quarta dietro e sotto. Nel Pacifico e per i B-25 [DA VERIFICARE].
			var v: int = i / 3
			var k: int = i % 3
			var q: int = v % 4
			var av: float = -7.0 * (v / 4)
			var de: float = 0.0
			var alto: float = 0.0
			if q == 1:
				av -= 2.6
				de = 3.4
				alto = 1.45
			elif q == 2:
				av -= 3.0
				de = -3.4
				alto = -1.45
			elif q == 3:
				av -= 5.2
				alto = -2.2
			if k:
				av -= 1.3
				de += 1.55 if k == 1 else -1.55
				alto += 0.12 if k == 1 else -0.12
			_aggiungi(av, de, alto, -1 if i == 0 else v * 3 if k else 0)
		&"chutai":
			# chūtai di G4M e G3M: nove aerei in V di V (fonti: TM-E 30-480). Distanze [DA VERIFICARE]
			var v: int = i / 3
			var k: int = i % 3
			var s: int = v % 3
			var av: float = -10.0 * (v / 3)
			var de: float = 0.0
			if s:
				av -= 3.2
				de = 4.6 if s == 1 else -4.6
			if k:
				av -= 1.5
				de += 1.6 if k == 1 else -1.6
			_aggiungi(av, de, -0.15 * s - (0.1 if k else 0.0), -1 if i == 0 else v * 3 if k else 0)
		&"siluranti_linea":
			# linea di fronte per la corsa dei siluranti (nel martello si dividono in due lati). Distanze [DA VERIFICARE]
			var passo: float = float((i + 1) / 2) * (1.0 if i % 2 == 1 else -1.0)
			_aggiungi(-0.4 * absf(passo), 6.0 * passo, 0.0, -1 if i == 0 else maxi(0, i - 2))
		&"picchiata_colonna":
			# colonna a scalare in alto, da cui scendono «in fila» (fonti: SBD). Distanze [DA VERIFICARE]
			var lato: float = 0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0)
			_aggiungi(-5.0 * i, 0.8 * lato, 0.5 * i, i - 1)
		_:
			# gregari_davanti (regola di Davide): accanto e sempre più avanti del giocatore, entro 35° dal suo muso
			var r: int = (i + 1) / 2
			var lato: float = 0.0 if i == 0 else (1.0 if i % 2 == 1 else -1.0)
			var av: float = 0.0 if i == 0 else 6.2 + 3.6 * (r - 1)
			_aggiungi(av, lato * (3.2 + 2.6 * maxi(0, r - 1)), 0.0 if i == 0 else -0.5 + 0.9 * (r - 1), -1 if i == 0 else maxi(0, i - 2))


## Guida `a` verso il posto t rispetto a un riferimento (il capo, o un punto che si muove): posizione rp, velocità rv,
## velocità di virata w (rad/s, + = a destra), bancata dichiarata. Scrive a.intento. `tempo` serve alle imperfezioni.
static func guida(a: Aereo, rp: Vector3, rv: Vector3, w: float, t: Tenuta, bancata_rif: float, tempo: float,
		vel_min: float, vel_max: float, livella: bool) -> void:
	var fh: Vector3 = Vector3(rv.x, 0.0, rv.z)
	if fh.length_squared() < 1.0:
		fh = Vector3.FORWARD
	fh = fh.normalized()
	var rd: Vector3 = fh.cross(Vector3.UP)
	# imperfezioni: due oscillazioni lente, diverse per ogni pilota
	var av: float = t.avanti + t.ampiezza * Numeri.sen(tempo * 0.41 + t.fase1)
	var de: float = t.destra + t.ampiezza * Numeri.sen(tempo * 0.29 + t.fase2)
	var alto: float = t.su + t.ampiezza * 0.5 * Numeri.sen(tempo * 0.53 + t.fase1 + t.fase2)
	# il posto sta sulla SCIA del capo, non su un braccio rigido: chi è dietro segue la curva già fatta, chi è davanti
	# quella che il capo farà. Così tutti volano con la stessa bancata (angolo della scia = virata × distanza / velocità)
	var vr: float = maxf(rv.length(), 40.0)
	var curva: float = clampf(w * av / vr, -0.6, 0.6)
	var posto: Vector3 = rp + rd * (de + 0.5 * av * curva) + fh * av
	posto.y += alto
	# il posto PREVISTO si muove: con il capo, con la sua virata (chi è fuori corre di più) e con il cambio di posto
	var vs: Vector3 = (fh + rd * curva).normalized() * (Vector2(rv.x, rv.z).length() - w * de) + rd * t.v_destra + fh * t.v_avanti
	vs.y = rv.y + t.v_su
	var e: Vector3 = posto - a.pos
	var ev: Vector3 = vs - a.vel
	t.errore = e.length()
	var mio: Vector3 = Vector3(vs.x, 0.0, vs.z)
	var vh: float = mio.length()
	mio = mio / vh if vh > 1.0 else fh
	var lato: Vector3 = mio.cross(Vector3.UP)
	var e_lungo: float = e.dot(mio)
	var e_lato: float = e.dot(lato)
	var v: float = vs.length()
	# lungo: la manetta
	# quando il capo entra o esce di virata chi è fuori deve cambiare velocità SUBITO: la manetta lo anticipa
	t.w_cambia += ((w - t.w_prima) * 60.0 - t.w_cambia) * 0.15
	t.w_prima = w
	var anticipo: float = clampf(-de * t.w_cambia * 0.9, -12.0, 12.0)
	a.intento.vel = clampf(v + clampf(0.45 * e_lungo, -22.0, 40.0) + 0.55 * ev.dot(mio) + anticipo, vel_min, vel_max)
	# di lato: piccole virate; quota: un filo di muso
	var con_bancata: bool = absf(bancata_rif) > 0.1 and absf(e_lato) < 80.0
	# senza bancata imposta chi esegue insegue dir con un filo di ritardo: si guarda mezzo secondo avanti nella virata
	var v_lato: float = clampf(0.32 * e_lato, -26.0, 26.0) + 0.25 * ev.dot(lato) + (0.0 if con_bancata else w * 0.5 * v)
	var v_su: float = vs.y + clampf(0.45 * e.y, -18.0, 18.0) + 0.3 * ev.y
	var avanzo: float = maxf(v, 40.0)
	a.intento.dir = (mio * avanzo + lato * v_lato + Vector3.UP * v_su).normalized()
	a.intento.virata_max = 1.0 + clampf((t.errore - 20.0) / 120.0, 0.0, 0.5)
	# in virata la bancata si copia da quella del capo, con un ritocco per tornare al posto
	if con_bancata:
		a.intento.bancata = bancata_rif + clampf(0.028 * e_lato + 0.09 * ev.dot(lato), -0.2, 0.2)
		a.intento.ali_livellate = false
	else:
		a.intento.bancata = NAN
		a.intento.ali_livellate = livella and absf(e_lato) < 6.0


## Separazione (le lezioni di evitaUno in gregari.js): si guarda il punto di massimo avvicinamento nei prossimi 3 s; il
## margine cresce con la velocità di chiusura; se quel punto è quasi addosso il lato di fuga si sceglie in modo stabile
## (non cambia a ogni passo); si corregge anche la velocità; fra due quasi alla stessa quota uno va su e l'altro giù.
## Si chiama DOPO che l'intento è scritto, per ogni aereo del computer, contro tutti gli aerei vicini.
static func evita(a: Aereo, altri: Array[Aereo], apertura_a: float) -> float:
	var urgenza: float = 0.0
	var dv: float = 0.0
	var spinta: Vector3 = Vector3.ZERO
	for o: Aereo in altri:
		var r: Vector3 = a.pos - o.pos
		var d2: float = r.length_squared()
		if d2 > 250000.0:      # oltre 500 m in 3 s non si arriva: la prima domanda, scarta quasi tutti
			continue
		if o == a or o.a_terra or not (o.vivo or (o.danni != null and (o.danni as Danni).presente())):     # anche un relitto che cade si schiva
			continue
		var w: Vector3 = a.vel - o.vel
		var w2: float = w.length_squared()
		var t: float = clampf(-r.dot(w) / w2, 0.0, 3.0) if w2 > 1.0 else 0.0
		var c: Vector3 = r + w * t
		var d: float = c.length()
		var ora: float = sqrt(d2)
		var chiusura: float = -r.dot(w) / (ora if ora > 0.1 else 0.1)
		var base: float = maxf(apertura_a, apertura_di(o.tipo))
		# dal giocatore (imprevedibile) si sta più larghi
		var fisso: float = maxf(base * 1.8, 34.0) if o.giocatore else maxf(base * 1.6, 18.0)
		var sicura: float = fisso + clampf(chiusura, 0.0, 120.0) * 0.55
		if d >= sicura and ora >= fisso:
			continue
		var fuga: Vector3 = c
		var m: float = clampf(d / 8.0, 0.0, 1.0)
		if m < 1.0:
			var verso: float = 1.0 if a.id > o.id else -1.0
			var av: Vector3 = a.vel.normalized()
			var lat: Vector3 = av.cross(Vector3.UP).normalized() * verso + Vector3(0.0, 0.3 * verso, 0.0)
			if w2 > 1.0:
				lat -= w * (lat.dot(w) / w2)
			fuga = c.normalized() * m + lat.normalized() * (1.0 - m)
		fuga = fuga.normalized()
		if absf(fuga.y) < 0.4:
			fuga.y += 0.4 if a.id > o.id else -0.4
		var f: float = clampf((sicura - d) / sicura, 0.0, 1.0)
		if ora < fisso:
			# già troppo vicini: ci si allontana subito, qualunque sia il punto previsto
			f = maxf(f, clampf((fisso - ora) / fisso * 2.0, 0.0, 1.0))
			fuga = (fuga + r / maxf(ora, 0.1)).normalized()
		spinta += fuga * (9.0 * f)
		var lungo: float = r.dot(a.vel.normalized())
		dv += 18.0 * f * (1.0 if lungo > 3.0 else -1.0 if lungo < -3.0 else (1.0 if a.id > o.id else -1.0))
		urgenza = maxf(urgenza, f)
	if urgenza <= 0.0:
		return 0.0
	a.intento.dir = (a.intento.dir + spinta).normalized()
	a.intento.vel += clampf(dv, -24.0, 24.0)
	a.intento.virata_max = maxf(a.intento.virata_max, 1.0 + 0.9 * urgenza)
	if urgenza > 0.12:
		a.intento.bancata = NAN
		a.intento.ali_livellate = false
	return urgenza
