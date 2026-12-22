extends Prova
## I comandi del giocatore: parità con il gioco web, segni, più dita, controller, tastiera, mouse, inclinazione, vibrazione.
## `prova_comandi_parita.json` sono letture del VERO src/comandi.js (in centesimi), generate in Node.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const PARITA: String = "res://prove/interfaccia/prova_comandi_parita.json"


func _nuovo() -> ComandiGiocatore:
	var c: ComandiGiocatore = ComandiGiocatore.new()
	c.schermo = Vector2(390, 844)
	c.tocco_presente = true
	return c


func _leggi(c: ComandiGiocatore, passo: int = 0) -> ComandiVolo:
	var v: ComandiVolo = ComandiVolo.new()
	c.leggi(v, passo)
	return v


func _tocco(c: ComandiGiocatore, i: int, p: Vector2, giu: bool) -> void:
	var e: InputEventScreenTouch = InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = giu
	c.ricevi(e)


func _trascina(c: ComandiGiocatore, i: int, p: Vector2) -> void:
	var e: InputEventScreenDrag = InputEventScreenDrag.new()
	e.index = i
	e.position = p
	c.ricevi(e)


## quanti casi dello stick a tocco vengono diversi dal gioco web
func _diversi_stick(casi: Array) -> int:
	var diversi: int = 0
	for caso: Array in casi:
		var c: ComandiGiocatore = _nuovo()
		_tocco(c, 1, Vector2(100, 600), true)
		_trascina(c, 1, Vector2(100.0 + float(caso[0]), 600.0 + float(caso[1])))
		var v: ComandiVolo = _leggi(c)
		if absf(v.rollio * 100.0 - float(caso[2])) > 0.51 or absf(v.beccheggio * 100.0 - float(caso[3])) > 0.51:
			diversi += 1
	return diversi


func prova_parita_col_gioco_web() -> void:
	var dati: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PARITA))
	var stick: Array = dati["stick"]
	verifica(stick.size() >= 150, "pochi casi di parità dello stick")
	uguale(_diversi_stick(stick), 0, "stick a tocco diverso dal web")
	for caso: Array in dati["tasti"]:
		var c: ComandiGiocatore = _nuovo()
		var k: InputEventKey = InputEventKey.new()
		k.physical_keycode = OS.find_keycode_from_string(String(caso[0]).trim_prefix("Arrow").trim_prefix("Key"))
		k.pressed = true
		c.ricevi(k)
		var v: ComandiVolo = _leggi(c)
		vicino(v.rollio * 100.0, caso[1], 0.51, "rollio col tasto %s" % caso[0])
		vicino(v.beccheggio * 100.0, caso[2], 0.51, "beccheggio col tasto %s" % caso[0])
	for caso: Array in dati["pad"]:
		var c: ComandiGiocatore = _nuovo()
		for i: int in 2:
			var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
			m.axis = i as JoyAxis
			m.axis_value = caso[i]
			c.ricevi(m)
		c.dispositivo = &"controller"
		var v: ComandiVolo = _leggi(c)
		vicino(v.rollio * 100.0, caso[2], 0.51, "rollio con la levetta %s" % [caso.slice(0, 2)])
		vicino(v.beccheggio * 100.0, caso[3], 0.51, "beccheggio con la levetta %s" % [caso.slice(0, 2)])
	for caso: Dictionary in dati["mouse"]:
		var c: ComandiGiocatore = _nuovo()
		c.schermo = Vector2(caso["larg"], caso["alt"])
		c.puntatore_bloccato = true
		var diversi: int = 0
		var mossi: int = 0
		for i: int in (caso["mosse"] as Array).size():
			var e: InputEventMouseMotion = InputEventMouseMotion.new()
			e.screen_relative = Vector2(caso["mosse"][i][0], caso["mosse"][i][1])
			c.ricevi(e)
			var v: ComandiVolo = _leggi(c, i)
			var atteso: Array = caso["attesi"][i]
			mossi += 1 if float(atteso[0]) != 0.0 else 0
			if absf(v.rollio * 100.0 - float(atteso[0])) > 0.51 or absf(v.beccheggio * 100.0 - float(atteso[1])) > 0.51:
				diversi += 1
		verifica(mossi > 10, "i casi del mouse non muovono niente")
		uguale(diversi, 0, "mouse diverso dal web a %sx%s" % [caso["larg"], caso["alt"]])
	# guasto voluto: con un'altra sensibilità il confronto se ne deve accorgere
	Impostazioni.scrivi("comandi/sensibilita", 1.5)
	verifica(_diversi_stick(stick) > 20, "il confronto non vede una sensibilità sbagliata")
	Impostazioni.scrivi("comandi/sensibilita", 1.0)


