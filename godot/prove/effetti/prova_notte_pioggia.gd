extends Prova
## Notte e brutto tempo (effetti/notte/, effetti/pioggia/): di giorno e all'asciutto non si paga niente, i proiettori cercano e trovano
## come farebbero due uomini, il rovescio cambia il tempo solo a chi ci sta dentro e lo rimette com'era.

const POSTO: Vector3 = Vector3(9000.0, 0.0, -7000.0)


## una sola nuvola grossa e una piccola, ferme: così si sa dove piove
class Nubi:
	extends Node
	class Mappa:
		extends RefCounted
		var nuvole: Array[Dictionary] = [{"centro": Vector2(9000.0, -7000.0), "raggio": 1300.0, "alta": 2400.0, "densa": 1.0},
			{"centro": Vector2(15000.0, -7000.0), "raggio": 1000.0, "alta": 1500.0, "densa": 1.0},
			{"centro": Vector2(9000.0, -3000.0), "raggio": 300.0, "alta": 200.0, "densa": 0.5}]
	var meteo: Mappa = Mappa.new()
	var fitta: float = 0.0
	func densita(_p: Vector3) -> float:
		return fitta


var _palco: Node3D
var _viste: Dictionary[int, VistaMezzo] = {}
var _camera: Camera3D


func _effetti(ora: float, profilo: String = "mobile") -> Effetti:
	Mondo.metti_origine(POSTO)
	Mondo.scorre = false
	Mondo.tempo = 1000.0
	Mondo.imposta(ora, 0.4)
	_viste.clear()
	_palco = Node3D.new()
	_palco.position = -Mondo.origine
	radice.add_child(_palco)
	var e: Effetti = (load("res://effetti/effetti.tscn") as PackedScene).instantiate() as Effetti
	radice.add_child(e)
	_camera = Camera3D.new()
	radice.add_child(_camera)
	_camera.position = Vector3(0.0, 60.0, 900.0)
	e.imposta_profilo(load("res://profili/%s.tres" % profilo) as ProfiloGrafico)
	e.imposta_camera(_camera)
	e.metti_viste(_viste)
	return e


func _mezzo(m: Mezzo, v: VistaMezzo, id: int, tipo: StringName, squadra: int, dove: Vector3) -> VistaMezzo:
	m.id = id
	m.tipo = tipo
	m.squadra = squadra
	m.pos = POSTO + dove
	_palco.add_child(v)
	v.prepara(m, load("res://profili/mobile.tres") as ProfiloGrafico)
	v.position = m.pos
	_viste[id] = v
	return v


func _nave(id: int, squadra: int, dove: Vector3, classe: StringName = &"cacciatorpediniere") -> Nave:
	var n := Nave.new()
	n.classe = classe
	_mezzo(n, VistaNave.new(), id, &"fubuki", squadra, dove)
	return n


func _aereo(id: int, squadra: int, dove: Vector3, tipo: StringName = &"f6f") -> Aereo:
	var a := Aereo.new()
	a.vel = Vector3(0.0, 0.0, -120.0)
	_mezzo(a, VistaAereo.new(), id, tipo, squadra, dove)
	return a


func _passa(e: Effetti, secondi: float) -> void:
	for i: int in maxi(1, roundi(secondi * 20.0)):
		Mondo.tempo += 0.05
		e.fotogramma(0.05)


# ------------------------------------------------------------------ la notte

func prova_di_giorno_la_notte_non_costa() -> void:
	var e: Effetti = _effetti(11.0)
	var n: Nave = _nave(2, Mezzo.GIAPPONE, Vector3.ZERO)
	_aereo(1, Mezzo.USA, Vector3(0.0, 900.0, 3000.0))
	e.navi.brucia(_viste[2], Vector3(0.0, 8.0, 0.0), 1.0)
	_passa(e, 1.0)
	verifica(n.vivo and not e.notte.luci.visible, "di giorno nessun disegno in più")
	verifica(e.notte.proiettori.fasci.is_empty(), "di giorno i proiettori sono spenti")


