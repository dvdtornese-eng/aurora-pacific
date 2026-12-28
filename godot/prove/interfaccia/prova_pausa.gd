extends Prova
## La pausa: si apre e si percorre col dito, coi tasti e col controller; conferma prima di uscire; sta nell'area sicura.

const Banco := preload("res://prove/interfaccia/banco_volo.gd")


func _tocca(b: Banco, c: Control) -> void:
	var p: Vector2 = b.centro(c)
	b.dito(0, p, true)
	b.dito(0, p, false)
	await fotogrammi(2)


func _premi(b: Banco, codice: Key) -> void:
	b.tasto(codice, true)
	b.tasto(codice, false)
	await fotogrammi(2)


func _pad(b: Banco, bottone: JoyButton) -> void:
	b.bottone_pad(bottone, true)
	b.bottone_pad(bottone, false)
	await fotogrammi(2)


func _scelto() -> StringName:
	var c: Control = radice.get_viewport().gui_get_focus_owner()
	return c.name if c != null else &""


func _in_pausa(b: Banco) -> bool:
	return b.ui.pausa != null and radice.get_tree().paused


func prova_col_dito() -> void:
	var b: Banco = Banco.new(radice)
	var ripartite: Array[int] = []
	uguale(b.hud.process_mode, Node.PROCESS_MODE_PAUSABLE, "l'HUD segue la pausa")
	await _tocca(b, b.hud.pulsanti[&"pausa"])
	verifica(_in_pausa(b), "il pulsante di pausa ferma il gioco")
	await _tocca(b, b.ui.pausa.bottoni[&"riprendi"])
	verifica(b.ui.pausa == null and not radice.get_tree().paused, "riprendi")
	b.ui.lasciato.connect(func(per: StringName) -> void: if per == &"volo": ripartite.append(1))
	await _tocca(b, b.hud.pulsanti[&"pausa"])
	await _tocca(b, b.ui.pausa.bottoni[&"inclinazione"])
	verifica(ComandiGiocatore.inclinazione_scelta, "si accende la guida inclinando")
	await _tocca(b, b.ui.pausa.bottoni[&"inclinazione"])
	verifica(not ComandiGiocatore.inclinazione_scelta, "e si spegne")
	await _tocca(b, b.ui.pausa.bottoni[&"ricomincia"])
	verifica(ripartite.size() == 1 and b.ui.pausa == null and not radice.get_tree().paused, "ricomincia: segnale, e via la pausa")
	b.riparti()
	verifica(b.hud.visible, "la partita nuova riaccende gli strumenti")
	await fotogrammi(1)
	var impostazioni: bool = ResourceLoader.exists(PausaVolo.IMPOSTAZIONI)
	await _tocca(b, b.hud.pulsanti[&"pausa"])
	uguale(b.ui.pausa.bottoni.has(&"impostazioni"), impostazioni, "le impostazioni ci sono solo se esistono")
	b.smonta()
	verifica(not radice.get_tree().paused, "chiusa la partita la pausa non resta")


func prova_menu_con_conferma() -> void:
	var b: Banco = Banco.new(radice)
	var usciti: Array[int] = []
	b.ui.lasciato.connect(func(per: StringName) -> void: if per == &"menu": usciti.append(1))
	b.ui.apri_pausa()
	await fotogrammi(2)
	await _tocca(b, b.ui.pausa.bottoni[&"menu"])
	verifica(usciti.is_empty() and b.ui.pausa.bottoni[&"resta"].is_visible_in_tree(), "prima di uscire chiede conferma")
	uguale(_scelto(), &"resta", "il fuoco parte da «resta»")
	await _tocca(b, b.ui.pausa.bottoni[&"resta"])
	verifica(_in_pausa(b) and b.ui.pausa.bottoni[&"riprendi"].is_visible_in_tree(), "resta: si torna alla pausa")
	await _tocca(b, b.ui.pausa.bottoni[&"menu"])
	await _tocca(b, b.ui.pausa.bottoni[&"esci"])
	verifica(usciti.size() == 1 and Sessione.partita == null and not radice.get_tree().paused, "confermato: partita chiusa")
	b.smonta()


