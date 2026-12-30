extends Prova
## L'interfaccia della Battaglia aperta (Davide, 29/12): barre della salute che si vedono, bersagli a terra segnati, quota in piedi e
## velocità in nodi, carta due millimetri più larga e, toccandola, la mappa a tutto schermo col gioco fermo e i confini.
## Dalla notte del 29/12 vale in ogni volo («va trasportata nella campagna»): `aperta_prova` 0 è il cruscotto di prima.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const Segni := preload("res://interfaccia/hud/segni.gd")
const Strumento := preload("res://interfaccia/hud/strumento.gd")
const Guida := preload("res://interfaccia/hud/guida.gd")
const TERRA: int = 400
const AMICA: int = 401
const NAVE: int = 100


class Volo extends "res://prove/interfaccia/finta_volo.gd":
	func prepara(dati: Dictionary, s: int) -> void:
		super.prepara(dati, s)
		for i: int in 2:
			var x: Installazione = Installazione.new()
			x.id = TERRA + i
			x.squadra = Mezzo.GIAPPONE if i == 0 else Mezzo.USA
			x.pos = giocatore.pos + Vector3(-250.0 + 500.0 * i, -700.0, -1800.0)
			altri.append(x)
		navi[0].pos = giocatore.pos * Vector3(1, 0, 1) + Vector3(-900, 0, -4300)


func _banco(formato: String, aperta: bool = true) -> Banco:
	HudVolo.aperta_prova = int(aperta)
	var b: Banco = Banco.new(radice, formato, Volo.new())
	b.passi(8)
	return b


func _via(b: Banco) -> void:
	b.smonta()
	HudVolo.aperta_prova = -1


func _del(b: Banco, id: int) -> RefCounted:
	for i: int in b.hud.segni.quanti:
		if b.hud.segni.segni[i].id == id:
			return b.hud.segni.segni[i]
	return null


func prova_barre_e_bersagli_a_terra() -> void:
	for formato: String in Banco.FORMATI:
		var b: Banco = _banco(formato)
		var terra: RefCounted = _del(b, TERRA)
		verifica(terra != null and terra.grande and terra.forma == Segni.Forma.ROMBO, "%s: il bersaglio a terra ha il suo rombo" % formato)
		var amica: RefCounted = _del(b, AMICA)
		verifica(amica == null or not amica.grande, "%s: le cose nostre a terra hanno la sola barra" % formato)
		verifica(_del(b, NAVE) != null, "%s: una nave a 4,3 km ha segno e barra" % formato)
		var taglia: int = 0 if formato.begins_with("iphone") else (1 if formato.begins_with("ipad") else 2)
		uguale(b.hud.segni.taglia, taglia, "%s: telefono, tablet o computer" % formato)
		var nave: RefCounted = _del(b, NAVE)
		if nave != null:
			var vicina: bool = nave.nave and nave.dist < Segni.NAVE_VICINA
			uguale(b.hud.segni._dove_barra(nave, 9.0).size, (Segni.BARRA_APERTA_NAVE if vicina else Segni.BARRA_APERTA)[taglia], "%s: la barra della nave ha la misura del formato" % formato)
		_via(b)
		b = _banco(formato, false)
		terra = _del(b, TERRA)
		verifica(terra == null or not terra.grande, "%s: fuori dalla Battaglia aperta la sola barretta" % formato)
		verifica(_del(b, NAVE) == null, "%s: e la nave a 4,3 km niente" % formato)
		_via(b)
	uguale(Segni.BARRA_APERTA, [Vector2(20, 1), Vector2(22, 1), Vector2(26, 1)] as Array[Vector2], "barre degli aerei: telefono, tablet, computer")
	uguale(Segni.BARRA_APERTA_NAVE, [Vector2(28, 1), Vector2(32, 1), Vector2(38, 1)] as Array[Vector2], "barre delle navi vicine")
	uguale(Segni.BARRA_ORLO, 0.0, "una riga sola: il bordo la faceva sembrare due volte e mezzo più alta")


