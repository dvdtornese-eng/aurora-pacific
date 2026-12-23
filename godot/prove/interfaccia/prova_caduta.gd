extends "res://prove/nucleo/base_battaglia.gd"
## Il mirino di caduta dice la verità: si molla davvero nella battaglia vera, da tanti posti, e si guarda dove si finisce.
## Poi il disegno: mai sotto gli strumenti, niente senza carico o senza un nemico da colpire.

const Caduta := preload("res://interfaccia/hud/caduta.gd")
const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const FintaVolo := preload("res://prove/interfaccia/finta_volo.gd")


func _nave(classe: String, rotta: float, nodi: float) -> Dictionary:
	return {"id": "x", "tipo": "kongomaru", "classe": classe, "parte": "giappone", "pos": [0, 0, 6000], "rotta": rotta, "nodi": nodi,
		"compito": {"tipo": "naviga", "schiva_m": 0}}


func _pronta(classe: String, rotta: float, nodi: float, carico: StringName, difficolta: String = "medio") -> Battaglia:
	var m: Dictionary = _missione([], {"navi": [_nave(classe, rotta, nodi)]})
	m["difficolta"] = difficolta
	var b: Battaglia = _apri(m)
	_vola(b, 0.1)
	b.carica(b.giocatore, carico)
	return b


func _metti(b: Battaglia, dove: Vector3, v: Vector3) -> void:
	b.giocatore.pos = dove
	b.giocatore.vel = v
	b.giocatore.assetto = Basis.looking_at(v.normalized(), Vector3.UP).get_rotation_quaternion()


func _molla_adesso(b: Battaglia) -> void:
	b._molla(b.giocatore, &"giocatore", null, b.velocita_di_sgancio())
	# l'aereo non serve più: che voli via senza finire addosso a niente
	_metti(b, Vector3(0.0, 4000.0, -9000.0), Vector3(0.0, 0.0, -100.0))


func _primo(e: Array[Evento], tipo: Evento.Tipo) -> Evento:
	for x: Evento in e:
		if x.tipo == tipo:
			return x
	return null


## in piano e in picchiata, su navi ferme e in corsa, da posti giusti e sbagliati: acceso = colpita, spento = mancata
func prova_la_bomba_cade_dove_dice() -> void:
	var a_segno: int = 0
	var fuori: int = 0
	for classe: String in ["portaerei", "cacciatorpediniere"]:
		for v: Vector3 in [Vector3(0, 0, 95), Vector3(60, -90, 60), Vector3(0, -120, 45)]:
			for scarto: Vector2 in [Vector2(0, 0), Vector2(9, 30), Vector2(-35, 0), Vector2(20, -110), Vector2(-70, 60)]:
				var b: Battaglia = _pronta(classe, 50.0, 24.0, &"bomba_1000")
				var n: Nave = b.per_nave[&"x"]
				var t: float = Ordigno.tempo_di_caduta(750.0, v.y)
				_metti(b, n.pos + n.vel * t - Vector3(v.x, 0.0, v.z) * t + Vector3(scarto.x, 750.0 + n.ponte(), scarto.y), v)
				var r: Caduta.Previsione = Caduta.prevedi(b)
				var come: String = "%s, velocità %s, fuori di %s" % [classe, v, scarto]
				verifica(r != null and not r.siluro, "il mirino c'è: " + come)
				if r == null:
					continue
				_molla_adesso(b)
				var e: Array[Evento] = _vola(b, t + 1.5)
				uguale(_quanti(e, Evento.Tipo.NAVE_COLPITA), 1 if r.preso == n else 0, "ciò che dice succede: " + come)
				var scoppio: Evento = _primo(e, Evento.Tipo.SCOPPIO_BOMBA)
				verifica(scoppio != null, "scoppia: " + come)
				if scoppio != null:
					var sbaglia: float = Compiti.piano(scoppio.pos, r.punto)
					verifica(sbaglia < 12.0, "il segno è dove cade (%.1f m): %s" % [sbaglia, come])
				a_segno += int(r.preso != null)
				fuori += int(r.preso == null)
	nota("bombe: %d date per a segno, %d per mancate" % [a_segno, fuori])
	verifica(a_segno >= 8 and fuori >= 8, "provati tutti e due i casi")


