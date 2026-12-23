extends AiutoMenu
## Tastiera e controller PlayStation: ogni azione di chi gioca ha il suo tasto e il suo pulsante, e fanno davvero quella cosa.
## Eventi finti (InputEventKey, InputEventJoypadButton, InputEventJoypadMotion) dentro l'interfaccia vera. La tabella qui sotto
## è il contratto: chi toglie o sposta un tasto la trova rossa. Un controller vero non lo sostituisce [DA VERIFICARE].

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const Finta := preload("res://prove/interfaccia/finta_volo.gd")
const REGIA: PackedScene = preload("res://regia/regia.tscn")


class Posti:
	extends RefCounted
	var attivo: int = 0
	func quanti() -> int:
		return 1
	func giro() -> float:
		return 1.0
	func si_puo_alzare(_b: Object, _io: Object) -> bool:
		return true


## un aereo con un altro posto oltre a quello di pilotaggio
class Grande:
	extends "res://prove/interfaccia/finta_volo.gd"
	var postazioni: Posti = Posti.new()
	func posto_iniziale() -> int:
		return 0


## una missione di campagna, col suo taccuino degli obiettivi
class DiCampagna:
	extends "res://prove/interfaccia/finta_volo.gd"
	func prepara(dati: Dictionary, s: int) -> void:
		super.prepara(dati, s)
		missione = &"op3-m1"


## azione -> [tasti, controller: un pulsante oppure [asse, valore]]
const CONTRATTO: Dictionary[StringName, Array] = {
	&"vola_sinistra": [[KEY_A, KEY_LEFT], [[JOY_AXIS_LEFT_X, -1.0]]],
	&"vola_destra": [[KEY_D, KEY_RIGHT], [[JOY_AXIS_LEFT_X, 1.0]]],
	&"vola_su": [[KEY_W, KEY_UP], [[JOY_AXIS_LEFT_Y, 1.0]]],
	&"vola_giu": [[KEY_S, KEY_DOWN], [[JOY_AXIS_LEFT_Y, -1.0]]],
	&"vola_pedale_sx": [[KEY_Z], [[JOY_AXIS_RIGHT_X, -1.0]]],
	&"vola_pedale_dx": [[KEY_X], [[JOY_AXIS_RIGHT_X, 1.0]]],
	&"vola_manetta_su": [[KEY_EQUAL, KEY_KP_ADD, KEY_BRACKETRIGHT], [[JOY_AXIS_RIGHT_Y, -1.0]]],
	&"vola_manetta_giu": [[KEY_MINUS, KEY_KP_SUBTRACT, KEY_SLASH], [[JOY_AXIS_RIGHT_Y, 1.0]]],
	&"vola_fuoco": [[KEY_SPACE, KEY_J], [JOY_BUTTON_A, JOY_BUTTON_RIGHT_SHOULDER]],
	&"vola_turbo": [[KEY_SHIFT, KEY_K], [[JOY_AXIS_TRIGGER_RIGHT, 1.0]]],
	&"vola_freno": [[KEY_Q, KEY_L], [[JOY_AXIS_TRIGGER_LEFT, 1.0]]],
	&"vola_schivata": [[KEY_E, KEY_R], [JOY_BUTTON_X]],
	&"vola_sgancio": [[KEY_1, KEY_2, KEY_3, KEY_KP_1, KEY_KP_2, KEY_KP_3], [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_LEFT]],
	&"vola_carrello": [[KEY_G], [JOY_BUTTON_Y]],
	&"vola_flap": [[KEY_F], [JOY_BUTTON_LEFT_STICK]],
	&"vola_ordine": [[KEY_T], [JOY_BUTTON_LEFT_SHOULDER]],
	&"vola_postazione": [[KEY_C], [JOY_BUTTON_DPAD_DOWN]],
	&"vola_visuale": [[KEY_V], [JOY_BUTTON_RIGHT_STICK]],
	&"vola_dietro": [[KEY_B], [JOY_BUTTON_B]],
	&"vola_bersaglio": [[KEY_Y, KEY_TAB], [JOY_BUTTON_DPAD_RIGHT]],
	&"vola_mappa": [[KEY_M, KEY_N], [JOY_BUTTON_BACK]],
	&"vola_pausa": [[KEY_ESCAPE, KEY_P], [JOY_BUTTON_START]],
	&"vola_taccuino": [[KEY_O], []],     # col controller gli obiettivi stanno nella pausa
}
const FIGURE: Dictionary = {JOY_BUTTON_A: &"giu", JOY_BUTTON_B: &"destra", JOY_BUTTON_X: &"sinistra", JOY_BUTTON_Y: &"su",
	JOY_BUTTON_LEFT_SHOULDER: &"l1", JOY_BUTTON_RIGHT_SHOULDER: &"r1", JOY_BUTTON_LEFT_STICK: &"l3", JOY_BUTTON_RIGHT_STICK: &"r3",
	JOY_BUTTON_START: &"start", JOY_BUTTON_BACK: &"indietro", JOY_BUTTON_DPAD_UP: &"croce_su", JOY_BUTTON_DPAD_LEFT: &"croce_su",
	JOY_BUTTON_DPAD_DOWN: &"croce_giu", JOY_BUTTON_DPAD_RIGHT: &"croce_dx"}