## una flotta lontana: le barre non si sovrappongono in una striscia sola, e chi è già colpito tiene la sua
func prova_barre_di_una_flotta() -> void:
	for formato: String in Banco.FORMATI:
		var b: Banco = _banco(formato)
		var io: Aereo = b.partita.giocatore
		for i: int in 12:
			var n: Nave = Nave.new()
			n.id = 500 + i
			n.squadra = Mezzo.GIAPPONE
			n.tipo = &"fletcher"
			n.pos = io.pos * Vector3(1, 0, 1) + Vector3(-300.0 + 50.0 * i, 0, -4000.0 - 20.0 * i)
			n.integrita = 0.5 if i == 7 else 1.0
			b.partita.navi.append(n)
		b.passi(2)
		var viste: Array[Rect2] = []
		var colpita: bool = false
		for i: int in b.hud.segni.quanti:
			var s: RefCounted = b.hud.segni.segni[i]
			if s.vita < 0.0 or s.coperta or s.alfa <= 0.0 or s.specie not in [Segni.Specie.RIQUADRO, Segni.Specie.PUNTO, Segni.Specie.AMICO, Segni.Specie.BARRA]:
				continue
			var q: Rect2 = b.hud.segni._dove_barra(s, Segni._cima(s.forma, Segni.MARCA))
			verifica(not viste.any(func(o: Rect2) -> bool: return o.intersects(q)), "%s: la barra di %d copre un'altra" % [formato, s.id])
			viste.append(q)
			colpita = colpita or s.id == 507
		verifica(colpita, "%s: la nave già colpita tiene la sua barra" % formato)
		if b.hud.segni.taglia > 0:
			for i: int in b.hud.segni.quanti:
				var s: RefCounted = b.hud.segni.segni[i]
				if not s.scritta or s.alfa <= 0.0 or s.alfa_scritta <= 0.0 or s.specie not in [Segni.Specie.RIQUADRO, Segni.Specie.OBIETTIVO]:
					continue
				var t: Rect2 = Rect2(s.p.x + s.dove.x - Segni.LARGA_SCRITTA / 2.0, s.p.y + s.dove.y, Segni.LARGA_SCRITTA, s.alta)
				verifica(not viste.any(func(o: Rect2) -> bool: return o.intersects(t)), "%s: la distanza di %d tocca una barra" % [formato, s.id])
		_via(b)


func prova_nodi_e_piedi() -> void:
	var b: Banco = _banco("iphone-di-lato")
	var io: Aereo = b.partita.giocatore
	vicino(b.hud.kmh.valore, io.tas * 1.943844, 1.0, "la velocità è in nodi")
	vicino(b.hud.quota.valore, io.pos.y * 3.28084, 2.0, "la quota è in piedi")
	verifica(b.hud.kmh.anglo and b.hud.quota.anglo, "e i quadranti lo scrivono")
	_via(b)
	b = _banco("iphone-di-lato", false)
	vicino(b.hud.kmh.valore, b.partita.giocatore.tas * 3.6, 1.0, "nel resto del gioco restano i km/h")
	vicino(b.hud.quota.valore, b.partita.giocatore.pos.y, 1.0, "e i metri")
	_via(b)


func prova_carta_due_millimetri_piu_larga() -> void:
	for formato: String in Banco.FORMATI:
		var larga: Array[float] = []
		for aperta: bool in [false, true]:
			var b: Banco = _banco(formato, aperta)
			larga.append(b.hud.carta.size.x / b.hud.k)
			_via(b)
		verifica(larga[1] - larga[0] >= 7.9 and larga[1] - larga[0] <= 12.5, "%s: la carta cresce di circa due millimetri (%.0f punti)" % [formato, larga[1] - larga[0]])


func _aspetta(b: Banco, s: float) -> void:
	for i: int in ceili(s * 60.0):
		if b.ui.mappa != null:
			b.ui.mappa._process(1.0 / 60.0)


func prova_mappa_a_tutto_schermo() -> void:
	for formato: String in Banco.FORMATI:
		for lingua: String in ["it", "en", "de", "ja", "fr", "es", "pt"]:
			Traduzioni.imposta(lingua)
			var b: Banco = _banco(formato)
			var albero: SceneTree = radice.get_tree()
			var tocco: bool = Banco.FORMATI[formato][2] == 1
			if tocco:
				b.dito(0, b.centro(b.hud.carta), true)
				b.dito(0, b.centro(b.hud.carta), false)
			else:
				b.tasto(KEY_M, true)
				b.tasto(KEY_M, false)
			var m: MappaIntera = b.ui.mappa
			verifica(m != null and albero.paused and not b.hud.visible, "%s: la mappa si apre e il gioco si ferma" % formato)
			if m == null:
				_via(b)
				continue
			uguale(m.size, m.get_viewport_rect().size, "%s: a tutto schermo" % formato)
			m.tetto = 4572.0
			for t: String in m.testi_stretti():
				verifica(false, "%s %s: %s" % [formato, lingua, t])
			var cerchio: Rect2 = Rect2(m._c - Vector2(m._r, m._r), Vector2(m._r, m._r) * 2.0)
			verifica(m.area.grow(0.5).encloses(cerchio), "%s: tutta la zona sta nello schermo sicuro" % formato)
			verifica(not m.contatti.is_empty(), "%s: coi mezzi sopra" % formato)
			await fotogrammi(1)
			# il tocco che l'ha aperta non la chiude; poi uno qualsiasi sì, e il gioco riparte solo quando è svanita
			b.dito(0, Vector2(200, 200), true)
			b.dito(0, Vector2(200, 200), false)
			verifica(not m.in_chiusura, "%s: appena aperta è sorda" % formato)
			_aspetta(b, 0.5)
			b.dito(0, Vector2(200, 200), true)
			b.dito(0, Vector2(200, 200), false)
			verifica(m.in_chiusura and albero.paused, "%s: un tocco la chiude, il gioco aspetta" % formato)
			_aspetta(b, 0.6)
			verifica(b.ui.mappa == null and not albero.paused and b.hud.visible, "%s: e si torna a volare" % formato)
			_via(b)
	Traduzioni.imposta("it")


