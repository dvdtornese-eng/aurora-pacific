extends Prova
## I segni con molti nemici (riquadri solo a chi conta, niente oltre la portata, niente sotto i pulsanti), l'immagine
## unica dell'HUD (in volo non si ridisegna), la quota sul suolo. Le chiamate di disegno si contano solo in una finestra
## vera: strumenti/interfaccia/misura_hud.tscn -- --prova.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")
const Minimappa := preload("res://interfaccia/hud/minimappa.gd")
const Pezzo := preload("res://interfaccia/hud/pezzo.gd")

const BOMBA: int = 200
const BATTERIA: int = 201
const INSTALLAZIONE: int = 300
const LONTANO: int = 302
const NAVE: int = 100


## molti nemici davanti, due che attaccano, e le cose di `altri` che non vanno segnate come aerei
class Schieramento extends "res://prove/interfaccia/finta_volo.gd":
	var attaccanti: PackedInt32Array = []

	func prepara(dati: Dictionary, s: int) -> void:
		for i: int in 30:
			zeri.append(Vector3((i % 6) * 130.0 - 320.0, (i % 5) * 50.0 - 100.0, 500.0 + (i % 7) * 320.0))
		super.prepara(dati, s)
		for dove: Vector3 in [Vector3(90, 20, -700), Vector3(-120, -10, -900)]:
			var a: Aereo = aggiungi(&"a6m", Mezzo.GIAPPONE, giocatore.pos + dove, 110.0)
			a.metti(a.pos, Vector3(-dove.x, -dove.y, -dove.z).normalized(), 110.0)
			a.intento.bersaglio = giocatore.id
			attaccanti.append(a.id)
		_altro(Ordigno.new(), 200, Vector3(40, -60, -600))
		_altro(Batteria.new(), 201, Vector3(-550, -200, -900))
		_altro(Installazione.new(), 300, Vector3(700, -300, -1500))
		var l: Aereo = aggiungi(&"a6m", Mezzo.GIAPPONE, giocatore.pos + Vector3(-300, 100, -4200), 110.0)
		l.id = 302

	func _altro(m: Mezzo, id: int, dove: Vector3) -> void:
		m.id = id
		m.squadra = Mezzo.GIAPPONE
		m.pos = giocatore.pos + dove
		altri.append(m)


## nemici sparsi su tutto lo schermo: i segni devono capitare anche dove stanno gli strumenti
class Tappeto extends "res://prove/interfaccia/finta_volo.gd":
	func prepara(dati: Dictionary, s: int) -> void:
		zeri.clear()
		for i: int in 17:
			for j: int in 13:
				zeri.append(Vector3((i - 8) * 75.0, (j - 6) * 60.0, 500.0))
		super.prepara(dati, s)


func _rifai_segni(b: Banco, obiettivi: PackedInt32Array, difesi: PackedInt32Array = []) -> void:
	b.hud.segni.obiettivi = obiettivi
	b.hud.segni.difesi = difesi
	b.hud.segni.aggiorna(b.partita, b.camera, null, b.hud.area, 1.0 / 60.0)


static func _del(b: Banco, id: int, specie: int = -1) -> RefCounted:
	for i: int in b.hud.segni.quanti:
		var s: RefCounted = b.hud.segni.segni[i]
		if s.id == id and (specie < 0 or s.specie == specie):
			return s
	return null


## che cosa non va nei segni rispetto alle regole
static func _violazioni(b: Banco) -> PackedStringArray:
	var male: PackedStringArray = []
	var interi: int = 0
	var segni: Node = b.hud.segni
	for i: int in segni.quanti:
		var s: RefCounted = segni.segni[i]
		if s.specie == Segni.Specie.MIRA:
			continue
		if s.specie == Segni.Specie.RIQUADRO:
			interi += 1
			# la distanza manca solo se la scrive un riquadro lì accanto, e due scritte non stanno mai vicine
			var accanto: bool = false
			for j: int in segni.quanti:
				var t: RefCounted = segni.segni[j]
				accanto = accanto or (j != i and t.specie == Segni.Specie.RIQUADRO and t.scritta and t.p.distance_to(s.p) < Segni.VICINE)
			if s.scritta == accanto:
				male.append("riquadro %d %s" % [s.id, "con la distanza addosso a un'altra" if accanto else "senza distanza"])
		elif s.scritta:
			male.append("il segno piccolo %d ha la distanza" % s.id)
		if s.id == BOMBA or (s.id == BATTERIA and s.specie != Segni.Specie.BARRA):
			male.append("segnata una bomba o una batteria (%d)" % s.id)
		if s.id == INSTALLAZIONE and s.specie != Segni.Specie.BARRA and not segni.difesi.has(s.id):
			male.append("segnata un'installazione che non si difende")
		var piccolo: bool = s.specie == Segni.Specie.PUNTO or s.specie == Segni.Specie.AMICO
		if piccolo and s.dist > Segni.PORTATA_SEGNI and not segni.obiettivi.has(s.id):
			male.append("segno %d a %.0f m" % [s.id, s.dist])
	if interi > Segni.INTERI:
		male.append("%d riquadri interi" % interi)
	return male


func _schieramento(formato: String = "mac") -> Banco:
	var b: Banco = Banco.new(radice, formato, Schieramento.new())
	b.passi()
	return b