## su iPhone e iPad carrello, flap e freno li decide l'aereo, e spara da sé se non lo si è spento; col controller, il mouse e la tastiera no
func prova_col_dito_l_aereo_fa_da_se() -> void:
	var c: ComandiGiocatore = _nuovo()
	c.tocco_presente = false
	var v: ComandiVolo = _leggi(c)
	verifica(not v.automatico and not v.fuoco_automatico, "senza schermo a tocco decide chi gioca")
	c.tocco_presente = true
	v = _leggi(c)
	verifica(v.automatico and v.fuoco_automatico, "col tocco fa da sé anche prima che si appoggi il dito")
	Impostazioni.scrivi("comandi/fuoco_automatico", false)
	v = _leggi(c)
	verifica(v.automatico and not v.fuoco_automatico, "lo sparo da solo si può spegnere")
	Impostazioni.scrivi("comandi/fuoco_automatico", true)
	for d: StringName in [&"controller", &"tastiera", &"mouse"]:
		c.dispositivo = d
		v = _leggi(c)
		verifica(not v.automatico and not v.fuoco_automatico, "%s: decide chi gioca" % d)


## dal dito fino all'aereo: destra = ala destra giù, su = muso su; l'inversione tocca solo il beccheggio
func prova_segni() -> void:
	var c: ComandiGiocatore = _nuovo()
	_tocco(c, 0, Vector2(100, 600), true)
	_trascina(c, 0, Vector2(150, 560))
	var v: ComandiVolo = _leggi(c)
	verifica(v.rollio > 0.3, "pollice a destra: rollio positivo (ala destra giù)")
	verifica(v.beccheggio > 0.2, "pollice in su: beccheggio positivo (muso su)")
	Impostazioni.scrivi("comandi/inverti_beccheggio", true)
	var w: ComandiVolo = _leggi(c)
	vicino(w.beccheggio, -v.beccheggio, 0.0001, "beccheggio invertito")
	vicino(w.rollio, v.rollio, 0.0001, "l'inversione non tocca il rollio")
	Impostazioni.scrivi("comandi/inverti_beccheggio", false)
	var k: ComandiGiocatore = _nuovo()
	var e: InputEventKey = InputEventKey.new()
	e.physical_keycode = KEY_X
	e.pressed = true
	k.ricevi(e)
	verifica(_leggi(k).imbardata > 0.9, "X = pedale destro")
	var p: ComandiGiocatore = _nuovo()
	for coppia: Array in [[JOY_AXIS_RIGHT_X, 1.0], [JOY_AXIS_RIGHT_Y, -1.0]]:
		var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
		m.axis = coppia[0]
		m.axis_value = coppia[1]
		p.ricevi(m)
	var x: ComandiVolo = _leggi(p)
	verifica(x.imbardata > 0.9, "levetta destra a destra = pedale destro")
	verifica(x.manetta > 0.7, "levetta destra avanti = più motore")