func prova_di_notte_un_disegno_solo() -> void:
	for profilo: String in ["mobile", "high"]:
		var e: Effetti = _effetti(21.5, profilo)
		for i: int in 14:
			_nave(10 + i, Mezzo.GIAPPONE, Vector3(i * 300.0, 0.0, -1500.0))
			e.navi.brucia(_viste[10 + i], Vector3(0.0, 8.0, 0.0), 1.0)
		for i: int in 40:
			_aereo(100 + i, Mezzo.USA, Vector3(i * 20.0, 700.0, 500.0))
		_passa(e, 1.0)
		verifica(e.notte.luci.visible, "%s: di notte incendi, scarichi e proiettori si vedono" % profilo)
		verifica(e.notte.luci.quante() <= e.notte.luci.posti, "%s: %d luci in %d posti" % [profilo, e.notte.luci.quante(), e.notte.luci.posti])
		uguale(e.notte.find_children("*", "GeometryInstance3D", true, false).size(), 1, "%s: tutte in una chiamata" % profilo)
		verifica(e.notte.proiettori.fasci.size() <= e.notte.proiettori.massimo, "%s: mai più fasci del dovuto" % profilo)


## 22/12, op7-m2: viste da dietro le fiammelle erano di taglio, cioè niente, proprio mentre la missione chiede di cercarle
func prova_le_fiammelle_si_vedono_anche_da_dietro() -> void:
	var e: Effetti = _effetti(21.5)
	_passa(e, 0.1)
	var prima: int = e.notte.luci.quante()
	_aereo(5, Mezzo.GIAPPONE, Vector3(0.0, 60.0, 0.0), &"g4m")
	_passa(e, 0.1)
	uguale(e.notte.luci.quante() - prima, 2, "un Betty a 900 metri ha due fiammelle, una per motore")
	var disegno: String = (load("res://effetti/notte/luci_notte.gdshader") as Shader).code
	verifica(disegno.contains("posto += cross(lato, normalize(-qui)) * (m.y * r * di_punta)"), "vista di punta la fiammella è un tondo rivolto a chi guarda, non un quadro di taglio")
	verifica(disegno.contains("clamp(r / minimo, 0.12 + 0.55 * vicina, 1.0)"), "e sotto il chilometro resta chiara anche se è più piccola di un pixel")


func prova_il_proiettore_cerca_trova_e_lascia() -> void:
	var e: Effetti = _effetti(21.5)
	var n: Nave = _nave(2, Mezzo.GIAPPONE, Vector3.ZERO)
	var amico: Aereo = _aereo(3, Mezzo.GIAPPONE, Vector3(300.0, 800.0, 0.0), &"a6m")
	_passa(e, 0.5)
	verifica(e.notte.proiettori.fasci.is_empty(), "un aereo amico non accende niente")
	amico.pos = POSTO + Vector3(0.0, 900.0, 60000.0)
	var a: Aereo = _aereo(1, Mezzo.USA, Vector3(1500.0, 900.0, 3200.0))
	_passa(e, 4.0)
	verifica(e.notte.proiettori.fasci.is_empty(), "un nemico che si avvicina non basta: l'attacco non è iniziato")
	e.evento(Evento.new(Evento.Tipo.SCOPPIO_BOMBA, POSTO + Vector3(200.0, 0.0, 100.0)))
	_passa(e, 0.5)
	verifica(e.notte.proiettori.fasci.is_empty(), "lo scoppio non è un interruttore: si corre alla lampada")
	_passa(e, Proiettori.CORSA)
	uguale(e.notte.proiettori.fasci.size(), 1, "ad attacco iniziato il proiettore si accende")
	var f: Proiettori.Fascio = e.notte.proiettori.fasci[2]
	var trovato: float = -1.0
	var peggio: float = 0.0
	for i: int in 400:
		var prima: Vector3 = f.verso
		_passa(e, 0.05)
		peggio = maxf(peggio, prima.angle_to(f.verso) / 0.05)
		if f.preso and trovato < 0.0:
			trovato = i * 0.05
	verifica(trovato > 1.0 and trovato < 16.0, "lo trova dopo %.1f s: né subito né mai" % trovato)
	verifica(peggio <= Proiettori.GIRO * 1.02, "gira al massimo a %.2f rad/s (fatto %.2f)" % [Proiettori.GIRO, peggio])
	a.pos = POSTO + Vector3(0.0, 900.0, Proiettori.SPEGNE + 500.0)
	_passa(e, 2.0)
	vicino(f.forza, 0.0, 0.001, "se il nemico va via si spegne")
	a.pos = POSTO + Vector3(0.0, 900.0, 3000.0)
	_passa(e, 1.0)
	n.affonda = true
	_passa(e, 2.0)
	verifica(e.notte.proiettori.fasci.is_empty(), "la nave che affonda non illumina più")


