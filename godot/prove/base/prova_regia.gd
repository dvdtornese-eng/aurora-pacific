extends Prova
## La camera: l'aereo sta nel rettangolo sicuro su ogni schermo, la molla non dipende dai fotogrammi, l'orizzonte resta dritto in
## virata, lo spostamento dell'origine non si vede, la scossa non sposta l'aereo, i filmati finiscono e restituiscono la camera.

const SCHERMI: Dictionary[String, Vector2] = {
	"iPhone in piedi": Vector2(390, 844), "iPhone di lato": Vector2(844, 390), "iPad in piedi": Vector2(820, 1180),
	"iPad di lato": Vector2(1180, 820), "Mac": Vector2(1440, 900), "ultralargo": Vector2(2560, 1080),
}
## larghezza, altezza, lunghezza vere: dal caccia più piccolo al bombardiere più grande
const AEREI: Dictionary[String, Vector3] = {
	"F4F": Vector3(11.58, 3.6, 8.76), "F4U": Vector3(12.5, 4.5, 10.2), "A6M": Vector3(12.0, 3.05, 9.06), "TBF": Vector3(16.51, 4.7, 12.48),
	"B-25": Vector3(20.6, 5.0, 16.1), "G4M": Vector3(24.9, 6.0, 19.6), "PB4Y": Vector3(33.5, 5.5, 20.5),
}


func prova_aereo_nel_rettangolo_sicuro() -> void:
	var campo: float = tan(deg_to_rad(30.0))
	for s: String in SCHERMI:
		var sch: Vector2 = SCHERMI[s]
		for a: String in AEREI:
			var k: float = Inquadratura.allontana(AEREI[a], 82.0, 60.0, sch)
			var r: Rect2 = Inquadratura.proietta(Inquadratura.sagoma(AEREI[a]), Inquadratura.distanza(82.0) * k, Inquadratura.SOPRA * k, campo, sch.aspect())
			var largo: float = Inquadratura.LARGO_IN_PIEDI * 1.06 if sch.aspect() < 1.0 else Inquadratura.larghezza_sicura(sch) + 1e-3
			verifica(r.size.x > 0.1 and r.size.x <= largo, "%s, %s: largo %.2f, massimo %.2f" % [s, a, r.size.x, largo])
			verifica(r.position.y > 0.09 and r.end.y < 0.77, "%s, %s: dall'alto da %.2f a %.2f" % [s, a, r.position.y, r.end.y])
			# anche piano, appena staccati da terra, quando la camera gli sta più vicina
			var tabella: PackedFloat32Array = Inquadratura.per_velocita(AEREI[a], 60.0, sch)
			for vel: float in [30.0, 37.0, 45.0, 52.0, 60.0, 71.0, 82.0, 140.0]:
				var q: float = Inquadratura.quanto_a(tabella, vel)
				var v: Rect2 = Inquadratura.proietta(Inquadratura.sagoma(AEREI[a]), Inquadratura.distanza(vel) * q, Inquadratura.SOPRA * q, campo, sch.aspect())
				verifica(v.size.x > 0.05 and v.size.x <= largo * 1.02 and (sch.aspect() < 1.0 or v.end.y < 0.775),
						"%s, %s a %d m/s: largo %.2f, massimo %.2f, fino a %.2f" % [s, a, vel, v.size.x, largo, v.end.y])
			if a in ["F4F", "A6M"] and sch.aspect() > 1.0:
				vicino(k, 1.0, 1e-6, "%s: per i caccia la camera non si allontana (%s)" % [s, a])


func prova_molla_uguale_a_ogni_velocita_di_schermo() -> void:
	var fini: Array[Vector3] = []
	for fps: int in [30, 60, 120]:
		var x: Vector3 = Vector3(0, 0, 20)
		for i: int in fps:
			var t: float = float(i) / fps
			x = Inquadratura.insegui(x, Vector3(0, 0, -100.0 * t), Vector3(0, 0, -100.0 * (t + 1.0 / fps)), 10.5, 1.0 / fps)
		fini.append(x)
	vicino(fini[0].distance_to(fini[2]), 0.0, 0.01, "stesso posto a 30 e a 120 fps")
	vicino(fini[1].z, -100.0 + 100.0 / 10.5, 0.02, "resta indietro di velocità / rigidezza")