func prova_piu_dita_insieme() -> void:
	var b: Banco = Banco.new(radice)
	var stick: Vector2 = Vector2(150, 200)
	b.dito(0, stick, true)
	b.trascina(0, stick + Vector2(70, 0))
	b.dito(1, b.centro(b.hud.pulsanti[&"fuoco"]), true)
	b.dito(2, b.centro(b.hud.pulsanti[&"turbo"]), true)
	var v: ComandiVolo = b.passi()
	verifica(v.rollio > 0.9, "stick pieno a destra col primo dito")
	verifica(v.fuoco and v.fuoco_cannone, "fuoco col secondo dito")
	verifica(v.emergenza, "turbo col terzo dito")
	verifica(b.hud.stick.visible, "lo stick compare sotto il pollice")
	vicino(b.hud.stick.get_global_rect().get_center().x / b.hud.k, stick.x, 1.0, "lo stick nasce dove si appoggia il pollice")
	# un secondo dito dalla parte dello stick non lo ruba al primo
	var prima: Vector2 = b.hud.stick.position
	b.dito(3, Vector2(300, 120), true)
	b.trascina(3, Vector2(200, 120))
	verifica(b.hud.stick.position == prima and b.passi().rollio > 0.9, "lo stick resta al primo dito")
	b.dito(3, Vector2(200, 120), false)
	# il dito che scivola via dal pulsante continua a sparare; alzarlo non ferma gli altri
	b.trascina(1, Vector2(500, 100))
	verifica(b.passi().fuoco, "il dito che scivola continua a sparare")
	b.dito(1, Vector2(500, 100), false)
	v = b.passi()
	verifica(not v.fuoco and v.emergenza and v.rollio > 0.9, "alzato il dito del fuoco restano stick e turbo")
	b.dito(2, Vector2(0, 0), false)
	b.dito(0, stick, false)
	v = b.passi()
	verifica(not v.emergenza and v.rollio == 0.0 and not b.hud.stick.visible, "alzate le dita non resta niente")
	b.smonta()


## il difetto del gioco di oggi: col pollice sullo stick il doppio tocco non schivava
func prova_schivata_col_pollice_sullo_stick() -> void:
	var b: Banco = Banco.new(radice)
	var libero: Vector2 = Vector2(620, 150)
	b.dito(0, Vector2(150, 250), true)
	b.trascina(0, Vector2(120, 250))
	b.dito(1, libero, true)
	b.dito(1, libero, false)
	var v: ComandiVolo = b.passi(3)
	verifica(not v.emergenza and v.rollio < 0.0 and v.rollio > -1.0, "un tocco solo non schiva")
	b.dito(1, libero, true)
	b.dito(1, libero, false)
	v = b.passi()
	uguale(v.rollio, -1.0, "doppio tocco col pollice sullo stick: ala giù dalla parte della virata")
	verifica(v.emergenza and not v.fuoco, "la schivata dà potenza e non spara (niente mouse finto dal tocco)")
	v = b.passi(ComandiGiocatore.SCHIVATA_TIRA)
	uguale(v.beccheggio, 1.0, "poi si tira")
	v = b.passi(ComandiGiocatore.SCHIVATA_PASSI)
	verifica(v.rollio < 0.0 and v.rollio > -1.0 and not v.emergenza, "finita la schivata torna lo stick")
	# troppo presto non si ripete
	for ricaricata: bool in [false, true]:
		if ricaricata:
			b.passi(ComandiGiocatore.SCHIVATA_RICARICA)
		for volta: int in 2:
			b.dito(1, libero, true)
			b.dito(1, libero, false)
		uguale(b.passi().emergenza, ricaricata, "la schivata si ricarica" if not ricaricata else "ricaricata, si schiva di nuovo")
	b.smonta()