## mollata quella che basta, il mirino si spegne su quella nave: se no si butta la seconda (op7-s2, 22/12). Se ne servono due resta acceso
func prova_non_si_butta_la_seconda_bomba() -> void:
	for resiste: int in [1, 2]:
		var b: Battaglia = _pronta("trasporto", 50.0, 8.0, &"bombe_500_500")
		var n: Nave = b.per_nave[&"x"]
		n.resiste = resiste
		var v: Vector3 = Vector3(0.0, 0.0, 95.0)
		var t: float = Ordigno.tempo_di_caduta(750.0, v.y)
		var dove: Vector3 = n.pos + n.vel * t - v * t + Vector3(0.0, 750.0 + n.ponte(), 0.0)
		_metti(b, dove, v)
		var r: Caduta.Previsione = Caduta.prevedi(b)
		verifica(r != null and r.preso == n, "sopra la nave il mirino è acceso (resiste %d)" % resiste)
		b._molla(b.giocatore, &"giocatore", null, b.velocita_di_sgancio())
		_metti(b, dove, v)
		r = Caduta.prevedi(b)
		uguale(r != null and r.preso == n, resiste == 2, "con la prima in aria, resiste %d" % resiste)


## sopra le colline il segno sta sul terreno, non sul mare che c'è sotto
func prova_la_bomba_sul_terreno() -> void:
	var m: Dictionary = _missione([], {"navi": [_nave("trasporto", 0.0, 0.0)]})
	m["ambiente"] = TERRA.merged({"mappa": "oahu"}, true)
	var b: Battaglia = _apri(m)
	var alti: int = 0
	for i: int in 200:
		var x: float = -9000.0 + 1300.0 * (i % 15)
		var z: float = -9000.0 + 1300.0 * floorf(i / 15.0)
		if b.mondo.quota_suolo(x, z) < 60.0 or alti >= 6:
			continue
		alti += 1
		b.per_nave[&"x"].pos = Vector3(x + 2500.0, 0.0, z)
		b.carica(b.giocatore, &"bomba_1000")
		_metti(b, Vector3(x, b.mondo.quota_suolo(x, z) + 700.0, z), Vector3(20.0, -110.0, -30.0))
		var r: Caduta.Previsione = Caduta.prevedi(b)
		verifica(r != null, "il mirino c'è")
		if r == null:
			continue
		_molla_adesso(b)
		var scoppio: Evento = _primo(_vola(b, 9.0), Evento.Tipo.SCOPPIO_BOMBA)
		verifica(scoppio != null and scoppio.pos.distance_to(r.punto) < 15.0, "sul terreno a %.0f m, il segno a %.0f" % [scoppio.pos.y if scoppio != null else -1.0, r.punto.y])
	verifica(alti >= 4, "trovate le colline (%d)" % alti)


## un bersaglio a terra: acceso quando la bomba cade entro il suo raggio
func prova_la_bomba_su_un_bersaglio_a_terra() -> void:
	for scarto: float in [0.0, 45.0, 160.0]:
		var b: Battaglia = _apri(_missione([], {"bersagli": [{"id": "deposito", "tipo": "hangar", "parte": "giappone", "pos": [0, 5000],
			"raggio_m": 50, "bombe_per_cadere": 1, "brucia": "medio"}]}))
		var x: Installazione = b.installazioni.values()[0]
		b.carica(b.giocatore, &"bomba_1000")
		_metti(b, x.pos + Vector3(scarto, 600.0, -90.0 * Ordigno.tempo_di_caduta(600.0, 0.0)), Vector3(0.0, 0.0, 90.0))
		var r: Caduta.Previsione = Caduta.prevedi(b)
		_molla_adesso(b)
		_vola(b, 13.0)
		uguale(r.preso == x, x.colpi > 0, "a %.0f m dal centro" % scarto)


