extends Prova
## Freni di picchiata (tocco, tastiera, controller), tasto della vista, sguardo col dito, filmati.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")
const DOPO: int = 45                 ## fotogrammi dopo i quali un tocco salta il filmato
const REGIA: PackedScene = preload("res://regia/regia.tscn")


class Picchiatore extends "res://prove/interfaccia/finta_volo.gd":
	func prepara(dati: Dictionary, s: int) -> void:
		super.prepara(dati, s)
		giocatore.tipo = &"sbd"


func _regia(b: Banco) -> Regia:
	var r: Regia = REGIA.instantiate() as Regia
	radice.add_child(r)
	b.ui.regia = r
	return r


func prova_freni_inseriti() -> void:
	var b: Banco = Banco.new(radice, "iphone-di-lato", Picchiatore.new())
	b.passi()
	var tasto: Vector2 = b.centro(b.hud.pulsanti[&"freno"])
	b.dito(0, Vector2(150, 250), true)
	b.trascina(0, Vector2(190, 250))
	b.dito(1, tasto, true)
	b.dito(1, tasto, false)
	var v: ComandiVolo = b.passi(30)
	verifica(v.freno and v.rollio > 0.0, "un tocco apre i freni e restano aperti, mentre l'altra mano guida")
	b.dito(1, tasto, true)
	verifica(not b.passi().freno, "un altro tocco li chiude")
	b.dito(1, tasto, false)
	b.dito(0, Vector2(150, 250), false)
	# tastiera: apre e chiude a ogni pressione, non a ogni passo
	b.tasto(KEY_Q, true)
	verifica(b.passi(5).freno, "Q apre")
	b.tasto(KEY_Q, false)
	verifica(b.passi(5).freno, "lasciato Q restano aperti")
	b.tasto(KEY_Q, true)
	b.tasto(KEY_Q, false)
	verifica(not b.passi().freno, "Q chiude")
	# controller: il grilletto sinistro, a scatto
	b.asse(JOY_AXIS_TRIGGER_LEFT, 0.6)
	b.asse(JOY_AXIS_TRIGGER_LEFT, 0.9)
	verifica(b.passi(5).freno, "grilletto: aperti")
	b.asse(JOY_AXIS_TRIGGER_LEFT, 0.35)
	b.asse(JOY_AXIS_TRIGGER_LEFT, 0.5)
	verifica(b.passi().freno, "il grilletto che trema non li richiude")
	b.asse(JOY_AXIS_TRIGGER_LEFT, 0.0)
	b.asse(JOY_AXIS_TRIGGER_LEFT, 0.9)
	verifica(not b.passi().freno, "tirato di nuovo: chiusi")
	b.asse(JOY_AXIS_TRIGGER_LEFT, 0.0)
	# il turbo li richiude
	b.tasto(KEY_Q, true)
	b.tasto(KEY_Q, false)
	verifica(b.passi().freno, "aperti")
	b.tasto(KEY_K, true)
	v = b.passi()
	verifica(v.emergenza and not v.freno, "col turbo si chiudono")
	b.tasto(KEY_K, false)
	verifica(not b.passi().freno and not b.comandi.freni_aperti, "e restano chiusi")
	b.smonta()
	# guasto voluto: su un caccia il freno si tiene, non resta
	b = Banco.new(radice)
	b.tasto(KEY_Q, true)
	verifica(b.passi().freno, "tenuto")
	b.tasto(KEY_Q, false)
	verifica(not b.passi().freno and not b.comandi.freni_aperti, "lasciato, si chiude")
	b.smonta()


func prova_tasto_vista() -> void:
	var b: Banco = Banco.new(radice)
	var r: Regia = _regia(b)
	var tasto: Vector2 = b.centro(b.hud.pulsanti[&"visuale"])
	b.dito(0, tasto, true)
	b.passi(5)
	uguale(r.vista, Regia.Vista.INSEGUI, "premuto e basta non cambia ancora")
	b.dito(0, tasto, false)
	uguale(r.vista, Regia.GIRO[1], "tocco breve: vista dopo")
	b.dito(0, tasto, true)
	b.passi(30)
	verifica(r._indietro, "tenuto: si guarda dietro")
	b.dito(0, tasto, false)
	b.passi()
	verifica(not r._indietro, "lasciato: avanti")
	uguale(r.vista, Regia.GIRO[1], "e la vista non è cambiata")
	verifica(not b.hud.stick.visible and not Sessione.comandi.fuoco, "il dito della vista non comanda l'aereo")
	for tenuto: Array in [[KEY_B, -1], [-1, JOY_BUTTON_B]]:
		if tenuto[0] >= 0:
			b.tasto(tenuto[0], true)
		else:
			b.bottone_pad(tenuto[1], true)
		b.passi()
		verifica(r._indietro, "B tenuto (tastiera o controller): dietro")
		if tenuto[0] >= 0:
			b.tasto(tenuto[0], false)
		else:
			b.bottone_pad(tenuto[1], false)
		b.passi()
		verifica(not r._indietro, "lasciato B: avanti")
	b.tasto(KEY_V, true)
	b.tasto(KEY_V, false)
	uguale(r.vista, Regia.GIRO[2], "V cambia vista")
	# in pausa non resta agganciato
	b.dito(0, tasto, true)
	b.passi(30)
	b.ui.apri_pausa()
	verifica(not r._indietro, "in pausa si torna a guardare avanti")
	b.ui.chiudi_pausa()
	b.smonta()