func prova_manetta_e_pulsanti_di_volo() -> void:
	var p: Banco.FintaVolo = Banco.FintaVolo.new()
	p.quota_partenza = 100.0
	var b: Banco = Banco.new(radice, "iphone-di-lato", p)
	p.giocatore.modello = VoloFisico.new()   # la manetta c'è solo col volo realistico
	vicino(b.passi().manetta, 0.7, 0.004, "si parte al 70%")   # la registrazione arrotonda a 8 bit
	var leva: Rect2 = Rect2(b.hud.leva.get_global_rect().position / b.hud.k, b.hud.leva.get_global_rect().size / b.hud.k)
	b.dito(0, Vector2(leva.get_center().x, leva.position.y + 6), true)
	uguale(b.passi().manetta, 1.0, "leva in cima")
	b.trascina(0, Vector2(leva.get_center().x - 40, leva.end.y + 30))
	uguale(b.passi().manetta, 0.0, "leva in fondo, anche uscendo col dito")
	b.trascina(0, leva.get_center())
	b.dito(0, leva.get_center(), false)
	vicino(b.passi(10).manetta, 0.5, 0.05, "la manetta resta dove la si lascia")
	b.smonta()
	# carrello, flap, ordini e freno: tastiera (e controller), a tocco non hanno più un pulsante
	b = Banco.new(radice, "mac")
	for tasto: Key in [KEY_G, KEY_F]:
		b.tasto(tasto, true)
		b.tasto(tasto, false)
	var v: ComandiVolo = b.passi(2)
	verifica(v.carrello, "carrello giù: è uno stato, resta giù")
	vicino(v.flap, 0.5, 0.04, "flap a metà")
	b.tasto(KEY_T, true)
	uguale(b.passi().ordine, 2, "primo ordine dopo COVER: ATTACK")
	uguale(b.passi().ordine, 0, "l'ordine vale un passo solo")
	b.tasto(KEY_T, false)
	b.tasto(KEY_Q, true)
	v = b.passi()
	verifica(v.freno and not v.emergenza, "freno")
	b.smonta()


## toccando la carta (o con M, o col tasto Create) crescono insieme lei e i tre quadranti, che le restano attaccati; un altro tocco e
## tornano piccoli. Il dito della carta non comanda l'aereo
func prova_la_carta_si_ingrandisce() -> void:
	for formato: String in Banco.FORMATI:
		for lato: String in ["destra", "sinistra"]:
			Impostazioni.scrivi("comandi/disposizione_tocco", lato)
			var b: Banco = Banco.new(radice, formato)
			b.passi(2)
			var prima: Array = b.strumento().map(func(c: Control) -> float: return c.size.x)
			var dove: Vector2 = b.centro(b.hud.carta)
			for volta: int in 2:
				if Banco.FORMATI[formato][2] == 1:
					dove = b.centro([b.hud.carta, b.hud.quota][volta])      # va bene toccare anche un quadrante
					b.dito(0, dove, true)
					b.dito(0, dove, false)
				elif volta == 0:
					b.tasto(KEY_M, true)
					b.tasto(KEY_M, false)
				else:
					b.bottone_pad(JOY_BUTTON_BACK, true)
					b.bottone_pad(JOY_BUTTON_BACK, false)
				verifica(b.hud.kmh.scale.x != 1.0, "%s: non scatta, cresce" % formato)
				b.passi(20)
				verifica(not b.hud.stick.visible and not Sessione.comandi.fuoco, "%s: il dito della carta non vola e non spara" % formato)
				var pezzi: Array[Control] = b.strumento()
				for i: int in 4:
					var quanto: float = pezzi[i].size.x * pezzi[i].scale.x / prima[i]
					verifica(quanto > 1.4 if volta == 0 else is_equal_approx(quanto, 1.0), "%s, tocco %d: %s grande %.2f volte" % [formato, volta + 1, pezzi[i].name, quanto])
				var c: Vector2 = pezzi[0].position + pezzi[0].size / 2.0
				for i: int in range(1, 4):
					var aria: float = c.distance_to(pezzi[i].position + pezzi[i].size / 2.0) - (pezzi[0].size.x + pezzi[i].size.x) / 2.0
					verifica(aria <= 0.0 and aria > -8.0 * b.hud.k, "%s, %s: %s attaccato alla carta (%.1f)" % [formato, lato, pezzi[i].name, aria / b.hud.k])
			b.smonta()
	Impostazioni.scrivi("comandi/disposizione_tocco", "destra")