func prova_sopra_del_volo() -> void:
	# virata inclinata di 70 gradi, dieci secondi: il «sopra» della camera resta dritto
	var su: Vector3 = Vector3.UP
	var peggio: float = 0.0
	for i: int in 600:
		var avanti: Vector3 = Vector3.FORWARD.rotated(Vector3.UP, -0.4 * i / 60.0)
		su = Inquadratura.sopra_del_volo(su, avanti, Vector3.UP.rotated(avanti, deg_to_rad(70.0)), 1.0 / 60.0)
		peggio = maxf(peggio, su.angle_to(Vector3.UP))
	vicino(rad_to_deg(peggio), 0.0, 0.5, "in virata l'orizzonte resta dritto")
	# giro della morte in sei secondi: il «sopra» gira con l'aereo e non salta mai
	su = Vector3.UP
	var salto: float = 0.0
	var lontano: float = 0.0
	for i: int in 360:
		var g: Basis = Basis(Vector3.RIGHT, TAU * (i + 1) / 360.0)
		var prima: Vector3 = su
		su = Inquadratura.sopra_del_volo(su, g * Vector3.FORWARD, g * Vector3.UP, 1.0 / 60.0)
		salto = maxf(salto, prima.angle_to(su))
		lontano = maxf(lontano, su.angle_to(g * Vector3.UP))
	verifica(rad_to_deg(salto) < 4.0, "nel giro della morte la camera non salta (%.1f° in un fotogramma)" % rad_to_deg(salto))
	verifica(rad_to_deg(lontano) < 5.0, "nel giro della morte su resta su (scarto %.1f°)" % rad_to_deg(lontano))


## le regole di una partita come le legge la regia: i numeri del duello e l'interruttore delle sensazioni
class ConLente:
	extends PartitaFinta
	var duello: Dictionary = DatiAerei.leggi_json("res://dati/volo/duello.json")
	var regole: Dictionary = {}


## Un modello di gioco solo: il campo si stringe sul nemico in qualunque partita con le sensazioni accese
func prova_il_campo_si_stringe_sul_nemico_in_ogni_partita() -> void:
	for acceso: bool in [true, false]:
		var s: ScenaVolo = _scena(ConLente.new())
		var p: Partita = Sessione.partita
		p.set(&"regole", {"sensazioni": acceso})
		_avanza(s, 30)
		var largo: float = s.regia.camera.fov
		var lui: Aereo = p.aerei[1]
		lui.squadra = Mezzo.GIAPPONE
		lui.pos = p.giocatore.pos + p.giocatore.avanti() * 200.0
		_avanza(s, 90)
		if acceso:
			verifica(s.regia.camera.fov < largo - 5.0, "col nemico davanti il campo si stringe (%.0f da %.0f)" % [s.regia.camera.fov, largo])
		else:
			vicino(s.regia.camera.fov, largo, 0.01, "nelle partite in attesa resta com'era")
		Sessione.chiudi()
		s.queue_free()
		Mondo.metti_origine(Vector3.ZERO)


func _scena(partita: Partita = null) -> ScenaVolo:
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(s)
	Mondo.metti_origine(Vector3.ZERO)
	Sessione.inizia(partita if partita != null else PartitaFinta.new(), {}, 7, null)
	return s


func _avanza(s: ScenaVolo, fotogrammi_: int) -> void:
	for i: int in fotogrammi_:
		Sessione.un_passo()
		s._process(1.0 / 60.0)


## dov'è l'aereo visto dalla camera
func _visto(s: ScenaVolo) -> Vector3:
	return s.regia.camera.global_transform.affine_inverse() * s.regia.soggetto.global_position


func prova_origine_e_scossa_non_si_vedono() -> void:
	var s: ScenaVolo = _scena()
	_avanza(s, 60)
	var fermo: Vector3 = _visto(s)
	var peggio: float = 0.0
	var salti: Array[int] = [0]
	var conta: Callable = func(_d: Vector3) -> void: salti[0] += 1
	Mondo.origine_spostata.connect(conta)
	for i: int in 900:
		_avanza(s, 1)
		peggio = maxf(peggio, _visto(s).distance_to(fermo))
	Mondo.origine_spostata.disconnect(conta)
	verifica(salti[0] >= 2, "in 15 secondi a 180 m/s l'origine si è spostata (%d volte)" % salti[0])
	verifica(peggio < 0.05, "allo spostamento dell'origine l'aereo non si muove nell'inquadratura (%.3f m)" % peggio)
	var prima: Basis = s.regia.camera.global_basis
	s.regia.scuoti(1.0)
	var girata: float = 0.0
	peggio = 0.0
	for i: int in 60:
		_avanza(s, 1)
		peggio = maxf(peggio, _visto(s).distance_to(fermo))
		girata = maxf(girata, (prima.inverse() * s.regia.camera.global_basis).get_rotation_quaternion().get_angle())
	verifica(peggio < 0.06, "con la scossa l'aereo resta fermo sullo schermo (%.3f m)" % peggio)
	verifica(girata > 0.0005 and girata < 0.02, "la scossa si sente ma è leggera (%.4f rad)" % girata)
	Mondo.metti_origine(Vector3.ZERO)