## Davide, 24/12: di notte le lampade sono pochissime, una per isola o squadra navale, e tenui
func prova_i_proiettori_sono_uno_per_gruppo_e_tenui() -> void:
	var e: Effetti = _effetti(21.5)
	for i: int in 4:
		_nave(2 + i, Mezzo.GIAPPONE, Vector3(i * 700.0, 0.0, 0.0))          # una squadra
	_nave(9, Mezzo.GIAPPONE, Vector3(0.0, 0.0, 9000.0))                     # un'altra, lontana
	var a: Aereo = _aereo(1, Mezzo.USA, Vector3(600.0, 500.0, 900.0))      # addosso alla prima: l'attacco è in corso
	_passa(e, Proiettori.CORSA + 1.0)
	uguale(e.notte.proiettori.fasci.size(), 1, "quattro navi vicine accendono una lampada sola")
	verifica(e.notte.proiettori.fasci.has(2), "e la tiene sempre la stessa, non quella più vicina a chi guarda")
	a.pos = POSTO + Vector3(0.0, 500.0, 9500.0)
	_passa(e, Proiettori.CORSA + 1.0)
	verifica(e.notte.proiettori.fasci.has(9), "l'altra squadra accende la sua quando tocca a lei")
	var fascio: float = 0.0
	var lampada: float = 0.0
	var dati: PackedFloat32Array = e.notte.luci._dati
	for i: int in e.notte.luci.quante():
		var o: int = i * LuciNotte.NUMERI
		if int(dati[o + 2]) == 3:
			fascio = maxf(fascio, dati[o + 10])
		elif int(dati[o + 2]) == 0 and dati[o + 3] < 0.7:                  # la tinta fredda delle lampade, non quella dei fuochi
			lampada = maxf(lampada, dati[o + 6])
	verifica(fascio > 0.0 and fascio <= 0.3, "il fascio è leggero (%.2f)" % fascio)
	verifica(lampada > 0.0 and lampada <= 22.0, "la lampada non vela lo schermo (raggio %.1f m)" % lampada)
	a.pos = POSTO + Vector3(0.0, 500.0, 60000.0)
	_passa(e, Proiettori.QUIETE + 2.0)
	a.pos = POSTO + Vector3(600.0, 500.0, 3500.0)
	_passa(e, 2.0)
	verifica(e.notte.proiettori.fasci.is_empty(), "passato l'allarme, per riaccendere serve un altro attacco")


## a dieci colpi al secondo una luce per colpo sarebbe uno stroboscopio in faccia a chi gioca
func prova_chi_spara_di_notte_non_lampeggia() -> void:
	var e: Effetti = _effetti(21.5)
	_aereo(1, Mezzo.USA, Vector3(0.0, 900.0, 0.0))
	e.aerei.giocatore = 1
	var luce: OmniLight3D = e.notte._vampa
	var minimo: float = INF
	var massimo: float = 0.0
	for i: int in 40:
		if i % 2 == 0:
			e.notte.sparato()
		_passa(e, 0.05)
		if i > 6:
			minimo = minf(minimo, luce.light_energy)
			massimo = maxf(massimo, luce.light_energy)
	verifica(massimo > 0.5, "le vampe illuminano l'ala (%.2f)" % massimo)
	verifica(minimo > massimo * 0.9, "luce ferma finché spara: %.2f - %.2f" % [minimo, massimo])
	_passa(e, 0.6)
	verifica(not luce.visible, "e si spegne quando smette")
	# un aereo che non ha ancora il suo modello (il TBF di op3-m2) non deve fermare gli effetti
	_viste[1].scheda = null
	e.notte.sparato()
	_passa(e, 0.2)
	verifica(not luce.visible, "senza modello niente luce e niente errori")


# ------------------------------------------------------------------ la pioggia

func _con_nubi(e: Effetti, rovesci: Variant) -> void:
	var nubi := Nubi.new()
	radice.add_child(nubi)
	e.rovesci.nuvole = nubi
	e.rovesci.prepara({"rovesci": rovesci} if rovesci != null else {})