## il siluro: acceso = scoppia sulla nave, croce = si rompe o non è innescato, spento = passa oltre
func prova_il_siluro_corre_dove_dice() -> void:
	var visti: Dictionary[String, int] = {"a segno": 0, "passa oltre": 0, "croce": 0}
	# [distanza, quota, velocità, sbaglio in gradi, rotta della nave, nodi]
	for c: Array in [[900, 25, 60, 0, 90, 18], [900, 25, 60, 9, 90, 18], [600, 40, 80, 0, 60, 24], [600, 40, 80, -14, 60, 24], [1100, 30, 55, 0, 0, 12],
			[1100, 30, 55, 7, 90, 0], [700, 90, 60, 0, 90, 18], [700, 30, 110, 0, 90, 18], [150, 20, 60, 0, 90, 5], [800, 45, 85, 2, 120, 15]]:
		var b: Battaglia = _pronta("trasporto", c[4], c[5], &"siluro_mk13")
		var n: Nave = b.per_nave[&"x"]
		# si mira al punto d'incontro, poi si sbaglia di tanti gradi
		var da: Vector3 = n.pos + Vector3(0.0, c[1], -float(c[0]) - 60.0 * sqrt(c[1] / 4.9))
		var v: Vector3 = Vector3(0.0, 0.0, c[2])
		for giro: int in 6:
			_metti(b, da, v)
			var q: Caduta.Previsione = Caduta.prevedi(b)
			if q != null and q.incontro.is_finite():
				v = Vector3(q.incontro.x - da.x, 0.0, q.incontro.z - da.z).normalized() * float(c[2])
		_metti(b, da, v.rotated(Vector3.UP, deg_to_rad(c[3])))
		var r: Caduta.Previsione = Caduta.prevedi(b)
		verifica(r != null and r.siluro and r.incontro.is_finite(), "il mirino c'è %s" % [c])
		if r == null:
			continue
		_molla_adesso(b)
		var preso: Evento = _primo(_vola(b, 85.0), Evento.Tipo.SILURO_A_SEGNO)
		uguale(preso != null and preso.forza > 0.0, r.preso == n, "ciò che dice succede %s" % [c])
		visti["a segno" if r.preso != null else ("passa oltre" if r.buono else "croce")] += 1
	nota("siluri: %s" % visti)
	verifica(visti["a segno"] >= 3 and visti["passa oltre"] >= 2 and visti["croce"] >= 3, "provati tutti i casi")


## una nave che sta virando: il segno pieno conta la virata. Difetto di op10-m3 su iPad: acceso puntando la prua, e in quaranta secondi
## la nave aveva girato di trenta gradi e il siluro le passava davanti
func prova_il_siluro_contro_chi_vira() -> void:
	var giusti: int = 0
	var accesi: int = 0
	var dritti: int = 0                       # quanti ne avrebbe sbagliati guardando solo dove va adesso
	for verso: float in [-60.0, 60.0]:
		for lontano: float in [500.0, 800.0]:
			for sbaglio: float in [-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0]:
				var b: Battaglia = _pronta("corazzata", 60.0, 9.0, &"siluro_mk13")
				var n: Nave = b.per_nave[&"x"]
				n.rotta_ordinata = deg_to_rad(60.0 + verso)
				_vola(b, 9.0)                       # il timone è girato, la nave comincia a voltarsi
				var da: Vector3 = Vector3(n.pos.x, 40.0, n.pos.z - lontano - 170.0)
				var v: Vector3 = Vector3(0.0, 0.0, 80.0)
				for giro: int in 6:
					_metti(b, da, v)
					var q: Caduta.Previsione = Caduta.prevedi(b)
					v = Vector3(q.incontro.x - da.x, 0.0, q.incontro.z - da.z).normalized() * 80.0
				_metti(b, da, v.rotated(Vector3.UP, deg_to_rad(sbaglio)))
				var r: Caduta.Previsione = Caduta.prevedi(b)
				var timone: float = n.timone
				n.timone = 0.0
				var dritto: bool = Caduta.prevedi(b).preso == n
				n.timone = timone
				_molla_adesso(b)
				var preso: Evento = _primo(_vola(b, 85.0), Evento.Tipo.SILURO_A_SEGNO)
				var colpita: bool = preso != null and preso.forza > 0.0
				accesi += int(r.preso == n)
				giusti += int((r.preso == n) == colpita)
				dritti += int(dritto == colpita)
				if sbaglio == 0.0:
					verifica(colpita and r.preso == n, "puntando al centro della porta si prende chi vira (%.0f gradi, %.0f m)" % [verso, lontano])
	nota("contro chi vira: %d accesi, %d detti giusti su 28 (guardando solo dove va adesso: %d)" % [accesi, giusti, dritti])
	verifica(accesi >= 8 and giusti >= 26 and giusti > dritti, "il segno conta la virata")