## dove il pollice che vola si appoggia non ci può stare la carta: sull'iPad finiva sotto la leva (22/12)
func prova_la_carta_non_sta_sotto_il_pollice() -> void:
	for formato: String in Banco.FORMATI:
		if Banco.FORMATI[formato][2] == 0:
			continue
		var b: Banco = Banco.new(radice, formato)
		var schermo: Vector2 = Vector2(Banco.FORMATI[formato][0])
		for lato: String in ["destra", "sinistra"]:
			Impostazioni.scrivi("comandi/disposizione_tocco", lato)
			var c: Vector2 = b.centro(b.hud.carta)
			var pollice: Rect2 = Rect2(0.0 if lato == "destra" else schermo.x / 2.0, schermo.y / 2.0, schermo.x / 2.0, schermo.y / 2.0)
			verifica(not pollice.has_point(c), "%s, fuoco a %s: la carta sta a %s, sotto il pollice" % [formato, lato, c])
		Impostazioni.scrivi("comandi/disposizione_tocco", "destra")
		b.smonta()


func prova_disposizione_scambiata() -> void:
	var b: Banco = Banco.new(radice)
	var largo: float = 844.0
	var fuoco: float = b.centro(b.hud.pulsanti[&"fuoco"]).x
	var carta: float = b.centro(b.hud.carta).x
	# col tocco la carta sta in alto, dalla parte dove il pollice che vola non arriva
	verifica(fuoco > largo / 2.0 and carta > largo / 2.0, "di serie: fuoco a destra, carta in alto a destra")
	Impostazioni.scrivi("comandi/disposizione_tocco", "sinistra")
	vicino(b.centro(b.hud.pulsanti[&"fuoco"]).x, largo - fuoco, 1.0, "scambiata: il fuoco va a sinistra, allo specchio")
	verifica(b.centro(b.hud.carta).x < largo / 2.0, "scambiata: la carta va a sinistra")
	b.dito(0, Vector2(150, 150), true)
	verifica(not b.hud.stick.visible, "scambiata: a sinistra non nasce più lo stick")
	b.dito(0, Vector2(150, 150), false)
	b.dito(0, Vector2(700, 150), true)
	b.trascina(0, Vector2(780, 150))
	verifica(b.hud.stick.visible and b.passi().rollio > 0.9, "scambiata: lo stick sta a destra")
	b.smonta()
	Impostazioni.scrivi("comandi/disposizione_tocco", "destra")