## Davide, 25/12: «i colpi vanno a finire esattamente all'altezza del timone di coda, questo non mi piace»: vanno al centro del quadro,
## staccati dalla sagoma, e l'aereo sta un poco più in basso. Con quello che la camera fa in volo dritto, a ogni grandangolo del cursore
func prova_i_colpi_vanno_al_centro_staccati_dalla_coda() -> void:
	var peggio: float = 1.0
	for s: String in SCHERMI:
		var sch: Vector2 = SCHERMI[s]
		var casi: Array = []        # [gradi, (volte la distanza, volte l'altezza)]: la camera di prima e la vista vicina
		for scelto: float in [Regia.GRANDANGOLO_MIN, Regia.FOV[Regia.Vista.INSEGUI], Regia.GRANDANGOLO_MAX]:
			var g: float = Regia.campo_di(Regia.Vista.INSEGUI, sch, scelto)
			casi.append([g, Vector2.ONE * Inquadratura.arretra(Regia.CAMPO_MISURA, g)])
		var i: int = 1 if sch.x < sch.y else 0
		for g: float in [Regia.VISTA_MIN[i], Regia.VISTA_MAX[i], Regia.VISTA_DUELLO[i]]:
			casi.append([g, Inquadratura.stretta(Regia.CAMPO_MISURA, Regia.campo_di(Regia.Vista.INSEGUI, sch), g)])
		for caso: Array in casi:
			var gradi: float = caso[0]
			var scala: Vector2 = caso[1]
			var campo: float = tan(deg_to_rad(gradi) * 0.5)
			for a: String in AEREI:
				var k: float = Inquadratura.allontana(AEREI[a], 82.0, Regia.CAMPO_MISURA, sch)
				var lontana: float = Inquadratura.distanza(82.0) * k * scala.x
				var su: float = Inquadratura.SOPRA * k * scala.y
				var aereo: Rect2 = Inquadratura.proietta(Inquadratura.sagoma(AEREI[a]), lontana, su, campo, sch.aspect())
				var chi: String = "%s a %d gradi, %s" % [s, int(gradi), a]
				verifica(aereo.end.y < 0.78, "%s: l'aereo non scende sotto gli strumenti (%.3f)" % [chi, aereo.end.y])
				for d: float in [150.0, 300.0, 860.0]:
					var colpo: float = Inquadratura.proietta(PackedVector3Array([Vector3(0.0, 0.0, -d)]), lontana, su, campo, sch.aspect()).position.y
					verifica(absf(colpo - 0.5) < 0.05, "%s: a %d m il colpo arriva a metà schermo (%.3f)" % [chi, int(d), colpo])
					verifica(aereo.position.y - colpo > 0.025, "%s: a %d m il colpo sta sopra la coda (%.3f, coda %.3f)" % [chi, int(d), colpo, aereo.position.y])
					peggio = minf(peggio, aereo.position.y - colpo)
	nota("fra il punto d'arrivo dei colpi e la coda c'è almeno il %.1f%% dello schermo" % (peggio * 100.0))