const FIGURE_ASSI: Dictionary = {JOY_AXIS_LEFT_X: &"levetta_sx", JOY_AXIS_LEFT_Y: &"levetta_sx", JOY_AXIS_RIGHT_X: &"levetta_dx",
	JOY_AXIS_RIGHT_Y: &"levetta_dx", JOY_AXIS_TRIGGER_LEFT: &"l2", JOY_AXIS_TRIGGER_RIGHT: &"r2"}


func _premi(b: Banco, ingresso: Variant, giu: bool, tastiera: bool) -> void:
	if tastiera:
		b.tasto(ingresso, giu)
	elif ingresso is Array:
		b.asse(ingresso[0], ingresso[1] if giu else 0.0)
	else:
		b.bottone_pad(ingresso, giu)


func _colpo(b: Banco, ingresso: Variant, tastiera: bool) -> void:
	_premi(b, ingresso, true, tastiera)
	_premi(b, ingresso, false, tastiera)


func _banco(p: Finta = null) -> Array:
	var b: Banco = Banco.new(radice, "mac", p)
	var r: Regia = REGIA.instantiate() as Regia
	radice.add_child(r)
	b.ui.regia = r
	b.passi(2)
	return [b, r]


func _smonta(b: Banco, r: Regia) -> void:
	b.comandi.rilascia()
	b.smonta()
	r.free()


## premuto `ingresso`, succede ciò che l'azione promette?
func _riesce(azione: StringName, b: Banco, r: Regia, ingresso: Variant, tastiera: bool) -> bool:
	var vista: Regia.Vista = r.vista
	var manetta: float = b.comandi.manetta
	_premi(b, ingresso, true, tastiera)
	match azione:
		&"vola_sinistra": return b.passi().rollio < -0.3
		&"vola_destra": return b.passi().rollio > 0.3
		&"vola_su": return b.passi().beccheggio > 0.3
		&"vola_giu": return b.passi().beccheggio < -0.3
		&"vola_pedale_sx": return b.passi().imbardata < -0.3
		&"vola_pedale_dx": return b.passi().imbardata > 0.3
		&"vola_manetta_su":
			b.passi(10)
			return b.comandi.manetta > manetta + 0.05
		&"vola_manetta_giu":
			b.passi(10)
			return b.comandi.manetta < manetta - 0.05
		&"vola_fuoco": return b.passi().fuoco
		&"vola_turbo": return b.passi().emergenza
		&"vola_freno": return b.passi().freno
		&"vola_schivata":
			var v: ComandiVolo = b.passi()
			return v.emergenza and absf(v.rollio) > 0.9
		&"vola_sgancio": return b.passi().sgancio
		&"vola_carrello": return b.passi().carrello
		&"vola_flap": return b.passi().flap > 0.0
		&"vola_ordine": return b.passi().ordine > 0
		&"vola_postazione": return b.passi().postazione == 1
		&"vola_visuale":
			b.passi()
			_premi(b, ingresso, false, tastiera)
			return r.vista != vista
		&"vola_dietro":
			b.passi()
			return r._indietro
		&"vola_bersaglio":
			b.passi()
			return b.comandi.guarda_bersaglio() and r.bersaglio.aperta
		&"vola_mappa": return b.hud.grande
		&"vola_pausa": return b.ui.pausa != null
		&"vola_taccuino": return b.ui.foglio != null
	return false