func prova_quanti_rovesci() -> void:
	uguale(Rovesci.per_livello(0.4), 0, "col sereno non piove")
	verifica(Rovesci.per_livello(1.2) >= 3, "col nuvoloso qualche rovescio c'è")
	uguale(Rovesci.per_livello(2.0), 0, "quando piove dovunque ci pensa il cielo")
	var e: Effetti = _effetti(11.0)
	_con_nubi(e, null)
	uguale(e.rovesci.quanti(), 0, "la missione non ne chiede e il tempo è bello: nessuno")
	_passa(e, 0.1)
	verifica(not e.rovesci._disegno.visible, "e nessun disegno")
	e.rovesci.prepara({"rovesci": 9})
	uguale(e.rovesci.quanti(), 2, "solo sotto le nuvole grosse")
	e.rovesci.prepara({"rovesci": [[14000, -6000], [14500, -7500]]})
	uguale(e.rovesci.quanti(), 1, "due punti sotto la stessa nuvola: un rovescio")


func prova_si_entra_e_si_esce_dal_rovescio() -> void:
	var e: Effetti = _effetti(11.0)
	Mondo.foschia = 0.15
	Mondo.tempo = 0.0
	_con_nubi(e, [[9000, -7000]])
	var cambi: Array[int] = [0]
	var conta: Callable = func() -> void: cambi[0] += 1
	Mondo.cambiato.connect(conta)
	var battono: Vector3 = e.rovesci.dove()[0]
	var qui := Vector3(battono.x, 300.0, battono.y)
	verifica(e.rovesci.quanto(qui) > 0.85, "nel cuore piove forte (%.2f)" % e.rovesci.quanto(qui))
	uguale(e.rovesci.quanto(qui + Vector3(battono.z * 1.2, 0.0, 0.0)), 0.0, "fuori è asciutto")
	uguale(e.rovesci.quanto(qui + Vector3.UP * 900.0), 0.0, "sopra la base della nuvola anche")
	# si vola a 120 m/s da tre chilometri prima a tre chilometri dopo
	var massimo: float = 0.0
	var salto: float = 0.0
	var prima: float = 0.0
	for i: int in 1000:
		_camera.position = qui - Mondo.origine + Vector3(-3000.0 + i * 6.0, 0.0, 0.0)
		Mondo.tempo += 0.05
		e.fotogramma(0.05)
		massimo = maxf(massimo, e.rovesci.dentro)
		salto = maxf(salto, absf(e.rovesci.dentro - prima))
		prima = e.rovesci.dentro
		if e.rovesci.dentro > 0.9:
			verifica(Mondo.livello_qui() > 1.8 and Mondo.foschia_qui() > 15.0, "nel cuore il cielo disegna la pioggia e si vede poco lontano")
		if not is_equal_approx(Mondo.livello, 0.4) or not is_equal_approx(Mondo.foschia, 0.15):
			verifica(false, "al passo %d il tempo vero è cambiato: %s %s" % [i, Mondo.livello, Mondo.foschia])
			break
	verifica(massimo > 0.95, "attraversandolo ci si sta dentro del tutto (%.2f)" % massimo)
	verifica(salto < 0.05, "il tempo cambia un po' alla volta (%.3f a fotogramma)" % salto)
	uguale(e.rovesci.dentro, 0.0, "usciti, è finito")
	uguale(Mondo.qui, 0.0, "e il tempo di chi guarda è di nuovo quello vero")
	uguale(cambi[0], 0, "le nuvole non si rifanno mai")
	Mondo.cambiato.disconnect(conta)


func prova_uscendo_dalla_missione_il_tempo_torna() -> void:
	var e: Effetti = _effetti(11.0)
	Mondo.tempo = 0.0
	_con_nubi(e, [[9000, -7000]])
	var battono: Vector3 = e.rovesci.dove()[0]
	_camera.position = Vector3(battono.x, 200.0, battono.y) - Mondo.origine
	_passa(e, 0.1)
	verifica(Mondo.livello_qui() > 1.5, "una camera messa dentro è subito sotto la pioggia")
	e.svuota()
	vicino(Mondo.livello_qui(), 0.4, 0.0001, "svuotando gli effetti il livello è quello vero")
	vicino(Mondo.foschia_qui(), 0.0, 0.0001, "e la foschia anche")


class CieloFinto:
	extends Node
	var in_cabina: bool = false