func prova_coi_tasti() -> void:
	var b: Banco = Banco.new(radice, "mac")
	var ripartite: Array[int] = []
	b.ui.lasciato.connect(func(per: StringName) -> void: if per == &"volo": ripartite.append(1))
	await _premi(b, KEY_ESCAPE)
	verifica(_in_pausa(b), "Esc apre la pausa")
	uguale(_scelto(), &"riprendi", "il fuoco parte da «riprendi»")
	await _premi(b, KEY_ESCAPE)
	verifica(b.ui.pausa == null and not radice.get_tree().paused, "Esc la chiude")
	await _premi(b, KEY_P)
	await _premi(b, KEY_DOWN)
	uguale(_scelto(), &"ricomincia", "freccia giù")
	await _premi(b, KEY_ENTER)
	verifica(ripartite.size() == 1 and b.ui.pausa == null, "Invio conferma")
	b.riparti()
	await _premi(b, KEY_ESCAPE)
	for i: int in 3:
		await _premi(b, KEY_DOWN)
	uguale(_scelto(), &"menu", "si arriva al menu")
	await _premi(b, KEY_ENTER)
	uguale(_scelto(), &"resta", "conferma")
	await _premi(b, KEY_ESCAPE)
	verifica(_in_pausa(b) and _scelto() == &"menu", "Esc dalla conferma torna indietro, non riprende")
	b.smonta()


func prova_col_controller() -> void:
	var b: Banco = Banco.new(radice)
	var usciti: Array[int] = []
	b.ui.lasciato.connect(func(per: StringName) -> void: if per == &"menu": usciti.append(1))
	await _pad(b, JOY_BUTTON_START)
	verifica(_in_pausa(b), "Start apre la pausa")
	await _pad(b, JOY_BUTTON_B)
	verifica(b.ui.pausa == null, "B la chiude")
	await _pad(b, JOY_BUTTON_START)
	# col telefono di lato: due colonne (riprendi | inclinazione, menu)
	await _pad(b, JOY_BUTTON_DPAD_DOWN)
	verifica(_scelto() != &"riprendi", "la croce sposta il fuoco")
	b.ui.pausa.bottoni[&"menu"].grab_focus()
	await _pad(b, JOY_BUTTON_A)
	uguale(_scelto(), &"resta", "A apre la conferma")
	await _pad(b, JOY_BUTTON_DPAD_DOWN)
	uguale(_scelto(), &"esci", "giù fino all'uscita")
	await _pad(b, JOY_BUTTON_A)
	uguale(usciti.size(), 1, "A esce")
	verifica(not b.comandi.tenuto(&"fuoco") and not Sessione.comandi.fuoco, "A nella pausa non spara")
	b.smonta()


func prova_telefono_girato_in_pausa() -> void:
	var b: Banco = Banco.new(radice, "iphone-di-lato")
	b.ui.apri_pausa()
	await fotogrammi(2)
	b.formato_schermo("iphone-in-piedi")
	await fotogrammi(3)
	uguale(Array(_difetti(b, "iphone-in-piedi")), [], "girato in piedi la pausa si ridispone")
	await _tocca(b, b.ui.pausa.bottoni[&"riprendi"])
	verifica(b.ui.pausa == null, "e risponde ancora al dito")
	b.smonta()


## tutto raggiungibile: ogni pulsante nell'area sicura, alto almeno 44 punti, con la scritta che ci sta
func _difetti(b: Banco, formato: String) -> PackedStringArray:
	var f: Array = Banco.FORMATI[formato]
	var punti: Vector2 = Vector2(f[0] as Vector2i)
	var m: Array = f[1]
	var sicura: Rect2 = Rect2(m[3], m[0], punti.x - m[1] - m[3], punti.y - m[0] - m[2])
	var male: PackedStringArray = PackedStringArray()
	var visti: int = 0
	for nome: StringName in b.ui.pausa.bottoni:
		var p: Button = b.ui.pausa.bottoni[nome]
		if not p.is_visible_in_tree():
			continue
		visti += 1
		var r: Rect2 = Rect2(p.get_global_rect().position / b.hud.k, p.size / b.hud.k)
		if not sicura.grow(0.5).encloses(r):
			male.append("%s fuori dall'area sicura: %s" % [nome, r])
		if r.size.y < TemaUI.TOCCO_MINIMO - 0.1 or r.size.x < TemaUI.TOCCO_MINIMO - 0.1:
			male.append("%s piccolo: %s" % [nome, r.size])
		var largo: float = p.get_theme_font(&"font").get_string_size(p.text, HORIZONTAL_ALIGNMENT_LEFT, -1, p.get_theme_font_size(&"font_size")).x
		if largo > p.size.x:
			male.append("%s: la scritta «%s» non ci sta" % [nome, p.text])
	if visti < 2:
		male.append("solo %d pulsanti" % visti)
	return male