func prova_riquadri_solo_a_chi_conta() -> void:
	var b: Banco = _schieramento()
	_rifai_segni(b, [NAVE])
	var p: Schieramento = b.partita as Schieramento
	for d: String in _violazioni(b):
		verifica(false, d)
	for id: int in p.attaccanti:
		verifica(_del(b, id, Segni.Specie.RIQUADRO) != null, "chi attacca ha il riquadro (%d)" % id)
	verifica(b.hud.segni.bersaglio >= 0 and _del(b, b.hud.segni.bersaglio, Segni.Specie.RIQUADRO) != null, "il bersaglio ha il riquadro")
	verifica(_del(b, NAVE, Segni.Specie.RIQUADRO) != null, "la nave obiettivo ha il riquadro anche a 5 km")
	verifica(_del(b, LONTANO) == null, "un nemico qualunque a 4 km non si segna")
	verifica(_del(b, BOMBA) == null, "le bombe non si segnano")
	for id: int in [BATTERIA, INSTALLAZIONE]:
		verifica(_del(b, id) != null and _del(b, id).specie == Segni.Specie.BARRA, "cose a terra: niente sagoma, la sola barretta (%d)" % id)
	var piccoli: int = 0
	for i: int in b.hud.segni.quanti:
		piccoli += 1 if b.hud.segni.segni[i].specie == Segni.Specie.PUNTO else 0
	verifica(piccoli >= 10, "gli altri nemici hanno il segnetto (%d)" % piccoli)
	_rifai_segni(b, [], [INSTALLAZIONE])
	verifica(_del(b, INSTALLAZIONE) != null, "un'installazione da difendere si segna")
	verifica(_del(b, NAVE) == null, "nave oltre la portata, non più obiettivo: niente")
	# chi smette di puntare addosso perde il riquadro
	var via: Aereo = p.aerei[p.attaccanti[1] - 1]
	via.metti(via.pos, Vector3(0, 0, -1), 110.0)
	verifica(not Segni.mi_attacca(via, p.giocatore), "chi si allontana non sta attaccando")
	b.smonta()


## sul telefono e sul tablet pochi segni, e nessuno addosso agli aerei (Davide, 22/12: «troppo caos dentro lo schermo»)
## Davide, 25/12: navi, mezzi, cannoni, edifici e aerei mostrano tutti quanto gli resta
func prova_la_barra_della_salute_su_tutto() -> void:
	for formato: String in ["mac", "iphone-di-lato"]:
		var b: Banco = _schieramento(formato)
		var p: Partita = b.partita
		var bordo: Batteria = Batteria.new()        # la contraerea di una nave: risponde la barra della nave
		bordo.id = 301
		bordo.squadra = Mezzo.GIAPPONE
		bordo.a_bordo = Nave.new()
		bordo.pos = p.giocatore.pos + Vector3(60, -200, -900)
		p.altri.append(bordo)
		_rifai_segni(b, [])
		verifica(_del(b, 301) == null, "%s: la batteria di bordo non ha una barra sua" % formato)
		var terra: RefCounted = _del(b, INSTALLAZIONE, Segni.Specie.BARRA)
		verifica(terra != null and terra.vita == 1.0 and terra.colore == TemaUI.nemico(), "%s: ciò che sta a terra ha la barra piena, rossa se nemico" % formato)
		for i: int in b.hud.segni.quanti:
			var s: RefCounted = b.hud.segni.segni[i]
			if s.specie in [Segni.Specie.RIQUADRO, Segni.Specie.PUNTO, Segni.Specie.AMICO, Segni.Specie.BARRA]:
				verifica(s.vita >= 0.0, "%s: il segno %d sa quanto gli resta" % [formato, s.id])
		# ciò che sta dietro il mio aereo non gli scrive addosso la barretta; spostato di lato ce l'ha
		var occhio: Vector3 = b.camera.global_position + p.giocatore.pos - Mondo.in_scena(p.giocatore.pos)
		var dietro: Installazione = Installazione.new()
		dietro.id = 302
		dietro.squadra = Mezzo.GIAPPONE
		# la barretta si disegna sopra il suo posto: è lei, non il posto, a dover stare fuori dalle ali
		var sotto: Vector2 = b.hud.segni._schermo(b.camera, Mondo.in_scena(p.giocatore.pos)) + Vector2.DOWN * (Segni.MARCA + 5.0)
		dietro.pos = occhio + b.camera.project_ray_normal(sotto * b.hud.segni.k) * 700.0
		p.altri.append(dietro)
		_rifai_segni(b, [])
		verifica(_del(b, 302) == null, "%s: sul mio aereo niente barretta di terra" % formato)
		dietro.pos.x += 600.0
		_rifai_segni(b, [])
		verifica(_del(b, 302, Segni.Specie.BARRA) != null, "%s: di lato la barretta torna" % formato)
		b.smonta()


func prova_col_tocco_pochi_segni() -> void:
	for formato: String in ["iphone-di-lato", "iphone-in-piedi", "ipad-di-lato"]:
		var b: Banco = _schieramento(formato)
		_rifai_segni(b, [NAVE])
		for d: String in _violazioni(b):
			verifica(false, "%s: %s" % [formato, d])
		var conto: Dictionary[int, int] = {}
		for i: int in b.hud.segni.quanti:
			var s: RefCounted = b.hud.segni.segni[i]
			conto[s.specie] = conto.get(s.specie, 0) + 1
			if s.specie == Segni.Specie.RIQUADRO:
				verifica(s.nave or s.alta < 20.0, "%s: accanto al riquadro solo la distanza" % formato)
			var suo: Mezzo = b.partita.aerei[s.id - 1] if s.id > 0 and s.id <= b.partita.aerei.size() else null
			if s.specie == Segni.Specie.PUNTO and suo != null:
				var qui: Vector2 = b.hud.segni._schermo(b.camera, Mondo.in_scena(suo.pos))
				verifica(s.p.distance_to(qui) < 0.5, "%s: il segnetto, vuoto in mezzo, sta attorno all'aereo" % formato)
		verifica(_del(b, NAVE, Segni.Specie.RIQUADRO) != null, "%s: la nave da colpire ha il riquadro" % formato)
		for caso: Array in [[Segni.Specie.RIQUADRO, 3], [Segni.Specie.PUNTO, 4], [Segni.Specie.AMICO, 2], [Segni.Specie.FRECCIA, 1], [Segni.Specie.OBIETTIVO_FUORI, 1]]:
			verifica(conto.get(caso[0], 0) <= caso[1], "%s: %d segni di specie %d, al massimo %d" % [formato, conto.get(caso[0], 0), caso[0], caso[1]])
		b.smonta()