func prova_sguardo_col_dito() -> void:
	var b: Banco = Banco.new(radice)
	var r: Regia = _regia(b)
	var libero: Vector2 = Vector2(600, 120)
	b.dito(0, libero, true)
	b.trascina(0, libero + Vector2(4, 0))
	b.passi()
	uguale(r.sguardo, Vector2.ZERO, "un tocco che trema non muove lo sguardo")
	b.trascina(0, libero + Vector2(100, -40))
	b.passi()
	verifica(r.sguardo.x > 0.5 and r.sguardo.y > 0.2, "trascinando a destra e in su si guarda lì: %s" % r.sguardo)
	b.dito(0, libero + Vector2(100, -40), false)
	b.passi(60)
	uguale(r.sguardo, Vector2.ZERO, "lasciato, torna avanti")
	r.sguardo = Vector2(0.4, 0.0)   # chi altro usa lo sguardo (foto, replay) non viene azzerato
	b.passi(5)
	uguale(r.sguardo, Vector2(0.4, 0.0), "senza dita lo sguardo non si tocca")
	# trascinare e ritoccare non è un doppio tocco
	b.dito(1, libero, true)
	b.trascina(1, libero + Vector2(60, 0))
	b.dito(1, libero + Vector2(60, 0), false)
	b.dito(1, libero, true)
	b.dito(1, libero, false)
	verifica(not b.passi().emergenza, "niente schivata")
	b.smonta()


## un filmato che toglie i comandi a chi gioca, come l'apertura; con `fermi` falso è la ripresa di un abbattimento
func _proietta(r: Regia, fermi: bool = true) -> void:
	var f: Filmato = Filmato.abbattimento(4, 1.0)
	f.comandi_fermi = fermi
	r.proietta(f)


func prova_filmato() -> void:
	var b: Banco = Banco.new(radice)
	var r: Regia = _regia(b)
	b.passi()
	# guasto voluto: con la regia scollegata dall'interfaccia il filmato non spegne l'HUD
	b.ui.regia = null
	_proietta(r)
	b.passi()
	verifica(b.hud.visible, "senza regia collegata l'HUD resta: è il collegamento che lo spegne")
	b.ui.regia = r
	r.salta()
	b.passi()
	var stick: Vector2 = Vector2(150, 250)
	b.dito(0, stick, true)
	b.trascina(0, stick + Vector2(70, 0))
	_proietta(r, false)
	var v: ComandiVolo = b.passi()
	verifica(not b.hud.visible, "durante il filmato niente strumenti né tasti")
	verifica(v.rollio > 0.9 and r.filmato != null, "il pollice che era giù continua a guidare e non salta il filmato")
	b.dito(0, stick, false)
	uguale(b.passi().rollio, 0.0, "e lasciato non resta incastrato")
	r.salta()
	_proietta(r)
	b.passi()
	b.dito(1, Vector2(700, 300), true)
	b.dito(1, Vector2(700, 300), false)
	verifica(r.filmato != null, "nei primi istanti il tocco che ha fatto partire la missione non lo salta")
	b.passi(DOPO)
	b.dito(1, Vector2(700, 300), true)
	verifica(r.filmato == null, "un tocco qualsiasi lo salta")
	v = b.passi()
	verifica(not v.fuoco and b.hud.visible and b.hud.pulsanti[&"fuoco"].visible, "tornano strumenti e tasti, il tocco non ha sparato")
	b.dito(1, Vector2(700, 300), false)
	for modo: int in 3:
		_proietta(r)
		b.passi(DOPO)
		if modo == 0:
			b.tasto(KEY_SPACE, true)
		elif modo == 1:
			b.bottone_pad(JOY_BUTTON_A, true)
		else:
			var clic: InputEventMouseButton = InputEventMouseButton.new()
			clic.button_index = MOUSE_BUTTON_LEFT
			clic.pressed = true
			clic.position = Vector2(400, 200)
			b.manda(clic)
		verifica(r.filmato == null, "salta anche con tastiera, controller e mouse (%d)" % modo)
		verifica(not b.passi().fuoco, "senza sparare (%d)" % modo)
		b.comandi.rilascia()
	_proietta(r, false)
	b.passi(DOPO)
	b.tasto(KEY_SPACE, true)
	verifica(r.filmato == null and b.passi().fuoco, "nella ripresa di un abbattimento si pilota ancora: il tasto salta e spara")
	b.comandi.rilascia()
	_proietta(r)
	b.passi()
	b.tasto(KEY_ESCAPE, true)
	b.tasto(KEY_ESCAPE, false)
	verifica(b.ui.pausa != null and r.filmato != null, "Esc apre la pausa, non salta")
	b.ui.chiudi_pausa()
	r.salta()
	b.smonta()