# ---------------------------------------------------------------- lo schermo

class Bombardiere extends FintaVolo:
	var carico: StringName = &"bomba_500"
	var alto: float = 900.0
	var su: Vector3 = Vector3(0, 0, -900)

	func prepara(dati: Dictionary, s: int) -> void:
		zeri.clear()
		quota_partenza = alto
		super.prepara(dati, s)
		giocatore.carico_rimasto = 1
		giocatore.appeso = carico
		navi[0].classe = &"trasporto"
		navi[0].pos = Vector3(su.x, 0.0, su.z)


func prova_il_segno_sullo_schermo() -> void:
	for formato: String in Banco.FORMATI:
		# in piano a 900 m il punto è molto sotto il muso: sta sul bordo, mai sotto uno strumento
		var b: Banco = Banco.new(radice, formato, Bombardiere.new())
		b.passi(2)
		var c: Caduta = b.hud.caduta
		verifica(c.ora != null and b.hud.area.has_point(c._p), "%s: il segno è sullo schermo (%s)" % [formato, c._p])
		verifica(not b.hud.segni.coperto(Rect2(c._p, Vector2.ZERO).grow(Caduta.RAGGIO)), formato + ": non è sotto uno strumento")
		# in picchiata è davanti al muso
		var io: Aereo = b.partita.giocatore
		var giu: Vector3 = Vector3(0.0, -0.8, -0.6)
		io.metti(io.pos, giu, 130.0)
		b.camera.global_basis = Basis.looking_at(giu, Vector3.UP)
		b.ui.fotogramma(1.0 / 60.0)
		verifica(c.ora != null and not c._bordo and c._p.distance_to(c.dim() / 2.0) < c.dim().length() * 0.3, "%s: in picchiata sta davanti (%s)" % [formato, c._p])
		# il tasto si accende insieme al segno
		b.partita.navi[0].pos = Vector3(c.ora.punto.x, 0.0, c.ora.punto.z)
		b.ui.fotogramma(1.0 / 60.0)
		verifica(c.a_segno and b.hud.pulsanti[&"sgancio"].acceso, formato + ": sopra la nave si accendono segno e tasto")
		io.carico_rimasto = 0
		b.ui.fotogramma(1.0 / 60.0)
		verifica(c.ora == null and not b.hud.pulsanti[&"sgancio"].acceso, formato + ": senza carico non c'è niente")
		b.smonta()


func prova_quando_non_serve_non_c_e() -> void:
	var p: Bombardiere = Bombardiere.new()
	var b: Banco = Banco.new(radice, "iphone-di-lato", p)
	b.passi(1)
	verifica(b.hud.caduta.ora != null, "con una nave nemica vicina c'è")
	p.navi[0].pos.z = -9000.0
	b.ui.fotogramma(1.0 / 60.0)
	verifica(b.hud.caduta.ora == null, "lontano da tutto no")
	p.navi[0].pos.z = -900.0
	p.navi[0].squadra = Mezzo.USA
	b.ui.fotogramma(1.0 / 60.0)
	verifica(b.hud.caduta.ora == null, "su una nave amica no")
	b.smonta()


func prova_il_siluro_sullo_schermo() -> void:
	for formato: String in Banco.FORMATI:
		var p: Bombardiere = Bombardiere.new()
		p.carico = &"siluro_mk13"
		p.alto = 40.0
		p.su = Vector3(0, 0, -1100)
		var b: Banco = Banco.new(radice, formato, p)
		p.giocatore.metti(p.giocatore.pos, Vector3(0, 0, -1), 70.0)
		b.ui.fotogramma(1.0 / 60.0)
		var c: Caduta = b.hud.caduta
		verifica(c.ora != null and c._porta.size() == 2, formato + ": linea e porta ci sono")
		if c.ora != null:
			verifica(c.a_segno, formato + ": dritto sulla nave ferma si accende")
			verifica(c._fine.x > c._porta[0].x and c._fine.x < c._porta[1].x, formato + ": acceso = la linea sta dentro la porta")
			verifica(c._fine.y < c._p.y and Rect2(Vector2.ZERO, c.dim()).has_point(c._fine), "%s: la linea va in avanti (%s → %s)" % [formato, c._p, c._fine])
		b.smonta()