## col tocco la freccia dell'obiettivo c'è solo quando non se ne vede nessuno: se uno è davanti, gli altri non hanno la freccia
func prova_la_freccia_solo_se_non_si_vede_niente() -> void:
	for formato: String in ["iphone-di-lato", "iphone-in-piedi", "mac"]:
		var b: Banco = _schieramento(formato)
		var dietro: Aereo = (b.partita as Schieramento).aggiungi(&"g4m", Mezzo.GIAPPONE, b.partita.giocatore.pos + Vector3(200, 0, 1500), 90.0)
		_rifai_segni(b, [dietro.id])
		verifica(_del(b, dietro.id, Segni.Specie.OBIETTIVO_FUORI) != null, "%s: tutti fuori vista, c'è la freccia" % formato)
		_rifai_segni(b, [NAVE, dietro.id])
		uguale(_del(b, dietro.id, Segni.Specie.OBIETTIVO_FUORI) != null, formato == "mac", "%s: la nave si vede già" % formato)
		b.smonta()


class ConRegole extends "res://prove/interfaccia/finta_volo.gd":
	var regole: Dictionary = {}


## L'avversario non si perde: uscito dallo schermo, la freccia resta su di lui anche se un altro nemico è più
## vicino; nelle partite in attesa del suo ok va al più vicino, come prima
func prova_la_freccia_resta_sull_avversario() -> void:
	for acceso: bool in [true, false]:
		var vuota: ConRegole = ConRegole.new()         # solo i due che contano: nessun altro nemico gli passa sul muso
		vuota.zeri = []
		var b: Banco = Banco.new(radice, "iphone-di-lato", vuota)
		b.passi()
		var p: ConRegole = b.partita as ConRegole
		p.regole = {"sensazioni": acceso}
		var io: Aereo = p.giocatore
		var lui: Aereo = p.aggiungi(&"a6m", Mezzo.GIAPPONE, io.pos + Vector3(0, 0, -150), 110.0)
		_rifai_segni(b, [])
		uguale(b.hud.segni.preda, lui.id, "chi sta sul muso è l'avversario")
		lui.pos = io.pos + Vector3(300, 0, 900)         # passa alle spalle, e un altro gli si mette in mezzo
		var altro: Aereo = p.aggiungi(&"a6m", Mezzo.GIAPPONE, io.pos + Vector3(-200, 0, 300), 110.0)
		_rifai_segni(b, [])
		uguale(_del(b, lui.id, Segni.Specie.FRECCIA) != null, acceso, "sensazioni %s: la freccia sull'avversario" % acceso)
		uguale(_del(b, altro.id, Segni.Specie.FRECCIA) != null, not acceso, "sensazioni %s: la freccia sul più vicino" % acceso)
		b.smonta()


## Davide, 24/12: «il nemico ha i rombi rossi e la salute del nemico non la mettere verde, mettila rossa, mentre quella amica la metti
## blu». Il colore del segno è anche quello della sua barra; fuori vista l'indicatore dell'obiettivo ha lo stesso colore
func prova_rosso_i_nemici_blu_gli_amici() -> void:
	for formato: String in ["iphone-di-lato", "mac"]:
		for loro: bool in [true, false]:
			var b: Banco = _schieramento(formato)
			var dietro: Aereo = (b.partita as Schieramento).aggiungi(&"g4m" if loro else &"b17", Mezzo.GIAPPONE if loro else Mezzo.USA,
				b.partita.giocatore.pos + Vector3(200, 0, 1500), 90.0)
			_rifai_segni(b, [dietro.id])
			var s: RefCounted = _del(b, dietro.id, Segni.Specie.OBIETTIVO_FUORI)
			verifica(s != null and s.colore == (TemaUI.nemico() if loro else TemaUI.amico()), "%s: fuori vista, %s" % [formato, "rosso" if loro else "blu"])
			b.smonta()


## Davide, 24/12: «quando l'aereo è lontano, io non vedo l'aereo, vedo solo il rombo rosso e sembra che sto giocando contro un rombo»,
## «il rombo deve essere sempre della stessa dimensione, così come il quadrato». Una misura sola a ogni distanza, piccola e a fili sottili,
## attorno all'aereo
func prova_segni_di_una_misura_sola() -> void:
	for formato: String in ["iphone-di-lato", "iphone-in-piedi", "mac"]:
		for loro: bool in [true, false]:
			var b: Banco = Banco.new(radice, formato, Deserto.new())
			b.passi()
			var p: Partita = b.partita
			var m: Aereo = Aereo.new()
			m.id = 302
			m.tipo = &"a6m" if loro else &"f6f"
			m.squadra = Mezzo.GIAPPONE if loro else Mezzo.USA
			p.aerei.append(m)
			var chi: String = "%s, %s" % [formato, "nemico" if loro else "amico"]
			for d: float in [20.0, 500.0, 1500.0, 2900.0]:
				m.pos = p.giocatore.pos + p.giocatore.avanti() * d
				_rifai_segni(b, [m.id] if loro else ([] as PackedInt32Array))
				var segno: RefCounted = _del(b, m.id)
				if d > Segni.DA_VICINO:
					verifica(segno != null, "%s: a %.0f m il segno c'è" % [chi, d])
				if segno != null:
					uguale(segno.lato, Segni.MARCA * 2.0, "%s: a %.0f m la stessa misura" % [chi, d])
			b.smonta()
	verifica(Segni.MARCA * 2.0 <= 20.0 and Segni.FILO <= 0.7 and Segni.FILO_FORTE <= 1.1 and Segni.MIRINO <= 1.0, "segni piccoli e sottili")
	verifica(Segni.VELO >= 0.6 and Segni.VELO <= 0.75 and Segni.VELO_ALONE <= 0.16 and Segni.VELO_OMBRA <= 0.12, "e trasparenti, ma trovabili sul mare (Davide, 25/12)")