func prova_ogni_azione_ha_tasto_e_pulsante() -> void:
	ComandiGiocatore.registra_azioni()
	for azione: StringName in ComandiGiocatore.TASTI:
		verifica(CONTRATTO.has(azione), "%s: azione nuova, va scritta in questa prova con tasto e pulsante" % azione)
	for azione: StringName in CONTRATTO:
		var tasti: Array = CONTRATTO[azione][0]
		var pad: Array = CONTRATTO[azione][1]
		verifica(not tasti.is_empty(), "%s: senza tastiera" % azione)
		verifica(not pad.is_empty() or azione == &"vola_taccuino", "%s: senza controller" % azione)
		for tasto: Key in tasti:
			var k: InputEventKey = InputEventKey.new()
			k.physical_keycode = tasto
			k.pressed = true
			verifica(InputMap.has_action(azione) and k.is_action(azione), "%s: il tasto %s non c'è più" % [azione, OS.get_keycode_string(tasto)])
		for ingresso: Variant in pad:
			if ingresso is Array:
				continue
			var e: InputEventJoypadButton = InputEventJoypadButton.new()
			e.button_index = ingresso
			e.pressed = true
			e.device = 3      # qualunque controller, non solo il primo
			verifica(InputMap.has_action(azione) and e.is_action(azione), "%s: il pulsante %s non c'è più" % [azione, FIGURE[ingresso]])
	# un tasto fa una cosa sola
	var di: Dictionary = {}
	for azione: StringName in ComandiGiocatore.TASTI:
		for tasto: Key in ComandiGiocatore.TASTI[azione]:
			verifica(not di.has(tasto), "%s e %s sullo stesso tasto %s" % [di.get(tasto), azione, OS.get_keycode_string(tasto)])
			di[tasto] = azione
	di.clear()
	for azione: StringName in ComandiGiocatore.PULSANTI_PAD:
		for tasto: JoyButton in ComandiGiocatore.PULSANTI_PAD[azione]:
			verifica(not di.has(tasto), "%s e %s sullo stesso pulsante %s" % [di.get(tasto), azione, FIGURE[tasto]])
			di[tasto] = azione


func prova_tasti_e_pulsanti_fanno_la_loro_cosa() -> void:
	for azione: StringName in CONTRATTO:
		for tastiera: bool in [true, false]:
			for ingresso: Variant in CONTRATTO[azione][0 if tastiera else 1]:
				var p: Finta = null
				if azione == &"vola_postazione":
					p = Grande.new()
				elif azione == &"vola_taccuino":
					p = DiCampagna.new()
				var banco: Array = _banco(p)
				var b: Banco = banco[0]
				if azione == &"vola_taccuino" and b.ui.foglio != null:
					b.ui.chiudi_taccuino()
				var nome: String = OS.get_keycode_string(ingresso) if tastiera else str(ingresso)
				verifica(_riesce(azione, b, banco[1], ingresso, tastiera), "%s con %s (%s) non fa niente" % [azione, nome, "tastiera" if tastiera else "controller"])
				_smonta(b, banco[1])