## La vista vicina (dove il duello nuovo è acceso): di base il campo è stretto, si può solo allargare, nel duello si stringe ancora.
## L'aereo di chi gioca resta grande e al suo posto: è il mondo attorno a ingrandirsi
func prova_vista_vicina() -> void:
	var largo: Vector2 = Vector2(844, 390)
	var in_piedi: Vector2 = Vector2(390, 844)
	uguale(Regia.campo_vicino(largo, 56.0), 56.0, "base, schermo largo")
	uguale(Regia.campo_vicino(in_piedi, 56.0), 72.0, "base, telefono in piedi")
	uguale(Regia.campo_vicino(largo, 86.0), 86.0, "il massimo")
	uguale(Regia.campo_vicino(in_piedi, 86.0), 92.0, "il massimo in piedi")
	uguale(Regia.campo_vicino(largo, 20.0), 56.0, "non si stringe oltre la base")
	var salvava: bool = Impostazioni.salva_su_disco
	Impostazioni.salva_su_disco = false
	var scelta: float = Impostazioni.leggi("volo/vista")
	var schermo: Vector2 = radice.get_viewport().get_visible_rect().size
	var i: int = 1 if schermo.x < schermo.y else 0
	var visto: Dictionary[String, Array] = {}     # [aereo, punto d'arrivo dei colpi, nemico], ciascuno [altezza, grandezza]
	for caso: Array in [["prima", false, 1500.0, 56.0], ["vicina", true, 1500.0, 56.0], ["larga", true, 1500.0, 86.0],
			["duello di prima", false, 200.0, 56.0], ["duello", true, 200.0, 56.0]]:
		Impostazioni.scrivi("volo/vista", caso[3])
		var s: ScenaVolo = _scena(ConLente.new())
		var p: Partita = Sessione.partita
		p.set(&"regole", {"sensazioni": true, "duello_vivo": caso[1]})
		var lui: Aereo = p.aerei[1]
		lui.squadra = Mezzo.GIAPPONE
		lui.pos = p.giocatore.pos + p.giocatore.avanti() * float(caso[2])
		_avanza(s, 120)
		visto[caso[0]] = _tre_punti(s, lui.id)
		if caso[0] == "vicina":
			vicino(s.regia.camera.fov, Regia.campo_vicino(schermo, 56.0), 0.01, "di base il campo è quello stretto")
		elif caso[0] == "larga":
			vicino(s.regia.camera.fov, Regia.campo_vicino(schermo, 86.0), 0.01, "il cursore lo allarga")
		elif caso[0] == "duello":
			vicino(s.regia.camera.fov, Regia.VISTA_DUELLO[i], 0.01, "nel duello si stringe ancora")
		Sessione.chiudi()
		s.queue_free()
		Mondo.metti_origine(Vector3.ZERO)
	var prima: Array = visto["prima"]
	for quale: String in ["vicina", "larga", "duello"]:
		var v: Array = visto[quale]
		vicino(v[0][1] / prima[0][1], 1.0, 0.06, "%s: il proprio aereo resta grande uguale" % quale)
		vicino(v[0][0], prima[0][0], 0.04, "%s: e al suo posto" % quale)
		vicino(v[1][0], prima[1][0], 0.05, "%s: i colpi arrivano dove arrivavano" % quale)
	verifica(visto["vicina"][2][1] / prima[2][1] > 1.45, "il mondo attorno si ingrandisce (%.2f volte)" % (visto["vicina"][2][1] / prima[2][1]))
	var piu: float = visto["duello"][2][1] / visto["duello di prima"][2][1]
	verifica(piu > 1.15 and piu < 1.4, "nel duello il nemico si vede più grande di prima (%.2f volte)" % piu)
	Impostazioni.scrivi("volo/vista", scelta)
	Impostazioni.salva_su_disco = salvava


## Davide, 24/12: più grandangolo, per una cosa più da cinema, e chi gioca lo regola nelle Impostazioni, sempre dal lato largo. Il campo
## non si stringe mai, nemmeno sparando in coda a un nemico, e il proprio aereo resta grande quasi uguale: si vede più mondo attorno
func prova_il_campo_e_largo_e_si_regola() -> void:
	uguale(Regia.campo_di(Regia.Vista.INSEGUI, Vector2(844, 390)), 80.0, "telefono di lato e schermi larghi")
	uguale(Regia.campo_di(Regia.Vista.INSEGUI, Vector2(390, 844)), 86.0, "telefono in piedi")
	uguale(Regia.campo_di(Regia.Vista.INSEGUI, Vector2(844, 390), 40.0), Regia.GRANDANGOLO_MIN, "non si torna a una visuale stretta")
	uguale(Regia.campo_di(Regia.Vista.INSEGUI, Vector2(844, 390), 120.0), Regia.GRANDANGOLO_MAX, "né oltre il massimo")
	uguale(Regia.campo_di(Regia.Vista.CABINA, Vector2(844, 390), 80.0), Regia.FOV[Regia.Vista.CABINA], "vale solo da dietro")
	var salvava: bool = Impostazioni.salva_su_disco
	Impostazioni.salva_su_disco = false
	var prima_scelta: float = Impostazioni.leggi("volo/grandangolo")
	Impostazioni.scrivi("volo/grandangolo", 80.0)
	var s: ScenaVolo = _scena()
	_avanza(s, 30)
	var p: Partita = Sessione.partita
	var lui: Aereo = p.aerei[1]
	lui.squadra = Mezzo.GIAPPONE
	lui.pos = p.giocatore.pos + p.giocatore.avanti() * 150.0
	_avanza(s, 30)
	var schermo: Vector2 = radice.get_viewport().get_visible_rect().size
	vicino(s.regia.camera.fov, Regia.campo_di(Regia.Vista.INSEGUI, schermo, 80.0), 0.01, "in volo il campo è quello scelto")
	var prima: Array = _tre_punti(s, lui.id)
	p.giocatore.comandi.fuoco = true
	_avanza(s, 60)
	vicino(s.regia.camera.fov, Regia.campo_di(Regia.Vista.INSEGUI, schermo, 80.0), 0.01, "sparando in coda non si stringe")
	p.giocatore.comandi.fuoco = false
	Impostazioni.scrivi("volo/grandangolo", 86.0)
	_avanza(s, 60)
	vicino(s.regia.camera.fov, Regia.campo_di(Regia.Vista.INSEGUI, schermo, 86.0), 0.01, "il cursore allarga subito")
	var dopo: Array = _tre_punti(s, lui.id)
	vicino(dopo[0][1] / prima[0][1], 0.94, 0.06, "il proprio aereo resta grande quasi uguale")
	verifica(dopo[2][1] < prima[2][1], "e il nemico, col mondo, si allontana")
	Impostazioni.scrivi("volo/grandangolo", prima_scelta)
	Impostazioni.salva_su_disco = salvava
	Sessione.chiudi()
	Mondo.metti_origine(Vector3.ZERO)