## l'aereo che si insegue si deve vedere: sotto i 400 m niente riquadro, frecce o distanza, resta dove mirare
func prova_da_vicino_il_bersaglio_e_scoperto() -> void:
	for formato: String in ["iphone-di-lato", "mac"]:
		var b: Banco = _schieramento(formato)
		var p: Schieramento = b.partita as Schieramento
		for a: Aereo in p.aerei:
			a.vivo = a == p.giocatore
		var lui: Aereo = p.aerei[p.attaccanti[0] - 1]
		lui.vivo = true
		for lontano: float in [600.0, 250.0]:
			lui.metti(p.giocatore.pos + Vector3(0, 0, -lontano), Vector3(0, 0, -1), 110.0)
			_rifai_segni(b, [lui.id])
			uguale(b.hud.segni.bersaglio, lui.id, "%s a %d m: è lui il bersaglio" % [formato, lontano])
			verifica(_del(b, lui.id, Segni.Specie.ANTICIPO) != null, "%s a %d m: il punto dove mirare c'è" % [formato, lontano])
			# la sagoma sottile resta sempre, con la barra di quanto gli resta; addosso niente scritte e più leggera (Davide, 23/12)
			var suo: RefCounted = _del(b, lui.id, Segni.Specie.RIQUADRO)
			verifica(suo != null, "%s a %d m: la sua sagoma c'è" % [formato, lontano])
			vicino(suo.vita, lui.salute, 0.001, "%s a %d m: la barra dice quanto gli resta" % [formato, lontano])
			if lontano <= Segni.DA_VICINO:
				verifica(not suo.scritta and suo.alfa < 1.0, "%s a %d m: senza scritte e più leggera" % [formato, lontano])
			uguale(_del(b, lui.id, Segni.Specie.OBIETTIVO) != null, lontano > Segni.DA_VICINO, "%s a %d m: segno di obiettivo" % [formato, lontano])
			verifica(_del(b, lui.id, Segni.Specie.PUNTO) == null, "%s a %d m: nemmeno un segnetto" % [formato, lontano])
		b.smonta()


## quando un colpo del giocatore entra i trattini scattano attorno al collimatore, rossi se l'aereo va giù; dei colpi altrui niente
func prova_il_segno_del_colpo() -> void:
	var b: Banco = _schieramento("iphone-di-lato")
	var io: int = b.partita.giocatore.id
	var segni: Node = b.hud.segni
	for caso: Array in [[Evento.Tipo.COLPO_AEREO, 5, 9, 0.0, false], [Evento.Tipo.COLPO_AEREO, io, 5, 0.0, false], [Evento.Tipo.COLPO_AEREO, 5, io, Segni.DURA_COLPO, false],
			[Evento.Tipo.ABBATTUTO, 5, io, Segni.DURA_ABBATTUTO, true], [Evento.Tipo.COLPO_NAVE, NAVE, io, Segni.DURA_COLPO, false]]:
		segni.azzera()
		var e: Evento = Evento.new(caso[0])
		e.chi = caso[1]
		e.da = caso[2]
		b.hud.evento(e)
		uguale([segni._colpo, segni._colpo > 0.0 and segni._abbattuto], [caso[3], caso[4]], "evento %d, colpito %d da %d" % [caso[0], caso[1], caso[2]])
	segni.a_segno(true)
	segni.a_segno(false)
	verifica(segni._abbattuto, "un altro colpo non copre il segno dell'abbattimento")
	b.passi()
	await fotogrammi(2)
	b.passi(40)
	uguale(segni._colpo, 0.0, "e si spegne da solo")
	b.smonta()


## un nemico non ancora riconosciuto ha il segno degli amici, o nessuno, e non si conta; riconosciuto, torna nemico
## le frecce non finiscono sotto la frase della radio, da qualunque parte venga il nemico
func prova_le_frecce_scansano_la_radio() -> void:
	for formato: String in ["iphone-in-piedi", "iphone-di-lato", "ipad-in-piedi", "mac-quadrato"]:
		var b: Banco = _schieramento(formato)
		b.hud.radio.di("Zeros diving out of the sun, break left, break left, they are right behind you!")
		b.passi()
		var segni: Node = b.hud.segni
		verifica(segni.striscia.has_area(), "%s: la frase si vede" % formato)
		for i: int in 36:
			var p: Vector2 = segni._sul_bordo(i * TAU / 36.0, b.hud.area)
			verifica(not segni.striscia.grow(12.0).has_point(p), "%s: freccia a %d gradi sotto la radio" % [formato, i * 10])
		b.smonta()


## Midway, 22/12: ventiquattro bombardieri in formazione a tre chilometri erano un mucchio di segni uno sull'altro
class Stormo extends "res://prove/interfaccia/finta_volo.gd":
	func prepara(dati: Dictionary, s: int) -> void:
		zeri.clear()
		for i: int in 24:
			zeri.append(Vector3((i % 8) * 35.0 - 120.0, (i / 8) * 12.0, 2700.0 + (i % 3) * 40.0))
		super.prepara(dati, s)