func prova_bersaglio_successivo() -> void:
	for tastiera: bool in [true, false]:
		var ingresso: Variant = KEY_Y if tastiera else JOY_BUTTON_DPAD_RIGHT
		var banco: Array = _banco()
		var b: Banco = banco[0]
		var r: Regia = banco[1]
		# il tasto si legge a ogni fotogramma: un tocco dura almeno un fotogramma
		_premi(b, ingresso, true, tastiera)
		b.passi()
		_premi(b, ingresso, false, tastiera)
		b.passi()
		var primo: int = r.bersaglio.chi
		verifica(primo >= 0 and r.bersaglio.aperta, "un tocco: si guarda il nemico (%s)" % tastiera)
		_premi(b, ingresso, true, tastiera)
		b.passi()
		_premi(b, ingresso, false, tastiera)
		b.passi()
		verifica(r.bersaglio.chi >= 0 and r.bersaglio.chi != primo, "due tocchi: il nemico successivo (%s)" % tastiera)
		_smonta(b, r)


func prova_guardarsi_attorno() -> void:
	var banco: Array = _banco()
	var b: Banco = banco[0]
	var r: Regia = banco[1]
	var vista: Regia.Vista = r.vista
	# tastiera: V tenuto e frecce; le lettere continuano a volare
	b.tasto(KEY_V, true)
	b.tasto(KEY_RIGHT, true)
	b.tasto(KEY_UP, true)
	b.tasto(KEY_A, true)
	var v: ComandiVolo = b.passi(30)
	verifica(r.sguardo.x > 0.5 and r.sguardo.y > 0.3, "V e frecce: si guarda a destra e in su, %s" % r.sguardo)
	verifica(v.rollio == -1.0 and v.beccheggio == 0.0, "le frecce non volano, la A sì: %s %s" % [v.rollio, v.beccheggio])
	b.tasto(KEY_A, false)
	b.tasto(KEY_V, false)
	v = b.passi()
	uguale(r.vista, vista, "dopo aver guardato in giro la visuale resta quella")
	verifica(v.rollio == 1.0, "lasciato V le frecce tornano a volare")
	b.tasto(KEY_RIGHT, false)
	b.tasto(KEY_UP, false)
	b.passi(60)
	uguale(r.sguardo, Vector2.ZERO, "lo sguardo torna avanti")
	# una freccia già giù quando si preme V continua a virare, e V cambia visuale
	b.tasto(KEY_LEFT, true)
	b.tasto(KEY_V, true)
	verifica(b.passi(5).rollio == -1.0, "si vira ancora")
	b.tasto(KEY_V, false)
	verifica(r.vista != vista, "tocco su V: cambia visuale")
	b.tasto(KEY_LEFT, false)
	# controller: R3 tenuto e levetta destra, che intanto non dà né pedale né motore
	vista = r.vista
	var manetta: float = b.comandi.manetta
	b.bottone_pad(JOY_BUTTON_RIGHT_STICK, true)
	uguale(r.vista, vista, "R3 giù: ancora non cambia")
	b.asse(JOY_AXIS_RIGHT_X, -1.0)
	b.asse(JOY_AXIS_RIGHT_Y, -1.0)
	b.asse(JOY_AXIS_LEFT_X, 1.0)
	v = b.passi(30)
	verifica(r.sguardo.x < -0.5 and r.sguardo.y > 0.3, "R3 e levetta destra: si guarda a sinistra e in su, %s" % r.sguardo)
	verifica(v.imbardata == 0.0 and v.rollio > 0.9, "la levetta sinistra vola, la destra guarda")
	vicino(b.comandi.manetta, manetta, 0.001, "il motore non si muove")
	b.bottone_pad(JOY_BUTTON_RIGHT_STICK, false)
	uguale(r.vista, vista, "la visuale resta quella")
	verifica(b.passi().imbardata < -0.9, "lasciato R3 la levetta destra è di nuovo il pedale")
	b.asse(JOY_AXIS_RIGHT_X, 0.0)
	b.asse(JOY_AXIS_RIGHT_Y, 0.0)
	b.asse(JOY_AXIS_LEFT_X, 0.0)
	b.passi(60)
	uguale(r.sguardo, Vector2.ZERO, "torna avanti")
	b.bottone_pad(JOY_BUTTON_RIGHT_STICK, true)
	b.bottone_pad(JOY_BUTTON_RIGHT_STICK, false)
	verifica(r.vista != vista, "tocco su R3: cambia visuale")
	# col pedale in uso, R3 resta un tocco per la visuale
	vista = r.vista
	b.asse(JOY_AXIS_RIGHT_X, 1.0)
	b.bottone_pad(JOY_BUTTON_RIGHT_STICK, true)
	verifica(b.passi(5).imbardata > 0.9, "il pedale resta")
	b.bottone_pad(JOY_BUTTON_RIGHT_STICK, false)
	verifica(r.vista != vista, "e la visuale cambia")
	_smonta(b, r)