func prova_mappa_e_pausa() -> void:
	var b: Banco = _banco("iphone-di-lato")
	b.ui.apri_mappa()
	b.ui.apri_pausa()
	verifica(b.ui.mappa == null and b.ui.pausa != null and radice.get_tree().paused, "la pausa prende il posto della mappa")
	b.ui.chiudi_pausa()
	b.ui.apri_mappa()
	b.riparti()
	verifica(b.ui.mappa == null and not radice.get_tree().paused, "una partita nuova la chiude")
	_via(b)
	b = _banco("iphone-di-lato", false)
	b.dito(0, b.centro(b.hud.carta), true)
	b.dito(0, b.centro(b.hud.carta), false)
	verifica(b.ui.mappa == null and b.hud.grande and not radice.get_tree().paused, "fuori dalla Battaglia aperta la carta cresce come prima")
	_via(b)


## «Modifica la scena» sulla mappa grande: solo sul sito; il dito sul tasto porta alla Regia, altrove chiude come sempre
func prova_modifica_la_scena_dalla_mappa() -> void:
	for formato: String in ["iphone-in-piedi", "iphone-di-lato", "ipad-di-lato"]:
		var b: Banco = _banco(formato)
		b.ui.apri_mappa()
		var m: MappaIntera = b.ui.mappa
		verifica(not m.regia and not m.tasto().has_area(), "%s: fuori dal sito il tasto non c'è" % formato)
		m.regia = true
		var t: Rect2 = m.tasto()
		verifica(m.area.encloses(t) and t.size.y >= 44.0 and m.testi_stretti().is_empty(), "%s: il tasto sta nello schermo ed è grande da toccare" % formato)
		verifica(t.get_center().distance_to(m.sullo_schermo(m.centro)) > m.sullo_schermo(m.centro + Vector2(m.raggio, 0)).x - m.sullo_schermo(m.centro).x,
				"%s: il tasto non copre la mappa" % formato)
		var premuto: Array[int] = [0]
		m.modifica.disconnect(m.modifica.get_connections()[0]["callable"])
		m.modifica.connect(func() -> void: premuto[0] += 1)
		_aspetta(b, 0.5)
		b.dito(0, t.get_center(), true)
		b.dito(0, t.get_center(), false)
		verifica(premuto[0] == 1 and not m.in_chiusura, "%s: il dito sul tasto chiede la Regia, non chiude la mappa" % formato)
		b.ui.chiudi_mappa()
		_via(b)


## i confini sono quelli veri della battaglia: la linea sta dove l'aereo si ferma, la spia si accende prima
func prova_confini() -> void:
	var dati: Dictionary = Modi.missione(&"atollo", {"scenario": "midway", "aereo": "f4f", "seme": 1})
	var g: Battaglia = Battaglia.new()
	g.prepara(dati, 1)
	verifica(HudVolo.battaglia_vera(g), "la Battaglia aperta ha tutto")
	var c: Dictionary = HudVolo.confini(g)
	var io: Aereo = g.giocatore
	uguale(c["raggio"], (io.modello as VoloArcade).raggio_area, "il bordo disegnato è quello che ferma l'aereo")
	uguale(c["tetto"], (io.modello as VoloArcade).tetto, "e la quota massima")
	var fuori: Vector3 = Vector3(c["centro"].x + c["raggio"] - 500.0, 800.0, c["centro"].y)
	io.metti(fuori, Vector3(1, 0, 0), 120.0)
	uguale(HudVolo.limite_vicino(g, io), "MAP LIMIT", "verso il bordo si avvisa")
	io.metti(fuori, Vector3(-1, 0, 0), 120.0)
	uguale(HudVolo.limite_vicino(g, io), "", "tornando dentro no")
	io.metti(Vector3(c["centro"].x, c["tetto"] - 50.0, c["centro"].y), Vector3(1, 0, 0), 120.0)
	uguale(HudVolo.limite_vicino(g, io), "MAX ALTITUDE", "vicino alla quota massima si avvisa")