func prova_i_segni_lontani_non_si_ammucchiano() -> void:
	for formato: String in ["mac", "mac-quadrato", "iphone-di-lato"]:
		var b: Banco = Banco.new(radice, formato, Stormo.new())
		b.passi()
		var nemici: PackedInt32Array = []
		for a: Aereo in b.partita.aerei:
			if a.squadra != b.partita.giocatore.squadra:
				nemici.append(a.id)
		_rifai_segni(b, nemici)
		var visti: Array = []
		var interi: int = 0
		for i: int in b.hud.segni.quanti:
			var s: RefCounted = b.hud.segni.segni[i]
			if s.specie == Segni.Specie.PUNTO:
				for t: Vector2 in visti:
					verifica(t.distance_to(s.p) >= Segni.AMMUCCHIATI, "%s: due segni a %.0f punti" % [formato, t.distance_to(s.p)])
				visti.append(s.p)
			elif s.specie == Segni.Specie.RIQUADRO:        # quello che si traguarda (R12) vale per i vicini
				interi += 1
		var conto: int = visti.size() + interi
		verifica(conto >= 1 and conto < 24, "%s: la formazione si vede con %d segni, non con 24" % [formato, conto])
		b.smonta()


func prova_un_nemico_non_riconosciuto() -> void:
	var b: Banco = _schieramento()
	var p: Schieramento = b.partita as Schieramento
	for a: Aereo in p.aerei:
		a.vivo = a == p.giocatore
	var finto: Aereo = p.aerei[p.attaccanti[0] - 1]
	finto.vivo = true
	finto.visto_come = &"amico"
	_rifai_segni(b, [])
	verifica(_del(b, finto.id, Segni.Specie.AMICO) != null, "creduto amico: il segno degli amici")
	uguale(b.hud.segni.bersaglio, -1, "e il collimatore non lo prende di mira")
	verifica(b.hud.obiettivi.quadro(p, {}, false).is_empty(), "e non si conta fra i nemici")
	finto.visto_come = &"niente"
	_rifai_segni(b, [finto.id])
	verifica(_del(b, finto.id) == null, "mai visto: nessun segno, nemmeno se è l'obiettivo")
	finto.visto_come = &""
	_rifai_segni(b, [])
	verifica(_del(b, finto.id, Segni.Specie.RIQUADRO) != null, "riconosciuto: il riquadro dei nemici")
	uguale(b.hud.obiettivi.quadro(p, {}, false)[1], "1", "e adesso si conta")
	b.smonta()


## chi non si sa di chi è ha un puntino chiaro e un anello chiaro sulla carta, che sia dei nostri o no: si scopre solo guardandolo
func prova_chi_non_si_sa_di_chi_e() -> void:
	var b: Banco = _schieramento()
	var p: Schieramento = b.partita as Schieramento
	for a: Aereo in p.aerei:
		a.vivo = a == p.giocatore
	var lui: Aereo = p.aerei[p.attaccanti[0] - 1]
	lui.vivo = true
	for parte: int in [Mezzo.USA, Mezzo.GIAPPONE]:
		lui.squadra = parte
		lui.visto_come = &"ignoto"
		_rifai_segni(b, [])
		var s: RefCounted = _del(b, lui.id)
		verifica(s != null and s.specie == Segni.Specie.PUNTO and s.colore == Segni.CREMA, "un puntino chiaro, uguale per le due parti: né rosso né blu, né giallo")
		if s != null:
			var qui: Vector2 = b.hud.segni._schermo(b.camera, Mondo.in_scena(lui.pos))
			verifica(s.p.y < qui.y - 10.0 and absf(s.p.x - qui.x) < 1.0, "il segno sta sopra e non lo copre: %s, l'aereo %s" % [s.p, qui])
		# la missione dice di andare a vedere chi è: da lontano c'è l'anello con la distanza, da vicino resta solo il puntino
		var dove: Vector3 = lui.pos
		for lontano: bool in [false, true]:
			lui.pos = dove if not lontano else p.giocatore.pos + (dove - p.giocatore.pos).normalized() * (Segni.PORTATA_SEGNI + 900.0)
			b.hud.segni.luoghi = [lui.pos]
			_rifai_segni(b, [])
			uguale(_del(b, Segni.PRIMO_LUOGO, Segni.Specie.LUOGO) != null, lontano, "l'anello dove andare: %s" % ("c'è" if lontano else "non copre l'aereo"))
		lui.pos = dove
		b.hud.segni.luoghi = []
		uguale(b.hud.segni.bersaglio, -1, "il collimatore non lo prende di mira")
		verifica(b.hud.obiettivi.quadro(p, {}, false).is_empty(), "e non si conta fra i nemici")
		b.hud._carta_nautica(p, p.giocatore)
		uguale(_sulla_carta(b), [Minimappa.IGNOTO], "sulla carta è l'anello di chi non si sa")
		lui.visto_come = &""
		_rifai_segni(b, [])
		verifica(_del(b, lui.id, Segni.Specie.AMICO if parte == p.giocatore.squadra else Segni.Specie.RIQUADRO) != null, "riconosciuto: il segno della sua parte")
		b.hud._carta_nautica(p, p.giocatore)
		uguale(_sulla_carta(b), [Minimappa.AMICO if parte == p.giocatore.squadra else Minimappa.NEMICO], "e il segno giusto sulla carta")
	b.smonta()


## che specie di aerei ci sono sulla carta
static func _sulla_carta(b: Banco) -> Array[int]:
	var r: Array[int] = []
	for v: Vector3 in b.hud.carta.contatti:
		if int(v.z) < Minimappa.DI_CHI:
			r.append(int(v.z))
	return r


## guasti voluti: il controllo delle regole deve accorgersene
func prova_il_controllo_dei_segni_vede_i_guasti() -> void:
	var b: Banco = _schieramento()
	_rifai_segni(b, [NAVE])
	uguale(_violazioni(b).size(), 0, "di partenza è a posto")
	var cambiati: int = 0
	for i: int in b.hud.segni.quanti:
		var s: RefCounted = b.hud.segni.segni[i]
		if s.specie == Segni.Specie.PUNTO and cambiati < 4:
			s.specie = Segni.Specie.RIQUADRO
			s.scritta = false
			cambiati += 1
	verifica(str(_violazioni(b)).contains("riquadri interi"), "riquadri di troppo: visti")
	for i: int in b.hud.segni.quanti:
		b.hud.segni.segni[i].scritta = b.hud.segni.segni[i].specie == Segni.Specie.RIQUADRO
	verifica(str(_violazioni(b)).contains("addosso"), "due distanze una sull'altra: viste")
	for i: int in b.hud.segni.quanti:
		b.hud.segni.segni[i].scritta = false
	verifica(str(_violazioni(b)).contains("senza distanza"), "un riquadro senza distanza: visto")
	_rifai_segni(b, [NAVE])
	b.hud.segni.segni[0].id = BOMBA
	uguale(_violazioni(b).size(), 1, "una bomba segnata: vista")
	b.smonta()