func prova_dalla_bomba_si_torna_coi_tasti() -> void:
	for ingresso: Variant in [KEY_V, KEY_B, JOY_BUTTON_B, JOY_BUTTON_RIGHT_STICK]:
		var tastiera: bool = ingresso == KEY_V or ingresso == KEY_B
		var banco: Array = _banco()
		var b: Banco = banco[0]
		var r: Regia = banco[1]
		var vista: Regia.Vista = r.vista
		r.bomba.attiva = true
		_colpo(b, ingresso, tastiera)
		verifica(not r.bomba.attiva, "%s: si torna all'aereo" % ingresso)
		uguale(r.vista, vista, "%s: senza cambiare visuale" % ingresso)
		_smonta(b, r)


func prova_pausa_e_taccuino() -> void:
	for tastiera: bool in [true, false]:
		var banco: Array = _banco(DiCampagna.new())
		var b: Banco = banco[0]
		verifica(b.ui.foglio != null, "alla partenza il taccuino")
		b.ui.foglio._t = 1.0
		_colpo(b, KEY_SPACE if tastiera else JOY_BUTTON_A, tastiera)
		verifica(b.ui.foglio == null and not radice.get_tree().paused, "si chiude con un tasto")
		_colpo(b, KEY_ESCAPE if tastiera else JOY_BUTTON_START, tastiera)
		verifica(b.ui.pausa != null and b.ui.pausa.pagina != null, "in pausa gli obiettivi si leggono")
		_colpo(b, KEY_P if tastiera else JOY_BUTTON_B, tastiera)
		verifica(b.ui.pausa == null and not radice.get_tree().paused, "e si riprende")
		_smonta(b, banco[1])


func prova_menu_con_tasti_e_controller() -> void:
	KitMenu.azioni_controller()
	for voce: Array in [[&"ui_accept", KEY_ENTER, JOY_BUTTON_A], [&"ui_accept", KEY_SPACE, JOY_BUTTON_A], [&"ui_cancel", KEY_ESCAPE, JOY_BUTTON_B],
			[&"ui_up", KEY_UP, JOY_BUTTON_DPAD_UP], [&"ui_down", KEY_DOWN, JOY_BUTTON_DPAD_DOWN],
			[&"ui_left", KEY_LEFT, JOY_BUTTON_DPAD_LEFT], [&"ui_right", KEY_RIGHT, JOY_BUTTON_DPAD_RIGHT]]:
		var k: InputEventKey = InputEventKey.new()
		k.keycode = voce[1]
		k.physical_keycode = voce[1]
		k.pressed = true
		verifica(k.is_action(voce[0]), "%s: manca il tasto %s" % [voce[0], OS.get_keycode_string(voce[1])])
		var e: InputEventJoypadButton = InputEventJoypadButton.new()
		e.button_index = voce[2]
		e.pressed = true
		verifica(e.is_action(voce[0]), "%s: manca il pulsante %d" % [voce[0], voce[2]])
	for voce: Array in [[&"ui_up", JOY_AXIS_LEFT_Y, -1.0], [&"ui_down", JOY_AXIS_LEFT_Y, 1.0], [&"ui_left", JOY_AXIS_LEFT_X, -1.0], [&"ui_right", JOY_AXIS_LEFT_X, 1.0]]:
		var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
		m.axis = voce[1]
		m.axis_value = voce[2]
		verifica(m.is_action(voce[0]), "%s: manca la levetta" % voce[0])