## Virando l'orizzonte si inclina fino a 15 gradi e sparando la camera trema appena, uguale in ogni partita;
## l'aereo resta dov'è sullo schermo. Lo decidono le regole, non la modalità: nelle partite in attesa del suo ok niente
func prova_orizzonte_e_tremito_uguali_in_ogni_partita() -> void:
	for caso: Array in [[&"dogfight", true], [&"atollo", true], [&"libera", true], [&"dogfight", false]]:
		var acceso: bool = caso[1]
		var s: ScenaVolo = _scena(ConLente.new())
		var p: Partita = Sessione.partita
		p.missione = caso[0]
		p.set(&"regole", {"sensazioni": acceso})
		_avanza(s, 60)
		var fermo: Vector3 = _visto(s)
		vicino(_rollio(s), 0.0, 0.002, "in volo dritto l'orizzonte è dritto")
		var io: Aereo = p.giocatore
		var dritto: Quaternion = io.assetto
		io.assetto = Quaternion(io.avanti(), deg_to_rad(70.0)) * dritto      # ala destra giù
		_avanza(s, 120)
		vicino(_rollio(s), Inquadratura.PIEGA_MAX if acceso else 0.0, 0.005,
			"%s: virando a destra la camera si inclina %s" % [p.missione, "di 15 gradi" if acceso else "no, è in attesa"])
		verifica(_visto(s).distance_to(fermo) < 0.1, "e l'aereo resta al suo posto sullo schermo (%.3f m)" % _visto(s).distance_to(fermo))
		io.assetto = dritto
		_avanza(s, 120)
		vicino(_rollio(s), 0.0, 0.005, "tornati in piano torna dritta")
		var zitto: float = _girata(s, 60)
		io.comandi.fuoco = true
		var girata: float = 0.0
		var spostato: float = 0.0
		for i: int in 60:
			girata = maxf(girata, _girata(s, 1))
			spostato = maxf(spostato, _visto(s).distance_to(fermo))
		nota("la camera si muove di %.4f rad senza sparare e di %.4f sparando" % [zitto, girata])
		if acceso:
			verifica(girata > zitto + 0.0008 and girata < 0.008, "%s: sparando trema appena" % p.missione)
		else:
			verifica(girata < zitto + 0.0003, "%s in attesa: sparare non muove la camera" % p.missione)
		verifica(spostato < 0.06, "e l'aereo non si sposta (%.3f m)" % spostato)
		Sessione.chiudi()
		s.queue_free()
		Mondo.metti_origine(Vector3.ZERO)
	verifica(Inquadratura.piega(0.0) == 0.0 and absf(Inquadratura.piega(-1.0) - Inquadratura.PIEGA_MAX) < 1e-4, "mai oltre 15 gradi")