## un riquadro finito sotto uno strumento si attenua, un segnetto sparisce, le frecce lo scansano, la distanza non ci va
func prova_niente_segni_sotto_i_pulsanti() -> void:
	for formato: String in Banco.FORMATI:
		var b: Banco = Banco.new(radice, formato, Tappeto.new())
		var segni: Node = b.hud.segni
		segni.pochi = false         # col tocco sarebbero quattro: qui se ne vuole uno in ogni punto dello schermo
		b.passi(2)
		var sotto: int = 0
		for i: int in segni.quanti:
			var s: RefCounted = segni.segni[i]
			if s.specie == Segni.Specie.MIRA or s.specie == Segni.Specie.ANTICIPO:
				continue
			var r: Rect2 = Segni.ingombro(s)
			if s.specie == Segni.Specie.FRECCIA or s.specie == Segni.Specie.OBIETTIVO_FUORI:
				r = Rect2(s.p, Vector2.ZERO).grow(26.0)      # la freccia più grande è di 20 punti: ne restano 6 dal tasto
				verifica(not segni.coperto(r), "%s: una freccia tocca uno strumento" % formato)
			elif segni.coperto(r):
				sotto += 1
				verifica(s.alfa <= Segni.SOTTO_HUD + 0.001, "%s: segno pieno sotto uno strumento (%.2f)" % [formato, s.alfa])
			if s.specie == Segni.Specie.RIQUADRO and s.scritta:
				verifica(s.alfa_scritta == 1.0 or s.alfa_scritta == 0.0, "%s: una targhetta o si legge o non c'è" % formato)
			if s.specie == Segni.Specie.RIQUADRO and s.alfa_scritta == 1.0:
				var t: Rect2 = Rect2(s.p.x + s.dove.x - Segni.LARGA_SCRITTA / 2.0, s.p.y + s.dove.y, Segni.LARGA_SCRITTA, s.alta)
				verifica(not segni.coperto(t), "%s: distanza sopra uno strumento" % formato)
		verifica(sotto > 0, "%s: il tappeto di nemici arriva sotto gli strumenti (%d)" % [formato, sotto])
		b.smonta()


## Una freccia sotto il pollice che tiene la leva non la vede nessuno (foto di op2-m2, op2-m3 e op2-s1, 22/12)
func prova_niente_frecce_sotto_il_pollice() -> void:
	for formato: String in ["iphone-di-lato", "iphone-in-piedi", "ipad-in-piedi", "ipad-di-lato"]:
		var b: Banco = Banco.new(radice, formato, Tappeto.new())
		b.passi(2)
		var segni: Node = b.hud.segni
		for centro: Vector2 in [Vector2(0.15, 0.72), Vector2(0.22, 0.6), Vector2(0.28, 0.8)]:
			segni.pollice = Rect2(segni.dim() * centro, Vector2.ZERO).grow(64.0)
			var sotto: int = 0
			for i: int in 72:
				sotto += int(segni._sul_bordo(TAU * i / 72.0, b.hud.area).distance_to(segni.pollice.get_center()) < 64.0)
			uguale(sotto, 0, "%s, pollice in %s: frecce sotto il pollice" % [formato, centro])
		segni.pollice = Rect2()
		b.smonta()


## in volo l'immagine dell'HUD non si rifà, i pulsanti fermi non si ridisegnano e nessun pezzo si disegna due volte
func prova_immagine_fatta_una_volta_e_pochi_ridisegni() -> void:
	var b: Banco = _schieramento("iphone-di-lato")
	b.hud.segni.pochi = false       # il caso più caro
	await fotogrammi(3)
	var disegni: Dictionary = {}
	for c: Node in b.hud.get_children():
		if c is CanvasItem:
			(c as CanvasItem).draw.connect(func() -> void: disegni[c] = int(disegni.get(c, 0)) + 1)
	var cotture: int = b.hud.tela.cotture
	var figure: int = b.hud.tela._figure.size()
	const GIRI: int = 40
	for i: int in GIRI:
		b.passi()
		await fotogrammi(1)
	var somma: int = 0
	for c: Node in disegni:
		somma += int(disegni[c])
		verifica(int(disegni[c]) <= GIRI + 1, "%s si disegna più di una volta a fotogramma" % c.name)
	for nome: StringName in b.hud.pulsanti:
		verifica(int(disegni.get(b.hud.pulsanti[nome], 0)) <= 1, "il pulsante fermo %s si ridisegna" % nome)
	nota("ridisegni per fotogramma: %.1f; pezzi dell'HUD: %d; figure nell'immagine: %d (%d×%d)" % [float(somma) / GIRI,
			b.hud.elementi().size(), figure, b.hud.tela.size.x, b.hud.tela.size.y])
	verifica(somma <= GIRI * 8, "troppi ridisegni per fotogramma: %.1f" % (float(somma) / GIRI))
	# quello che cambia in volo è già tutto nell'immagine: tasti premuti, carico che parte, strumenti rotti, allarmi
	var io: Aereo = b.partita.giocatore
	io.menomazioni.portanza_dx = 0.4
	io.vel.y = -40.0
	for nome: StringName in b.hud.pulsanti:
		b.hud.pulsanti[nome].premuto = true
	for s: StringName in HudVolo.STRUMENTI:
		var e: Evento = Evento.new(Evento.Tipo.STRUMENTO)
		e.nome = s
		e.forza = 0.0
		b.ui.evento(e)
	for i: int in 10:
		b.passi()
		await fotogrammi(1)
	uguale(b.hud.tela.cotture, cotture, "l'immagine non si rifà in volo (figure da %d a %d)" % [figure, b.hud.tela._figure.size()])
	# un cambio di lingua sì
	Traduzioni.imposta("de")
	b.passi()
	await fotogrammi(2)
	verifica(b.hud.tela.cotture > cotture, "con un'altra lingua l'immagine si rifà")
	Traduzioni.imposta("it")
	b.smonta()