func _levetta(v: Viewport, valore: float) -> void:
	var m: InputEventJoypadMotion = InputEventJoypadMotion.new()
	m.axis = JOY_AXIS_RIGHT_Y
	m.axis_value = valore
	v.push_input(m)


func prova_briefing_e_debriefing_col_controller() -> void:
	var prima_di: Dictionary = prima()
	var vista: SubViewport = schermo("667x375")
	var chiesto: Array[StringName] = []
	var s: SchermataBriefing = (load("res://interfaccia/briefing.tscn") as PackedScene).instantiate() as SchermataBriefing
	s.chiede.connect(func(azione: StringName, _d: Dictionary) -> void: chiesto.append(azione))
	vista.add_child(s)
	s.imposta_missione(Campagna.missione(&"op3-m1"))
	await fotogrammi(3)
	s.salta()
	await fotogrammi(3)
	s.mostra_scheda(&"ordini")
	await fotogrammi(3)
	var barra: VScrollBar = s._scorri.get_v_scroll_bar()
	verifica(barra.max_value - barra.page > 10.0, "serve un testo più lungo del posto, se no la prova non dice niente")
	_levetta(vista, 1.0)
	await fotogrammi(20)
	_levetta(vista, 0.0)
	verifica(s._scorri.scroll_vertical > 0, "la levetta destra scorre il briefing")
	pad(vista, JOY_BUTTON_START)
	pad(vista, JOY_BUTTON_B)
	escape(vista)
	uguale(chiesto, [&"vola", &"menu", &"menu"] as Array[StringName], "briefing: Options vola, cerchio ed Esc tornano al menu")
	vista.remove_child(s)
	s.free()

	chiesto.clear()
	var d: SchermataDebriefing = (load("res://interfaccia/debriefing.tscn") as PackedScene).instantiate() as SchermataDebriefing
	d.chiede.connect(func(azione: StringName, _d: Dictionary) -> void: chiesto.append(azione))
	vista.add_child(d)
	d.imposta_missione(Campagna.missione(&"op3-m1"))
	var p: Finta = Finta.new()
	p.prepara({}, 1)
	p.esito = &"sconfitta"
	d.imposta_esito(p)
	await fotogrammi(3)
	d.mostra_dettagli()
	await fotogrammi(3)
	pad(vista, JOY_BUTTON_START)
	uguale(chiesto.size(), 0, "col foglio aperto Options non fa partire niente di coperto")
	barra = d._foglio_scorri.get_v_scroll_bar()
	verifica(barra.max_value - barra.page > 10.0, "il foglio dei dettagli è più lungo dello schermo")
	_levetta(vista, 1.0)
	await fotogrammi(20)
	_levetta(vista, 0.0)
	verifica(d._foglio_scorri.scroll_vertical > 0, "la levetta destra scorre i dettagli")
	pad(vista, JOY_BUTTON_B)
	verifica(not d.foglio.visible, "cerchio chiude il foglio")
	pad(vista, JOY_BUTTON_START)
	uguale(chiesto, [&"riprova"] as Array[StringName], "Options fa il tasto principale: riprova")
	dopo(prima_di)