## le righe di pioggia del cielo si disegnano sopra tutta l'immagine: dalla cabina passavano davanti al cruscotto
func prova_in_cabina_le_righe_del_cielo_si_spengono() -> void:
	var e: Effetti = _effetti(11.0)
	_aereo(1, Mezzo.USA, Vector3(0.0, 500.0, 0.0))
	e.aerei.giocatore = 1
	var cielo := CieloFinto.new()
	radice.add_child(cielo)
	var scena := ScenaVolo.new()
	scena.regia = Regia.new()
	scena.regia.soggetto = _viste[1]
	e._scena = scena
	e._cielo = cielo
	for vista: Regia.Vista in [Regia.Vista.CABINA, Regia.Vista.INSEGUI, Regia.Vista.CABINA]:
		scena.regia.vista = vista
		e._bagna()
		uguale(cielo.in_cabina, vista == Regia.Vista.CABINA, "vista %d" % vista)
	# visto nella missione il 22/12: col brutto tempo il vetro era bagnato anche a quattromila metri, sopra le nuvole
	Mondo.imposta(11.0, 2.0)
	for quota: float in [300.0, 4000.0]:
		_viste[1].mezzo.pos.y = quota
		e.vetro.svuota()
		for i: int in 40:
			Mondo.tempo += 0.05
			e._bagna()
		verifica(e.vetro.umido > 0.6 if quota < 650.0 else e.vetro.umido == 0.0, "a %.0f m il vetro è bagnato %.2f" % [quota, e.vetro.umido])
	e._scena = null
	scena.regia.free()
	scena.free()


func prova_gocce_solo_sul_vetro_della_cabina() -> void:
	var e: Effetti = _effetti(11.0)
	_aereo(1, Mezzo.USA, Vector3(0.0, 500.0, 0.0))
	_nave(4, Mezzo.USA, Vector3(0.0, 0.0, 900.0))   # tutti gli aerei hanno il vetro (anche il C-47): senza, c'è la nave
	var g: GocceVetro = e.vetro
	var bagna: Callable = func(v: VistaMezzo, cabina: bool, piove: float, secondi: float) -> void:
		for i: int in roundi(secondi * 20.0):
			Mondo.tempo += 0.05
			g.fotogramma(v, cabina, piove)
	bagna.call(_viste[1], true, 0.0, 1.0)
	uguale(g.quanti(), 0, "all'asciutto niente gocce")
	bagna.call(_viste[1], true, 1.0, 1.5)
	uguale(g.quanti(), 1, "sotto la pioggia il vetro si bagna")
	verifica(g.umido > 0.6, "in un secondo e mezzo (%.2f)" % g.umido)
	bagna.call(_viste[1], false, 1.0, 0.1)
	uguale(g.quanti(), 0, "da fuori non si disegnano")
	bagna.call(_viste[4], true, 1.0, 0.1)
	uguale(g.quanti(), 0, "un modello senza vetro non dà errori")
	bagna.call(_viste[1], true, 0.0, 8.0)
	uguale(g.quanti(), 0, "e in pochi secondi si asciuga")
	g.schizza(3.0)
	vicino(g.umido, 1.0, 0.001, "uno spruzzo vicino lo bagna tutto")


## ciò che le missioni scrivono deve potersi leggere
func prova_i_rovesci_delle_missioni() -> void:
	for via: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if not via.ends_with(".json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/" + via))
		var r: Variant = (d.get("ambiente", {}) as Dictionary).get("rovesci", 0)
		var giusto: bool = r is float or r is int
		if r is Array:
			giusto = (r as Array).size() <= Rovesci.MASSIMO and (r as Array).all(func(p: Variant) -> bool: return p is Array and (p as Array).size() == 2)
		verifica(giusto, "%s: «rovesci» è un numero o un elenco di punti [x, z]" % via)


## op8-m4 «Accendete le luci»: di lontano una portaerei si riconosce dalle due file di lampade, un cacciatorpediniere no. Il telefono ha 64
## posti e ci devono stare tutte le navi della flotta
func prova_la_flotta_si_accende() -> void:
	var e: Effetti = _effetti(20.8)
	var ponte: Nave = _nave(2, Mezzo.USA, Vector3(0.0, 0.0, -1800.0))
	ponte.classe = &"portaerei"
	var caccia: Nave = _nave(3, Mezzo.USA, Vector3(400.0, 0.0, -1500.0))
	_passa(e, 1.5)
	uguale(e.notte.luci.quante(), 0, "al buio finché nessuno dà l'ordine")
	caccia.illuminata = true
	_passa(e, 1.5)
	var una: int = e.notte.luci.quante()
	ponte.illuminata = true
	_passa(e, 1.5)
	var due: int = e.notte.luci.quante() - una
	nota("cacciatorpediniere %d luci, portaerei %d" % [una, due])
	verifica(due >= 3 * una, "la portaerei si riconosce: ne ha almeno il triplo")
	for i: int in 2:
		_nave(4 + i, Mezzo.USA, Vector3(3000.0 * i, 0.0, -5000.0)).illuminata = true
	var altra: Nave = _nave(8, Mezzo.USA, Vector3(-900.0, 0.0, -5200.0))
	altra.classe = &"portaerei"
	altra.illuminata = true
	_passa(e, 1.5)
	verifica(e.notte.luci.quante() < 60, "due portaerei e tre caccia stanno nei posti del telefono (%d)" % e.notte.luci.quante())
	ponte.illuminata = false
	var tutte: int = e.notte.luci.quante()
	_passa(e, 0.2)
	verifica(e.notte.luci.quante() < tutte, "e si spengono")