## Senza che chi gioca muova lo sguardo, la vista di inseguimento guarda dritto davanti all'aereo: in ogni direzione di volo, anche
## lontano dall'origine della scena e con un caccia di lato o sopra nel pieno di un duello
func prova_da_dietro_si_guarda_sempre_dritto() -> void:
	var s: ScenaVolo = (load("res://avvio/scena_volo.tscn") as PackedScene).instantiate() as ScenaVolo
	radice.add_child(s)
	Mondo.metti_origine(Vector3.ZERO)
	var b: Battaglia = Battaglia.new()
	Sessione.inizia(b, Modi.missione(&"atollo", {"aereo": "f6f", "seme": 1}), 1, null)
	_avanza(s, 60)
	var io: Aereo = b.giocatore
	var lui: Aereo = null
	for a: Aereo in b.aerei:
		if a.vivo and not a.a_terra and a.squadra != io.squadra and a.ruolo == &"caccia":
			lui = a
			break
	verifica(lui != null, "c'è un caccia nemico")
	var scarti: Array[Vector3] = [Vector3(180, 0, -60), Vector3(-180, 0, -60), Vector3(120, 90, -150), Vector3(0, 0, -150)]
	var peggio: float = 0.0
	for giro: int in 4:
		io.metti(io.pos, Vector3.FORWARD.rotated(Vector3.UP, giro * PI / 2.0), 90.0)
		(io.modello as VoloArcade).inizia(io)
		for i: int in 120:
			Sessione.un_passo()
			lui.pos = io.pos + io.assetto * scarti[giro]
			b.vicino.primo = lui.id
			s._process(1.0 / 60.0)
			if i < 90:
				continue
			var guarda: Vector3 = -s.regia.camera.global_basis.z * Vector3(1, 0, 1)
			peggio = maxf(peggio, rad_to_deg(guarda.angle_to(io.avanti() * Vector3(1, 0, 1))))
	verifica(peggio < 2.0, "la camera guarda dove va l'aereo (scarto %.1f°)" % peggio)
	Sessione.chiudi()
	s.queue_free()
	Mondo.metti_origine(Vector3.ZERO)


## di quanto al massimo si gira la camera da un fotogramma all'altro, rad
func _girata(s: ScenaVolo, fotogrammi_: int) -> float:
	var peggio: float = 0.0
	for i: int in fotogrammi_:
		var prima: Basis = s.regia.camera.global_basis
		_avanza(s, 1)
		peggio = maxf(peggio, (prima.inverse() * s.regia.camera.global_basis).get_rotation_quaternion().get_angle())
	return peggio


## di quanto è inclinata la camera (+ = come l'ala destra giù)
func _rollio(s: ScenaVolo) -> float:
	return asin(clampf(-s.regia.camera.global_basis.x.y, -1.0, 1.0))


## il proprio aereo, il mirino (un punto lontano davanti al muso) e il nemico, come li vede la camera
func _tre_punti(s: ScenaVolo, nemico: int) -> Array:
	var io: Node3D = s.regia.soggetto
	return [_sullo_schermo(s, io.global_position), _sullo_schermo(s, io.global_position - io.global_basis.z * 5000.0),
		_sullo_schermo(s, s.regia.viste[nemico].global_position)]


## di un punto della scena: a che altezza dello schermo cade (0 al centro, 1 sul bordo) e quanto ci appare grande una cosa lì
func _sullo_schermo(s: ScenaVolo, punto: Vector3) -> Array:
	var c: Camera3D = s.regia.camera
	var q: Vector3 = c.global_transform.affine_inverse() * punto
	var m: float = tan(deg_to_rad(c.fov) * 0.5)
	return [q.y / maxf(-q.z, 1e-3) / m, 1.0 / (maxf(-q.z, 1e-3) * m)]


func prova_tutte_le_viste() -> void:
	var s: ScenaVolo = _scena()
	for v: Regia.Vista in Regia.Vista.values():
		s.regia.metti_vista(v)
		_avanza(s, 3)
		var c: Camera3D = s.regia.camera
		verifica(c.global_transform.is_finite() and absf(c.global_basis.determinant() - 1.0) < 1e-3, "vista %s: camera valida" % Regia.Vista.find_key(v))
		var avanti: float = (-c.global_basis.z).dot(s.regia.soggetto.mezzo.avanti())
		if v in [Regia.Vista.INSEGUI, Regia.Vista.CABINA, Regia.Vista.DORSO, Regia.Vista.ALA, Regia.Vista.MUSO, Regia.Vista.CODA]:
			verifica(avanti > 0.95, "vista %s: guarda avanti (%.2f)" % [Regia.Vista.find_key(v), avanti])
	s.regia.metti_vista(Regia.Vista.INSEGUI)
	s.regia.guarda_dietro(true)
	_avanza(s, 2)
	verifica((-s.regia.camera.global_basis.z).dot(s.regia.soggetto.mezzo.avanti()) < -0.95, "guarda dietro")
	s.regia.guarda_dietro(false)
	for i: int in Regia.GIRO.size():
		s.regia.cambia_vista()
	uguale(s.regia.vista, Regia.Vista.INSEGUI, "il giro delle viste torna all'inizio")
	Mondo.metti_origine(Vector3.ZERO)