func prova_linguette_delle_opzioni() -> void:
	var prima_di: Dictionary = prima()
	var vista: SubViewport = schermo("1440x900")
	var s: SchedaImpostazioni = (load("res://interfaccia/impostazioni/impostazioni.tscn") as PackedScene).instantiate() as SchedaImpostazioni
	vista.add_child(s)
	await fotogrammi(3)
	var prima_scheda: StringName = s.scheda
	for giro: Array in [[KEY_E, &"comandi"], [KEY_Q, prima_scheda]]:
		var k: InputEventKey = InputEventKey.new()
		k.keycode = giro[0]
		k.physical_keycode = giro[0]
		k.pressed = true
		vista.push_input(k)
		uguale(s.scheda, giro[1], "Q ed E cambiano scheda, come L1 e R1")
	s.apri_scheda(&"comandi")
	await fotogrammi(3)
	var righe: int = s._corpo.find_children("*", "PanelContainer", true, false).filter(func(n: Node) -> bool: return n.has_meta(&"tasti")).size()
	uguale(righe, GuidaPad.IN_VOLO.size() + GuidaPad.NEI_MENU.size() + GuidaPad.TASTIERA_VOLO.size() + GuidaPad.TASTIERA_MENU.size(),
			"in Opzioni, Comandi ci sono controller, tastiera e mouse")
	dopo(prima_di)


## i tasti che una azione ha sul controller, come li disegna la guida
func _figure_di(azione: StringName) -> Array:
	return (CONTRATTO[azione][1] as Array).map(func(i: Variant) -> StringName: return FIGURE_ASSI[i[0]] if i is Array else FIGURE[i])


func prova_l_aiuto_scrive_i_tasti_veri() -> void:
	var spiegate: Dictionary = {}
	for r: Array in GuidaPad.TASTIERA_VOLO:
		for t: Variant in r[0]:
			if not t is String:
				verifica((r[2] as Array).any(func(a: StringName) -> bool: return (CONTRATTO[a][0] as Array).has(t)),
						"tastiera, «%s»: il tasto %s non fa quella cosa" % [r[1], GuidaPad.nome_tasto(t)])
		for a: StringName in r[2]:
			spiegate[a] = true
			verifica((r[0] as Array).any(func(t: Variant) -> bool: return not t is String and (CONTRATTO[a][0] as Array).has(t)),
					"tastiera, «%s»: manca il tasto di %s" % [r[1], a])
	for azione: StringName in CONTRATTO:
		verifica(spiegate.has(azione), "%s non è nella guida della tastiera" % azione)
	spiegate.clear()
	for r: Array in GuidaPad.IN_VOLO:
		var vere: Array = []
		for a: StringName in r[2]:
			spiegate[a] = true
			vere.append_array(_figure_di(a))
			verifica(a == &"vola_taccuino" or _figure_di(a).any(func(f: StringName) -> bool: return (r[0] as Array).has(f)),
					"controller, «%s»: manca il tasto di %s" % [r[1], a])
		for f: StringName in r[0]:
			verifica(vere.has(f) or (f == &"levetta_dx" and (r[0] as Array).has(&"r3")), "controller, «%s»: il tasto %s non fa quella cosa" % [r[1], f])
	for azione: StringName in CONTRATTO:
		verifica(azione == &"vola_taccuino" or spiegate.has(azione), "%s non è nella guida del controller" % azione)
	for r: Array in GuidaPad.TASTIERA_VOLO + GuidaPad.TASTIERA_MENU:
		for t: Variant in r[0]:
			var scritta: String = GuidaPad.nome_tasto(t)
			verifica(not scritta.is_empty(), "tasto senza nome: %s" % t)
			for i: int in scritta.length():
				verifica(TemaUI.voci().has_char(scritta.unicode_at(i)), "il carattere di «%s» non c'è nel font" % scritta)
	var prima_lingua: String = Traduzioni.lingua
	for lingua: String in ["it", "es", "fr", "de", "ja", "pt"]:
		Traduzioni.imposta(lingua)
		for r: Array in GuidaPad.TASTIERA_VOLO + GuidaPad.TASTIERA_MENU + GuidaPad.IN_VOLO + GuidaPad.NEI_MENU:
			verifica(Traduzioni.t(r[1]) != r[1] or r[1] in ["Flaps", "Pause"], "%s: «%s» non è tradotta" % [lingua, r[1]])
	Traduzioni.imposta(prima_lingua)