func prova_quota_sul_suolo_e_numeri_grandi_a_volo_radente() -> void:
	var b: Banco = Banco.new(radice, "iphone-di-lato")
	b.passi()
	uguale(b.hud.quota.valore, 1200, "sul mare: quota sul mare")
	verifica(not b.hud.radente and not b.hud.quota.radente, "in alto i numeri sono normali")
	b.hud._suolo_m = 1150.0       # sopra terra: la missione dice a che quota sta il suolo
	b.passi()
	uguale(b.hud.quota.valore, 50, "sopra terra: altezza dal suolo")
	verifica(b.hud.radente and b.hud.quota.radente and b.hud.kmh.radente, "a volo radente velocità e quota grandi")
	b.hud._suolo_m = 1085.0
	b.passi()
	verifica(b.hud.radente, "a 115 m restano grandi (non sfarfallano)")
	b.hud._suolo_m = 1000.0
	b.passi()
	verifica(not b.hud.radente and not b.hud.kmh.radente, "a 200 m tornano normali")
	b.smonta()


## direttiva R12: qualunque cosa si traguardi ha il suo segno, anche lontana e anche se la missione non la nomina; forma e colore dicono
## da che parte sta (Davide, 23/12: gli avversari hanno il rombo, gli amici il quadrato blu), la barretta quanto le resta
func prova_cio_che_si_traguarda_ha_il_suo_segno() -> void:
	for formato: String in ["iphone-di-lato", "iphone-in-piedi", "mac"]:
		for loro: bool in [true, false]:
			var b: Banco = Banco.new(radice, formato, Deserto.new())
			b.passi()
			var p: Partita = b.partita
			var io: Aereo = p.giocatore
			var squadra: int = Mezzo.GIAPPONE if loro else Mezzo.USA
			var dove: Vector3 = io.pos + io.avanti() * 3500.0
			var nave: Nave = Nave.new()
			nave.id = 300
			nave.tipo = &"fletcher"
			nave.squadra = squadra
			nave.integrita = 0.4
			var terra: Installazione = Installazione.new()
			terra.id = 301
			terra.squadra = squadra
			terra.bombe_per_cadere = 4
			terra.colpi = 3
			var aereo: Aereo = Aereo.new()
			aereo.id = 302
			aereo.tipo = &"a6m"
			aereo.squadra = squadra
			aereo.salute = 0.7
			for caso: Array in [[aereo, p.aerei, "aereo", 0.7], [nave, p.navi, "nave", 0.4], [terra, p.altri, "a terra", 0.25]]:
				var m: Mezzo = caso[0]
				var lista: Array = caso[1]
				m.pos = dove
				lista.append(m)
				_rifai_segni(b, [])
				var suo: RefCounted = null
				for i: int in b.hud.segni.quanti:
					if b.hud.segni.segni[i].id == m.id:
						suo = b.hud.segni.segni[i]
				var chi: String = "%s, %s %s" % [formato, "nemico" if loro else "nostro", caso[2]]
				verifica(suo != null, "%s: a 3,5 km il segno c'è" % chi)
				if suo != null:
					uguale(suo.forma, Segni.Forma.ROMBO if loro else Segni.Forma.QUADRATO, "%s: rombo gli avversari, quadrato gli amici" % chi)
					uguale(suo.colore, TemaUI.nemico() if loro else TemaUI.amico(), "%s: il colore dice chi è" % chi)
					vicino(suo.vita, caso[3], 0.001, "%s: la barra" % chi)
					verifica(suo.specie == Segni.Specie.RIQUADRO or suo.grande, "%s: sagoma intera" % chi)
				if loro:        # lo stesso, quando la missione dice di colpirlo: ancora rosso, col secondo rombo
					_rifai_segni(b, [m.id])
					for i: int in b.hud.segni.quanti:
						var t: RefCounted = b.hud.segni.segni[i]
						if t.id == m.id:
							uguale([t.forma, t.colore, t.da_colpire], [Segni.Forma.ROMBO, TemaUI.nemico(), true], "%s da colpire: doppio rombo rosso" % chi)
				else:
					_rifai_segni(b, [])
				m.visto_come = &"ignoto"
				_rifai_segni(b, [])
				for i: int in b.hud.segni.quanti:
					var t: RefCounted = b.hud.segni.segni[i]
					if t.id == m.id:
						uguale(t.forma, Segni.Forma.CERCHIO, "%s non riconosciuto: né rombo né quadrato" % chi)
				m.visto_come = &""
				lista.erase(m)
			b.smonta()


## solo chi gioca: ciò che si vede sullo schermo ce lo mette la prova
class Deserto extends "res://prove/interfaccia/finta_volo.gd":
	func prepara(dati: Dictionary, s: int) -> void:
		zeri.clear()
		gregari = 0
		con_nave = false
		super.prepara(dati, s)