## ogni missione della campagna ha la sua mappa: confini veri, e chi gioca dentro
func prova_ogni_missione_ha_la_mappa() -> void:
	var viste: int = 0
	for file: String in DirAccess.get_files_at("res://dati/campagna/missioni"):
		if not file.ends_with(".json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://dati/campagna/missioni/" + file))
		if not d.has("area"):
			continue
		var g: Battaglia = Battaglia.new()
		g._metti_area(d["area"])
		var c: Dictionary = HudVolo.confini(g)
		verifica(HudVolo.battaglia_vera(g) and not c.is_empty() and c["raggio"] > 5000.0 and c["tetto"] > 1000.0, "%s: i confini" % file)
		var p: Dictionary = d.get("giocatore", {}).get("partenza", {})
		if p.get("pos") is Array:
			verifica(Vector2(p["pos"][0], p["pos"][-1]).distance_to(c["centro"]) < c["raggio"], "%s: si parte dentro" % file)
		viste += 1
	verifica(viste >= 80, "tutte le missioni guardate (%d)" % viste)


## in piedi la carta più larga toglie posto alla scheda dell'obiettivo: su ogni iPhone (320 = schermo ingrandito) le parole restano intere
func prova_la_scheda_in_piedi() -> void:
	var prima: String = Traduzioni.lingua
	for largo: int in [320, 375, 390, 402, 430]:
		var b: Banco = _banco("iphone-in-piedi")
		HudVolo.punto_prova = 1.0 / minf(largo / 1280.0, 844.0 / 720.0)
		b.finestra.size = Vector2i(largo, 844)
		b.hud.disponi()
		var g: Control = b.hud.guida
		verifica(not b.hud.grande and g.dim().x >= 120.0, "%d punti: la scheda è larga %.0f" % [largo, g.dim().x])
		for lingua: String in Traduzioni.LINGUE:
			Traduzioni.imposta(lingua)
			for azione: StringName in PianoVolo.PAROLE:
				g.azzera()
				g.metti({"id": "x", "azione": azione, "testo": TestiMissione.testo("Ferma gli aerosiluranti prima della nostra portaerei"), "distanza": 12400.0, "quanti": 0, "lettera": "C"}, {}, 0.016)
				verifica(g.testi_stretti().is_empty(), "%d punti, %s: %s" % [largo, lingua, g.testi_stretti()])
			for parola: String in ["aerosiluranti", "Flugzeugträger", "torpilleurs"]:
				var intera: float = TemaUI.testo().get_string_size(parola, HORIZONTAL_ALIGNMENT_LEFT, -1, Guida.CORPO_FRASE).x
				verifica(g.senza_frase or intera <= g._largo_appunto(), "%d punti: «%s» si spezza (%.0f su %.0f)" % [largo, parola, intera, g._largo_appunto()])
		Traduzioni.imposta(prima)
		_via(b)


## sulla mappa il nome di un luogo non finisce sotto la lettera dell'obiettivo che gli sta sopra
func prova_nomi_dei_luoghi_liberi() -> void:
	var b: Banco = _banco("iphone-di-lato")
	b.ui.apri_mappa()
	var m: MappaIntera = b.ui.mappa
	var l: Dictionary = {"nome": "Enemy Island", "pos": [m.qui.x - 5000.0, m.qui.y]}
	var libero: Rect2 = m.posto_nome(l)
	var d: Vector2 = (libero.get_center() + Vector2(8, 17) - m.sullo_schermo(Vector2.ZERO)) / (m.sullo_schermo(Vector2.ONE) - m.sullo_schermo(Vector2.ZERO))
	m.fronti.assign([{"id": "b", "pos": Vector3(d.x, 0, d.y), "lettera": "B", "nemico": true}])
	verifica(m._coperti().any(func(r: Rect2) -> bool: return r.intersects(libero)), "la lettera gli sta sopra")
	verifica(not m._coperti().any(func(r: Rect2) -> bool: return r.intersects(m.posto_nome(l))), "e il nome si sposta")
	m.fronti.clear()
	b.ui.apri_pausa()
	b.ui.chiudi_pausa()
	_via(b)