## R06, Davide 23/12: «le luci da aeroporti e da navi ha senso solo al crepuscolo all'alba o la notte». La Battaglia aperta le ha tutte
## pronte: a ogni ora del giorno sono spente, all'alba, al crepuscolo e di notte accese
func prova_luci_di_piste_e_navi_mai_di_giorno() -> void:
	var b: Battaglia = Battaglia.new()
	b.prepara(Modi.missione(&"atollo", {}), 3)
	verifica(b.navi.all(func(n: Nave) -> bool: return n.illuminata), "le navi della Battaglia aperta sono pronte ad accendersi")
	for caso_ora: Array in [[4.0, true], [5.3, true], [6.0, false], [6.6, false], [9.0, false], [12.0, false], [15.0, false], [18.0, false], [18.6, true], [22.0, true]]:
		var e: Effetti = _effetti(caso_ora[0])
		e.notte.piste.prepara(b)
		verifica(e.notte.piste.piste.size() >= 2, "le piste di Midway ci sono")
		_camera.global_position = Mondo.in_scena(b.ponti.filter(func(x: Ponte) -> bool: return x.nave == null)[0].punto(0.0, 0.0, 200.0))
		var n: Nave = _nave(2, Mezzo.USA, POSTO)
		n.illuminata = true
		_passa(e, 1.5)
		var quante: int = e.notte.luci.quante()
		uguale(quante > LuciPiste.LAMPADE * 2, caso_ora[1], "alle %.1f luci di piste e navi: %d" % [caso_ora[0], quante])
		if not caso_ora[1]:
			uguale(quante, 0, "alle %.1f nessuna" % caso_ora[0])


## Natale (Davide, 23/12): navi e piste illuminate a festa. Sempre col buio soltanto, sempre un disegno solo, e finita l'occasione tornano le luci di sempre
func prova_addobbi_solo_a_natale_e_solo_col_buio() -> void:
	var rosso: Color = LuciNotte.addobbi(ModoAtollo.scenario("natale")["ambiente"]["addobbi"])[0]
	verifica(rosso.r > 4.0 * maxf(rosso.g, rosso.b), "il rosso è rosso, non rosa (%s)" % rosso)
	for profilo: String in ["mobile", "high"]:
		for caso_nome: Array in [["natale", 20.0, true], ["natale", 12.0, false], ["midway", 20.0, false]]:
			var b: Battaglia = Battaglia.new()
			b.prepara(Modi.missione(&"atollo", {"scenario": caso_nome[0]}), 3)
			var e: Effetti = _effetti(caso_nome[1], profilo)
			e.notte.prepara(b)
			for i: int in 6:
				var n: Nave = _nave(2 + i, Mezzo.USA, Vector3(900.0 * i, 0.0, -1500.0))
				n.classe = &"portaerei" if i % 3 == 0 else &"incrociatore"
				n.illuminata = true
			_passa(e, 1.5)
			var l: LuciNotte = e.notte.luci
			var accese: int = 0
			for i: int in l.quante():
				accese += int(Color(l._dati[i * LuciNotte.NUMERI + 3], l._dati[i * LuciNotte.NUMERI + 7], l._dati[i * LuciNotte.NUMERI + 11]).is_equal_approx(rosso))
			uguale(accese >= 12, caso_nome[2], "%s, %s alle %.0f: %d luci rosse" % [profilo, caso_nome[0], caso_nome[1], accese])
			verifica(l.quante() <= l.posti, "%s, %s: %d luci in %d posti" % [profilo, caso_nome[0], l.quante(), l.posti])
			uguale(l.posti, (64 if profilo == "mobile" else 128) * (EffettiNotte.ADDOBBATE if caso_nome[0] == "natale" else 1), "%s, %s: i posti che servono" % [profilo, caso_nome[0]])
			if caso_nome[1] == 12.0:
				uguale(l.quante(), 0, "di giorno nessuna")