func prova_disposizione_nei_formati_e_nelle_lingue() -> void:
	for formato: String in Banco.FORMATI:
		var b: Banco = Banco.new(radice, formato)
		for lingua: String in ["en", "de", "ja", "it", "fr", "es", "pt"]:
			Traduzioni.imposta(lingua)
			b.ui.apri_pausa()
			await fotogrammi(2)
			for conferma: bool in [false, true]:
				b.ui.pausa.chiedi_conferma(conferma)
				await fotogrammi(2)
				uguale(Array(_difetti(b, formato)), [], "%s %s %s" % [formato, lingua, "conferma" if conferma else "scelte"])
			b.ui.chiudi_pausa()
			await fotogrammi(1)
		b.smonta()
	Traduzioni.imposta("it")
	# guasto voluto
	var g: Banco = Banco.new(radice)
	g.ui.apri_pausa()
	await fotogrammi(2)
	g.ui.pausa.bottoni[&"riprendi"].text = "UNA SCRITTA MOLTO PIÙ LUNGA DEL PULSANTE CHE LA DOVREBBE TENERE"
	verifica(str(_difetti(g, "iphone-di-lato")).contains("non ci sta"), "il controllo non vede una scritta tagliata")
	g.smonta()


## in piedi il taccuino della missione è più largo dei tasti: i tasti stanno in mezzo alla loro targa, non da una parte
func prova_in_piedi_col_taccuino_i_tasti_stanno_in_mezzo() -> void:
	var b: Banco = Banco.new(radice, "iphone-in-piedi")
	b.ui.apri_pausa()
	await fotogrammi(1)
	var p: PausaVolo = b.ui.pausa
	p.missione = Campagna.missione(&"op1-m1")
	p.ridisponi(p.k, p.area)
	await fotogrammi(3)
	verifica(p.pagina != null and p.pagina.size.x > p.bottoni[&"riprendi"].size.x + 8.0, "il taccuino c'è ed è più largo dei tasti")
	var mezzo: float = p.targa.get_global_rect().get_center().x
	for nome: StringName in p.bottoni:
		var t: Button = p.bottoni[nome]
		if t.is_visible_in_tree():
			verifica(absf(t.get_global_rect().get_center().x - mezzo) < 2.0, "%s sta in mezzo: %.0f invece di %.0f" % [nome, t.get_global_rect().get_center().x, mezzo])
	uguale(Array(_difetti(b, "iphone-in-piedi")), [], "e tutto resta a portata di dito")
	b.smonta()


## la battaglia infinita la finisce chi gioca: niente «ricomincia», niente «perderai tutto», e i punti restano
func prova_la_battaglia_infinita_si_finisce_dalla_pausa() -> void:
	var b: Banco = Banco.new(radice)
	var p: PausaVolo = PausaVolo.new()
	p.senza_fine = true
	radice.add_child(p)
	await fotogrammi(2)
	verifica(not p.bottoni.has(&"ricomincia"), "non si ricomincia: si perderebbero i punti")
	uguale(p.bottoni[&"menu"].text, Traduzioni.t("END BATTLE"), "si finisce")
	var esce: Array[StringName] = []
	p.basta.connect(func() -> void: esce.append(&"basta"))
	p.menu_principale.connect(func() -> void: esce.append(&"menu"))
	p.bottoni[&"menu"].pressed.emit()
	await fotogrammi(2)
	verifica(p.bottoni[&"esci"].is_visible_in_tree() and esce.is_empty(), "prima si chiede conferma")
	p.bottoni[&"esci"].pressed.emit()
	uguale(esce, [&"basta"] as Array[StringName], "guasto voluto: non si butta via la partita")
	p.queue_free()
	b.smonta()


## dalla pausa vera alla fine vera: la partita si chiude, coi suoi punti
func prova_dalla_pausa_alla_fine() -> void:
	var b: Banco = Banco.new(radice)
	var vera: Battaglia = Battaglia.new()
	Sessione.inizia(vera, Modi.missione(&"atollo", {"aereo": "f6f", "seme": 2}), 2, b.comandi)
	Sessione.un_passo()
	b.ui.fotogramma(1.0 / 60.0)
	verifica(b.hud.contatori.punti == 0 and b.hud.contatori.obiettivi.is_empty(), "in alto ci sono i punti, non i rombi")
	b.ui.apri_pausa()
	await fotogrammi(2)
	verifica(_in_pausa(b) and b.ui.pausa.senza_fine, "la pausa sa che è una battaglia infinita")
	b.ui.pausa.bottoni[&"esci"].pressed.emit()
	verifica(not radice.get_tree().paused, "si riparte")
	for i: int in 12:                      # la missione si guarda ogni tanto, non a ogni passo
		Sessione.un_passo()
	verifica(vera.finita and vera.smessa, "ed è finita")
	b.smonta()