## con più navi davanti il siluro mira a quella segnata dalla missione; e contro chi sa schivare si accende solo da vicino:
## da lontano la nave gira, e il segno pieno sarebbe una bugia (trovato in op9-m2 col pollice finto: sganciava a due chilometri e mezzo)
func prova_il_siluro_sceglie_e_aspetta() -> void:
	for schiva: float in [0.0, 700.0]:
		for lontano: float in [700.0, 1800.0]:
			var m: Dictionary = _missione([], {"navi": [_nave("corazzata", 0.0, 0.0), _nave("cacciatorpediniere", 0.0, 0.0)]})
			m["navi"][1]["id"] = "y"
			m["navi"][1]["pos"] = [180, 0, -300]
			for n: Dictionary in m["navi"]:
				n["rotta"] = 90
				n["nodi"] = 0
				n["compito"] = {"tipo": "naviga", "schiva_m": schiva}
			var b: Battaglia = _apri(m)
			b.carica(b.giocatore, &"siluro_mk13")
			var x: Nave = b.per_nave[&"x"]
			var y: Nave = b.per_nave[&"y"]
			_metti(b, x.pos + Vector3(0.0, 30.0, -lontano), Vector3(0.0, 0.0, 80.0))
			var r: Caduta.Previsione = Caduta.prevedi(b, PackedInt32Array([x.id]))
			var come: String = "schiva %.0f, da %.0f m" % [schiva, lontano]
			verifica(r != null and r.incontro.distance_to(x.pos) < 30.0, "mira a quella segnata, " + come)
			uguale(r.preso == x, schiva == 0.0 or lontano < 1000.0, "acceso, " + come)
			_metti(b, y.pos + Vector3(0.0, 30.0, -lontano), Vector3(0.0, 0.0, 80.0))
			r = Caduta.prevedi(b, PackedInt32Array([x.id]))
			verifica(r != null and r.preso != y, "sulla linea c'è un'altra nave, non quella segnata: non si accende per lei, " + come)
			_metti(b, y.pos + Vector3(0.0, 30.0, -lontano), Vector3(0.0, 0.0, 80.0))
			r = Caduta.prevedi(b)
			verifica(r != null and r.incontro.distance_to(y.pos) < 30.0, "senza una nave segnata, quella sulla linea, " + come)
			# la missione destina il siluro alla corazzata: davanti al caccia la linea c'è, il segno pieno no; e finché il segno è
			# altrove il mirino non c'è proprio
			b.storia.dati["obiettivi"] = [{"id": "siluro", "segna": [{"cosa": "x", "col_carico": true, "dopo": "piu_tardi"}]}]
			verifica(Caduta.prevedi(b) == null, "niente mirino prima del momento, " + come)
			b.per_nave[&"x"].pos.x += 4000.0
			r = Caduta.prevedi(b, PackedInt32Array([x.id]))
			verifica(r != null and r.preso == null, "spento davanti a una nave che non è il bersaglio, " + come)
			b.storia.dati["obiettivi"][0]["segna"].append({"cosa": "*nave", "col_carico": true})
			uguale(Caduta.prevedi(b).preso == y, schiva == 0.0 or lontano < 1000.0, "con «*nave» va bene anche il caccia, " + come)
			b.storia.dati["obiettivi"][0]["segna"].pop_back()
			_metti(b, x.pos + Vector3(0.0, 30.0, -lontano), Vector3(0.0, 0.0, 80.0))
			uguale(Caduta.prevedi(b, PackedInt32Array([x.id])).preso == x, schiva == 0.0 or lontano < 1000.0, "davanti al bersaglio si accende, " + come)