func _aereo(tipo: StringName) -> VistaAereo:
	var a: Aereo = Aereo.new()
	a.tipo = tipo
	a.metti(Vector3(0.0, 400.0, 0.0), Vector3.FORWARD, 110.0)
	var v: VistaAereo = VistaAereo.new()
	radice.add_child(v)
	v.prepara(a, load("res://profili/web.tres") as ProfiloGrafico)
	return v


## 22/12, Davide cambiando visuale: su otto aerei la cabina è dipinta e da dentro si vedeva attraverso il modello; sugli altri la testa
## del pilota stava davanti alla camera
func prova_visuale_dalla_cabina() -> void:
	var r: Regia = (load("res://regia/regia.tscn") as PackedScene).instantiate() as Regia
	radice.add_child(r)
	for id: String in DirAccess.get_directories_at("res://mezzi/aerei/"):
		var v: VistaAereo = _aereo(StringName(id))
		r.metti_vista(Regia.Vista.INSEGUI)
		r.inquadra(v)
		var trovata: bool = false
		for i: int in Regia.GIRO.size():
			r.cambia_vista()
			r.camera_di_gioco(1.0 / 60.0)
			if r.vista == Regia.Vista.CABINA:
				trovata = true
				verifica(v.pilota() != null and v.pilota().in_soggettiva, "%s: dalla cabina la testa del pilota deve sparire" % id)
			elif v.pilota() != null:
				verifica(not v.pilota().in_soggettiva, "%s: da fuori la testa del pilota deve esserci" % id)
		uguale(trovata, v.scheda.punti.has(&"occhi"), "%s: la visuale dalla cabina c'è solo con un abitacolo vero" % id)
		if not trovata:
			r.metti_vista(Regia.Vista.CABINA)
			verifica(r.vista != Regia.Vista.CABINA, "%s: la cabina non si può chiedere" % id)
		v.free()
	r.free()


func prova_filmato() -> void:
	var finestra: Window = radice.get_tree().root      # senza schermo nasce di 64 pixel: per la camera sarebbe un telefono minuscolo
	var prima: Vector2i = finestra.size
	finestra.size = Vector2i(1280, 720)
	var s: ScenaVolo = _scena()
	var f: Filmato = Filmato.da_dizionario({ "id": "prova", "battute": [{ "a": 0.5, "frase": "ciao" }, { "a": 1.5, "frase": "via" }], "inquadrature": [
		{ "dura": 1.0, "camera": "legata", "chi": "giocatore", "da": [14, 2, -6], "a": [11, 1, 2], "fov": [36, 32] },
		{ "dura": 9.0, "camera": "legata", "chi": "nemico_4", "da": [14, 2, -6] },
		{ "dura": 1.0, "camera": "ferma", "chi": "gregario_1", "davanti": 200, "lato": 18, "su": -5, "tempo": 0.5 },
	] })
	var frasi: Array[StringName] = []
	var visti: Array[int] = []
	f.battuta.connect(func(b: StringName) -> void: frasi.append(b))
	f.inquadratura.connect(func(n: int) -> void: visti.append(n))
	s.regia.proietta(f)
	_avanza(s, 90)
	verifica(s.regia.filmato != null, "a un secondo e mezzo il filmato va ancora")
	uguale(Engine.time_scale, 0.5, "la terza inquadratura è al rallentatore")
	_avanza(s, 60)
	verifica(s.regia.filmato == null, "il filmato è finito da solo")
	uguale(Engine.time_scale, 1.0, "il tempo torna normale")
	uguale(visti, [0, 1, 2] as Array[int], "le inquadrature in ordine (quella senza soggetto si salta)")
	uguale(frasi, [&"ciao", &"via"] as Array[StringName], "le battute al loro momento")
	verifica(_visto(s).length() < 25.0, "la camera è tornata dietro l'aereo")
	s.regia.proietta(Filmato.abbattimento(2, 1.0))
	_avanza(s, 5)
	s.regia.salta()
	uguale(Engine.time_scale, 1.0, "saltando si torna al tempo vero")
	verifica(not Filmato.errori({ "id": "x", "inquadrature": [{ "dura": 0.4, "camera": "legata", "chi": "giocatore", "da": [0, 0, 1], "boh": 1 }] }).is_empty(), "un filmato sbagliato si riconosce")
	finestra.size = prima
	Mondo.metti_origine(Vector3.ZERO)