func prova_controller() -> void:
	var b: Banco = Banco.new(radice)
	b.partita.giocatore.modello = VoloFisico.new()
	b.passi()
	verifica(b.hud.pulsanti[&"fuoco"].visible and b.hud.leva.visible, "sul telefono i pulsanti ci sono")
	b.asse(JOY_AXIS_LEFT_X, 1.0)
	b.bottone_pad(JOY_BUTTON_A, true)
	b.asse(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	var v: ComandiVolo = b.passi()
	verifica(v.rollio > 0.9 and v.fuoco and v.emergenza, "levetta, A e grilletto destro")
	uguale(b.comandi.dispositivo, &"controller", "il dispositivo in uso è il controller")
	verifica(not b.hud.pulsanti[&"fuoco"].visible and not b.hud.leva.visible, "col controller i pulsanti spariscono")
	verifica(b.hud.pulsanti[&"pausa"].visible and b.hud.kmh.visible, "pausa e strumenti restano")
	b.bottone_pad(JOY_BUTTON_A, false)
	b.asse(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	b.asse(JOY_AXIS_TRIGGER_LEFT, 1.0)
	v = b.passi()
	verifica(not v.fuoco and not v.emergenza and v.freno, "lasciato A; grilletto sinistro = freno")
	b.asse(JOY_AXIS_TRIGGER_LEFT, 0.0)
	b.bottone_pad(JOY_BUTTON_Y, true)
	verifica(b.passi().carrello, "Y abbassa il carrello")
	b.bottone_pad(JOY_BUTTON_Y, false)
	verifica(b.passi().carrello, "lasciare Y non lo rialza")
	b.bottone_pad(JOY_BUTTON_X, true)
	verifica(b.passi().emergenza, "X schiva")
	b.bottone_pad(JOY_BUTTON_LEFT_SHOULDER, true)
	uguale(b.passi().ordine, 2, "LB: ordine ai gregari")
	b.bottone_pad(JOY_BUTTON_DPAD_LEFT, true)
	verifica(b.passi().sgancio, "croce: sgancio")
	b.dito(0, Vector2(150, 200), true)
	b.passi()
	verifica(b.hud.pulsanti[&"fuoco"].visible, "tornando al dito i pulsanti ricompaiono")
	b.smonta()


func prova_tastiera_e_mouse() -> void:
	var b: Banco = Banco.new(radice, "mac")
	verifica(not b.hud.pulsanti[&"fuoco"].visible, "sul Mac niente pulsanti a tocco")
	b.tasto(KEY_SPACE, true)
	b.tasto(KEY_RIGHT, true)
	b.tasto(KEY_MINUS, true)
	var v: ComandiVolo = b.passi(10)
	verifica(v.fuoco and v.rollio == 1.0, "spazio e freccia destra")
	vicino(v.manetta, 0.6, 0.004, "tasto meno: un punto di manetta a passo")
	b.tasto(KEY_SPACE, false)
	b.tasto(KEY_RIGHT, false)
	b.tasto(KEY_MINUS, false)
	v = b.passi()
	verifica(not v.fuoco and v.rollio == 0.0, "lasciati i tasti")
	b.tasto(KEY_1, true)
	verifica(b.passi().sgancio, "1 sgancia")
	verifica(not b.passi().sgancio, "lo sgancio vale un passo")
	var rotella: InputEventMouseButton = InputEventMouseButton.new()
	rotella.button_index = MOUSE_BUTTON_WHEEL_UP
	rotella.pressed = true
	rotella.position = Vector2(700, 400)
	b.manda(rotella)
	vicino(b.passi().manetta, 0.68, 0.004, "rotella: una tacca di motore")
	var clic: InputEventMouseButton = InputEventMouseButton.new()
	clic.button_index = MOUSE_BUTTON_LEFT
	clic.pressed = true
	clic.position = Vector2(700, 400)
	b.manda(clic)
	verifica(b.passi().fuoco, "clic = fuoco")
	clic = clic.duplicate()
	clic.pressed = false
	b.manda(clic)
	verifica(not b.passi().fuoco, "clic lasciato")
	b.smonta()


func prova_perdita_del_fuoco() -> void:
	for avviso: int in [Node.NOTIFICATION_APPLICATION_FOCUS_OUT, Node.NOTIFICATION_APPLICATION_PAUSED, Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		var b: Banco = Banco.new(radice)
		b.dito(0, Vector2(150, 200), true)
		b.trascina(0, Vector2(220, 130))
		b.dito(1, b.centro(b.hud.pulsanti[&"fuoco"]), true)
		b.tasto(KEY_K, true)
		b.asse(JOY_AXIS_TRIGGER_LEFT, 1.0)
		verifica(b.passi().fuoco, "prima si spara")
		b.ui.notification(avviso)
		verifica(radice.get_tree().paused and b.ui.pausa != null, "perso il fuoco: pausa (%d)" % avviso)
		b.ui.chiudi_pausa()
		var v: ComandiVolo = b.passi()
		verifica(not v.fuoco and not v.emergenza and not v.freno and v.rollio == 0.0 and v.beccheggio == 0.0,
				"perso il fuoco: niente resta premuto (%d)" % avviso)
		verifica(not b.hud.stick.visible and not b.hud.pulsanti[&"fuoco"].premuto, "niente resta acceso a schermo")
		b.smonta()


func prova_stessi_ingressi_stessi_comandi() -> void:
	var serie: Array[Array] = []
	for giro: int in 2:
		var c: ComandiGiocatore = _nuovo()
		c.orologio_ms = 0.0
		var letti: Array = []
		for i: int in 200:
			if i % 17 == 0:
				_tocco(c, 0, Vector2(100, 600), true)
			if i % 3 == 0:
				_trascina(c, 0, Vector2(100 + i % 90, 600 - i % 40))
			if i % 17 == 11:
				_tocco(c, 0, Vector2(100, 600), false)
			c.orologio_ms += 16.0
			var v: ComandiVolo = _leggi(c, i)
			letti.append([v.rollio, v.beccheggio, v.manetta, v.emergenza])
		serie.append(letti)
	uguale(serie[0], serie[1], "stessi eventi fra le stesse letture, stessi comandi")


func prova_inclinazione() -> void:
	var c: ComandiGiocatore = _nuovo()
	ComandiGiocatore.inclinazione_scelta = true
	c.gravita_finta = Vector3(0.0, -9.8, -1.0)
	var v: ComandiVolo = _leggi(c)
	vicino(v.rollio, 0.0, 0.001, "dritto")
	vicino(v.beccheggio, 0.0, 0.001, "la posizione di partenza diventa il centro")
	c.gravita_finta = Vector3(4.0, -9.0, -1.0)
	verifica(_leggi(c).rollio > 0.4, "telefono inclinato a destra: ala destra giù")
	c.gravita_finta = Vector3(0.0, -9.0, -4.5)
	verifica(_leggi(c).beccheggio < -0.4, "bordo alto lontano da sé: muso giù")
	# il dito sullo stick vince sul sensore
	_tocco(c, 0, Vector2(100, 600), true)
	vicino(_leggi(c).beccheggio, 0.0, 0.001, "col pollice sullo stick comanda il pollice")
	_tocco(c, 0, Vector2(100, 600), false)
	verifica(absf(_leggi(c).beccheggio) < 0.001, "un tocco breve e fermo ricentra")
	ComandiGiocatore.inclinazione_scelta = false
	vicino(_leggi(c).rollio, 0.0, 0.001, "spenta, il sensore non conta")
	verifica(ComandiGiocatore.inclinazione_possibile(false) and not ComandiGiocatore.inclinazione_possibile(true), "nel browser non si offre: Godot lì non legge i sensori")


func _evento(tipo: Evento.Tipo, chi: int, passo: int, forza: float = 1.0) -> Evento:
	var e: Evento = Evento.new(tipo)
	e.chi = chi
	e.passo = passo
	e.forza = forza
	return e


func prova_vibrazione() -> void:
	for dispositivo: StringName in [&"tocco", &"controller"]:
		var c: ComandiGiocatore = _nuovo()
		c.dispositivo = dispositivo
		c.evento(_evento(Evento.Tipo.SPARO, 1, 100), 1)
		c.evento(_evento(Evento.Tipo.SPARO, 1, 101), 1)
		uguale(c.vibrazioni, 1, "gli spari non diventano un ronzio (%s)" % dispositivo)
		c.evento(_evento(Evento.Tipo.COLPO_AEREO, 1, 102), 1)
		c.evento(_evento(Evento.Tipo.TOCCO, 1, 103, 5.0), 1)
		uguale(c.vibrazioni, 3, "colpo preso e tocco a terra (%s)" % dispositivo)
		c.evento(_evento(Evento.Tipo.COLPO_AEREO, 2, 104), 1)
		c.evento(_evento(Evento.Tipo.SPARO, 2, 120), 1)
		uguale(c.vibrazioni, 3, "gli altri aerei non fanno vibrare")
		Impostazioni.scrivi("comandi/vibrazione", false)
		c.evento(_evento(Evento.Tipo.COLPO_AEREO, 1, 200), 1)
		uguale(c.vibrazioni, 3, "spenta nelle impostazioni (%s)" % dispositivo)
		Impostazioni.scrivi("comandi/vibrazione", true)
	var t: ComandiGiocatore = _nuovo()
	t.dispositivo = &"tastiera"
	t.evento(_evento(Evento.Tipo.COLPO_AEREO, 1, 1), 1)
	uguale(t.vibrazioni, 0, "con la tastiera niente vibrazione")