## Davide, 24/12: il mirino non promette più di ciò che fa l'aiuto minimo. Si fa rosso solo col muso davvero sull'anticipo; avere un nemico nel cerchio
## non lo cambia
func prova_il_mirino_si_accende_solo_sull_anticipo() -> void:
	var b: Banco = Banco.new(radice, "iphone-di-lato")
	b.passi()
	var segni: Node = b.hud.segni
	var io: Aereo = b.partita.giocatore
	var lui: Aereo = null
	for a: Aereo in b.partita.aerei:
		if a != io and a.squadra != io.squadra and lui == null:
			lui = a
	lui.pos = io.pos + io.avanti() * 500.0
	b.inquadra()
	var qui: Vector3 = Mondo.in_scena(io.pos)
	var sul_punto: Vector3 = (Segni.punto_di_tiro(io, qui, Mondo.in_scena(lui.pos), lui.vel) - qui).normalized()
	var accanto: Vector3 = sul_punto.rotated(Vector3.UP, 0.07)
	var colori: Array[Color] = []
	for agganciato: bool in [false, true]:
		segni.preso = lui.id if agganciato else -1
		segni._mira(b.partita, io, lui, b.camera, null, qui, accanto, 1.0 / 60.0)
		colori.append(segni._colore_mira)
	verifica(colori[1] != TemaUI.ROSSO, "nel cerchio ma col muso di lato: non è rosso")
	uguale(colori[1], colori[0], "avere il nemico nel cerchio non cambia il mirino")
	segni._mira(b.partita, io, lui, b.camera, null, qui, sul_punto, 1.0 / 60.0)
	uguale(segni._colore_mira, TemaUI.ROSSO, "col muso sull'anticipo è rosso")
	b.smonta()


## Davide, 23/12: gli stessi segni sulla mappa. Aerei, navi e ciò che a terra va colpito o difeso: avversari, amici, da colpire
func prova_sulla_mappa_gli_stessi_segni() -> void:
	var b: Banco = Banco.new(radice, "iphone-di-lato", Deserto.new())
	b.passi()
	var p: Partita = b.partita
	var io: Aereo = p.giocatore
	var attesi: Array[int] = []
	var id: int = 400
	var lontano: float = 500.0
	for loro: bool in [true, false]:
		for genere: int in [Segni.Genere.AEREO, Segni.Genere.NAVE, Segni.Genere.TERRA]:
			var m: Mezzo = Aereo.new() if genere == Segni.Genere.AEREO else (Nave.new() if genere == Segni.Genere.NAVE else Installazione.new())
			id += 1
			lontano += 100.0
			m.id = id
			m.squadra = Mezzo.GIAPPONE if loro else Mezzo.USA
			m.pos = io.pos + io.avanti() * lontano
			(p.aerei if m is Aereo else (p.navi if m is Nave else p.altri)).append(m)
			attesi.append((Minimappa.NEMICO if loro else Minimappa.AMICO) + Minimappa.DI_CHI * genere)
	var conta: Callable = func() -> Array[int]:
		b.hud._carta_nautica(p, io)
		var r: Array[int] = []
		for v: Vector3 in b.hud.carta.contatti:
			r.append(int(v.z))
		r.sort()
		return r
	b.hud.segni.obiettivi = []
	b.hud.segni.difesi = []
	var senza_terra: Array[int] = attesi.filter(func(z: int) -> bool: return z / Minimappa.DI_CHI != Segni.Genere.TERRA)
	senza_terra.sort()
	uguale(conta.call(), senza_terra, "le installazioni che la missione non nomina non ingombrano la mappa")
	b.hud.segni.obiettivi = [403]          # l'installazione loro è da colpire
	b.hud.segni.difesi = [406]             # la nostra da difendere
	attesi[2] = Minimappa.BERSAGLIO + Minimappa.DI_CHI * Segni.Genere.TERRA
	attesi.sort()
	uguale(conta.call(), attesi, "avversari rombo, amici quadrato, da colpire in giallo")
	b.smonta()


## battaglia aperta: ogni obiettivo ha la sua lettera, sopra il posto se si vede e sul bordo, con la punta verso di lui, se non si vede. Quella
## scelta è piena, le altre più leggere; e chi non ha lettere (tutti gli altri voli) non vede niente di nuovo
func prova_le_lettere_degli_obiettivi() -> void:
	for formato: String in ["mac", "iphone-di-lato", "iphone-in-piedi"]:
		var b: Banco = _schieramento(formato)
		_rifai_segni(b, [NAVE])
		for i: int in b.hud.segni.quanti:
			verifica(b.hud.segni.segni[i].specie != Segni.Specie.FRONTE, "%s: senza obiettivi facoltativi nessuna lettera" % formato)
		var io: Aereo = b.partita.giocatore
		var fronti: Array[Dictionary] = [
			{"id": "x", "lettera": "A", "pos": io.pos + io.avanti() * 2500.0, "nemico": true, "dist": 2500.0},
			{"id": "y", "lettera": "B", "pos": io.pos - io.avanti() * 4000.0, "nemico": false, "dist": 4000.0}]
		b.hud.segni.fronti = fronti
		b.hud.segni.fronte = "x"
		_rifai_segni(b, [NAVE])
		var viste: Dictionary[String, RefCounted] = {}
		for i: int in b.hud.segni.quanti:
			var s: RefCounted = b.hud.segni.segni[i]
			if s.specie == Segni.Specie.FRONTE:
				viste[s.lettera] = s
				verifica(b.hud.area.grow(1.0).has_point(s.p), "%s: la lettera %s sta nello schermo" % [formato, s.lettera])
		uguale(viste.size(), 2, "%s: una lettera per obiettivo" % formato)
		if viste.size() == 2:
			verifica(viste["A"].scritta and not viste["B"].scritta, "%s: davanti sta sul posto, dietro sul bordo" % formato)
			verifica(viste["A"].alfa > viste["B"].alfa, "%s: quella scelta si vede di più" % formato)
			verifica(viste["A"].colore == TemaUI.nemico() and viste["B"].colore == TemaUI.amico(), "%s: rosso da attaccare, blu da difendere" % formato)
		b.smonta()