## l'apertura di una missione finisce nella camera di gioco senza scatti, anche sull'iPad in piedi
func prova_arrivo_nella_camera_di_gioco() -> void:
	var finestra: Window = Engine.get_main_loop().root
	var prima: Vector2i = finestra.size
	for schermo: Vector2i in [Vector2i(844, 390), Vector2i(390, 844), Vector2i(820, 1180)]:
		finestra.size = schermo
		var s: ScenaVolo = _scena()
		s.regia.proietta(Filmato.da_dizionario({ "id": "prova", "inquadrature": [
			{ "dura": 1.5, "camera": "legata", "chi": "giocatore", "da": [5.5, 2.4, 9.5], "guarda": [0, 0, -30], "fov": [40, 40], "arrivo": "gioco" }] }))
		var passi: Array[float] = []
		var dove: Vector3 = Vector3.INF
		var finito: int = -1
		for i: int in 120:
			_avanza(s, 1)
			var ora: Vector3 = _visto(s)
			if dove.is_finite():
				passi.append(ora.distance_to(dove))
			dove = ora
			if s.regia.filmato == null and finito < 0:
				finito = i
		verifica(finito > 60 and finito < 110, "%s: il filmato è finito da solo (%d)" % [schermo, finito])
		var scatto: float = 0.0
		for i: int in range(finito - 2, mini(finito + 6, passi.size())):
			scatto = maxf(scatto, passi[i])
		verifica(scatto < 0.05, "%s: alla fine la camera non scatta (%.3f m in un fotogramma)" % [schermo, scatto])
		Sessione.chiudi()
	finestra.size = prima
	verifica(not Filmato.errori({ "id": "x", "inquadrature": [{ "dura": 2, "camera": "legata", "chi": "giocatore", "da": [0, 0, 1], "arrivo": "gioco" },
		{ "dura": 2, "camera": "legata", "chi": "giocatore", "da": [0, 0, 1] }] }).is_empty(), "«arrivo» solo nell'ultima inquadratura")
	Mondo.metti_origine(Vector3.ZERO)


func prova_ripresa_dell_abbattimento() -> void:
	var s: ScenaVolo = _scena()
	_avanza(s, 10)
	var e: Evento = Evento.new(Evento.Tipo.ABBATTUTO)
	e.chi = 2
	e.da = 3
	s.regia.evento(e)
	verifica(s.regia.filmato == null, "se abbatte un altro non si stacca")
	e.da = 1
	s.regia.evento(e)
	verifica(s.regia.filmato != null, "se abbatte il giocatore c'è la ripresa")
	verifica(not Sessione.comandi_fermi, "e intanto l'aereo si comanda ancora")
	_avanza(s, 60 * 3)
	verifica(s.regia.filmato == null and Engine.time_scale == 1.0, "dura poco")
	s.regia.evento(e)
	verifica(s.regia.filmato == null, "non due riprese di fila")
	Sessione.chiudi()
	Mondo.metti_origine(Vector3.ZERO)


## 29/12: nella Battaglia aperta il campo si stringe quando c'è un nemico davanti e vicino, e solo allora
func prova_nel_duello_il_nemico_si_vede_grande() -> void:
	var n: Dictionary = DatiAerei.leggi_json("res://dati/volo/duello.json")["lente"]
	var io: Aereo = Aereo.new()
	io.squadra = Mezzo.USA
	var lui: Aereo = Aereo.new()
	lui.squadra = Mezzo.GIAPPONE
	var tutti: Array[Aereo] = [io, lui]
	lui.pos = io.avanti() * 200.0
	verifica(Regia.nemico_davanti(io, tutti, false, n), "a 200 m davanti è duello")
	var in_mezzo: float = (float(n["entra_m"]) + float(n["esce_m"])) / 2.0
	lui.pos = io.avanti() * in_mezzo
	verifica(not Regia.nemico_davanti(io, tutti, false, n) and Regia.nemico_davanti(io, tutti, true, n), "a %.0f m non comincia, ma non si molla" % in_mezzo)
	lui.pos = io.avanti() * -200.0
	verifica(not Regia.nemico_davanti(io, tutti, true, n), "alle spalle no")
	verifica(float(n["campo"]) < Regia.GRANDANGOLO_MIN, "e il campo del duello è più stretto di ogni grandangolo")
